import 'package:flutter/material.dart';

import '../core/app_theme.dart';

export '../core/app_theme.dart' show AppThemeContext, ThemeToggleButton;

/// Shared design tokens and building blocks for the school workspace modules.
/// These keep every screen visually consistent with the dashboard shell.
const kKitBlue = Color(0xFF2864E8);
const kKitGreen = Color(0xFF19A773);
const kKitAmber = Color(0xFFF19A38);
const kKitPurple = Color(0xFF8B64D9);
const kKitRed = Color(0xFFE05B5B);

/// Theme-aware panel background used by every workspace card.
BoxDecoration kitPanelDecoration(BuildContext context) => BoxDecoration(
      color: context.kitSurface,
      borderRadius: const BorderRadius.all(Radius.circular(15)),
      border: Border.fromBorderSide(BorderSide(color: context.kitLine)),
    );

String kitTitleCase(String value) {
  if (value.isEmpty) return value;
  return value
      .replaceAll('_', ' ')
      .split(' ')
      .where((part) => part.isNotEmpty)
      .map((part) => part[0].toUpperCase() + part.substring(1))
      .join(' ');
}

String kitInitials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return (parts.first[0] + parts.last[0]).toUpperCase();
}

String kitDate(Object? value) {
  final raw = value?.toString();
  if (raw == null || raw.isEmpty) return '—';
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return raw;
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${parsed.day} ${months[parsed.month - 1]} ${parsed.year}';
}

String kitTime(Object? value) {
  final raw = value?.toString();
  if (raw == null || raw.isEmpty) return '—';
  return raw.length >= 5 ? raw.substring(0, 5) : raw;
}

String kitMoney(int paise) {
  final amount = paise / 100;
  if (amount >= 10000000) {
    return '₹${(amount / 10000000).toStringAsFixed(2)}Cr';
  }
  if (amount >= 100000) {
    return '₹${(amount / 100000).toStringAsFixed(2)}L';
  }
  final digits = amount.toStringAsFixed(0);
  return '₹${_groupIndianDigits(digits)}';
}

/// Groups digits the Indian way: the last three digits, then pairs.
String _groupIndianDigits(String digits) {
  final negative = digits.startsWith('-');
  final clean = negative ? digits.substring(1) : digits;
  if (clean.length <= 3) return digits;
  final head = clean.substring(0, clean.length - 3);
  final tail = clean.substring(clean.length - 3);
  final buffer = StringBuffer();
  for (var i = 0; i < head.length; i++) {
    if (i > 0 && (head.length - i) % 2 == 0) buffer.write(',');
    buffer.write(head[i]);
  }
  return '${negative ? '-' : ''}$buffer,$tail';
}

String kitRelative(Object? value) {
  final raw = value?.toString();
  if (raw == null || raw.isEmpty) return '—';
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return raw;
  final diff = DateTime.now().difference(parsed.toLocal());
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) return '${diff.inHours} hr ago';
  if (diff.inDays == 1) return 'yesterday';
  if (diff.inDays < 7) return '${diff.inDays} days ago';
  return kitDate(raw);
}

class KitHeader extends StatelessWidget {
  const KitHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.actions = const [],
  });

  final String title;
  final String subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: context.kitInk,
            fontSize: 26,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 6),
        Text(subtitle, style: TextStyle(color: context.kitSubtle, fontSize: 13)),
      ],
    );
    if (actions.isEmpty) return heading;
    return LayoutBuilder(builder: (context, box) {
      if (box.maxWidth < 680) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            heading,
            const SizedBox(height: 14),
            Wrap(spacing: 10, runSpacing: 10, children: actions),
          ],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: heading),
          const SizedBox(width: 16),
          Wrap(spacing: 10, runSpacing: 10, children: actions),
        ],
      );
    });
  }
}

class KitStat {
  const KitStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.caption = '',
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final String caption;
}

class KitStatGrid extends StatelessWidget {
  const KitStatGrid({super.key, required this.stats, this.spacing = 14});

  final List<KitStat> stats;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final columns = box.maxWidth >= 1080
          ? 4
          : box.maxWidth >= 720
              ? 2
              : 1;
      final width = (box.maxWidth - spacing * (columns - 1)) / columns;
      return Wrap(
        spacing: spacing,
        runSpacing: spacing,
        children: [
          for (final stat in stats)
            SizedBox(width: width, child: _KitStatCard(stat: stat)),
        ],
      );
    });
  }
}

class _KitStatCard extends StatelessWidget {
  const _KitStatCard({required this.stat});
  final KitStat stat;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: kitPanelDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  stat.label,
                  style: TextStyle(
                    color: context.kitSubtle,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: stat.color.withValues(alpha: .1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(stat.icon, color: stat.color, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            stat.value,
            style: TextStyle(
              color: context.kitInk,
              fontSize: 25,
              height: 1,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.8,
            ),
          ),
          if (stat.caption.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              stat.caption,
              style: TextStyle(color: context.kitSubtle, fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }
}

class KitPanel extends StatelessWidget {
  const KitPanel({
    super.key,
    this.title,
    this.subtitle,
    this.trailing,
    this.padding = const EdgeInsets.all(20),
    required this.child,
  });

  final String? title;
  final String? subtitle;
  final Widget? trailing;
  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: kitPanelDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title!,
                        style: TextStyle(
                          color: context.kitInk,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          subtitle!,
                          style: TextStyle(
                            color: context.kitSubtle,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
            const SizedBox(height: 16),
          ],
          child,
        ],
      ),
    );
  }
}

class KitBadge extends StatelessWidget {
  const KitBadge({
    super.key,
    required this.label,
    this.color = kKitBlue,
    this.icon,
    this.filled = false,
  });

  final String label;
  final Color color;
  final IconData? icon;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: filled ? 1 : .1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: filled ? Colors.white : color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: filled ? Colors.white : color,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class KitModeNote extends StatelessWidget {
  const KitModeNote({
    super.key,
    required this.live,
    required this.demoMessage,
    this.liveMessage =
        'Live workspace · This screen reads and writes school API records.',
  });

  final bool live;
  final String demoMessage;
  final String liveMessage;

  @override
  Widget build(BuildContext context) {
    final color = live ? kKitGreen : context.isDarkMode ? const Color(0xFFF2C078) : const Color(0xFF9D7628);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: live ? context.kitWash(kKitGreen) : context.kitWash(kKitAmber),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: live ? context.kitWashLine(kKitGreen) : context.kitWashLine(kKitAmber),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            live ? Icons.cloud_done_outlined : Icons.visibility_outlined,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              live ? liveMessage : demoMessage,
              style: TextStyle(color: color, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}

class KitEmptyState extends StatelessWidget {
  const KitEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 8),
      child: Column(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: context.kitWash(kKitBlue),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: kKitBlue, size: 22),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: TextStyle(
              color: context.kitInk,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: context.kitSubtle, fontSize: 11.5),
          ),
          if (action != null) ...[const SizedBox(height: 12), action!],
        ],
      ),
    );
  }
}

class KitErrorState extends StatelessWidget {
  const KitErrorState({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return KitPanel(
      child: Row(
        children: [
          Icon(Icons.cloud_off_outlined, color: context.kitSubtle),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Could not load school data. $message',
              style: TextStyle(color: context.kitSubtle, fontSize: 12),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}

class KitRecordRow extends StatelessWidget {
  const KitRecordRow({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.meta = const [],
    this.trailing,
    this.onTap,
  });

  final Widget? leading;
  final String title;
  final String? subtitle;
  final List<Widget> meta;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 12)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.kitInk,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: context.kitSubtle, fontSize: 10.5),
                  ),
                ],
                if (meta.isNotEmpty) ...[
                  const SizedBox(height: 7),
                  Wrap(spacing: 6, runSpacing: 6, children: meta),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 10), trailing!],
        ],
      ),
    );
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: content,
      ),
    );
  }
}

class KitDivider extends StatelessWidget {
  const KitDivider({super.key});
  @override
  Widget build(BuildContext context) =>
      Divider(height: 1, color: context.kitLine);
}

class KitSearchField extends StatelessWidget {
  const KitSearchField({
    super.key,
    required this.controller,
    required this.hintText,
    this.onChanged,
    this.width = 240,
  });

  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String>? onChanged;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: 40,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: const TextStyle(fontSize: 12),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: TextStyle(color: context.kitSubtle, fontSize: 11.5),
          prefixIcon: Icon(Icons.search, size: 17, color: context.kitSubtle),
          filled: true,
          fillColor: context.kitCanvas,
          contentPadding: EdgeInsets.zero,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}

class KitField extends StatelessWidget {
  const KitField({
    super.key,
    required this.label,
    this.controller,
    this.hintText,
    this.keyboardType,
    this.obscureText = false,
    this.initialValue,
    this.onChanged,
    this.validator,
    this.maxLines = 1,
  });

  final String label;
  final TextEditingController? controller;
  final String? hintText;
  final TextInputType? keyboardType;
  final bool obscureText;
  final String? initialValue;
  final ValueChanged<String>? onChanged;
  final String? Function(String?)? validator;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        initialValue: controller == null ? initialValue : null,
        keyboardType: keyboardType,
        obscureText: obscureText,
        onChanged: onChanged,
        validator: validator,
        maxLines: maxLines,
        style: TextStyle(fontSize: 13, color: context.kitInk),
        decoration: InputDecoration(
          labelText: label,
          hintText: hintText,
          isDense: true,
          labelStyle: TextStyle(color: context.kitSubtle, fontSize: 12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }
}

class KitSelect extends StatelessWidget {
  const KitSelect({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final String? value;
  final List<String> options;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        initialValue: value != null && options.contains(value) ? value : null,
        onChanged: onChanged,
        isExpanded: true,
        style: TextStyle(fontSize: 13, color: context.kitInk),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: context.kitSubtle, fontSize: 12),
          isDense: true,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
        items: [
          for (final option in options)
            DropdownMenuItem(
              value: option,
              child: Text(
                option,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, color: context.kitInk),
              ),
            ),
        ],
      ),
    );
  }
}

/// Date picker field that keeps its own display value while reporting the
/// selected day through onChanged.
class KitDateField extends StatefulWidget {
  const KitDateField({
    super.key,
    required this.label,
    this.initial,
    required this.onChanged,
  });

  final String label;
  final DateTime? initial;
  final ValueChanged<DateTime> onChanged;

  @override
  State<KitDateField> createState() => _KitDateFieldState();
}

class _KitDateFieldState extends State<KitDateField> {
  late DateTime _value;

  @override
  void initState() {
    super.initState();
    _value = widget.initial ?? DateTime.now();
    widget.onChanged(_value);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () async {
          final picked = await showDatePicker(
            context: context,
            initialDate: _value,
            firstDate: DateTime.now().subtract(const Duration(days: 730)),
            lastDate: DateTime.now().add(const Duration(days: 1825)),
          );
          if (picked == null) return;
          setState(() => _value = picked);
          widget.onChanged(picked);
        },
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: widget.label,
            labelStyle: TextStyle(color: context.kitSubtle, fontSize: 12),
            isDense: true,
            suffixIcon: Icon(
              Icons.calendar_today_outlined,
              size: 16,
              color: context.kitSubtle,
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: Text(
            kitDate(_value.toIso8601String().substring(0, 10)),
            style: TextStyle(fontSize: 13, color: context.kitInk),
          ),
        ),
      ),
    );
  }
}

/// Owns the text controllers of a form dialog so they are disposed only after
/// the dialog route has fully left the widget tree.
class _KitFormScope extends StatefulWidget {
  const _KitFormScope({required this.controllers, required this.child});

  final List<TextEditingController> controllers;
  final Widget child;

  @override
  State<_KitFormScope> createState() => _KitFormScopeState();
}

class _KitFormScopeState extends State<_KitFormScope> {
  @override
  void dispose() {
    for (final controller in widget.controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Opens a modal form dialog and returns true when the submitted callback
/// reports success. The dialog stays open and shows the error when saving
/// fails, so the user never loses their input.
///
/// Controllers passed in [controllers] are disposed once the dialog is gone.
Future<bool> showKitForm({
  required BuildContext context,
  required String title,
  String? subtitle,
  required List<Widget> fields,
  List<TextEditingController> controllers = const [],
  String submitLabel = 'Save',
  String cancelLabel = 'Cancel',
  required Future<void> Function() onSubmit,
}) async {
  final formKey = GlobalKey<FormState>();
  var saving = false;
  String? error;
  var closed = false;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setState) {
        Future<void> submit() async {
          if (saving) return;
          if (!(formKey.currentState?.validate() ?? true)) return;
          setState(() {
            saving = true;
            error = null;
          });
          try {
            await onSubmit();
            closed = true;
            if (dialogContext.mounted) Navigator.pop(dialogContext);
          } catch (failure) {
            if (!dialogContext.mounted) return;
            setState(() {
              error = failure.toString();
              saving = false;
            });
          }
        }

        return _KitFormScope(
          controllers: controllers,
          child: AlertDialog(
          backgroundColor: context.kitSurface,
          surfaceTintColor: Colors.transparent,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            title,
            style: TextStyle(
              color: context.kitInk,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: SizedBox(
            width: 420,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (subtitle != null) ...[
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: context.kitSubtle,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    ...fields,
                    if (error != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        error!,
                        style: const TextStyle(color: kKitRed, fontSize: 11.5),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed:
                  saving ? null : () => Navigator.pop(dialogContext),
              child: Text(cancelLabel),
            ),
            FilledButton(
              onPressed: saving ? null : submit,
              style: FilledButton.styleFrom(
                backgroundColor: kKitBlue,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: saving
                  ? const SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(submitLabel),
            ),
          ],
        ),
        );
      },
    ),
  );
  return closed;
}

/// A compact labelled value used inside detail rows.
class KitKeyValue extends StatelessWidget {
  const KitKeyValue({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            color: context.kitSubtle,
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
            letterSpacing: .8,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: context.kitInk,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// A pill row of mutually exclusive filters.
class KitSegmented extends StatelessWidget {
  const KitSegmented({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final option in options)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(option),
                selected: option == selected,
                onSelected: (_) => onSelected(option),
                labelStyle: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: option == selected ? Colors.white : context.kitSubtle,
                ),
                selectedColor: kKitBlue,
                backgroundColor: context.kitSurface,
                side: BorderSide(
                  color: option == selected ? kKitBlue : context.kitLine,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
                visualDensity: VisualDensity.compact,
              ),
            ),
        ],
      ),
    );
  }
}

/// Small horizontal bar used for progress comparisons.
class KitBar extends StatelessWidget {
  const KitBar({
    super.key,
    required this.fraction,
    this.color = kKitBlue,
    this.height = 7,
  });

  final double fraction;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: LinearProgressIndicator(
        value: fraction.clamp(0, 1),
        minHeight: height,
        backgroundColor: context.kitLine,
        color: color,
      ),
    );
  }
}
