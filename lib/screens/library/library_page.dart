import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/edunexa_api.dart';
import '../../widgets/module_kit.dart';

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _BookRecord {
  const _BookRecord({
    required this.title,
    required this.author,
    required this.category,
    required this.totalCopies,
    required this.availableCopies,
    this.isbn = '',
    this.id,
  });

  final String title;
  final String author;
  final String category;
  final int totalCopies;
  final int availableCopies;
  final String isbn;
  final String? id;
}

class _LoanRecord {
  const _LoanRecord({
    required this.bookTitle,
    required this.borrower,
    required this.dueOn,
    this.id,
    this.bookId,
    this.returned = false,
  });

  final String bookTitle;
  final String borrower;
  final String dueOn;
  final String? id;
  final String? bookId;
  final bool returned;
}

class _Borrower {
  const _Borrower(this.label, this.kind, this.id);
  final String label;
  final String kind;
  final String? id;
}

class _LibraryPageState extends State<LibraryPage> {
  final _search = TextEditingController();
  late EduNexaApi _api;
  bool _apiInitialized = false;
  bool _live = false;
  bool _loading = false;
  String? _error;
  String _filter = 'All books';

  final List<_BookRecord> _books = [
    const _BookRecord(
        title: 'The Jungle Book',
        author: 'Rudyard Kipling',
        category: 'Fiction',
        totalCopies: 12,
        availableCopies: 7,
        isbn: '978-0143333444'),
    const _BookRecord(
        title: 'A Brief History of Time',
        author: 'Stephen Hawking',
        category: 'Science',
        totalCopies: 6,
        availableCopies: 2,
        isbn: '978-0553380163'),
    const _BookRecord(
        title: 'Indian Art and Culture',
        author: 'Nitin Singhania',
        category: 'Reference',
        totalCopies: 8,
        availableCopies: 5,
        isbn: '978-9355320037'),
    const _BookRecord(
        title: 'The Story of My Experiments with Truth',
        author: 'M. K. Gandhi',
        category: 'Biography',
        totalCopies: 10,
        availableCopies: 9,
        isbn: '978-8172290813'),
    const _BookRecord(
        title: 'Mathematics for Class 8',
        author: 'R. D. Sharma',
        category: 'Textbook',
        totalCopies: 40,
        availableCopies: 14,
        isbn: '978-9386441657'),
    const _BookRecord(
        title: 'Charlotte’s Web',
        author: 'E. B. White',
        category: 'Fiction',
        totalCopies: 9,
        availableCopies: 0,
        isbn: '978-0064400558'),
  ];

  final List<_LoanRecord> _loans = [
    const _LoanRecord(
        bookTitle: 'Charlotte’s Web',
        borrower: 'Diya Nair · Grade 3C',
        dueOn: '2026-12-12'),
    const _LoanRecord(
        bookTitle: 'Mathematics for Class 8',
        borrower: 'Meera Shah · Grade 8B',
        dueOn: '2026-12-18'),
    const _LoanRecord(
        bookTitle: 'A Brief History of Time',
        borrower: 'Kabir Joshi · Grade 7A',
        dueOn: '2026-12-20'),
  ];

  final List<_Borrower> _liveBorrowers = [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_apiInitialized) return;
    _apiInitialized = true;
    _api = context.read<EduNexaApi>();
    _live = _api.isLiveMode;
    if (_live) {
      _loans.clear();
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final books = await _api.get('/library/books');
      _liveBorrowers.clear();
      final bookRows = (books['data'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .toList();

      try {
        final students = await _api.get('/students');
        for (final row
            in (students['data'] as List<dynamic>? ?? const [])
                .whereType<Map<String, dynamic>>()) {
          final name = [
            row['first_name']?.toString() ?? '',
            row['last_name']?.toString() ?? '',
          ].where((part) => part.isNotEmpty).join(' ');
          final id = row['student_id']?.toString();
          if (name.isNotEmpty && id != null) {
            _liveBorrowers.add(_Borrower('Student · $name', 'student', id));
          }
        }
      } catch (error, stackTrace) {
        logApiError(error, stackTrace);
      }

      try {
        final staff = await _api.get('/staff');
        for (final row in (staff['data'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()) {
          final name = row['full_name']?.toString() ?? '';
          final id = row['staff_id']?.toString();
          if (name.isNotEmpty && id != null) {
            _liveBorrowers.add(_Borrower('Staff · $name', 'staff', id));
          }
        }
      } catch (error, stackTrace) {
        logApiError(error, stackTrace);
      }

      final loanRows = <_LoanRecord>[];
      try {
        final loans =
            await _api.get('/library/loans', query: {'status': 'active'});
        for (final row in (loans['data'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()) {
          loanRows.add(_LoanRecord(
            bookTitle: row['book_title']?.toString() ?? 'Book',
            borrower: row['borrower_name']?.toString() ?? 'Unknown borrower',
            dueOn: (row['due_on']?.toString() ?? '').split('T').first,
            id: row['library_loan_id']?.toString(),
            bookId: row['book_id']?.toString(),
            returned: row['returned_at'] != null,
          ));
        }
      } catch (error, stackTrace) {
        logApiError(error, stackTrace);
      }

      if (!mounted) return;
      setState(() {
        _loans
          ..clear()
          ..addAll(loanRows);
        _books
          ..clear()
          ..addAll(bookRows.map((row) => _BookRecord(
                title: row['title']?.toString() ?? 'Untitled',
                author: row['author']?.toString() ?? 'Unknown author',
                category: row['category']?.toString() ?? 'General',
                totalCopies: (row['total_copies'] as num?)?.toInt() ?? 0,
                availableCopies:
                    (row['available_copies'] as num?)?.toInt() ?? 0,
                isbn: row['isbn']?.toString() ?? '',
                id: row['book_id']?.toString(),
              )));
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

  Future<void> _addBook() async {
    final title = TextEditingController();
    final author = TextEditingController();
    final category = TextEditingController(text: 'Fiction');
    final isbn = TextEditingController();
    final copies = TextEditingController(text: '5');
    final saved = await showKitForm(
      context: context,
      controllers: [title, author, category, isbn, copies],
      title: 'Add a library book',
      subtitle: 'Copies added here become available for issue.',
      fields: [
        KitField(
          label: 'Title',
          controller: title,
          validator: (value) =>
              (value ?? '').trim().isEmpty ? 'Enter a title.' : null,
        ),
        KitField(label: 'Author', controller: author),
        Row(children: [
          Expanded(
            child: KitField(label: 'Category', controller: category),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: KitField(
              label: 'Copies',
              controller: copies,
              keyboardType: TextInputType.number,
            ),
          ),
        ]),
        KitField(label: 'ISBN', controller: isbn),
      ],
      onSubmit: () async {
        final count = int.tryParse(copies.text.trim()) ?? 1;
        final record = _BookRecord(
          title: title.text.trim(),
          author: author.text.trim().isEmpty
              ? 'Unknown author'
              : author.text.trim(),
          category: category.text.trim().isEmpty
              ? 'General'
              : category.text.trim(),
          totalCopies: count,
          availableCopies: count,
          isbn: isbn.text.trim(),
        );
        if (_live) {
          final response = await _api.post('/library/books', body: {
            'title': record.title,
            'author': author.text.trim().isEmpty ? null : author.text.trim(),
            'category':
                category.text.trim().isEmpty ? null : category.text.trim(),
            'isbn': isbn.text.trim().isEmpty ? null : isbn.text.trim(),
            'copies': count,
          });
          final row = response['data'] as Map<String, dynamic>?;
          setState(() => _books.add(_BookRecord(
                title: row?['title']?.toString() ?? record.title,
                author: row?['author']?.toString() ?? record.author,
                category: row?['category']?.toString() ?? record.category,
                totalCopies:
                    (row?['total_copies'] as num?)?.toInt() ?? count,
                availableCopies:
                    (row?['available_copies'] as num?)?.toInt() ?? count,
                isbn: row?['isbn']?.toString() ?? record.isbn,
                id: row?['book_id']?.toString(),
              )));
        } else {
          setState(() => _books.add(record));
        }
      },
    );
    if (saved) _notify('Book added to the catalogue.');
  }

  Future<void> _issueBook([_BookRecord? preselected]) async {
    final available = _books.where((book) => book.availableCopies > 0).toList();
    if (available.isEmpty) {
      _notify('No copies are available to issue.');
      return;
    }
    final borrowers = _live && _liveBorrowers.isNotEmpty
        ? List<_Borrower>.of(_liveBorrowers)
        : const [
            _Borrower('Student · Aarav Patel · Grade 6A', 'student', null),
            _Borrower('Student · Meera Shah · Grade 8B', 'student', null),
            _Borrower('Staff · Rhea Kulkarni', 'staff', null),
          ];
    var book = preselected != null && preselected.availableCopies > 0
        ? preselected
        : available.first;
    var borrower = borrowers.first;
    var dueOn = DateTime.now().add(const Duration(days: 14));
    final saved = await showKitForm(
      context: context,
      title: 'Issue a book',
      subtitle: 'Availability is checked again when the loan is saved.',
      fields: [
        KitSelect(
          label: 'Book',
          value: book.title,
          options: available.map((item) => item.title).toList(),
          onChanged: (value) {
            book = available.firstWhere((item) => item.title == value,
                orElse: () => available.first);
          },
        ),
        KitSelect(
          label: 'Borrower',
          value: borrower.label,
          options: borrowers.map((item) => item.label).toList(),
          onChanged: (value) {
            borrower = borrowers.firstWhere((item) => item.label == value,
                orElse: () => borrowers.first);
          },
        ),
        KitDateField(
          label: 'Due on',
          initial: dueOn,
          onChanged: (value) => dueOn = value,
        ),
      ],
      onSubmit: () async {
        if (_live) {
          if (book.id == null || borrower.id == null) {
            throw 'Choose a saved book and borrower.';
          }
          final response = await _api.post('/library/loans', body: {
            'bookId': book.id,
            if (borrower.kind == 'student') 'studentId': borrower.id,
            if (borrower.kind == 'staff') 'staffId': borrower.id,
            'dueOn': _date(dueOn),
          });
          final row = response['data'] as Map<String, dynamic>?;
          setState(() {
            _loans.insert(
              0,
              _LoanRecord(
                bookTitle: book.title,
                borrower: borrower.label.replaceFirst('Student · ', '').replaceFirst('Staff · ', ''),
                dueOn: row?['due_on']?.toString() ?? _date(dueOn),
                id: row?['library_loan_id']?.toString(),
                bookId: book.id,
              ),
            );
            _decrementBook(book);
          });
        } else {
          setState(() {
            _loans.insert(
              0,
              _LoanRecord(
                bookTitle: book.title,
                borrower: borrower.label
                    .replaceFirst('Student · ', '')
                    .replaceFirst('Staff · ', ''),
                dueOn: _date(dueOn),
              ),
            );
            _decrementBook(book);
          });
        }
      },
    );
    if (saved) _notify('Book issued.');
  }

  void _decrementBook(_BookRecord book) {
    final index = _books.indexWhere((item) =>
        (book.id != null && item.id == book.id) ||
        (book.id == null && item.title == book.title));
    if (index < 0) return;
    final current = _books[index];
    _books[index] = _BookRecord(
      title: current.title,
      author: current.author,
      category: current.category,
      totalCopies: current.totalCopies,
      availableCopies:
          (current.availableCopies - 1).clamp(0, current.totalCopies).toInt(),
      isbn: current.isbn,
      id: current.id,
    );
  }

  Future<void> _returnBook(_LoanRecord loan) async {
    if (loan.returned) return;
    if (_live) {
      if (loan.id == null) return;
      try {
        await _api.post('/library/loans/${loan.id}/return');
      } catch (error) {
        _notify(error.toString());
        return;
      }
    }
    setState(() {
      final index = _loans.indexOf(loan);
      if (index >= 0) {
        _loans[index] = _LoanRecord(
          bookTitle: loan.bookTitle,
          borrower: loan.borrower,
          dueOn: loan.dueOn,
          id: loan.id,
          bookId: loan.bookId,
          returned: true,
        );
      }
      final bookIndex = _books.indexWhere((book) =>
          (loan.bookId != null && book.id == loan.bookId) ||
          book.title == loan.bookTitle);
      if (bookIndex >= 0) {
        final book = _books[bookIndex];
        _books[bookIndex] = _BookRecord(
          title: book.title,
          author: book.author,
          category: book.category,
          totalCopies: book.totalCopies,
          availableCopies:
              (book.availableCopies + 1).clamp(0, book.totalCopies).toInt(),
          isbn: book.isbn,
          id: book.id,
        );
      }
    });
    _notify('Book returned to the library.');
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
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
    final query = _search.text.toLowerCase().trim();
    final filtered = _books.where((book) {
      final matchesQuery = query.isEmpty ||
          book.title.toLowerCase().contains(query) ||
          book.author.toLowerCase().contains(query) ||
          book.category.toLowerCase().contains(query);
      final matchesFilter = _filter == 'All books' ||
          (_filter == 'Available' && book.availableCopies > 0) ||
          (_filter == 'On loan' && book.availableCopies < book.totalCopies);
      return matchesQuery && matchesFilter;
    }).toList();
    final totalCopies =
        _books.fold<int>(0, (sum, book) => sum + book.totalCopies);
    final availableCopies =
        _books.fold<int>(0, (sum, book) => sum + book.availableCopies);
    final activeLoans = _loans.where((loan) => !loan.returned).toList();
    final overdue = activeLoans
        .where((loan) =>
            DateTime.tryParse(loan.dueOn)?.isBefore(DateTime.now()) ?? false)
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KitHeader(
          title: 'Library',
          subtitle: 'Catalogue, issue and return records',
          actions: [
            OutlinedButton.icon(
              onPressed: () => _issueBook(),
              icon: const Icon(Icons.swap_horiz, size: 17),
              label: const Text('Issue book'),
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
              onPressed: _addBook,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add book'),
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
              label: 'Titles',
              value: '${_books.length}',
              icon: Icons.menu_book_outlined,
              color: kKitBlue,
              caption: 'in the catalogue'),
          KitStat(
              label: 'Copies available',
              value: '$availableCopies',
              icon: Icons.check_circle_outline,
              color: kKitGreen,
              caption: 'of $totalCopies total copies'),
          KitStat(
              label: 'Active loans',
              value: '${activeLoans.length}',
              icon: Icons.swap_horiz,
              color: kKitPurple,
              caption: 'issued to students and staff'),
          KitStat(
              label: 'Overdue',
              value: '$overdue',
              icon: Icons.schedule_outlined,
              color: kKitRed,
              caption: 'past the due date'),
        ]),
        const SizedBox(height: 18),
        KitPanel(
          title: 'Catalogue',
          subtitle: 'Search by title, author or category',
          trailing: KitSearchField(
            controller: _search,
            hintText: 'Search books',
            onChanged: (_) => setState(() {}),
            width: 210,
          ),
          child: Column(
            children: [
              KitSegmented(
                options: const ['All books', 'Available', 'On loan'],
                selected: _filter,
                onSelected: (value) => setState(() => _filter = value),
              ),
              const SizedBox(height: 12),
              if (filtered.isEmpty)
                const KitEmptyState(
                  icon: Icons.search_off_outlined,
                  title: 'No books match',
                  message: 'Try another search or add a new title.',
                )
              else
                for (var i = 0; i < filtered.length; i++) ...[
                  if (i > 0) const KitDivider(),
                  KitRecordRow(
                    leading: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: kKitPurple.withValues(alpha: .09),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: const Icon(Icons.auto_stories_outlined,
                          size: 17, color: kKitPurple),
                    ),
                    title: filtered[i].title,
                    subtitle:
                        '${filtered[i].author} · ${filtered[i].category}',
                    meta: [
                      KitBadge(
                        label:
                            '${filtered[i].availableCopies}/${filtered[i].totalCopies} available',
                        color: filtered[i].availableCopies == 0
                            ? kKitRed
                            : kKitGreen,
                      ),
                      if (filtered[i].isbn.isNotEmpty)
                        KitBadge(label: filtered[i].isbn, color: context.kitSubtle),
                    ],
                    trailing: TextButton(
                      onPressed: filtered[i].availableCopies == 0
                          ? null
                          : () => _issueBook(filtered[i]),
                      child: const Text('Issue',
                          style: TextStyle(fontSize: 11.5)),
                    ),
                  ),
                ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        KitPanel(
          title: 'Loans',
          subtitle: 'Books currently with borrowers',
          trailing: TextButton.icon(
            onPressed: () => _issueBook(),
            icon: const Icon(Icons.add, size: 15),
            label: const Text('New loan'),
          ),
          child: activeLoans.isEmpty
              ? const KitEmptyState(
                  icon: Icons.book_outlined,
                  title: 'No active loans',
                  message: 'Issued books appear here until they are returned.',
                )
              : Column(
                  children: [
                    for (var i = 0; i < activeLoans.length; i++) ...[
                      if (i > 0) const KitDivider(),
                      KitRecordRow(
                        leading: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: kKitBlue.withValues(alpha: .09),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: const Icon(Icons.bookmark_border,
                              size: 17, color: kKitBlue),
                        ),
                        title: activeLoans[i].bookTitle,
                        subtitle: activeLoans[i].borrower,
                        meta: [
                          KitBadge(
                            label: 'Due ${kitDate(activeLoans[i].dueOn)}',
                            color: (DateTime.tryParse(activeLoans[i].dueOn)
                                        ?.isBefore(DateTime.now()) ??
                                    false)
                                ? kKitRed
                                : kKitAmber,
                          ),
                        ],
                        trailing: TextButton(
                          onPressed: () => _returnBook(activeLoans[i]),
                          child: const Text('Return',
                              style: TextStyle(fontSize: 11.5)),
                        ),
                      ),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: 16),
        KitModeNote(
          live: _live,
          demoMessage:
              'Demo preview · The catalogue and loans are sample records. Availability updates in this session only.',
          liveMessage:
              'Live workspace · Book stock and loans are saved through the school API with availability checks.',
        ),
      ],
    );
  }
}

String _date(DateTime value) => value.toIso8601String().substring(0, 10);
