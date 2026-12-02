import 'package:flutter/material.dart';

import '../format.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'report_view.dart';

const _allStatuses = 'All statuses';

/// Create, track and open the reports the treasurer prepares.
class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: 'Manage Reports',
      child: StoreGate(builder: (context) => const _Body()),
    );
  }
}

class _Body extends StatefulWidget {
  const _Body();

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  String status = _allStatuses;

  @override
  Widget build(BuildContext context) {
    final list = store.reports.where((r) {
      return status == _allStatuses || r.status.label == status;
    }).toList()
      ..sort((a, b) {
        final y = b.fiscalYear.compareTo(a.fiscalYear);
        if (y != 0) return y;
        final m = b.month.compareTo(a.month);
        return m != 0 ? m : a.type.index.compareTo(b.type.index);
      });

    return Column(
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: () => showDialog<bool>(
                    context: context, builder: (_) => const _NewReportDialog()),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('New report'),
              ),
              CategoryDropdown(
                value: status,
                items: [_allStatuses, for (final s in ReportStatus.values) s.label],
                onChanged: (v) => setState(() => status = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: list.isEmpty
              ? const EmptyState('No reports found')
              : ListView.separated(
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) => _ReportCard(record: list[i]),
                ),
        ),
      ],
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.record});
  final ReportRecord record;

  Widget _pill() {
    switch (record.status) {
      case ReportStatus.draft:
        return const Pill('Draft', fg: AppColors.muted, bg: Color(0xFFEDEDED));
      case ReportStatus.forSignature:
        return const Pill.warn('For signature');
      case ReportStatus.signed:
        return const Pill('Signed');
      case ReportStatus.submitted:
        return const Pill.ok('Submitted', icon: Icons.check);
    }
  }

  String get _submittedText {
    final to = record.submittedTo.isEmpty ? '' : ' to ${record.submittedTo}';
    final on = record.dateSubmitted == null
        ? ' (date not recorded)'
        : ' on ${fmtDate(record.dateSubmitted!)}';
    return 'Submitted$to$on';
  }

  @override
  Widget build(BuildContext context) {
    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(record.title,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(record.period,
                style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
            _pill(),
          ],
        ),
        if (record.status == ReportStatus.submitted) ...[
          const SizedBox(height: 4),
          Text(_submittedText,
              style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        ],
        if (record.remarks.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(record.remarks,
              style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        ],
      ],
    );

    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        OutlinedButton.icon(
          onPressed: () => showReportPreview(context, record),
          icon: const Icon(Icons.visibility_outlined, size: 16),
          label: const Text('View'),
        ),
        const SizedBox(width: 4),
        TextButton.icon(
          onPressed: () async {
            await copyReportCsv(record);
            if (context.mounted) {
              showSnack(context, 'CSV copied. Paste it into Excel or Sheets.');
            }
          },
          icon: const Icon(Icons.content_copy, size: 16),
          label: const Text('Copy CSV'),
        ),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert, size: 20),
          onSelected: (v) async {
            if (v == 'status') {
              showDialog<bool>(
                  context: context,
                  builder: (_) => _StatusDialog(record: record));
            } else {
              final ok = await confirmDialog(context,
                  title: 'Delete report?',
                  message: 'Only the report record is removed. The figures stay in the books.',
                  confirmLabel: 'Delete');
              if (!ok || !context.mounted) return;
              final err = await store.deleteReport(record.id);
              if (err != null && context.mounted) showSnack(context, err);
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'status', child: Text('Update status')),
            PopupMenuItem(
                value: 'delete',
                enabled: record.status == ReportStatus.draft,
                child: const Text('Delete (drafts only)')),
          ],
        ),
      ],
    );

    return WhiteCard(
      child: LayoutBuilder(builder: (context, c) {
        if (c.maxWidth >= 720) {
          return Row(children: [Expanded(child: info), actions]);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            info,
            const SizedBox(height: 8),
            Align(alignment: Alignment.centerRight, child: actions),
          ],
        );
      }),
    );
  }
}

class _NewReportDialog extends StatefulWidget {
  const _NewReportDialog();

  @override
  State<_NewReportDialog> createState() => _NewReportDialogState();
}

class _NewReportDialogState extends State<_NewReportDialog> {
  final _key = GlobalKey<FormState>();
  ReportType _type = ReportType.monthly;
  int _month = store.defaultMonth;

  Future<String?> _submit() async {
    final month = _type.needsMonth ? _month : 0;
    final exists = store.reports.any((r) =>
        r.type == _type &&
        r.fiscalYear == TreasurerStore.fiscalYear &&
        r.month == month);
    if (exists) {
      return 'That report already exists. Open it from the list to update it.';
    }
    return store.saveReport(ReportRecord(
        id: '', type: _type, fiscalYear: TreasurerStore.fiscalYear, month: month));
  }

  @override
  Widget build(BuildContext context) {
    return FormDialog(
      title: 'New report',
      formKey: _key,
      onSubmit: _submit,
      saveLabel: 'Create',
      child: Column(
        children: [
          DropdownButtonFormField<ReportType>(
            value: _type,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Report'),
            items: [
              for (final t in ReportType.values)
                DropdownMenuItem(
                    value: t, child: Text(t.label, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (v) => setState(() => _type = v ?? _type),
          ),
          formGap,
          if (_type.needsMonth)
            DropdownButtonFormField<int>(
              value: _month,
              decoration: const InputDecoration(labelText: 'Month'),
              items: [
                for (var m = 1; m <= 12; m++)
                  DropdownMenuItem(
                      value: m,
                      child: Text('${monthNames[m - 1]} ${TreasurerStore.fiscalYear}')),
              ],
              onChanged: (v) => setState(() => _month = v ?? _month),
            )
          else
            InputDecorator(
              decoration: const InputDecoration(labelText: 'Fiscal year'),
              child: Text('FY ${TreasurerStore.fiscalYear}'),
            ),
          const SizedBox(height: 12),
          const Text(
            'The report is built from the cash book, procurement plan, '
            'priority list and inventory, so it always shows the current figures.',
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _StatusDialog extends StatefulWidget {
  const _StatusDialog({required this.record});
  final ReportRecord record;

  @override
  State<_StatusDialog> createState() => _StatusDialogState();
}

class _StatusDialogState extends State<_StatusDialog> {
  final _key = GlobalKey<FormState>();
  late ReportStatus _status = widget.record.status;
  late DateTime? _date = widget.record.dateSubmitted;
  late final TextEditingController _to =
      TextEditingController(text: widget.record.submittedTo);
  late final TextEditingController _remarks =
      TextEditingController(text: widget.record.remarks);

  @override
  void dispose() {
    _to.dispose();
    _remarks.dispose();
    super.dispose();
  }

  Future<String?> _submit() {
    final submitted = _status == ReportStatus.submitted;
    return store.saveReport(widget.record.copyWith(
      status: _status,
      dateSubmitted: submitted ? _date : null,
      clearDate: !submitted || _date == null,
      submittedTo: submitted ? _to.text.trim() : '',
      remarks: _remarks.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final fy = TreasurerStore.fiscalYear;
    return FormDialog(
      title: 'Update status',
      formKey: _key,
      onSubmit: _submit,
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text('${widget.record.title} · ${widget.record.period}',
                  style: const TextStyle(color: AppColors.muted)),
            ),
          ),
          DropdownButtonFormField<ReportStatus>(
            value: _status,
            decoration: const InputDecoration(labelText: 'Status'),
            items: [
              for (final s in ReportStatus.values)
                DropdownMenuItem(value: s, child: Text(s.label)),
            ],
            onChanged: (v) => setState(() => _status = v ?? _status),
          ),
          if (_status == ReportStatus.submitted) ...[
            formGap,
            TextFormField(
              controller: _to,
              decoration: const InputDecoration(
                  labelText: 'Submitted to', hintText: 'COA, City Accountant, DILG'),
            ),
            formGap,
            DateField(
              label: 'Date submitted',
              value: _date,
              clearable: true,
              first: DateTime(fy, 1, 1),
              last: DateTime(fy + 1, 12, 31),
              onChanged: (d) => setState(() => _date = d),
            ),
          ],
          formGap,
          TextFormField(
            controller: _remarks,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Remarks (optional)'),
          ),
        ],
      ),
    );
  }
}
