import 'format.dart';

double _d(dynamic v) => (v as num?)?.toDouble() ?? 0;
DateTime? _date(dynamic v) => v == null ? null : DateTime.parse(v as String);

// ───────────────────────── Chart of accounts / budget ─────────────────────

class BudgetGroup {
  static const receipts = 'Receipts';
  static const ps = 'Personal Services';
  static const mooe = 'Maintenance and Other Operating Expenses';
  static const fe = 'Financial Expenses';
  static const co = 'Capital Outlay';
  static const spa = 'Special Purpose Appropriations';
  static const remit = 'Remittances (outside the budget)';
  static const order = [receipts, ps, mooe, fe, co, spa, remit];
}

/// One line of the approved budget (Form 1). The same list is the chart of
/// accounts used when recording collections and disbursements.
class BudgetLine {
  const BudgetLine({
    required this.id,
    required this.code,
    required this.name,
    required this.group,
    this.appropriation = 0,
  });

  final String id, code, name, group;

  /// Estimated income for receipt lines, appropriation for expense lines.
  final double appropriation;

  bool get isIncome => group == BudgetGroup.receipts;
  bool get isPassThrough => group == BudgetGroup.remit;
  String get label => code.isEmpty ? name : '$code · $name';

  factory BudgetLine.fromJson(Map<String, dynamic> j) => BudgetLine(
        id: j['id'] as String,
        code: (j['code'] as String?) ?? '',
        name: j['name'] as String,
        group: j['group'] as String,
        appropriation: _d(j['appropriation']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'code': code,
        'name': name,
        'group': group,
        'appropriation': appropriation,
      };
}

// ───────────────────────── Cash book ──────────────────────────────────────

enum EntryKind { collection, disbursement }

class LedgerEntry {
  const LedgerEntry({
    required this.id,
    required this.kind,
    required this.date,
    required this.particulars,
    required this.amount,
    this.lineId = '',
    this.reference = '',
  });

  final String id, particulars, lineId, reference;
  final EntryKind kind;
  final DateTime date;
  final double amount;

  /// No account chosen yet.
  bool get unclassified => lineId.isEmpty;

  LedgerEntry copyWith({
    String? id,
    DateTime? date,
    String? particulars,
    double? amount,
    String? lineId,
    String? reference,
  }) =>
      LedgerEntry(
        id: id ?? this.id,
        kind: kind,
        date: date ?? this.date,
        particulars: particulars ?? this.particulars,
        amount: amount ?? this.amount,
        lineId: lineId ?? this.lineId,
        reference: reference ?? this.reference,
      );

  factory LedgerEntry.fromJson(Map<String, dynamic> j) => LedgerEntry(
        id: j['id'] as String,
        kind: EntryKind.values.byName(j['kind'] as String),
        date: DateTime.parse(j['date'] as String),
        particulars: j['particulars'] as String,
        amount: _d(j['amount']),
        lineId: (j['lineId'] as String?) ?? '',
        reference: (j['reference'] as String?) ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'date': date.toIso8601String(),
        'particulars': particulars,
        'amount': amount,
        'lineId': lineId,
        'reference': reference,
      };
}

// ───────────────────────── Annual Procurement Plan (Annex 4) ──────────────

class AppGroup {
  static const capital = 'Capital Outlay';
  static const supplies = 'Other Supplies and Material Expenses';
  static const repairInfra = 'Repair & Maintenance Infrastructure Assets';
  static const otherMooe = 'Other Maintenance & Operating Expenses';
  static const order = [capital, supplies, repairInfra, otherMooe];
}

class AppItem {
  const AppItem({
    required this.id,
    required this.itemNo,
    required this.description,
    required this.group,
    this.q1 = 0,
    this.q2 = 0,
    this.q3 = 0,
    this.q4 = 0,
  });

  final String id, itemNo, description, group;
  final double q1, q2, q3, q4;

  double get total => r2(q1 + q2 + q3 + q4);

  AppItem copyWith({
    String? id,
    String? itemNo,
    String? description,
    String? group,
    double? q1,
    double? q2,
    double? q3,
    double? q4,
  }) =>
      AppItem(
        id: id ?? this.id,
        itemNo: itemNo ?? this.itemNo,
        description: description ?? this.description,
        group: group ?? this.group,
        q1: q1 ?? this.q1,
        q2: q2 ?? this.q2,
        q3: q3 ?? this.q3,
        q4: q4 ?? this.q4,
      );

  factory AppItem.fromJson(Map<String, dynamic> j) => AppItem(
        id: j['id'] as String,
        itemNo: (j['itemNo'] as String?) ?? '',
        description: j['description'] as String,
        group: j['group'] as String,
        q1: _d(j['q1']),
        q2: _d(j['q2']),
        q3: _d(j['q3']),
        q4: _d(j['q4']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'itemNo': itemNo,
        'description': description,
        'group': group,
        'q1': q1,
        'q2': q2,
        'q3': q3,
        'q4': q4,
      };
}

// ───────────────────────── 20% development fund (Annex 3) ─────────────────

class PriorityProject {
  const PriorityProject({
    required this.id,
    required this.rank,
    required this.description,
    required this.cost,
  });

  final String id, description;

  /// Sort key only. The position shown is the index after sorting.
  final int rank;
  final double cost;

  PriorityProject copyWith({
    String? id,
    int? rank,
    String? description,
    double? cost,
  }) =>
      PriorityProject(
        id: id ?? this.id,
        rank: rank ?? this.rank,
        description: description ?? this.description,
        cost: cost ?? this.cost,
      );

  factory PriorityProject.fromJson(Map<String, dynamic> j) => PriorityProject(
        id: j['id'] as String,
        rank: (j['rank'] as num).toInt(),
        description: j['description'] as String,
        cost: _d(j['cost']),
      );

  Map<String, dynamic> toJson() =>
      {'id': id, 'rank': rank, 'description': description, 'cost': cost};
}

// ───────────────────────── Inventory ──────────────────────────────────────

class InventoryLists {
  static const categories = [
    'Furniture',
    'Electronics',
    'Emergency / Disaster',
    'Medical Supplies',
    'Office Equipment',
    'Tools & Equipment',
    'Vehicles',
    'Others',
  ];
  static const conditions = ['New', 'Good', 'Fair', 'Poor', 'Unserviceable'];
  static const funding = [
    'General Fund',
    '20% Development Fund',
    'SK Fund',
    'BDRRM Fund',
    'Donation',
    'Others',
  ];
}

/// Full record. The residents app only receives the first seven fields of
/// non-archived items; cost, supplier and funding never leave this side.
class InventoryItem {
  const InventoryItem({
    required this.id,
    required this.name,
    required this.category,
    required this.quantity,
    this.unit = '',
    this.location = '',
    this.condition = 'Good',
    this.unitCost = 0,
    this.supplier = '',
    this.fundingSource = 'General Fund',
    this.dateAcquired,
    this.remarks = '',
    this.archived = false,
  });

  final String id, name, category, unit, location, condition;
  final String supplier, fundingSource, remarks;
  final int quantity;
  final double unitCost;
  final DateTime? dateAcquired;
  final bool archived;

  double get totalCost => r2(quantity * unitCost);

  InventoryItem copyWith({
    String? id,
    String? name,
    String? category,
    int? quantity,
    String? unit,
    String? location,
    String? condition,
    double? unitCost,
    String? supplier,
    String? fundingSource,
    DateTime? dateAcquired,
    bool clearDate = false,
    String? remarks,
    bool? archived,
  }) =>
      InventoryItem(
        id: id ?? this.id,
        name: name ?? this.name,
        category: category ?? this.category,
        quantity: quantity ?? this.quantity,
        unit: unit ?? this.unit,
        location: location ?? this.location,
        condition: condition ?? this.condition,
        unitCost: unitCost ?? this.unitCost,
        supplier: supplier ?? this.supplier,
        fundingSource: fundingSource ?? this.fundingSource,
        dateAcquired: clearDate ? null : (dateAcquired ?? this.dateAcquired),
        remarks: remarks ?? this.remarks,
        archived: archived ?? this.archived,
      );

  factory InventoryItem.fromJson(Map<String, dynamic> j) => InventoryItem(
        id: j['id'] as String,
        name: j['name'] as String,
        category: j['category'] as String,
        quantity: (j['quantity'] as num).toInt(),
        unit: (j['unit'] as String?) ?? '',
        location: (j['location'] as String?) ?? '',
        condition: (j['condition'] as String?) ?? 'Good',
        unitCost: _d(j['unitCost']),
        supplier: (j['supplier'] as String?) ?? '',
        fundingSource: (j['fundingSource'] as String?) ?? 'General Fund',
        dateAcquired: _date(j['dateAcquired']),
        remarks: (j['remarks'] as String?) ?? '',
        archived: (j['archived'] as bool?) ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'quantity': quantity,
        'unit': unit,
        'location': location,
        'condition': condition,
        'unitCost': unitCost,
        'supplier': supplier,
        'fundingSource': fundingSource,
        'dateAcquired': dateAcquired?.toIso8601String(),
        'remarks': remarks,
        'archived': archived,
      };
}

// ───────────────────────── Reports ────────────────────────────────────────

enum ReportType {
  monthly('Itemized Monthly Collection and Disbursement', true),
  procurement('Annual Procurement Plan (Annex 4)', false),
  devFund('Priorities for Development Projects, 20% Component (Annex 3)', false),
  utilization('Statement of Appropriations and Disbursements', true),
  inventory('Inventory of Barangay Property', false);

  const ReportType(this.label, this.needsMonth);
  final String label;
  final bool needsMonth;
}

enum ReportStatus {
  draft('Draft'),
  forSignature('For signature'),
  signed('Signed'),
  submitted('Submitted');

  const ReportStatus(this.label);
  final String label;
}

class ReportRecord {
  const ReportRecord({
    required this.id,
    required this.type,
    required this.fiscalYear,
    this.month = 0,
    this.status = ReportStatus.draft,
    this.dateSubmitted,
    this.submittedTo = '',
    this.remarks = '',
  });

  final String id, submittedTo, remarks;
  final ReportType type;
  final int fiscalYear;

  /// 1–12 for monthly reports, 0 otherwise.
  final int month;
  final ReportStatus status;
  final DateTime? dateSubmitted;

  String get period => type.needsMonth && month > 0
      ? '${monthNames[month - 1]} $fiscalYear'
      : 'FY $fiscalYear';
  String get title => type.label;

  ReportRecord copyWith({
    String? id,
    ReportStatus? status,
    DateTime? dateSubmitted,
    bool clearDate = false,
    String? submittedTo,
    String? remarks,
  }) =>
      ReportRecord(
        id: id ?? this.id,
        type: type,
        fiscalYear: fiscalYear,
        month: month,
        status: status ?? this.status,
        dateSubmitted: clearDate ? null : (dateSubmitted ?? this.dateSubmitted),
        submittedTo: submittedTo ?? this.submittedTo,
        remarks: remarks ?? this.remarks,
      );

  factory ReportRecord.fromJson(Map<String, dynamic> j) => ReportRecord(
        id: j['id'] as String,
        type: ReportType.values.byName(j['type'] as String),
        fiscalYear: (j['fiscalYear'] as num).toInt(),
        month: (j['month'] as num?)?.toInt() ?? 0,
        status: ReportStatus.values.byName(j['status'] as String),
        dateSubmitted: _date(j['dateSubmitted']),
        submittedTo: (j['submittedTo'] as String?) ?? '',
        remarks: (j['remarks'] as String?) ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'fiscalYear': fiscalYear,
        'month': month,
        'status': status.name,
        'dateSubmitted': dateSubmitted?.toIso8601String(),
        'submittedTo': submittedTo,
        'remarks': remarks,
      };
}

/// Names printed under "Prepared by" / "Noted by" on every report.
class Signatories {
  const Signatories({
    required this.preparedBy,
    required this.preparedTitle,
    required this.approvedBy,
    required this.approvedTitle,
  });

  final String preparedBy, preparedTitle, approvedBy, approvedTitle;

  factory Signatories.fromJson(Map<String, dynamic> j) => Signatories(
        preparedBy: j['preparedBy'] as String,
        preparedTitle: j['preparedTitle'] as String,
        approvedBy: j['approvedBy'] as String,
        approvedTitle: j['approvedTitle'] as String,
      );

  Map<String, dynamic> toJson() => {
        'preparedBy': preparedBy,
        'preparedTitle': preparedTitle,
        'approvedBy': approvedBy,
        'approvedTitle': approvedTitle,
      };
}
