// lib/widgets/app_date_picker.dart
// Luxury, modern executive calendar date picker for MOIL HR System

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../utils/app_colors.dart';
import '../utils/app_date_utils.dart';
import '../modules/holiday/controller/holiday_controller.dart';

class AppDatePicker {
  /// Displays the modern executive calendar date picker.
  /// Drop-in replacement for [showDatePicker].
  static Future<DateTime?> show({
    required BuildContext context,
    required DateTime initialDate,
    DateTime? firstDate,
    DateTime? lastDate,
  }) async {
    final effectiveFirstDate = firstDate ?? DateTime(DateTime.now().year - 2, 1, 1);
    final effectiveLastDate = lastDate ?? DateTime(DateTime.now().year + 5, 12, 31);

    return showDialog<DateTime>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => _AppDatePickerDialog(
        initialDate: initialDate,
        firstDate: effectiveFirstDate,
        lastDate: effectiveLastDate,
      ),
    );
  }
}

class _AppDatePickerDialog extends StatefulWidget {
  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;

  const _AppDatePickerDialog({
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
  });

  @override
  State<_AppDatePickerDialog> createState() => _AppDatePickerDialogState();
}

class _AppDatePickerDialogState extends State<_AppDatePickerDialog> {
  late DateTime _selectedDate;
  late DateTime _displayedMonth;
  bool _isYearPickerMode = false;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate;
    _displayedMonth = DateTime(widget.initialDate.year, widget.initialDate.month, 1);
  }

  void _goToPreviousMonth() {
    setState(() {
      _displayedMonth = DateTime(_displayedMonth.year, _displayedMonth.month - 1, 1);
    });
  }

  void _goToNextMonth() {
    setState(() {
      _displayedMonth = DateTime(_displayedMonth.year, _displayedMonth.month + 1, 1);
    });
  }

  void _selectToday() {
    final now = DateTime.now();
    setState(() {
      _selectedDate = now;
      _displayedMonth = DateTime(now.year, now.month, 1);
      _isYearPickerMode = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final dialogWidth = screenWidth < 380 ? screenWidth * 0.92 : 350.0;

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      clipBehavior: Clip.antiAlias,
      elevation: 12,
      child: SizedBox(
        width: dialogWidth,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildExecutiveHeader(),
            if (_isYearPickerMode)
              _buildYearPicker()
            else ...[
              _buildMonthNavigationBar(),
              _buildWeekdayHeader(),
              _buildCalendarGrid(),
            ],
            const Divider(height: 1, color: AppColors.cardBorder),
            _buildActionsFooter(),
          ],
        ),
      ),
    );
  }

  // ─── Executive Header ─────────────────────────────────────────────
  Widget _buildExecutiveHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 16, 16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1E3A8A), Color(0xFF0F172A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Year Selector Pill
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => setState(() => _isYearPickerMode = !_isYearPickerMode),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${_selectedDate.year}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        _isYearPickerMode ? Icons.arrow_drop_up_rounded : Icons.arrow_drop_down_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
              // Today Button
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: _selectToday,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.today_rounded, color: Colors.white, size: 14),
                      SizedBox(width: 4),
                      Text(
                        'Today',
                        style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Large Date String
          Text(
            DateFormat('EEE, dd MMM yyyy').format(_selectedDate),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.4,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Month Navigation Bar ─────────────────────────────────────────
  Widget _buildMonthNavigationBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            DateFormat('MMMM yyyy').format(_displayedMonth),
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Prev Month
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: _goToPreviousMonth,
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: const Icon(Icons.chevron_left_rounded, size: 19, color: AppColors.primary),
                ),
              ),
              const SizedBox(width: 6),
              // Next Month
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: _goToNextMonth,
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: const Icon(Icons.chevron_right_rounded, size: 19, color: AppColors.primary),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── Weekday Header ───────────────────────────────────────────────
  Widget _buildWeekdayHeader() {
    const weekdays = ['SUN', 'MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: weekdays.map((day) {
          final isSunday = day == 'SUN';
          return SizedBox(
            width: 38,
            child: Text(
              day,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isSunday ? const Color(0xFFEF4444) : const Color(0xFF64748B),
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.3,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ─── Calendar Grid ────────────────────────────────────────────────
  Widget _buildCalendarGrid() {
    final daysInMonth = DateUtils.getDaysInMonth(_displayedMonth.year, _displayedMonth.month);
    final firstDayOfWeek = DateTime(_displayedMonth.year, _displayedMonth.month, 1).weekday % 7; // Sunday = 0
    final totalCells = firstDayOfWeek + daysInMonth;
    final rowCount = (totalCells / 7).ceil();

    HolidayController? holidayCtrl;
    try {
      holidayCtrl = context.read<HolidayController>();
    } catch (_) {}

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      child: Column(
        children: List.generate(rowCount, (rowIdx) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(7, (colIdx) {
              final cellIdx = rowIdx * 7 + colIdx;
              final dayNum = cellIdx - firstDayOfWeek + 1;

              if (dayNum < 1 || dayNum > daysInMonth) {
                return const SizedBox(width: 38, height: 38);
              }

              final cellDate = DateTime(_displayedMonth.year, _displayedMonth.month, dayNum);
              final isSelected = cellDate.year == _selectedDate.year &&
                  cellDate.month == _selectedDate.month &&
                  cellDate.day == _selectedDate.day;
              final isToday = cellDate.year == DateTime.now().year &&
                  cellDate.month == DateTime.now().month &&
                  cellDate.day == DateTime.now().day;
              final isSunday = colIdx == 0;
              final isHoliday = holidayCtrl?.isPublicClosedHoliday(cellDate) ?? false;
              final isOutOfRange = cellDate.isBefore(widget.firstDate) || cellDate.isAfter(widget.lastDate);

              return InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: isOutOfRange
                    ? null
                    : () {
                        setState(() {
                          _selectedDate = cellDate;
                        });
                      },
                child: Container(
                  width: 38,
                  height: 38,
                  margin: const EdgeInsets.symmetric(vertical: 2),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary
                        : (isToday ? AppColors.primary.withValues(alpha: 0.08) : Colors.transparent),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primary
                          : (isToday ? AppColors.primary.withValues(alpha: 0.5) : Colors.transparent),
                      width: isSelected ? 1.5 : 1.0,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.25),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Text(
                        '$dayNum',
                        style: TextStyle(
                          color: isSelected
                              ? Colors.white
                              : (isOutOfRange
                                  ? const Color(0xFFCBD5E1)
                                  : (isSunday ? const Color(0xFFEF4444) : AppColors.textPrimary)),
                          fontSize: 13,
                          fontWeight: isSelected || isToday ? FontWeight.bold : FontWeight.w600,
                        ),
                      ),
                      // Holiday Indicator Dot
                      if (isHoliday && !isSelected)
                        Positioned(
                          bottom: 3,
                          child: Container(
                            width: 4.5,
                            height: 4.5,
                            decoration: const BoxDecoration(
                              color: Color(0xFFF59E0B),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }),
          );
        }),
      ),
    );
  }

  // ─── Dynamic Year Picker Mode ─────────────────────────────────────
  Widget _buildYearPicker() {
    // Dynamic 3-year logic: Current Year, Next Year, 2 Years Ahead
    final dynamicYears = AppDateUtils.getDynamicYears(preserveYear: _displayedMonth.year);

    return Container(
      height: 240,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Select Calendar Year',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.separated(
              itemCount: dynamicYears.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final year = dynamicYears[index];
                final isSelectedYear = year == _displayedMonth.year;

                return InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () {
                    setState(() {
                      _displayedMonth = DateTime(year, _displayedMonth.month, 1);
                      _selectedDate = DateTime(year, _selectedDate.month, _selectedDate.day);
                      _isYearPickerMode = false;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: isSelectedYear ? AppColors.primary : AppColors.inputBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelectedYear ? AppColors.primary : AppColors.cardBorder,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$year',
                          style: TextStyle(
                            color: isSelectedYear ? Colors.white : AppColors.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (isSelectedYear)
                          const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18)
                        else if (year == DateTime.now().year)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'Current Year',
                              style: TextStyle(color: AppColors.primary, fontSize: 10, fontWeight: FontWeight.w700),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ─── Actions Footer ───────────────────────────────────────────────
  Widget _buildActionsFooter() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            onPressed: () => Navigator.of(context).pop(_selectedDate),
            icon: const Icon(Icons.check_rounded, size: 16, color: Colors.white),
            label: const Text('Select Date', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13.5)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              elevation: 2,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
      ),
    );
  }
}
