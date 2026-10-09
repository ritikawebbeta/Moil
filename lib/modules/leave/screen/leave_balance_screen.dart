// lib/modules/leave/screen/leave_balance_screen.dart
// Matches SAP Leave Balance with Time Accounts table

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../utils/app_colors.dart';
import '../controller/leave_controller.dart';
import '../../../widgets/app_widgets.dart';

class LeaveBalanceScreen extends StatefulWidget {
  const LeaveBalanceScreen({super.key});

  @override
  State<LeaveBalanceScreen> createState() => _LeaveBalanceScreenState();
}

class _LeaveBalanceScreenState extends State<LeaveBalanceScreen> {
  String? _tempTimeAccount;
  DateTime? _tempTimeAccountShowFrom;

  @override
  Widget build(BuildContext context) {
    return Consumer<LeaveController>(
      builder: (context, controller, _) {
        _tempTimeAccount ??= controller.selectedTimeAccount;
        _tempTimeAccountShowFrom ??= controller.timeAccountShowFrom;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _buildTimeAccountsTable(controller),
            ],
          ),
        );
      },
    );
  }

  Color _getLeaveColor(String type) {
    switch (type.toLowerCase()) {
      case 'earned leave':
        return AppColors.earnedLeave;
      case 'casual leave':
        return AppColors.casualLeave;
      case 'hpl':
        return AppColors.hpl;
      case 'optional holiday':
        return AppColors.optionalHoliday;
      default:
        return AppColors.primary;
    }
  }

  static final List<String> _yearOptions = () {
    final curYear = DateTime.now().year;
    final maxYear = curYear + 5;
    return List.generate(maxYear - 2020 + 1, (index) => (2020 + index).toString());
  }();

  Widget _buildTimeAccountsTable(LeaveController controller) {
    final availableTypes = <String>{'All Types'};
    for (var b in controller.balances) {
      if (b.timeAccount.trim().isNotEmpty) {
        availableTypes.add(b.timeAccount.trim());
      }
    }
    availableTypes.addAll(['Earned leave', 'Casual Leave', 'HPL', 'Optional Holiday']);
    final timeAccountOptions = availableTypes.toList();

    final currentDropdownValue = timeAccountOptions.contains(_tempTimeAccount)
        ? _tempTimeAccount!
        : (timeAccountOptions.contains(controller.selectedTimeAccount) ? controller.selectedTimeAccount : 'All Types');

    final currentYearValue = (_tempTimeAccountShowFrom?.year ?? controller.timeAccountShowFrom.year).toString();
    final defaultYear = DateTime.now().year.toString();

    final selectedYear = controller.timeAccountShowFrom.year;
    final yearStart = DateTime(selectedYear, 1, 1, 0, 0, 0);
    final yearEnd = DateTime(selectedYear, 12, 31, 23, 59, 59);
    final selectedType = controller.selectedTimeAccount.trim().toLowerCase();

    final filteredBalances = controller.balances.where((b) {
      final bType = b.timeAccount.trim().toLowerCase();
      final bool matchesType = selectedType == 'all types' ||
          selectedType.isEmpty ||
          bType == selectedType ||
          (selectedType.contains('earned') && bType.contains('earned')) ||
          (selectedType.contains('casual') && bType.contains('casual')) ||
          ((selectedType.contains('hpl') || selectedType.contains('half pay')) && (bType.contains('hpl') || bType.contains('half pay'))) ||
          ((selectedType.contains('optional') || selectedType.contains('rh') || selectedType.contains('restricted')) && (bType.contains('optional') || bType.contains('rh') || bType.contains('restricted')));

      final deductionFrom = DateTime(b.deductionFrom.year, b.deductionFrom.month, b.deductionFrom.day);
      final deductionTo = DateTime(b.deductionTo.year, b.deductionTo.month, b.deductionTo.day, 23, 59, 59);

      // Calendar year data only: validity overlaps with 01-01-YYYY to 31-12-YYYY
      final bool matchesDate = !deductionTo.isBefore(yearStart) && !deductionFrom.isAfter(yearEnd);
      return matchesType && matchesDate;
    }).toList();

    return GlassCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'Time Accounts',
            icon: Icons.account_balance_wallet_outlined,
          ),
          // Filter Bar
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: const BoxDecoration(
              color: AppColors.backgroundTertiary,
              border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Time Account', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.inputBg,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.inputBorder),
                    ),
                    child: DropdownButton<String>(
                      value: currentDropdownValue,
                      isDense: true,
                      underline: const SizedBox(),
                      dropdownColor: AppColors.cardBg,
                      style: const TextStyle(color: AppColors.textPrimary, fontSize: 12),
                      icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.textSecondary, size: 16),
                      items: timeAccountOptions.map((item) => DropdownMenuItem(value: item, child: Text(item))).toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setState(() {
                            _tempTimeAccount = v;
                          });
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Text('Show from', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.inputBg,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.inputBorder),
                    ),
                    child: DropdownButton<String>(
                      value: _yearOptions.contains(currentYearValue) ? currentYearValue : defaultYear,
                      isDense: true,
                      underline: const SizedBox(),
                      dropdownColor: AppColors.cardBg,
                      style: const TextStyle(color: AppColors.textPrimary, fontSize: 12),
                      icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.textSecondary, size: 16),
                      items: _yearOptions.map((item) => DropdownMenuItem(value: item, child: Text(item))).toList(),
                      onChanged: (v) {
                        if (v != null) {
                          final year = int.tryParse(v) ?? DateTime.now().year;
                          setState(() {
                            _tempTimeAccountShowFrom = DateTime(year, 1, 1);
                          });
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      final selAccount = _tempTimeAccount ?? controller.selectedTimeAccount;
                      final selDate = _tempTimeAccountShowFrom ?? controller.timeAccountShowFrom;
                      setState(() {
                        _tempTimeAccount = selAccount;
                        _tempTimeAccountShowFrom = selDate;
                      });
                      controller.updateSelectedTimeAccount(selAccount);
                      controller.updateTimeAccountShowFrom(selDate);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text('Apply', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Table
          LayoutBuilder(
            builder: (context, constraints) {
              final totalWidth = constraints.maxWidth > 860 ? constraints.maxWidth : 860.0;
              final extraWidth = totalWidth - 860.0;

              final nameWidth = 160.0 + extraWidth * 0.25;
              final dedFromWidth = 130.0 + extraWidth * 0.12;
              final dedToWidth = 130.0 + extraWidth * 0.12;
              final entitlementWidth = 120.0 + extraWidth * 0.12;
              final deductionWidth = 120.0 + extraWidth * 0.12;
              final plannedWidth = 200.0 + extraWidth * 0.27;

              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Container(
                      color: AppColors.backgroundTertiary,
                      child: Row(
                        children: [
                          _HeaderCell(text: 'Time Account', width: nameWidth),
                          _HeaderCell(text: 'Deduction from', width: dedFromWidth),
                          _HeaderCell(text: 'Deduction to', width: dedToWidth),
                          _HeaderCell(text: 'Entitlement', width: entitlementWidth),
                          _HeaderCell(text: 'Quota Deduction', width: deductionWidth),
                          _HeaderCell(text: 'Entitlement Minus Planned', width: plannedWidth),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.cardBorder),
                    // Rows
                    if (filteredBalances.isEmpty)
                      SizedBox(
                        width: totalWidth,
                        height: 80,
                        child: const Center(
                          child: Text('No records found', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                        ),
                      )
                    else
                      ...filteredBalances.asMap().entries.map((entry) {
                        final i = entry.key;
                        final b = entry.value;
                        final color = _getLeaveColor(b.timeAccount);

                        return Column(
                          children: [
                            Container(
                              color: i.isEven ? AppColors.background.withOpacity(0.3) : Colors.transparent,
                              child: Row(
                                children: [
                                  _BodyCell(
                                    width: nameWidth,
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: BoxDecoration(
                                            color: color,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          b.timeAccount,
                                          style: TextStyle(
                                            color: color,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  _BodyCell(
                                    text: DateFormat('dd-MM-yyyy').format(b.deductionFrom),
                                    width: dedFromWidth,
                                  ),
                                  _BodyCell(
                                    text: DateFormat('dd-MM-yyyy').format(b.deductionTo),
                                    width: dedToWidth,
                                  ),
                                  _BodyCell(
                                    text: '${b.entitlement.toStringAsFixed(2)} Days',
                                    width: entitlementWidth,
                                    valueColor: AppColors.success,
                                  ),
                                  _BodyCell(
                                    text: b.taken.toStringAsFixed(2),
                                    width: deductionWidth,
                                    valueColor: AppColors.error,
                                  ),
                                  _BodyCell(
                                    text: '${b.entitlementMinusPlanned.toStringAsFixed(2)} Days',
                                    width: plannedWidth,
                                    valueColor: AppColors.primary,
                                  ),
                                ],
                              ),
                            ),
                            const Divider(height: 1, color: AppColors.cardBorder),
                          ],
                        );
                      }),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _HeaderCell extends StatelessWidget {
  final String text;
  final double width;
  const _HeaderCell({required this.text, required this.width});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Text(
        text,
        style: const TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w600),
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _BodyCell extends StatelessWidget {
  final String? text;
  final Widget? child;
  final double width;
  final Color? valueColor;

  const _BodyCell({this.text, this.child, required this.width, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: child ??
          Text(
            text ?? '',
            style: TextStyle(color: valueColor ?? AppColors.textPrimary, fontSize: 12),
            overflow: TextOverflow.ellipsis,
          ),
    );
  }
}
