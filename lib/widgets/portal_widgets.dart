import 'package:flutter/material.dart';

// Portal color palette
const navy = Color(0xFF102B4B);
const green = Color(0xFF214B32);
const panel = Color(0xFFF2F2F2);
const line = Color(0xFFD5D5D5);

// Full-bleed navy header + padded body wrapper for non-dashboard modules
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
    final mobile = MediaQuery.of(context).size.width < 760;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeading(title),
        Expanded(
          child: Padding(
            padding: bodyPadding ??
                EdgeInsets.fromLTRB(
                  mobile ? 16 : 28,
                  mobile ? 16 : 22,
                  mobile ? 16 : 28,
                  mobile ? 16 : 24,
                ),
            child: child,
          ),
        ),
      ],
    );
  }
}

// Full-bleed navy section banner flush with the top of the card
class PageHeading extends StatelessWidget {
  final String title;

  const PageHeading(this.title, {super.key});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
        decoration: const BoxDecoration(
          color: navy,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Text(
          title.toUpperCase(),
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 22,
            letterSpacing: 0.4,
          ),
        ),
      );
}

// Solid navy pill button matching Figma toolbar actions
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