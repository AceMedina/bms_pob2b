import 'package:flutter/material.dart';

import '../format.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

/// Annex 3: development projects funded by the 20% component, in order of
/// priority, with a running total against the 20% allotment.
class DevFundTab extends StatelessWidget {
  const DevFundTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final list = store.priorities;
        final allot = store.devFundAllotment;
        final planned = store.devFundPlanned;
        final spent = store.devFundSpent;
        final diff = r2(planned - allot);

        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StatGrid(items: [
                StatItem('NTA FY ${TreasurerStore.fiscalYear}', peso(store.nta)),
                StatItem('20% allotment', peso(allot)),
                StatItem(
                  'Planned projects',
                  peso(planned),
                  sub: diff >= 0
                      ? 'Covers the allotment (+${peso(diff)})'
                      : 'Short by ${peso(-diff)}',
                  color: diff >= 0 ? AppColors.navy : AppColors.danger,
                ),
                StatItem('Disbursed so far', peso(spent),
                    sub: 'Unspent ${peso(r2(allot - spent))}',
                    color: AppColors.forest),
              ]),
              const SizedBox(height: 14),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: () => showPriorityDialog(context),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add project'),
                  ),
                  const Text('Rank 1 is the first priority.',
                      style: TextStyle(color: AppColors.muted)),
                ],
              ),
              const SizedBox(height: 14),
              if (list.isEmpty)
                const WhiteCard(
                    child: Text('No priority projects yet',
                        style: TextStyle(color: AppColors.muted)))
              else
                _list(context, list, allot),
              const SizedBox(height: 10),
              const Text(
                'The project costs should add up to at least the 20% allotment. '
                'Projects listed after the allotment is reached are marked.',
                style: TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _list(BuildContext context, List<PriorityProject> list, double allot) {
    var cumulative = 0.0;
    var reached = false;
    final rows = <Widget>[];
    for (var i = 0; i < list.length; i++) {
      final p = list[i];
      final beyond = reached;
      cumulative = r2(cumulative + p.cost);
      if (cumulative >= allot - 0.005) reached = true;
      rows.add(_Row(
          index: i,
          last: i == list.length - 1,
          project: p,
          cumulative: cumulative,
          beyond: beyond));
    }
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: rows),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.index,
    required this.last,
    required this.project,
    required this.cumulative,
    required this.beyond,
  });
  final int index;
  final bool last, beyond;
  final PriorityProject project;
  final double cumulative;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 560;
      final badge = CircleAvatar(
        radius: 14,
        backgroundColor: AppColors.navy,
        child: Text('${index + 1}',
            style: const TextStyle(
                color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
      );
      final title = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(project.description,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          if (beyond) ...[
            const SizedBox(height: 4),
            const Pill.warn('Beyond the allotment'),
          ],
          if (!wide) ...[
            const SizedBox(height: 4),
            Text('Cost ${money(project.cost)}  ·  Cumulative ${money(cumulative)}',
                style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          ],
        ],
      );
      return Container(
        decoration: BoxDecoration(
            border: index == 0
                ? null
                : const Border(top: BorderSide(color: AppColors.border))),
        padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            badge,
            const SizedBox(width: 12),
            Expanded(child: title),
            if (wide) ...[
              SizedBox(width: 110, child: Amount(project.cost, bold: true)),
              SizedBox(width: 120, child: Amount(cumulative)),
            ],
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, size: 18),
              padding: EdgeInsets.zero,
              onSelected: (v) async {
                String? err;
                if (v == 'edit') {
                  showPriorityDialog(context, existing: project);
                  return;
                } else if (v == 'up') {
                  err = await store.movePriority(project.id, -1);
                } else if (v == 'down') {
                  err = await store.movePriority(project.id, 1);
                } else {
                  final ok = await confirmDialog(context,
                      title: 'Delete project?',
                      message: '"${project.description}" will be removed from the list.',
                      confirmLabel: 'Delete');
                  if (!ok || !context.mounted) return;
                  err = await store.deletePriority(project.id);
                }
                if (err != null && context.mounted) showSnack(context, err);
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                    value: 'up', enabled: index > 0, child: const Text('Move up')),
                PopupMenuItem(
                    value: 'down', enabled: !last, child: const Text('Move down')),
                const PopupMenuItem(value: 'edit', child: Text('Edit')),
                const PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ],
        ),
      );
    });
  }
}

Future<void> showPriorityDialog(BuildContext context,
        {PriorityProject? existing}) =>
    showDialog<bool>(
        context: context, builder: (_) => _PriorityDialog(existing: existing));

class _PriorityDialog extends StatefulWidget {
  const _PriorityDialog({this.existing});
  final PriorityProject? existing;

  @override
  State<_PriorityDialog> createState() => _PriorityDialogState();
}

class _PriorityDialogState extends State<_PriorityDialog> {
  final _key = GlobalKey<FormState>();
  late final TextEditingController _desc, _cost;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _desc = TextEditingController(text: e?.description ?? '');
    _cost = TextEditingController(text: e == null ? '' : e.cost.toStringAsFixed(2));
  }

  @override
  void dispose() {
    _desc.dispose();
    _cost.dispose();
    super.dispose();
  }

  Future<String?> _submit() {
    var nextRank = 1;
    for (final p in store.priorities) {
      if (p.rank >= nextRank) nextRank = p.rank + 1;
    }
    final base = widget.existing ??
        PriorityProject(id: '', rank: nextRank, description: '', cost: 0);
    return store.savePriority(base.copyWith(
      description: _desc.text.trim(),
      cost: r2(parseMoney(_cost.text) ?? 0),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return FormDialog(
      title: widget.existing == null ? 'Add priority project' : 'Edit priority project',
      formKey: _key,
      onSubmit: _submit,
      child: Column(
        children: [
          TextFormField(
            controller: _desc,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Project description'),
            validator: (v) =>
                (v ?? '').trim().isEmpty ? 'Enter the project description' : null,
          ),
          formGap,
          MoneyField(controller: _cost, label: 'Project cost'),
        ],
      ),
    );
  }
}
