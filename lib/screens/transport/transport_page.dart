import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/edunexa_api.dart';
import '../../widgets/module_kit.dart';

class TransportPage extends StatefulWidget {
  const TransportPage({super.key});

  @override
  State<TransportPage> createState() => _TransportPageState();
}

class _VehicleRecord {
  const _VehicleRecord({
    required this.registrationNumber,
    required this.capacity,
    required this.status,
    this.insurance,
    this.fitness,
    this.id,
  });

  final String registrationNumber;
  final int capacity;
  final String status;
  final String? insurance;
  final String? fitness;
  final String? id;
}

class _StopRecord {
  const _StopRecord({
    required this.name,
    required this.sequence,
    required this.arrivalTime,
    this.id,
  });

  final String name;
  final int sequence;
  final String arrivalTime;
  final String? id;
}

class _RouteRecord {
  _RouteRecord({
    required this.name,
    required this.vehicle,
    required this.stops,
    this.id,
  });

  final String name;
  final String vehicle;
  final List<_StopRecord> stops;
  final String? id;
}

class _AssignmentRecord {
  const _AssignmentRecord({
    required this.student,
    required this.route,
    required this.stop,
  });

  final String student;
  final String route;
  final String stop;
}

class _StudentOption {
  const _StudentOption(this.label, this.id);
  final String label;
  final String? id;
}

class _TransportPageState extends State<TransportPage> {
  late EduNexaApi _api;
  bool _apiInitialized = false;
  bool _live = false;
  bool _loading = false;
  String? _error;

  final List<_VehicleRecord> _vehicles = [
    const _VehicleRecord(
        registrationNumber: 'MH-02 AB 4521',
        capacity: 48,
        status: 'active',
        insurance: '2027-03-31',
        fitness: '2027-02-28'),
    const _VehicleRecord(
        registrationNumber: 'MH-02 CD 7712',
        capacity: 32,
        status: 'active',
        insurance: '2026-12-31',
        fitness: '2026-11-30'),
    const _VehicleRecord(
        registrationNumber: 'MH-04 EF 1088',
        capacity: 24,
        status: 'maintenance',
        insurance: '2027-01-15',
        fitness: '2027-01-10'),
  ];

  final List<_RouteRecord> _routes = [
    _RouteRecord(name: 'Route 1 · Andheri East', vehicle: 'MH-02 AB 4521', stops: <_StopRecord>[
      _StopRecord(name: 'Sakinaka Junction', sequence: 1, arrivalTime: '06:45'),
      _StopRecord(name: 'Marol Naka', sequence: 2, arrivalTime: '07:00'),
      _StopRecord(name: 'School gate', sequence: 3, arrivalTime: '07:30'),
    ]),
    _RouteRecord(name: 'Route 2 · Bandra West', vehicle: 'MH-02 CD 7712', stops: <_StopRecord>[
      _StopRecord(name: 'Linking Road', sequence: 1, arrivalTime: '06:55'),
      _StopRecord(name: 'Khar Danda', sequence: 2, arrivalTime: '07:10'),
      _StopRecord(name: 'School gate', sequence: 3, arrivalTime: '07:40'),
    ]),
  ];

  final List<_AssignmentRecord> _assignments = [
    const _AssignmentRecord(
        student: 'Aarav Patel · Grade 6A',
        route: 'Route 1 · Andheri East',
        stop: 'Marol Naka'),
    const _AssignmentRecord(
        student: 'Meera Shah · Grade 8B',
        route: 'Route 2 · Bandra West',
        stop: 'Linking Road'),
  ];

  final List<_StudentOption> _students = [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_apiInitialized) return;
    _apiInitialized = true;
    _api = context.read<EduNexaApi>();
    _live = _api.isLiveMode;
    if (_live) {
      _routes.clear();
      _assignments.clear();
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final vehicles = await _api.get('/transport/vehicles');
      try {
        final students = await _api.get('/students');
        _students.clear();
        for (final row in (students['data'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()) {
          final name = [
            row['first_name']?.toString() ?? '',
            row['last_name']?.toString() ?? '',
          ].where((part) => part.isNotEmpty).join(' ');
          final id = row['student_id']?.toString();
          if (name.isNotEmpty && id != null) {
            _students.add(_StudentOption(name, id));
          }
        }
      } catch (error, stackTrace) {
        logApiError(error, stackTrace);
      }
      final routeRows = <_RouteRecord>[];
      try {
        final routes = await _api.get('/transport/routes');
        for (final row in (routes['data'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()) {
          final stops = (row['stops'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .map((stop) {
            final time = stop['arrival_time']?.toString() ?? '';
            return _StopRecord(
              name: stop['name']?.toString() ?? 'Stop',
              sequence: (stop['sequence'] as num?)?.toInt() ?? 0,
              arrivalTime: time.length >= 5 ? time.substring(0, 5) : time,
              id: stop['stop_id']?.toString(),
            );
          }).toList()
            ..sort((a, b) => a.sequence.compareTo(b.sequence));
          routeRows.add(_RouteRecord(
            name: row['name']?.toString() ?? 'Route',
            vehicle: row['registration_number']?.toString() ?? 'No vehicle',
            stops: stops,
            id: row['route_id']?.toString(),
          ));
        }
      } catch (error, stackTrace) {
        logApiError(error, stackTrace);
      }

      final assignmentRows = <_AssignmentRecord>[];
      try {
        final assignments = await _api.get('/transport/assignments');
        for (final row in (assignments['data'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()) {
          assignmentRows.add(_AssignmentRecord(
            student: row['student_name']?.toString() ?? 'Student',
            route: row['route_name']?.toString() ?? 'Route',
            stop: row['stop_name']?.toString() ?? 'Stop',
          ));
        }
      } catch (error, stackTrace) {
        logApiError(error, stackTrace);
      }

      if (!mounted) return;
      setState(() {
        _vehicles
          ..clear()
          ..addAll((vehicles['data'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .map((row) => _VehicleRecord(
                    registrationNumber:
                        row['registration_number']?.toString() ?? 'Unregistered',
                    capacity: (row['capacity'] as num?)?.toInt() ?? 0,
                    status: row['status']?.toString() ?? 'active',
                    insurance: row['insurance_expires_on']?.toString(),
                    fitness: row['fitness_expires_on']?.toString(),
                    id: row['vehicle_id']?.toString(),
                  )));
        _routes
          ..clear()
          ..addAll(routeRows);
        _assignments
          ..clear()
          ..addAll(assignmentRows);
        _loading = false;
      });
    } catch (error, stackTrace) {
      logApiError(error, stackTrace);
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  void _notify(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _addVehicle() async {
    final registration = TextEditingController();
    final capacity = TextEditingController(text: '40');
    var insurance = DateTime.now().add(const Duration(days: 365));
    var fitness = DateTime.now().add(const Duration(days: 300));
    final saved = await showKitForm(
      context: context,
      controllers: [registration, capacity],
      title: 'Add a vehicle',
      subtitle: 'Compliance dates help keep the fleet road-legal.',
      fields: [
        KitField(
          label: 'Registration number',
          controller: registration,
          hintText: 'MH-02 AB 0000',
          validator: (value) =>
              (value ?? '').trim().isEmpty ? 'Enter a registration number.' : null,
        ),
        KitField(
          label: 'Capacity',
          controller: capacity,
          keyboardType: TextInputType.number,
        ),
        KitDateField(
          label: 'Insurance expires',
          initial: insurance,
          onChanged: (value) => insurance = value,
        ),
        KitDateField(
          label: 'Fitness expires',
          initial: fitness,
          onChanged: (value) => fitness = value,
        ),
      ],
      onSubmit: () async {
        final seats = int.tryParse(capacity.text.trim()) ?? 0;
        final record = _VehicleRecord(
          registrationNumber: registration.text.trim().toUpperCase(),
          capacity: seats,
          status: 'active',
          insurance: _date(insurance),
          fitness: _date(fitness),
        );
        if (_live) {
          final response = await _api.post('/transport/vehicles', body: {
            'registrationNumber': record.registrationNumber,
            'capacity': seats,
            'insuranceExpiresOn': record.insurance,
            'fitnessExpiresOn': record.fitness,
          });
          final row = response['data'] as Map<String, dynamic>?;
          setState(() => _vehicles.add(_VehicleRecord(
                registrationNumber:
                    row?['registration_number']?.toString() ??
                        record.registrationNumber,
                capacity: (row?['capacity'] as num?)?.toInt() ?? seats,
                status: row?['status']?.toString() ?? 'active',
                insurance:
                    row?['insurance_expires_on']?.toString() ?? record.insurance,
                fitness:
                    row?['fitness_expires_on']?.toString() ?? record.fitness,
                id: row?['vehicle_id']?.toString(),
              )));
        } else {
          setState(() => _vehicles.add(record));
        }
      },
    );
    if (saved) _notify('Vehicle added to the fleet.');
  }

  Future<void> _addRoute() async {
    final name = TextEditingController(
        text: 'Route ${_routes.length + 1} · New route');
    var vehicle = _vehicles.isEmpty ? 'No vehicle' : _vehicles.first.registrationNumber;
    final saved = await showKitForm(
      context: context,
      controllers: [name],
      title: 'Create a transport route',
      subtitle: 'Add stops after the route is saved.',
      fields: [
        KitField(
          label: 'Route name',
          controller: name,
          validator: (value) =>
              (value ?? '').trim().isEmpty ? 'Enter a route name.' : null,
        ),
        KitSelect(
          label: 'Vehicle',
          value: vehicle,
          options: _vehicles.isEmpty
              ? const ['No vehicle']
              : _vehicles.map((item) => item.registrationNumber).toList(),
          onChanged: (value) => vehicle = value ?? vehicle,
        ),
      ],
      onSubmit: () async {
        if (_live) {
          final match = _vehicles.where(
              (item) => item.registrationNumber == vehicle).toList();
          final response = await _api.post('/transport/routes', body: {
            'name': name.text.trim(),
            'vehicleId': match.isEmpty ? null : match.first.id,
          });
          final row = response['data'] as Map<String, dynamic>?;
          setState(() => _routes.add(_RouteRecord(
                name: row?['name']?.toString() ?? name.text.trim(),
                vehicle: vehicle,
                stops: <_StopRecord>[],
                id: row?['route_id']?.toString(),
              )));
        } else {
          setState(() => _routes.add(_RouteRecord(
                name: name.text.trim(),
                vehicle: vehicle,
                stops: <_StopRecord>[],
              )));
        }
      },
    );
    if (saved) _notify('Route created.');
  }

  Future<void> _addStop(_RouteRecord route) async {
    final name = TextEditingController();
    final sequence =
        TextEditingController(text: '${route.stops.length + 1}');
    final arrival = TextEditingController(text: '07:15');
    final saved = await showKitForm(
      context: context,
      title: 'Add a stop · ${route.name}',
      controllers: [name, sequence, arrival],
      subtitle: 'Stops are ordered by sequence number.',
      fields: [
        KitField(
          label: 'Stop name',
          controller: name,
          validator: (value) =>
              (value ?? '').trim().isEmpty ? 'Enter a stop name.' : null,
        ),
        Row(children: [
          Expanded(
            child: KitField(
              label: 'Sequence',
              controller: sequence,
              keyboardType: TextInputType.number,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: KitField(
              label: 'Arrival time',
              controller: arrival,
              hintText: '07:15',
            ),
          ),
        ]),
      ],
      onSubmit: () async {
        final order = int.tryParse(sequence.text.trim()) ?? route.stops.length + 1;
        final record = _StopRecord(
          name: name.text.trim(),
          sequence: order,
          arrivalTime: arrival.text.trim(),
        );
        if (_live && route.id != null) {
          final response = await _api
              .post('/transport/routes/${route.id}/stops', body: {
            'name': record.name,
            'sequence': order,
            'arrivalTime': arrival.text.trim().isEmpty
                ? null
                : arrival.text.trim(),
          });
          final row = response['data'] as Map<String, dynamic>?;
          setState(() => route.stops.add(_StopRecord(
                name: row?['name']?.toString() ?? record.name,
                sequence: (row?['sequence'] as num?)?.toInt() ?? order,
                arrivalTime:
                    kitTime(row?['arrival_time'] ?? record.arrivalTime),
                id: row?['stop_id']?.toString(),
              )));
        } else {
          setState(() => route.stops.add(record));
        }
      },
    );
    if (saved) _notify('Stop added.');
  }

  Future<void> _assignStudent() async {
    final routesWithStops =
        _routes.where((route) => route.stops.isNotEmpty).toList();
    if (routesWithStops.isEmpty) {
      _notify('Add a route with at least one stop first.');
      return;
    }
    final students = _live && _students.isNotEmpty
        ? _students
        : const [
            _StudentOption('Aarav Patel · Grade 6A', null),
            _StudentOption('Meera Shah · Grade 8B', null),
            _StudentOption('Kabir Joshi · Grade 7A', null),
          ];
    var student = students.first;
    var route = routesWithStops.first;
    var stop = route.stops.first;
    final saved = await showKitForm(
      context: context,
      title: 'Assign a student to transport',
      subtitle: 'One active route per student; a new assignment replaces it.',
      fields: [
        KitSelect(
          label: 'Student',
          value: student.label,
          options: students.map((item) => item.label).toList(),
          onChanged: (value) {
            student = students.firstWhere((item) => item.label == value,
                orElse: () => students.first);
          },
        ),
        KitSelect(
          label: 'Route',
          value: route.name,
          options: routesWithStops.map((item) => item.name).toList(),
          onChanged: (value) {
            route = routesWithStops.firstWhere((item) => item.name == value,
                orElse: () => routesWithStops.first);
            stop = route.stops.first;
          },
        ),
        KitSelect(
          label: 'Stop',
          value: stop.name,
          options: route.stops.map((item) => item.name).toList(),
          onChanged: (value) {
            stop = route.stops.firstWhere((item) => item.name == value,
                orElse: () => route.stops.first);
          },
        ),
      ],
      onSubmit: () async {
        if (_live) {
          if (student.id == null || route.id == null || stop.id == null) {
            throw 'Choose a student, route and stop saved in the API.';
          }
          await _api.post('/transport/assignments', body: {
            'studentId': student.id,
            'routeId': route.id,
            'stopId': stop.id,
          });
        }
        setState(() => _assignments.insert(
              0,
              _AssignmentRecord(
                student: student.label,
                route: route.name,
                stop: stop.name,
              ),
            ));
      },
    );
    if (saved) _notify('Transport assignment saved.');
  }

  @override
  Widget build(BuildContext context) {
    if (_live && _loading) {
      return const Padding(
        padding: EdgeInsets.only(top: 40),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_live && _error != null) {
      return KitErrorState(message: _error!, onRetry: _load);
    }
    final seats =
        _vehicles.fold<int>(0, (sum, vehicle) => sum + vehicle.capacity);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KitHeader(
          title: 'Transport',
          subtitle: 'Fleet, routes, stops and student allocation',
          actions: [
            OutlinedButton.icon(
              onPressed: _assignStudent,
              icon: const Icon(Icons.person_add_alt, size: 17),
              label: const Text('Assign student'),
              style: OutlinedButton.styleFrom(
                foregroundColor: context.kitInk,
                side: BorderSide(color: context.kitLine),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
            FilledButton.icon(
              onPressed: _addVehicle,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add vehicle'),
              style: FilledButton.styleFrom(
                backgroundColor: kKitBlue,
                padding:
                    const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        KitStatGrid(stats: [
          KitStat(
              label: 'Vehicles',
              value: '${_vehicles.length}',
              icon: Icons.directions_bus_outlined,
              color: kKitBlue,
              caption: 'in the school fleet'),
          KitStat(
              label: 'Total seats',
              value: '$seats',
              icon: Icons.event_seat_outlined,
              color: kKitPurple,
              caption: 'passenger capacity'),
          KitStat(
              label: 'Routes',
              value: '${_routes.length}',
              icon: Icons.route_outlined,
              color: kKitGreen,
              caption: 'scheduled pick-up lines'),
          KitStat(
              label: 'Students assigned',
              value: '${_assignments.length}',
              icon: Icons.groups_2_outlined,
              color: kKitAmber,
              caption: 'using school transport'),
        ]),
        const SizedBox(height: 18),
        KitPanel(
          title: 'Fleet',
          subtitle: 'Registration, capacity and compliance',
          child: _vehicles.isEmpty
              ? const KitEmptyState(
                  icon: Icons.directions_bus_outlined,
                  title: 'No vehicles yet',
                  message: 'Add a vehicle to start building routes.',
                )
              : Column(
                  children: [
                    for (var i = 0; i < _vehicles.length; i++) ...[
                      if (i > 0) const KitDivider(),
                      KitRecordRow(
                        leading: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: kKitBlue.withValues(alpha: .09),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: const Icon(Icons.directions_bus_outlined,
                              size: 17, color: kKitBlue),
                        ),
                        title: _vehicles[i].registrationNumber,
                        subtitle: '${_vehicles[i].capacity} seats',
                        meta: [
                          KitBadge(
                            label: kitTitleCase(_vehicles[i].status),
                            color: _vehicles[i].status == 'active'
                                ? kKitGreen
                                : kKitAmber,
                          ),
                          if (_vehicles[i].insurance != null)
                            KitBadge(
                                label:
                                    'Insurance ${kitDate(_vehicles[i].insurance)}',
                                color: context.kitSubtle),
                          if (_vehicles[i].fitness != null)
                            KitBadge(
                                label:
                                    'Fitness ${kitDate(_vehicles[i].fitness)}',
                                color: context.kitSubtle),
                        ],
                      ),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: 16),
        KitPanel(
          title: 'Routes and stops',
          subtitle: 'Ordered stops with arrival times',
          trailing: TextButton.icon(
            onPressed: _addRoute,
            icon: const Icon(Icons.add, size: 15),
            label: const Text('New route'),
          ),
          child: _routes.isEmpty
              ? const KitEmptyState(
                  icon: Icons.route_outlined,
                  title: 'No routes yet',
                  message: 'Create a route, then add its stops in order.',
                )
              : Column(
                  children: [
                    for (var i = 0; i < _routes.length; i++) ...[
                      if (i > 0) const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: context.kitCanvas,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: context.kitLine),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              const Icon(Icons.route_outlined,
                                  size: 17, color: kKitBlue),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(_routes[i].name,
                                    style: TextStyle(
                                        color: context.kitInk,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700)),
                              ),
                              KitBadge(
                                  label: _routes[i].vehicle, color: kKitPurple),
                              const SizedBox(width: 6),
                              IconButton(
                                tooltip: 'Add stop',
                                onPressed: () => _addStop(_routes[i]),
                                icon: Icon(Icons.add_circle_outline,
                                    size: 18, color: context.kitSubtle),
                              ),
                            ]),
                            const SizedBox(height: 8),
                            if (_routes[i].stops.isEmpty)
                              Text('No stops added yet.',
                                  style: TextStyle(
                                      color: context.kitSubtle, fontSize: 11))
                            else
                              for (final stop in _routes[i].stops)
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 4),
                                  child: Row(children: [
                                    Container(
                                      width: 20,
                                      height: 20,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: kKitBlue.withValues(alpha: .09),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Text('${stop.sequence}',
                                          style: const TextStyle(
                                              color: kKitBlue,
                                              fontSize: 9,
                                              fontWeight: FontWeight.w700)),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(stop.name,
                                          style: TextStyle(
                                              color: context.kitInk,
                                              fontSize: 11.5)),
                                    ),
                                    Text(kitTime(stop.arrivalTime),
                                        style: TextStyle(
                                            color: context.kitSubtle, fontSize: 10.5)),
                                  ]),
                                ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: 16),
        KitPanel(
          title: 'Student allocation',
          subtitle: 'Students linked to a route and stop',
          trailing: TextButton.icon(
            onPressed: _assignStudent,
            icon: const Icon(Icons.add, size: 15),
            label: const Text('Assign'),
          ),
          child: _assignments.isEmpty
              ? const KitEmptyState(
                  icon: Icons.event_seat_outlined,
                  title: 'No students assigned',
                  message: 'Assign a student to a route and stop.',
                )
              : Column(
                  children: [
                    for (var i = 0; i < _assignments.length; i++) ...[
                      if (i > 0) const KitDivider(),
                      KitRecordRow(
                        leading: CircleAvatar(
                          radius: 17,
                          backgroundColor: kKitGreen.withValues(alpha: .1),
                          child: Text(
                            kitInitials(_assignments[i].student),
                            style: const TextStyle(
                                color: kKitGreen,
                                fontSize: 10,
                                fontWeight: FontWeight.w700),
                          ),
                        ),
                        title: _assignments[i].student,
                        subtitle:
                            '${_assignments[i].route} · ${_assignments[i].stop}',
                      ),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: 16),
        KitModeNote(
          live: _live,
          demoMessage:
              'Demo preview · Fleet, routes and stops are sample records. New items stay in this session.',
          liveMessage:
              'Live workspace · Vehicles, routes, stops and assignments are saved through the school API. Route lists are session-scoped until a read route is added.',
        ),
      ],
    );
  }
}

String _date(DateTime value) => value.toIso8601String().substring(0, 10);
