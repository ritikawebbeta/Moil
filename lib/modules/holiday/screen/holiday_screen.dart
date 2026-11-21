// lib/modules/holiday/screen/holiday_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/app_date_utils.dart';
import '../controller/holiday_controller.dart';
import '../../../widgets/app_widgets.dart';

class HolidayScreen extends StatefulWidget {
  const HolidayScreen({super.key});

  @override
  State<HolidayScreen> createState() => _HolidayScreenState();
}

class _HolidayScreenState extends State<HolidayScreen> {
  HolidayController? _holidayController;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _holidayController = context.read<HolidayController>();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final ctrl = context.read<HolidayController>();
        ctrl.resetFilters(notify: false);
        ctrl.fetchHolidays();
      }
    });
  }

  @override
  void dispose() {
    _holidayController?.resetFilters(notify: false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: const CustomAppBar(
          title: 'Holiday Calendar',
          showBack: true,
        ),
        body: Column(
          children: [
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                border: const Border(
                  bottom: BorderSide(color: Color(0xFFE2E8F0), width: 1),
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: TabBar(
                indicator: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0F1538), Color(0xFF1B2261)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F1538).withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                indicatorPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                labelColor: Colors.white,
                unselectedLabelColor: const Color(0xFF64748B),
                labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                unselectedLabelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                dividerColor: Colors.transparent,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                tabs: const [
                  Tab(
                    height: 42,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.celebration_rounded, size: 16),
                        SizedBox(width: 8),
                        Text('Holidays'),
                      ],
                    ),
                  ),
                  Tab(
                    height: 42,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.event_available_rounded, size: 16),
                        SizedBox(width: 8),
                        Text('Optional Leaves'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Consumer<HolidayController>(
                builder: (context, controller, _) {
                  if (controller.isLoading) {
                    return const Center(child: CircularProgressIndicator(color: AppColors.primary));
                  }

                  return TabBarView(
                    children: [
                      SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            _buildFilters(controller),
                            const SizedBox(height: 16),
                            _buildHolidayStats(controller, optionalOnly: false),
                            const SizedBox(height: 16),
                            _buildHolidayList(controller, optionalOnly: false),
                          ],
                        ),
                      ),
                      SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            _buildFilters(controller),
                            const SizedBox(height: 16),
                            _buildHolidayStats(controller, optionalOnly: true),
                            const SizedBox(height: 16),
                            _buildHolidayList(controller, optionalOnly: true),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters(HolidayController controller) {
    final double width = MediaQuery.of(context).size.width;
    final bool isMobile = width < 600;

    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          const Icon(Icons.filter_list_rounded, color: AppColors.primary, size: 20),
          const SizedBox(width: 8),
          if (!isMobile) ...[
            const Text('Filter:', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            const SizedBox(width: 10),
          ],
          // Year dropdown
          Expanded(
            child: _FilterDropdown<int>(
              value: controller.selectedYear,
              items: AppDateUtils.getDynamicYears(preserveYear: controller.selectedYear),
              itemLabel: (y) => '$y',
              onChanged: controller.setYear,
            ),
          ),
          const SizedBox(width: 10),
          // Month dropdown
          Expanded(
            child: _FilterDropdown<int?>(
              value: controller.selectedMonth,
              items: [null, ...List.generate(12, (i) => i + 1)],
              itemLabel: (m) => m == null ? 'All Months' : DateFormat('MMMM').format(DateTime(controller.selectedYear, m)),
              onChanged: controller.setMonth,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHolidayStats(HolidayController controller, {required bool optionalOnly}) {
    final double width = MediaQuery.of(context).size.width;
    final bool isMobile = width < 600;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final holidays = controller.filteredHolidays
        .where((h) => optionalOnly ? h.type == 'Optional' : h.type != 'Optional')
        .toList();

    final String leftLabel;
    final String leftValue;
    final String rightLabel;
    final String rightValue;

    if (optionalOnly) {
      final totalOptional = holidays.length;
      final upcomingOptional = holidays.where((h) => !h.date.isBefore(today)).length;
      leftLabel = 'Total Optional Leaves';
      leftValue = '$totalOptional';
      rightLabel = 'Upcoming Optional Leaves';
      rightValue = '$upcomingOptional';
    } else {
      final nationalHolidays = holidays.where((h) => h.isNational).toList();
      final totalNational = nationalHolidays.length;
      final upcomingNational = nationalHolidays.where((h) => !h.date.isBefore(today)).length;
      leftLabel = 'Total National Holidays';
      leftValue = '$totalNational';
      rightLabel = 'Upcoming National Holidays';
      rightValue = '$upcomingNational';
    }

    if (isMobile) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(child: _StatChip(label: leftLabel, value: leftValue, color: AppColors.primary)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _StatChip(label: rightLabel, value: rightValue, color: AppColors.success)),
            ],
          ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(child: _StatChip(label: leftLabel, value: leftValue, color: AppColors.primary)),
        const SizedBox(width: 12),
        Expanded(child: _StatChip(label: rightLabel, value: rightValue, color: AppColors.success)),
      ],
    );
  }

  Widget _buildHolidayList(HolidayController controller, {required bool optionalOnly}) {
    final holidays = controller.filteredHolidays
        .where((h) => optionalOnly ? h.type == 'Optional' : h.type != 'Optional')
        .toList();

    if (holidays.isEmpty) {
      return const EmptyState(
        icon: Icons.celebration_outlined,
        title: 'No Holidays Found',
        subtitle: 'No holidays found for the selected period.',
      );
    }

    return GlassCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          SectionHeader(
            title: optionalOnly ? 'Optional Leaves (${controller.selectedYear})' : 'Holiday List ${controller.selectedYear}',
            icon: optionalOnly ? Icons.event_available_rounded : Icons.celebration_rounded,
          ),
          ...holidays.asMap().entries.map((e) {
            final h = e.value;
            final isEven = e.key.isEven;
            final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
            final isExpired = h.date.isBefore(today);
            final isUpcoming = h.date.isAfter(DateTime.now());

            return Column(
              children: [
                Container(
                  color: isEven ? AppColors.background.withOpacity(0.3) : Colors.transparent,
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      // Date Box
                      Container(
                        width: 52,
                        height: 58,
                        decoration: BoxDecoration(
                          gradient: isExpired
                              ? LinearGradient(
                                  colors: [Colors.grey.shade400, Colors.grey.shade500],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                )
                              : (h.isNational
                                  ? const LinearGradient(
                                      colors: [AppColors.primary, Color(0xFF3B82F6)],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    )
                                  : const LinearGradient(
                                      colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    )),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: isExpired
                              ? null
                              : [
                                  BoxShadow(
                                    color: (h.isNational ? AppColors.primary : const Color(0xFFF59E0B)).withOpacity(0.25),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              DateFormat('dd').format(h.date),
                              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, height: 1.1),
                            ),
                            Text(
                              DateFormat('MMM').format(h.date).toUpperCase(),
                              style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.5),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              h.name,
                              style: TextStyle(
                                color: isExpired ? Colors.grey.shade500 : AppColors.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                decoration: isExpired ? TextDecoration.lineThrough : null,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              DateFormat('EEEE, dd MMMM yyyy').format(h.date),
                              style: TextStyle(
                                color: isExpired ? Colors.grey.shade400 : AppColors.textSecondary,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                              decoration: BoxDecoration(
                                color: isExpired
                                    ? Colors.grey.withOpacity(0.08)
                                    : (h.isNational
                                        ? AppColors.primary.withOpacity(0.08)
                                        : AppColors.warning.withOpacity(0.08)),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: isExpired
                                      ? Colors.grey.withOpacity(0.2)
                                      : (h.isNational
                                          ? AppColors.primary.withOpacity(0.2)
                                          : AppColors.warning.withOpacity(0.2)),
                                ),
                              ),
                              child: Text(
                                h.type,
                                style: TextStyle(
                                  color: isExpired ? Colors.grey.shade500 : (h.isNational ? AppColors.primary : AppColors.warning),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (isUpcoming && !isExpired)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.success.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: AppColors.success.withOpacity(0.2)),
                          ),
                          child: const Text(
                            'Upcoming',
                            style: TextStyle(color: AppColors.success, fontSize: 10, fontWeight: FontWeight.w600),
                          ),
                        ),
                      if (isExpired)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.grey.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: Colors.grey.withOpacity(0.2)),
                          ),
                          child: Text(
                            'Passed',
                            style: TextStyle(color: Colors.grey.shade500, fontSize: 10, fontWeight: FontWeight.w600),
                          ),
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
  }
}

class _FilterDropdown<T> extends StatelessWidget {
  final T value;
  final List<T> items;
  final String Function(T) itemLabel;
  final void Function(T) onChanged;

  const _FilterDropdown({
    required this.value,
    required this.items,
    required this.itemLabel,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.inputBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: DropdownButton<T>(
        value: value,
        isDense: true,
        underline: const SizedBox(),
        dropdownColor: AppColors.cardBg,
        style: const TextStyle(color: AppColors.textPrimary, fontSize: 12),
        icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.textSecondary, size: 14),
        items: items.map((item) => DropdownMenuItem<T>(value: item, child: Text(itemLabel(item)))).toList(),
        onChanged: (v) => onChanged(v as T),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatChip({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.event_note_rounded, color: color, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    color: color,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
