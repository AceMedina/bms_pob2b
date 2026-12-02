import 'package:supabase_flutter/supabase_flutter.dart';

import 'models.dart';
import 'sample_data.dart';

const apiBaseUrl = 'supabase';

final TreasurerDataSource dataSource = SupabaseDataSource();

abstract class Repo<T> {
  Future<List<T>> list();
  Future<T> save(T item);
  Future<void> delete(String id);
}

abstract class TreasurerDataSource {
  Repo<LedgerEntry> get ledger;
  Repo<InventoryItem> get inventory;
  Repo<AppItem> get procurement;
  Repo<PriorityProject> get priorities;
  Repo<ReportRecord> get reports;

  Future<List<BudgetLine>> budgetLines();
  Future<Signatories> signatories();
}

// ═══════════════════════════ SUPABASE IMPLEMENTATION ══════════════════════

class SupabaseDataSource implements TreasurerDataSource {
  SupabaseClient get _db => Supabase.instance.client;

  @override
  Repo<LedgerEntry> get ledger => _LedgerRepo(_db);

  @override
  Repo<InventoryItem> get inventory => _InventoryRepo(_db);

  @override
  Repo<AppItem> get procurement => _ProcurementRepo(_db);

  @override
  Repo<PriorityProject> get priorities => _PrioritiesRepo(_db);

  @override
  Repo<ReportRecord> get reports => _ReportsRepo(_db);

  @override
  Future<List<BudgetLine>> budgetLines() async {
    final rows = await _db
        .from('treasurer_budget_lines')
        .select()
        .order('sort_order', ascending: true);
    if (rows.isEmpty) return sampleBudgetLines;
    return rows
        .map<BudgetLine>(
          (r) => BudgetLine(
            id: (r['id'] ?? '').toString(),
            code: (r['code'] ?? '').toString(),
            name: (r['name'] ?? '').toString(),
            group: (r['group'] ?? '').toString(),
            appropriation: (r['appropriation'] as num?)?.toDouble() ?? 0,
          ),
        )
        .toList();
  }

  @override
  Future<Signatories> signatories() async {
    final rows = await _db
        .from('officials')
        .select()
        .eq('is_active', true)
        .order('created_at', ascending: true);

    String treasurer = sampleSignatories.preparedBy;
    String captain = sampleSignatories.approvedBy;

    for (final o in rows) {
      final pos = (o['position'] ?? '').toString().trim().toLowerCase();
      final name = (o['full_name'] ?? '').toString().trim();
      if (name.isEmpty) continue;
      if (pos.contains('treasurer')) treasurer = name.toUpperCase();
      if (pos.contains('punong barangay') || pos.contains('captain')) {
        captain = name.toUpperCase();
      }
    }

    return Signatories(
      preparedBy: treasurer,
      preparedTitle: 'Barangay Treasurer',
      approvedBy: captain,
      approvedTitle: 'Punong Barangay',
    );
  }
}

class _LedgerRepo implements Repo<LedgerEntry> {
  _LedgerRepo(this._db);
  final SupabaseClient _db;

  LedgerEntry _fromRow(Map<String, dynamic> r) => LedgerEntry(
        id: (r['id'] ?? '').toString(),
        kind: EntryKind.values.byName((r['kind'] ?? 'disbursement').toString()),
        date: DateTime.parse(r['date'].toString()),
        particulars: (r['particulars'] ?? '').toString(),
        amount: (r['amount'] as num?)?.toDouble() ?? 0,
        lineId: (r['line_id'] ?? '').toString(),
        reference: (r['reference'] ?? '').toString(),
      );

  @override
  Future<List<LedgerEntry>> list() async {
    final rows = await _db
        .from('treasurer_ledger')
        .select()
        .order('date', ascending: false);
    return rows.map<LedgerEntry>(_fromRow).toList();
  }

  @override
  Future<LedgerEntry> save(LedgerEntry item) async {
    final payload = {
      'kind': item.kind.name,
      'date': item.date.toIso8601String(),
      'particulars': item.particulars,
      'amount': item.amount,
      'line_id': item.lineId,
      'reference': item.reference,
    };
    if (item.id.isEmpty) {
      final res = await _db
          .from('treasurer_ledger')
          .insert(payload)
          .select()
          .single();
      return _fromRow(res);
    }
    final res = await _db
        .from('treasurer_ledger')
        .update(payload)
        .eq('id', item.id)
        .select()
        .single();
    return _fromRow(res);
  }

  @override
  Future<void> delete(String id) async {
    await _db.from('treasurer_ledger').delete().eq('id', id);
  }
}

class _InventoryRepo implements Repo<InventoryItem> {
  _InventoryRepo(this._db);
  final SupabaseClient _db;

  InventoryItem _fromRow(Map<String, dynamic> r) => InventoryItem(
        id: (r['item_code'] ?? r['id'] ?? '').toString(),
        name: (r['name'] ?? '').toString(),
        category: (r['category'] ?? 'Others').toString(),
        quantity: (r['quantity'] as num?)?.toInt() ?? 0,
        unit: (r['unit'] ?? 'pcs').toString(),
        location: (r['location_or_holder'] ?? '').toString(),
        condition: (r['condition'] ?? 'Good').toString(),
        unitCost: (r['unit_cost'] as num?)?.toDouble() ?? 0,
        supplier: (r['supplier'] ?? '').toString(),
        fundingSource: (r['funding_source'] ?? 'General Fund').toString(),
        dateAcquired: r['date_acquired'] == null
            ? null
            : DateTime.tryParse(r['date_acquired'].toString()),
        remarks: (r['remarks'] ?? '').toString(),
        archived: r['is_archived'] == true,
      );

  @override
  Future<List<InventoryItem>> list() async {
    final rows = await _db
        .from('inventory_items')
        .select()
        .order('created_at', ascending: true);
    return rows.map<InventoryItem>(_fromRow).toList();
  }

  @override
  Future<InventoryItem> save(InventoryItem item) async {
    final isoDate = item.dateAcquired == null
        ? null
        : '${item.dateAcquired!.year}-${item.dateAcquired!.month.toString().padLeft(2, '0')}-${item.dateAcquired!.day.toString().padLeft(2, '0')}';

    final payload = {
      'name': item.name,
      'category': item.category,
      'quantity': item.quantity,
      'available_quantity': item.quantity,
      'unit': item.unit,
      'location_or_holder': item.location,
      'condition': item.condition,
      'unit_cost': item.unitCost,
      'supplier': item.supplier,
      'funding_source': item.fundingSource,
      'date_acquired': isoDate,
      'remarks': item.remarks,
      'is_archived': item.archived,
    };

    if (item.id.isEmpty) {
      final res =
          await _db.from('inventory_items').insert(payload).select().single();
      return _fromRow(res);
    }
    final res = await _db
        .from('inventory_items')
        .update(payload)
        .eq('item_code', item.id)
        .select()
        .single();
    return _fromRow(res);
  }

  @override
  Future<void> delete(String id) async {
    await _db
        .from('inventory_items')
        .update({'is_archived': true}).eq('item_code', id);
  }
}

class _ProcurementRepo implements Repo<AppItem> {
  _ProcurementRepo(this._db);
  final SupabaseClient _db;

  AppItem _fromRow(Map<String, dynamic> r) => AppItem(
        id: (r['id'] ?? '').toString(),
        itemNo: (r['item_no'] ?? '').toString(),
        description: (r['description'] ?? '').toString(),
        group: (r['group'] ?? AppGroup.otherMooe).toString(),
        q1: (r['q1'] as num?)?.toDouble() ?? 0,
        q2: (r['q2'] as num?)?.toDouble() ?? 0,
        q3: (r['q3'] as num?)?.toDouble() ?? 0,
        q4: (r['q4'] as num?)?.toDouble() ?? 0,
      );

  @override
  Future<List<AppItem>> list() async {
    final rows = await _db
        .from('treasurer_procurement_plan')
        .select()
        .order('created_at', ascending: true);
    return rows.map<AppItem>(_fromRow).toList();
  }

  @override
  Future<AppItem> save(AppItem item) async {
    final payload = {
      'item_no': item.itemNo,
      'description': item.description,
      'group': item.group,
      'q1': item.q1,
      'q2': item.q2,
      'q3': item.q3,
      'q4': item.q4,
    };
    if (item.id.isEmpty) {
      final res = await _db
          .from('treasurer_procurement_plan')
          .insert(payload)
          .select()
          .single();
      return _fromRow(res);
    }
    final res = await _db
        .from('treasurer_procurement_plan')
        .update(payload)
        .eq('id', item.id)
        .select()
        .single();
    return _fromRow(res);
  }

  @override
  Future<void> delete(String id) async {
    await _db.from('treasurer_procurement_plan').delete().eq('id', id);
  }
}

class _PrioritiesRepo implements Repo<PriorityProject> {
  _PrioritiesRepo(this._db);
  final SupabaseClient _db;

  PriorityProject _fromRow(Map<String, dynamic> r) => PriorityProject(
        id: (r['id'] ?? '').toString(),
        rank: (r['rank'] as num?)?.toInt() ?? 1,
        description: (r['description'] ?? '').toString(),
        cost: (r['cost'] as num?)?.toDouble() ?? 0,
      );

  @override
  Future<List<PriorityProject>> list() async {
    final rows = await _db
        .from('treasurer_dev_fund_priorities')
        .select()
        .order('rank', ascending: true);
    return rows.map<PriorityProject>(_fromRow).toList();
  }

  @override
  Future<PriorityProject> save(PriorityProject item) async {
    final payload = {
      'rank': item.rank,
      'description': item.description,
      'cost': item.cost,
    };
    if (item.id.isEmpty) {
      final res = await _db
          .from('treasurer_dev_fund_priorities')
          .insert(payload)
          .select()
          .single();
      return _fromRow(res);
    }
    final res = await _db
        .from('treasurer_dev_fund_priorities')
        .update(payload)
        .eq('id', item.id)
        .select()
        .single();
    return _fromRow(res);
  }

  @override
  Future<void> delete(String id) async {
    await _db.from('treasurer_dev_fund_priorities').delete().eq('id', id);
  }
}

class _ReportsRepo implements Repo<ReportRecord> {
  _ReportsRepo(this._db);
  final SupabaseClient _db;

  ReportRecord _fromRow(Map<String, dynamic> r) => ReportRecord(
        id: (r['id'] ?? '').toString(),
        type: ReportType.values.byName((r['type'] ?? 'monthly').toString()),
        fiscalYear: (r['fiscal_year'] as num?)?.toInt() ?? DateTime.now().year,
        month: (r['month'] as num?)?.toInt() ?? 0,
        status: ReportStatus.values.byName((r['status'] ?? 'draft').toString()),
        dateSubmitted: r['date_submitted'] == null
            ? null
            : DateTime.tryParse(r['date_submitted'].toString()),
        submittedTo: (r['submitted_to'] ?? '').toString(),
        remarks: (r['remarks'] ?? '').toString(),
      );

  @override
  Future<List<ReportRecord>> list() async {
    final rows = await _db
        .from('treasurer_reports')
        .select()
        .order('created_at', ascending: false);
    return rows.map<ReportRecord>(_fromRow).toList();
  }

  @override
  Future<ReportRecord> save(ReportRecord item) async {
    final payload = {
      'type': item.type.name,
      'fiscal_year': item.fiscalYear,
      'month': item.month,
      'status': item.status.name,
      'date_submitted': item.dateSubmitted?.toIso8601String(),
      'submitted_to': item.submittedTo,
      'remarks': item.remarks,
    };
    if (item.id.isEmpty) {
      final res = await _db
          .from('treasurer_reports')
          .insert(payload)
          .select()
          .single();
      return _fromRow(res);
    }
    final res = await _db
        .from('treasurer_reports')
        .update(payload)
        .eq('id', item.id)
        .select()
        .single();
    return _fromRow(res);
  }

  @override
  Future<void> delete(String id) async {
    await _db.from('treasurer_reports').delete().eq('id', id);
  }
}