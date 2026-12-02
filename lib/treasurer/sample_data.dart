import 'models.dart';

// Sample data so the app runs on its own. Sources:
//  - budgetLines: Form 1 of Poblacion-II-B-Final.xlsx, FY 2026 column.
//  - sampleLedger: the posted "Itemized Monthly Collection and Disbursement,
//    October FY 2026" (total expenses 737,687.77). Accounts were assigned only
//    where the amount or payee makes it clear; the rest are left for the
//    treasurer to classify.
//  - sampleApp: transcribed from a photo of the Annual Procurement Plan
//    (Annex 4). The photo is skewed, so VERIFY the quarter amounts.
//  - samplePriorities: the posted 20% component priorities (Annex 3).
//  - sampleInventory: same five items as the residents app, with made-up
//    costs.

const _r = BudgetGroup.receipts;
const _ps = BudgetGroup.ps;
const _m = BudgetGroup.mooe;
const _fe = BudgetGroup.fe;
const _co = BudgetGroup.co;
const _spa = BudgetGroup.spa;

BudgetLine _l(String code, String name, String group, [double amt = 0]) =>
    BudgetLine(
        id: code, code: code, name: name, group: group, appropriation: amt);

BudgetLine _s(String id, String name, double amt) =>
    BudgetLine(id: id, code: '', name: name, group: _spa, appropriation: amt);

final List<BudgetLine> sampleBudgetLines = [
  // Receipts
  _l('4-01-06-010', 'National Tax Allotment', _r, 2942001),
  _l('4-01-02-040', 'Shares in Real Property Tax', _r, 430795.72),
  _l('4-01-01-020', 'Community Tax', _r),
  _l('4-02-01-040', 'Clearance and Certification Fees', _r),
  _l('4-04-02-010', 'Grants and Donations', _r, 55000),
  _l('4-06-01-010', 'Miscellaneous Income', _r),
  _l('4-02-02-210', 'Interest Income', _r),
  // Personal services
  _l('5-01-02-100', 'Honoraria', _ps, 1271250),
  _l('5-01-02-150', 'Cash Gift', _ps, 55000),
  _l('5-01-02-990', 'Mid-year Bonus', _ps, 20000),
  _l('5-01-02-140', 'Year-End Bonus', _ps, 102300),
  // MOOE
  _l('5-02-01-010', 'Traveling Expenses - Local', _m),
  _l('5-02-02-010', 'Training Expenses', _m, 80000),
  _l('5-02-03-010', 'Office Supplies Expenses', _m, 50000),
  _l('5-02-03-020', 'Accountable Forms', _m),
  _l('5-02-03-050', 'Fuel, Oil, Lubricants Expenses', _m, 120000),
  _l('5-02-03-060', 'Welfare Goods Expenses', _m),
  _l('5-02-03-070', 'Drugs and Medicines Expenses', _m),
  _l('5-02-03-990', 'Other Supplies and Material Expenses', _m),
  _l('5-02-04-010', 'Water Expenses', _m),
  _l('5-02-04-020', 'Electricity Expenses', _m, 252000),
  _l('5-02-05-010', 'Postage and Courier Services', _m),
  _l('5-02-05-020', 'Telephone Expenses', _m, 25200),
  _l('5-02-05-030', 'Internet Subscription Expenses', _m),
  _l('5-02-05-040', 'Cable, Satellite and Radio Expenses', _m),
  _l('5-02-13-030', 'Repair & Maintenance - Infrastructure Assets', _m),
  _l('5-02-13-040', 'Repair & Maintenance - Buildings and Structures', _m),
  _l('5-02-13-050', 'Repair & Maintenance - Machinery and Equipment', _m),
  _l('5-02-13-060', 'Repair & Maintenance - Transportation Equipment', _m,
      50000),
  _l('5-02-16-010', 'Taxes, Duties and Licenses', _m),
  _l('5-02-16-020', 'Fidelity Bond Premium', _m, 7250.21),
  _l('5-02-16-030', 'Insurance Expenses', _m),
  _l('5-02-99-010', 'Advertising Expenses', _m),
  _l('5-02-99-020', 'Printing and Publication Expenses', _m),
  _l('5-02-99-030', 'Representation Expenses (Discretionary)', _m),
  _l('5-02-99-050', 'Rent Expenses', _m),
  _l('5-02-99-060', 'Membership Dues and Contributions to Organizations', _m,
      5000),
  _l('5-02-99-070', 'Subscription Expenses', _m),
  _l('5-02-99-990', 'Other MOOE', _m),
  // Financial expenses
  _l('5-03-01-010', 'Interest Expenses', _fe),
  _l('5-03-01-020', 'Bank Charges', _fe),
  _l('5-03-01-990', 'Other Financial Charges', _fe),
  // Capital outlay
  _l('1-07-03-990', 'Other Infrastructure Asset', _co),
  _l('1-07-04-010', 'Building', _co),
  _l('1-07-05-020', 'Office Equipment', _co),
  _l('1-07-05-030', 'Information and Communication Technology Equipment', _co),
  _l('1-07-05-080', 'Construction and Heavy Equipment', _co),
  _l('1-07-05-990', 'Other Machinery and Equipment', _co),
  _l('1-07-06-010', 'Motor Vehicle', _co),
  _l('1-07-07-010', 'Furniture and Fixture', _co),
  // Special purpose appropriations
  _s('SPA-SK', 'Sangguniang Kabataan (SK Fund)', 342779.67),
  _s('SPA-20DF', 'Development Fund (20% NTA)', 588400.20),
  _s('SPA-BDRRM', 'Disaster Risk Reduction and Management Fund (BDRRMF)',
      171389.84),
  _s('SPA-SENIOR', 'Aid to Senior Citizens / PWD', 51416.95),
  _s('SPA-BCPC', 'Council for the Protection of Children (BCPC)', 29420.01),
  _s('SPA-GAD', 'Gender and Development (GAD)', 171389.84),
  _s('SPA-BPOPS', 'Peace and Order and Public Safety (BPOPS)', 5000),
  _s('SPA-BADPA', 'Anti-Drug Plan of Action (BADPA)', 5000),
  _s('SPA-BNAP', 'Barangay Nutrition Action Program (BNAP)', 5000),
  _s('SPA-BESWMP', 'Ecological Solid Waste Management (BESWMP)', 20000),
  // Not part of the budget
  const BudgetLine(
      id: 'REMIT-BIR',
      code: '',
      name: 'Remittance to BIR (taxes withheld)',
      group: BudgetGroup.remit),
];

LedgerEntry _d(String id, int day, String who, double amt,
        [String line = '']) =>
    LedgerEntry(
      id: id,
      kind: EntryKind.disbursement,
      date: DateTime(2026, 10, day),
      particulars: who,
      amount: amt,
      lineId: line,
    );

final List<LedgerEntry> sampleLedger = [
  _d('TX-0001', 1, 'STR GENERAL MERCHANDISE', 47913.60),
  _d('TX-0002', 1, 'SANGGUNIANG KABATAAN OF BARANGAY POBLACION II-B',
      342779.67, 'SPA-SK'),
  _d('TX-0003', 7, 'BAGONG PILIPINAS BARANGAY SCHOLAR', 100000),
  _d('TX-0004', 9, 'PLDT INC.', 1833.40, '5-02-05-020'),
  _d('TX-0005', 9, 'HONORARIUM', 98300, '5-01-02-100'),
  _d('TX-0006', 9, 'BUREAU OF INTERNAL REVENUE', 2147.90, 'REMIT-BIR'),
  _d('TX-0007', 9, 'BUREAU OF INTERNAL REVENUE', 873.80, 'REMIT-BIR'),
  _d('TX-0008', 15, 'ED AUTO REPAIR SERVICES', 28492.80, '5-02-13-060'),
  _d('TX-0009', 19, 'GT GENERAL MERCHANDISING OPC', 95616),
  _d('TX-0010', 22, 'LIGA NG MGA BARANGAY CAVITE CHAPTER', 5000, '5-02-99-060'),
  _d('TX-0011', 27, 'MERALCO', 14730.60, '5-02-04-020'),
];

AppItem _a(String no, String what, String group,
        [double q1 = 0, double q2 = 0]) =>
    AppItem(
        id: 'APP-$no-${what.length}',
        itemNo: no,
        description: what,
        group: group,
        q1: q1,
        q2: q2);

final List<AppItem> sampleApp = [
  _a('1', 'Upgrade CCTV camera', AppGroup.capital, 50000),
  _a('2', 'Office supplies', AppGroup.supplies, 0, 36000),
  _a('3', 'Gift giving, sport fest, other service', AppGroup.supplies, 30000,
      29000),
  _a('4', 'Disaster equipment', AppGroup.supplies, 15000),
  _a('6', 'Repair and maintenance streetlights', AppGroup.repairInfra, 50000,
      50000),
  _a('7', 'Repair water pump', AppGroup.repairInfra, 0, 50000),
  _a('8', 'Rehabilitation canals', AppGroup.repairInfra, 0, 50000),
  _a('9', 'Waste management project', AppGroup.otherMooe, 50000, 20000),
  _a('10', 'Gasoline and oil', AppGroup.otherMooe, 40000, 20000),
  _a('11', 'Repair and maintenance transportation equipment',
      AppGroup.otherMooe, 0, 50000),
  _a('12', 'Health & nutrition project', AppGroup.otherMooe, 50000, 50000),
  _a('13', 'Other MOOE', AppGroup.otherMooe),
  _a('', 'Beautification project', AppGroup.otherMooe),
];

final List<PriorityProject> samplePriorities = const [
  PriorityProject(
      id: 'PRI-0001',
      rank: 1,
      description: 'Upgrade and Maintenance of CCTV Cameras',
      cost: 150000),
  PriorityProject(
      id: 'PRI-0002',
      rank: 2,
      description:
          'Repair, Maintenance, and Replacement of old Streetlights and Street Posts',
      cost: 150000),
  PriorityProject(
      id: 'PRI-0003',
      rank: 3,
      description: 'Rehabilitation of canal/drainages',
      cost: 138500),
  PriorityProject(
      id: 'PRI-0004',
      rank: 4,
      description: 'Repair and replacement of the Paging System',
      cost: 50000),
  PriorityProject(
      id: 'PRI-0005',
      rank: 5,
      description: 'Rehabilitation of Shoot that Plastic Bottles',
      cost: 50000),
  PriorityProject(
      id: 'PRI-0006',
      rank: 6,
      description: 'Repair of existing Water Pump (Poso)',
      cost: 50000),
];

final List<InventoryItem> sampleInventory = [
  InventoryItem(
      id: 'INV-0001',
      name: 'Plastic Chairs',
      category: 'Furniture',
      quantity: 120,
      unit: 'pcs',
      location: 'Storage Room',
      condition: 'Good',
      unitCost: 250,
      dateAcquired: DateTime(2023, 3, 15)),
  InventoryItem(
      id: 'INV-0002',
      name: 'Rescue Boat',
      category: 'Emergency / Disaster',
      quantity: 2,
      unit: 'unit',
      location: 'Barangay Hall',
      condition: 'Good',
      unitCost: 45000,
      fundingSource: 'BDRRM Fund'),
  InventoryItem(
      id: 'INV-0003',
      name: 'Folding Tables',
      category: 'Furniture',
      quantity: 20,
      unit: 'pcs',
      location: 'Storage Room',
      condition: 'Fair',
      unitCost: 1500),
  InventoryItem(
      id: 'INV-0004',
      name: 'Sound System',
      category: 'Electronics',
      quantity: 1,
      unit: 'set',
      location: 'Barangay Hall',
      condition: 'Good',
      unitCost: 28000),
  InventoryItem(
      id: 'INV-0005',
      name: 'First Aid Kit',
      category: 'Medical Supplies',
      quantity: 6,
      unit: 'box',
      location: 'Health Center',
      condition: 'New',
      unitCost: 850),
];

final List<ReportRecord> sampleReports = [
  const ReportRecord(
      id: 'RPT-0001',
      type: ReportType.monthly,
      fiscalYear: 2026,
      month: 10,
      status: ReportStatus.signed,
      remarks: 'Signed by the Treasurer and the Punong Barangay.'),
  const ReportRecord(
      id: 'RPT-0002',
      type: ReportType.procurement,
      fiscalYear: 2026,
      status: ReportStatus.submitted,
      submittedTo: 'COA',
      remarks:
          'COA received stamp is on the posted copy. Enter the date submitted.'),
  const ReportRecord(
      id: 'RPT-0003',
      type: ReportType.devFund,
      fiscalYear: 2026,
      status: ReportStatus.signed,
      remarks: 'Posted on the 20% NTA utilization board.'),
];

const sampleSignatories = Signatories(
  preparedBy: 'ALAN I. ALARCON',
  preparedTitle: 'Barangay Treasurer',
  approvedBy: 'HON. FERDINAND T. RAVELO',
  approvedTitle: 'Punong Barangay',
);
