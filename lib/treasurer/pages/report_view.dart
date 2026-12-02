import 'dart:math' show max, min;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../format.dart';
import '../models.dart';
import '../report_builders.dart';
import '../store.dart';
import '../theme.dart';

Future<void> copyReportCsv(ReportRecord r) {
  final doc = buildReport(r, store);
  return Clipboard.setData(
      ClipboardData(text: toCsv(doc.csvRows(store.signatories))));
}

Future<void> showReportPreview(BuildContext context, ReportRecord r) =>
    showDialog<bool>(context: context, builder: (_) => _PreviewDialog(record: r));

class _PreviewDialog extends StatefulWidget {
  const _PreviewDialog({required this.record});
  final ReportRecord record;

  @override
  State<_PreviewDialog> createState() => _PreviewDialogState();
}

class _PreviewDialogState extends State<_PreviewDialog> {
  bool copied = false;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final compact = size.width < 600;
    final pad = compact ? 8.0 : 24.0;
    final r = widget.record;

    return Dialog(
      backgroundColor: AppColors.panel,
      surfaceTintColor: Colors.transparent,
      insetPadding: EdgeInsets.all(pad),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: min(1000.0, size.width - pad * 2),
        height: size.height - pad * 2,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(bottom: BorderSide(color: AppColors.navy, width: 3)),
              ),
              child: Row(children: [
                Expanded(
                  child: Text(
                    '${r.type.label} · ${r.period}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: AppColors.navy,
                        fontWeight: FontWeight.w800,
                        fontSize: 15),
                  ),
                ),
                TextButton.icon(
                  onPressed: () async {
                    await copyReportCsv(r);
                    if (mounted) setState(() => copied = true);
                  },
                  icon: Icon(copied ? Icons.check : Icons.content_copy, size: 16),
                  label: Text(copied ? 'Copied' : 'Copy CSV'),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ]),
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: store,
                builder: (context, _) => SingleChildScrollView(
                  padding: EdgeInsets.all(compact ? 8 : 20),
                  child: ReportPaper(
                      doc: buildReport(r, store), signatories: store.signatories),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// White "sheet of paper" that mirrors the posted forms.
class ReportPaper extends StatelessWidget {
  const ReportPaper({super.key, required this.doc, required this.signatories});
  final ReportDoc doc;
  final Signatories signatories;

  static const _ink = Color(0xFF222222);

  Widget _cell(String text, int col, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        child: Text(
          text,
          textAlign: doc.numeric.contains(col) ? TextAlign.right : TextAlign.left,
          style: TextStyle(
              fontSize: 11.5,
              color: _ink,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w400),
        ),
      );

  TableRow _row(DocRow r) => TableRow(
        decoration:
            r.shaded ? const BoxDecoration(color: Color(0xFFEDEDED)) : null,
        children: [
          for (var i = 0; i < r.cells.length; i++)
            _cell(r.cells[i], i, bold: r.bold),
        ],
      );

  Widget _sign(String label, String name, String title) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 12, color: _ink)),
            const SizedBox(height: 34),
            Text(name,
                style: const TextStyle(
                    fontSize: 12.5, fontWeight: FontWeight.w800, color: _ink)),
            Text(title, style: const TextStyle(fontSize: 12, color: _ink)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    TextStyle t(double size, FontWeight w) =>
        TextStyle(fontSize: size, fontWeight: w, color: _ink);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.border),
      ),
      child: LayoutBuilder(builder: (context, c) {
        final width = max(c.maxWidth, doc.minWidth);
        final content = SizedBox(
          width: width,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final l in ReportDoc.letterhead)
                Text(l,
                    textAlign: TextAlign.center,
                    style: t(12, l.startsWith('BARANGAY') ? FontWeight.w800 : FontWeight.w400)),
              const SizedBox(height: 14),
              Text(doc.title,
                  textAlign: TextAlign.center, style: t(14, FontWeight.w800)),
              for (final s in doc.subtitles)
                Text(s, textAlign: TextAlign.center, style: t(12.5, FontWeight.w600)),
              const SizedBox(height: 14),
              for (final i in doc.info)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(i, style: t(12, FontWeight.w600)),
                ),
              const SizedBox(height: 4),
              Table(
                border: TableBorder.all(color: const Color(0xFF555555), width: 0.7),
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                columnWidths: {
                  for (var i = 0; i < doc.flex.length; i++)
                    i: FlexColumnWidth(doc.flex[i]),
                },
                children: [
                  _row(DocRow(doc.headers, bold: true, shaded: true)),
                  for (final r in doc.rows) _row(r),
                ],
              ),
              const SizedBox(height: 22),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sign('Prepared by:', signatories.preparedBy, signatories.preparedTitle),
                  _sign(doc.approverLabel, signatories.approvedBy, signatories.approvedTitle),
                ],
              ),
            ],
          ),
        );
        return c.maxWidth >= doc.minWidth
            ? content
            : SingleChildScrollView(scrollDirection: Axis.horizontal, child: content);
      }),
    );
  }
}
