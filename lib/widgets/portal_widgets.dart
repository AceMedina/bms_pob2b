import 'package:flutter/material.dart';

// Portal color palette
const navy = Color(0xFF102B4B);
const green = Color(0xFF214B32);
const panel = Color(0xFFF2F2F2);
const line = Color(0xFFD5D5D5);

// Reusable navy section banner
class PageHeading extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;

  const PageHeading(this.title, {super.key, this.action, this.onAction});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        margin: const EdgeInsets.only(bottom: 18),
        decoration: const BoxDecoration(
          color: navy,
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title.toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
            ),
            if (action != null)
              OutlinedButton(
                onPressed: onAction,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white70),
                ),
                child: Text(action!),
              ),
          ],
        ),
      );
}

// Reusable data table header
class TableHeader extends StatelessWidget {
  final List<String> labels;

  const TableHeader(this.labels, {super.key});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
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