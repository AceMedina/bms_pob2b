import 'package:flutter/foundation.dart';

import 'data_source.dart';
import 'format.dart';
import 'models.dart';

/// Single source of truth for every page. Loads once, then each save goes to
/// the data source first and the local copy is updated when it succeeds.
class TreasurerStore extends ChangeNotifier {
  TreasurerStore(this.source);
  final TreasurerDataSource source;

  static const fiscalYear = 2026;
  static const ntaLineId = '4-01-06-010';
  static const devFundLineId = 'SPA-20DF';

  bool loading = true;
  Object? error;

  List<BudgetLine> budgetLines = [];
  List<LedgerEntry> ledger = [];
  List<AppItem> appItems = [];
  List<PriorityProject> _priorities = [];
  List<InventoryItem> inventory = [];
  List<ReportRecord> reports = [];
  Signatories signatories = const Signatories(
      preparedBy: '', preparedTitle: '', approvedBy: '', approvedTitle: '');

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      budgetLines = await source.budgetLines();
      ledger = await source.ledger.list();
      appItems = await source.procurement.list();
      _priorities = await source.priorities.list();
      inventory = await source.inventory.list();
      reports = await source.reports.list();
      signatories = await source.signatories();
    } catch (e) {
      error = e;
    }
    loading = false;
    notifyListeners();
  }

  // ── writes (each returns an error message, or null on success) ──────────

  Future<String?> _guard(Future<void> Function() action) async {
    try {
      await action();
      notifyListeners();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  void _upsert<T>(List<T> list, T item, String Function(T) idOf) {
    final i = list.indexWhere((x) => idOf(x) == idOf(item));
    if (i < 0) {
      list.add(item);
    } else {
      list[i] = item;
    }
  }

  Future<String?> saveEntry(LedgerEntry e) => _guard(() async =>
      _upsert(ledger, await source.ledger.save(e), (x) => x.id));
  Future<String?> deleteEntry(String id) => _guard(() async {
        await source.ledger.delete(id);
        ledger.removeWhere((x) => x.id == id);
      });

  Future<String?> saveAppItem(AppItem e) => _guard(() async =>
      _upsert(appItems, await source.procurement.save(e), (x) => x.id));
  Future<String?> deleteAppItem(String id) => _guard(() async {
        await source.procurement.delete(id);
        appItems.removeWhere((x) => x.id == id);
      });

  Future<String?> savePriority(PriorityProject e) => _guard(() async =>
      _upsert(_priorities, await source.priorities.save(e), (x) => x.id));
  Future<String?> deletePriority(String id) => _guard(() async {
        await source.priorities.delete(id);
        _priorities.removeWhere((x) => x.id == id);
      });

  /// Swap rank with the neighbour above (-1) or below (+1).
  Future<String?> movePriority(String id, int delta) {
    final list = priorities;
    final i = list.indexWhere((p) => p.id == id);
    final j = i + delta;
    if (i < 0 || j < 0 || j >= list.length) return Future.value(null);
    final a = list[i], b = list[j];
    return _guard(() async {
      final sa = await source.priorities.save(a.copyWith(rank: b.rank));
      final sb = await source.priorities.save(b.copyWith(rank: a.rank));
      _upsert(_priorities, sa, (x) => x.id);
      _upsert(_priorities, sb, (x) => x.id);
    });
  }

  Future<String?> saveInventory(InventoryItem e) => _guard(() async =>
      _upsert(inventory, await source.inventory.save(e), (x) => x.id));

  Future<String?> saveReport(ReportRecord e) => _guard(() async =>
      _upsert(reports, await source.reports.save(e), (x) => x.id));
  Future<String?> deleteReport(String id) => _guard(() async {
        await source.reports.delete(id);
        reports.removeWhere((x) => x.id == id);
      });

  // ── budget & cash book ──────────────────────────────────────────────────

  BudgetLine? line(String id) {
    for (final l in budgetLines) {
      if (l.id == id) return l;
    }
    return null;
  }

  List<LedgerEntry> entriesFor(EntryKind kind, int month) {
    final list = ledger
        .where((e) =>
            e.kind == kind &&
            e.date.year == fiscalYear &&
            e.date.month == month)
        .toList();
    list.sort((a, b) {
      final c = a.date.compareTo(b.date);
      return c != 0 ? c : a.id.compareTo(b.id);
    });
    return list;
  }

  /// Sum of entries of one kind. [month] limits to that month, [through] to
  /// entries on or before that date, [lineId] to one account.
  double total(EntryKind kind, {int? month, DateTime? through, String? lineId}) {
    var sum = 0.0;
    for (final e in ledger) {
      if (e.kind != kind || e.date.year != fiscalYear) continue;
      if (month != null && e.date.month != month) continue;
      if (through != null && e.date.isAfter(through)) continue;
      if (lineId != null && e.lineId != lineId) continue;
      sum += e.amount;
    }
    return r2(sum);
  }

  /// Collected (income lines) or disbursed (everything else) for one line.
  double actual(BudgetLine l, {DateTime? through}) => total(
      l.isIncome ? EntryKind.collection : EntryKind.disbursement,
      lineId: l.id,
      through: through);

  double get totalEstimatedReceipts => r2(budgetLines
      .where((l) => l.isIncome)
      .fold(0.0, (s, l) => s + l.appropriation));

  double get totalAppropriation => r2(budgetLines
      .where((l) => !l.isIncome && !l.isPassThrough)
      .fold(0.0, (s, l) => s + l.appropriation));

  int get unclassifiedCount => ledger.where((e) => e.unclassified).length;

  double get unclassifiedDisbursed => r2(ledger
      .where((e) => e.unclassified && e.kind == EntryKind.disbursement)
      .fold(0.0, (s, e) => s + e.amount));

  /// Expense lines that have spent more than their appropriation.
  List<BudgetLine> get overspentLines => budgetLines
      .where((l) =>
          !l.isIncome &&
          !l.isPassThrough &&
          actual(l) > l.appropriation + 0.005)
      .toList();

  /// Latest month that has entries, so the cash book opens on real data.
  int get defaultMonth {
    var latest = 0;
    for (final e in ledger) {
      if (e.date.year == fiscalYear && e.date.month > latest) {
        latest = e.date.month;
      }
    }
    if (latest > 0) return latest;
    final now = DateTime.now();
    return now.year == fiscalYear ? now.month : 1;
  }

  DateTime get defaultEntryDate {
    final now = DateTime.now();
    if (now.year < fiscalYear) return DateTime(fiscalYear, 1, 1);
    if (now.year > fiscalYear) return DateTime(fiscalYear, 12, 31);
    return DateTime(now.year, now.month, now.day);
  }

  // ── 20% development fund ────────────────────────────────────────────────

  List<PriorityProject> get priorities {
    final l = List<PriorityProject>.of(_priorities);
    l.sort((a, b) => a.rank.compareTo(b.rank));
    return l;
  }

  double get nta => line(ntaLineId)?.appropriation ?? 0;
  double get devFundAllotment => line(devFundLineId)?.appropriation ?? 0;
  double get devFundPlanned =>
      r2(_priorities.fold(0.0, (s, p) => s + p.cost));
  double get devFundSpent =>
      total(EntryKind.disbursement, lineId: devFundLineId);

  // ── inventory ───────────────────────────────────────────────────────────

  List<InventoryItem> get activeInventory =>
      inventory.where((i) => !i.archived).toList();

  int get inventoryNeedingAttention => activeInventory
      .where((i) => i.condition == 'Poor' || i.condition == 'Unserviceable')
      .length;

  int get reportsPending => reports
      .where((r) =>
          r.status == ReportStatus.draft ||
          r.status == ReportStatus.forSignature)
      .length;
}

final TreasurerStore store = TreasurerStore(dataSource)..load();
