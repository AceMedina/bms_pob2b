import 'package:flutter/material.dart';

enum NavItem {
  overview('Overview', 'Overview', Icons.dashboard_outlined),
  accounting('Accounting', 'Accounting', Icons.account_balance_wallet_outlined),
  inventory('Inventory', 'Inventory', Icons.inventory_2_outlined),
  reports('Manage Reports', 'Reports', Icons.assessment_outlined);

  const NavItem(this.label, this.shortLabel, this.icon);
  final String label;
  final String shortLabel; // used in the phone bottom bar
  final IconData icon;
}
