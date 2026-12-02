import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'format.dart';
import 'store.dart';
import 'theme.dart';

/// Light rounded panel with a navy title bar, used by every page.
class PageFrame extends StatelessWidget {
  const PageFrame({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final compact = isCompact(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(compact ? 20 : 28),
      ),
      child: Column(
        children: [
          Container(
            height: compact ? 56 : 68,
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: compact ? 16 : 24),
            alignment: Alignment.centerLeft,
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: AppColors.navy, width: 3),
              ),
            ),
            child: Text(
              title.toUpperCase(),
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.navy,
                fontSize: compact ? 17 : 22,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.all(compact ? 12 : 20),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

/// True on phone-width screens.
bool isCompact(BuildContext context) => MediaQuery.sizeOf(context).width < 600;

/// Barangay seal (assets/seal.png), same as the residents app.
class Seal extends StatelessWidget {
  const Seal({super.key, required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: Image.asset(
        'assets/images/pob2blogo.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF0B5FA5), width: 3),
          ),
          child: Icon(Icons.account_balance,
              size: size * 0.5, color: const Color(0xFF0B5FA5)),
        ),
      ),
    );
  }
}

class SearchField extends StatelessWidget {
  const SearchField({super.key, required this.onChanged, this.hint = 'Search'});
  final ValueChanged<String> onChanged;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final width = (MediaQuery.sizeOf(context).width - 72).clamp(160.0, 260.0);
    return SizedBox(
      width: width,
      child: TextField(
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: const Icon(Icons.search, size: 18),
        ),
      ),
    );
  }
}

class CategoryDropdown extends StatelessWidget {
  const CategoryDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
  });
  final String value;
  final List<String> items;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          items: [
            for (final i in items) DropdownMenuItem(value: i, child: Text(i)),
          ],
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(text, style: const TextStyle(color: AppColors.muted)),
        ),
      );
}

class WhiteCard extends StatelessWidget {
  const WhiteCard({super.key, required this.child, this.padding});
  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: child,
    );
  }
}

/// Spinner / error-with-retry while the store loads, then [builder].
/// Rebuilds whenever the store changes.
class StoreGate extends StatelessWidget {
  const StoreGate({super.key, required this.builder});
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        if (store.loading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (store.error != null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Could not load this page.',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text('${store.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.muted)),
                  const SizedBox(height: 12),
                  FilledButton(
                      onPressed: store.load, child: const Text('Retry')),
                ],
              ),
            ),
          );
        }
        return builder(context);
      },
    );
  }
}

/// Small rounded status label.
class Pill extends StatelessWidget {
  const Pill(
    this.text, {
    super.key,
    this.fg = AppColors.navy,
    this.bg = AppColors.navyBg,
    this.icon,
  });
  final String text;
  final Color fg, bg;
  final IconData? icon;

  const Pill.warn(String text, {Key? key, IconData? icon})
      : this(text, key: key, fg: AppColors.warn, bg: AppColors.warnBg, icon: icon);
  const Pill.danger(String text, {Key? key, IconData? icon})
      : this(text,
            key: key, fg: AppColors.danger, bg: AppColors.dangerBg, icon: icon);
  const Pill.ok(String text, {Key? key, IconData? icon})
      : this(text,
            key: key, fg: AppColors.forest, bg: AppColors.okBg, icon: icon);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Text(text,
              style: TextStyle(
                  color: fg, fontSize: 11.5, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class StatItem {
  const StatItem(this.label, this.value, {this.sub = '', this.color});
  final String label, value, sub;
  final Color? color;
}

/// Responsive row/grid of figure cards.
class StatGrid extends StatelessWidget {
  const StatGrid({super.key, required this.items, this.maxCols = 4});
  final List<StatItem> items;
  final int maxCols;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      const gap = 12.0;
      var cols = ((c.maxWidth + gap) / (170 + gap)).floor();
      final limit = maxCols < items.length ? maxCols : items.length;
      if (cols > limit) cols = limit;
      if (cols < 1) cols = 1;
      final w = (c.maxWidth - gap * (cols - 1)) / cols;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final s in items)
            SizedBox(
              width: w,
              child: WhiteCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.label,
                        style: const TextStyle(
                            color: AppColors.muted, fontSize: 12)),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(s.value,
                          style: TextStyle(
                              color: s.color ?? AppColors.navy,
                              fontSize: 20,
                              fontWeight: FontWeight.w800)),
                    ),
                    if (s.sub.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(s.sub,
                          style: const TextStyle(
                              color: AppColors.muted, fontSize: 11)),
                    ],
                  ],
                ),
              ),
            ),
        ],
      );
    });
  }
}

/// Dialog shell with validation, a saving state and an inline error. The
/// owner keeps the [formKey] and the field controllers; [onSubmit] returns an
/// error message or null on success (the dialog then closes with `true`).
class FormDialog extends StatefulWidget {
  const FormDialog({
    super.key,
    required this.title,
    required this.formKey,
    required this.onSubmit,
    required this.child,
    this.saveLabel = 'Save',
  });
  final String title, saveLabel;
  final GlobalKey<FormState> formKey;
  final Future<String?> Function() onSubmit;
  final Widget child;

  @override
  State<FormDialog> createState() => _FormDialogState();
}

class _FormDialogState extends State<FormDialog> {
  bool saving = false;
  String? error;

  Future<void> _save() async {
    if (!(widget.formKey.currentState?.validate() ?? false)) return;
    setState(() {
      saving = true;
      error = null;
    });
    final err = await widget.onSubmit();
    if (!mounted) return;
    if (err == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        saving = false;
        error = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.panel,
      surfaceTintColor: Colors.transparent,
      title: Text(
        widget.title.toUpperCase(),
        style: const TextStyle(
          color: AppColors.navy,
          fontSize: 17,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
      ),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Form(
            key: widget.formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                widget.child,
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(error!,
                        style: const TextStyle(
                            color: AppColors.danger, fontSize: 13)),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: saving ? null : _save,
          child: Text(saving ? 'Saving…' : widget.saveLabel),
        ),
      ],
    );
  }
}

/// Vertical gap between form fields.
const formGap = SizedBox(height: 14);

/// Tap-to-pick date field that looks like the other inputs.
class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    required this.first,
    required this.last,
    this.clearable = false,
  });
  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final DateTime first, last;
  final bool clearable;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () async {
        var initial = value ?? DateTime.now();
        if (initial.isBefore(first)) initial = first;
        if (initial.isAfter(last)) initial = last;
        final d = await showDatePicker(
          context: context,
          initialDate: initial,
          firstDate: first,
          lastDate: last,
        );
        if (d != null) onChanged(d);
      },
      child: InputDecorator(
        isEmpty: value == null,
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: clearable && value != null
              ? IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () => onChanged(null),
                )
              : const Icon(Icons.calendar_today_outlined, size: 18),
        ),
        child: value == null ? null : Text(fmtDate(value!)),
      ),
    );
  }
}

/// Amount input (decimal keyboard, commas allowed).
class MoneyField extends StatelessWidget {
  const MoneyField({
    super.key,
    required this.controller,
    required this.label,
    this.required = true,
    this.allowZero = false,
  });
  final TextEditingController controller;
  final String label;
  final bool required, allowZero;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      decoration: InputDecoration(labelText: label, prefixText: '₱ '),
      validator: (v) {
        final n = parseMoney(v);
        if (n == null) return required ? 'Enter an amount' : null;
        if (n < 0 || (!allowZero && required && n == 0)) {
          return 'Enter an amount above 0';
        }
        return null;
      },
    );
  }
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.panel,
      surfaceTintColor: Colors.transparent,
      title: Text(title,
          style: const TextStyle(
              color: AppColors.navy, fontWeight: FontWeight.w800)),
      content: Text(message),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel')),
        FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(confirmLabel)),
      ],
    ),
  );
  return ok ?? false;
}

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Right-aligned money text.
class Amount extends StatelessWidget {
  const Amount(this.value,
      {super.key, this.bold = false, this.color, this.dash = false});
  final double value;
  final bool bold, dash;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
        dash ? moneyOrDash(value) : money(value),
        textAlign: TextAlign.right,
        style: TextStyle(
          color: color,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
        ),
      );
}
