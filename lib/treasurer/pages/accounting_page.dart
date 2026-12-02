import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets.dart';
import 'budget_tab.dart';
import 'cash_book_tab.dart';
import 'devfund_tab.dart';
import 'procurement_tab.dart';

class AccountingPage extends StatelessWidget {
  const AccountingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: 'Accounting',
      child: StoreGate(
        builder: (context) => DefaultTabController(
          length: 4,
          child: Column(
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  labelColor: AppColors.navy,
                  unselectedLabelColor: AppColors.muted,
                  indicatorColor: AppColors.navy,
                  labelStyle: TextStyle(fontWeight: FontWeight.w700),
                  tabs: [
                    Tab(text: 'Cash Book'),
                    Tab(text: 'Budget'),
                    Tab(text: 'Procurement Plan'),
                    Tab(text: '20% Development Fund'),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Expanded(
                child: TabBarView(
                  children: [
                    CashBookTab(),
                    BudgetTab(),
                    ProcurementTab(),
                    DevFundTab(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
