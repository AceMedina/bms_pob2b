import 'package:flutter/material.dart';

// Portal color palette
const navy = Color(0xFF102B4B);
const green = Color(0xFF214B32);
const panel = Color(0xFFF2F2F2);
const line = Color(0xFFD5D5D5);

// Treasurer-matched white header + padded body wrapper for all modules
class ModuleScaffold extends StatelessWidget {
  final String title;
  final Widget child;
  final EdgeInsetsGeometry? bodyPadding;

  const ModuleScaffold({
    super.key,
    required this.title,
    required this.child,
    this.bodyPadding,
  });

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 600;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeading(title),
        Expanded(
          child: Padding(
            padding: bodyPadding ?? EdgeInsets.all(compact ? 12 : 20),
            child: child,
          ),
        ),
      ],
    );
  }
}

// Treasurer-matched white section header with 3px navy bottom border
class PageHeading extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const PageHeading(this.title, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 600;
    return Container(
      height: compact ? 56 : 68,
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: compact ? 16 : 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: navy, width: 3),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title.toUpperCase(),
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: navy,
                fontSize: compact ? 17 : 22,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

// Solid navy pill button matching toolbar actions
class PrimaryPillButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const PrimaryPillButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) => FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: navy,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        child: Text(label),
      );
}

// Reusable data table header
class TableHeader extends StatelessWidget {
  final List<String> labels;

  const TableHeader(this.labels, {super.key});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        color: const Color(0xFFE8E8E8),
        child: Row(
          children: [
            for (int i = 0; i < labels.length; i++)
              Expanded(
                flex: i == 1 ? 4 : 2,
                child: Text(
                  labels[i],
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.black54,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
      );
}

// Reusable data table row
class DataRowTile extends StatelessWidget {
  final List<String> cells;
  final VoidCallback? onTap;

  const DataRowTile({super.key, required this.cells, this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: line)),
          ),
          child: Row(
            children: [
              for (int i = 0; i < cells.length; i++)
                Expanded(
                  flex: i == 1 ? 4 : 2,
                  child: Text(
                    cells[i],
                    style: const TextStyle(fontSize: 12, color: navy),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ),
        ),
      );
}

// ---------------------------------------------------------------------------
// Standardized Modal Form Dialog & Input Helpers
// ---------------------------------------------------------------------------

InputDecoration standardInputDecoration({
  required String labelText,
  String? hintText,
  Widget? prefixIcon,
  Widget? suffixIcon,
}) {
  return InputDecoration(
    labelText: labelText,
    hintText: hintText,
    prefixIcon: prefixIcon,
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: Colors.white,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    labelStyle: const TextStyle(fontSize: 13, color: Color(0xFF4B5563)),
    hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF9CA3AF)),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: line),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: line),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: navy, width: 1.5),
    ),
  );
}

InputDecoration standardDropdownDecoration(String labelText) {
  return standardInputDecoration(labelText: labelText);
}

class FormTwoCol extends StatelessWidget {
  final Widget left;
  final Widget right;
  final int leftFlex;
  final int rightFlex;

  const FormTwoCol({
    super.key,
    required this.left,
    required this.right,
    this.leftFlex = 1,
    this.rightFlex = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: leftFlex, child: left),
        const SizedBox(width: 12),
        Expanded(flex: rightFlex, child: right),
      ],
    );
  }
}

class StandardFormDialog extends StatelessWidget {
  final String title;
  final List<Widget> fields;
  final VoidCallback onSave;
  final String saveLabel;
  final String cancelLabel;
  final bool saving;
  final double maxWidth;
  final String? helperText;

  const StandardFormDialog({
    super.key,
    required this.title,
    required this.fields,
    required this.onSave,
    this.saveLabel = 'Save',
    this.cancelLabel = 'Cancel',
    this.saving = false,
    this.maxWidth = 520,
    this.helperText,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth,
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Navy dialog header
            Container(
              padding: const EdgeInsets.fromLTRB(22, 16, 14, 16),
              decoration: const BoxDecoration(
                color: navy,
                borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: saving ? null : () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white70, size: 20),
                  ),
                ],
              ),
            ),
            // Scrollable form body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (int i = 0; i < fields.length; i++) ...[
                      if (i > 0) const SizedBox(height: 12),
                      fields[i],
                    ],
                    if (helperText != null && helperText!.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: panel,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: line),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.info_outline,
                              size: 16,
                              color: navy,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                helperText!,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFF4B5563),
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            // Footer actions
            Container(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 16),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: line)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: saving ? null : () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: navy,
                      side: const BorderSide(color: line),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      shape: const StadiumBorder(),
                    ),
                    child: Text(cancelLabel),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: saving ? null : onSave,
                    style: FilledButton.styleFrom(
                      backgroundColor: navy,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 12,
                      ),
                      shape: const StadiumBorder(),
                      textStyle: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: Text(saving ? 'Saving...' : saveLabel),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}