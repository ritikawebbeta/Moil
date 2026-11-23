// lib/modules/leave/screen/leave_calendar_screen.dart
// Matches SAP Leave Calendar wise - Team Calendar view

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/app_date_utils.dart';
import '../controller/leave_controller.dart';
import '../../../widgets/app_widgets.dart';
import '../../../model/leave_model.dart';
import '../../auth/controller/auth_controller.dart';
import '../../profile/controller/profile_controller.dart';
import '../../../model/user_model.dart';

import '../../holiday/controller/holiday_controller.dart';
import '../../tour/controller/tour_controller.dart';
import '../../../model/tour_model.dart';

class LeaveCalendarScreen extends StatefulWidget {
  const LeaveCalendarScreen({super.key});

  @override
  State<LeaveCalendarScreen> createState() => _LeaveCalendarScreenState();
}

class _LeaveCalendarScreenState extends State<LeaveCalendarScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  CalendarFormat _calendarFormat = CalendarFormat.month;
  String _viewMode = 'Month';
  int _selectedWeek = 1;

  late String _tempViewMode;
  late int _tempMonth;
  late int _tempYear;
  int _tempWeek = 1;

  static final Map<String, String> _mandatoryHolidays = {
    '2025-01-26': 'Republic Day',
    '2025-03-14': 'Holi',
    '2025-04-14': 'Dr. Babasaheb Ambedkar Jayanti',
    '2025-08-15': 'Independence Day',
    '2025-08-24': 'Narbodh/Pola',
    '2025-10-02': 'Mahatma Gandhi Jayanti',
    '2025-10-20': 'Diwali',
    '2025-10-21': 'Diwali',
    '2026-01-26': 'Republic Day',
    '2026-03-03': 'Holi',
    '2026-04-14': 'Dr. Babasaheb Ambedkar Jayanti',
    '2026-08-15': 'Independence Day',
    '2026-09-12': 'Narbodh/Pola',
    '2026-10-02': 'Mahatma Gandhi Jayanti',
    '2026-11-08': 'Diwali',
    '2026-11-09': 'Diwali',
  };

  bool _getIsReportingOfficer(UserModel? user) {
    if (user == null) return false;
    final loggedInEmpNo = user.employeeId.trim().replaceAll(RegExp('^0+'), '');
    return ProfileController.rawEmployees.any((emp) {
      final ro = (emp['reportingOfficer']?.toString() ?? '').trim().replaceAll(RegExp('^0+'), '');
      final ro1 = (emp['reportingOfficer1']?.toString() ?? '').trim().replaceAll(RegExp('^0+'), '');
      return ro == loggedInEmpNo || ro1 == loggedInEmpNo;
    });
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _selectedDay = DateTime.now();

    _tempViewMode = _viewMode;
    _tempMonth = _focusedDay.month;
    _tempYear = _focusedDay.year;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthController>();
      final empId = auth.user?.employeeId ?? '';
      if (empId.isNotEmpty) {
        context.read<LeaveController>().fetchLeaves(empId);
        context.read<TourController>().fetchTours(empId);
      }
      final profileCtrl = context.read<ProfileController>();
      final isRep = profileCtrl.employees.isNotEmpty || _getIsReportingOfficer(auth.user);
      if (isRep) {
        context.read<LeaveController>().fetchTeamCalendar();
      }
      context.read<HolidayController>().fetchHolidays();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final user = auth.user;
    final profileCtrl = context.watch<ProfileController>();
    final isReportingOfficer = profileCtrl.employees.isNotEmpty || _getIsReportingOfficer(user);

    if (!isReportingOfficer) {
      return _buildPersonalCalendar();
    }

    return Column(
      children: [
        _buildSubTabBar(),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildPersonalCalendar(),
              _buildTeamCalendar(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSubTabBar() {
    return Container(
      color: AppColors.backgroundSecondary,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          _SubTab(
            label: 'Calendar',
            index: 0,
            controller: _tabController,
          ),
          const SizedBox(width: 4),
          _SubTab(
            label: 'Team Calendar',
            index: 1,
            controller: _tabController,
          ),
        ],
      ),
    );
  }

  // ─── Personal Calendar ────────────────────────────────────────────
  Widget _buildPersonalCalendar() {
    return Consumer2<LeaveController, TourController>(
      builder: (context, leaveController, tourController, _) {
        final tours = tourController.tours;
        final screenWidth = MediaQuery.of(context).size.width;
        final isCompact = screenWidth < 380;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: Column(
                children: [
                  GlassCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        // Executive Custom Calendar Header Bar (Responsive LayoutBuilder)
                        Container(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                          decoration: const BoxDecoration(
                            color: Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                            border: Border(
                              bottom: BorderSide(color: AppColors.cardBorder),
                            ),
                          ),
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final isNarrow = constraints.maxWidth < 440;

                              final titleWidget = Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(7),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withOpacity(0.10),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.calendar_month_rounded,
                                      color: AppColors.primary,
                                      size: 19,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    DateFormat('MMMM yyyy').format(_focusedDay),
                                    style: TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: isNarrow ? 15.5 : 17,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                ],
                              );

                              final chevronControls = Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  InkWell(
                                    borderRadius: BorderRadius.circular(8),
                                    onTap: () {
                                      setState(() {
                                        _focusedDay = DateTime(_focusedDay.year, _focusedDay.month - 1, 1);
                                      });
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(5),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                        border: Border.all(color: AppColors.cardBorder),
                                      ),
                                      child: const Icon(Icons.chevron_left_rounded, size: 18, color: AppColors.primary),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  InkWell(
                                    borderRadius: BorderRadius.circular(8),
                                    onTap: () {
                                      setState(() {
                                        _focusedDay = DateTime(_focusedDay.year, _focusedDay.month + 1, 1);
                                      });
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(5),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                        border: Border.all(color: AppColors.cardBorder),
                                      ),
                                      child: const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.primary),
                                    ),
                                  ),
                                ],
                              );

                              final actionButtons = Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Jump to Today button
                                  InkWell(
                                    borderRadius: BorderRadius.circular(8),
                                    onTap: () {
                                      setState(() {
                                        _focusedDay = DateTime.now();
                                        _selectedDay = DateTime.now();
                                      });
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: AppColors.cardBorder),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(0.02),
                                            blurRadius: 4,
                                            offset: const Offset(0, 1),
                                          ),
                                        ],
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.today_rounded, size: 14, color: AppColors.primary),
                                          SizedBox(width: 4),
                                          Text(
                                            'Today',
                                            style: TextStyle(
                                              color: AppColors.primary,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  // Month / 2 Weeks Toggle
                                  InkWell(
                                    borderRadius: BorderRadius.circular(8),
                                    onTap: () {
                                      setState(() {
                                        _calendarFormat = _calendarFormat == CalendarFormat.month
                                            ? CalendarFormat.twoWeeks
                                            : CalendarFormat.month;
                                      });
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withOpacity(0.08),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        _calendarFormat == CalendarFormat.month ? 'Month' : '2 Weeks',
                                        style: const TextStyle(
                                          color: AppColors.primary,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              );

                              if (isNarrow) {
                                return Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        titleWidget,
                                        chevronControls,
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        actionButtons,
                                      ],
                                    ),
                                  ],
                                );
                              }

                              return Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  titleWidget,
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      actionButtons,
                                      const SizedBox(width: 8),
                                      chevronControls,
                                    ],
                                  ),
                                ],
                              );
                            },
                          ),
                        ),

                        // TableCalendar Body
                        Padding(
                          padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                          child: TableCalendar(
                            firstDay: DateTime(2022),
                            lastDay: DateTime(DateTime.now().year + 5),
                            focusedDay: _focusedDay,
                            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                            calendarFormat: _calendarFormat,
                            rowHeight: isCompact ? 44.0 : 48.0,
                            daysOfWeekHeight: 34,
                            onFormatChanged: (format) => setState(() => _calendarFormat = format),
                            onDaySelected: (selectedDay, focusedDay) {
                              setState(() {
                                _selectedDay = selectedDay;
                                _focusedDay = focusedDay;
                              });
                            },
                            eventLoader: (day) => _getEventsForDay(day, leaveController.leaves, tours),
                            headerVisible: false,
                            daysOfWeekStyle: DaysOfWeekStyle(
                              dowTextFormatter: (date, locale) => DateFormat('EEE').format(date).toUpperCase(),
                              weekdayStyle: const TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                              weekendStyle: const TextStyle(
                                color: Color(0xFFEF4444),
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                            calendarBuilders: CalendarBuilders(
                              defaultBuilder: (context, day, focusedDay) {
                                final events = _getEventsForDay(day, leaveController.leaves, tours);
                                return _buildDayCell(
                                  context,
                                  day,
                                  isSameDay(_selectedDay, day),
                                  isSameDay(DateTime.now(), day),
                                  false,
                                  events,
                                );
                              },
                              todayBuilder: (context, day, focusedDay) {
                                final events = _getEventsForDay(day, leaveController.leaves, tours);
                                return _buildDayCell(
                                  context,
                                  day,
                                  isSameDay(_selectedDay, day),
                                  true,
                                  false,
                                  events,
                                );
                              },
                              selectedBuilder: (context, day, focusedDay) {
                                final events = _getEventsForDay(day, leaveController.leaves, tours);
                                return _buildDayCell(
                                  context,
                                  day,
                                  true,
                                  isSameDay(DateTime.now(), day),
                                  false,
                                  events,
                                );
                              },
                              outsideBuilder: (context, day, focusedDay) {
                                return _buildDayCell(
                                  context,
                                  day,
                                  false,
                                  false,
                                  true,
                                  const [],
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildLegend(),
                  const SizedBox(height: 16),
                  if (_selectedDay != null) _buildSelectedDayEvents(leaveController, tours),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDayCell(
    BuildContext context,
    DateTime day,
    bool isSelected,
    bool isToday,
    bool isOutside,
    List<LeaveModel> events,
  ) {
    final isSunday = day.weekday == DateTime.sunday;
    final isSaturday = day.weekday == DateTime.saturday;

    Color? cellBg;
    Color? cellBorder;
    Color textColor = isOutside
        ? const Color(0xFFCBD5E1)
        : (isSunday ? const Color(0xFFEF4444) : AppColors.textPrimary);
    FontWeight fontWeight = FontWeight.w600;
    Color? indicatorColor;

    if (events.isNotEmpty && !isOutside) {
      final leave = events.first;
      final isPublicHol = leave.status.toUpperCase() == 'PUBLIC HOLIDAY' ||
          (leave.status.toUpperCase() == 'HOLIDAY' && !leave.leaveType.toUpperCase().contains('OPTIONAL'));
      final isOptionalHol = leave.status.toUpperCase() == 'OPTIONAL HOLIDAY' ||
          leave.leaveType.toUpperCase().contains('OPTIONAL');
      final isTour = leave.leaveType.toUpperCase().contains('TOUR') ||
          leave.leaveType.toUpperCase().contains('TRAVEL');
      final isApproved = leave.status.toUpperCase() == 'APPROVED' ||
          leave.status.toUpperCase() == 'POSTED';

      if (isPublicHol) {
        // Public / National Holiday: Amber / Warm Gold
        cellBg = const Color(0xFFFEF3C7);
        cellBorder = const Color(0xFFF59E0B);
        textColor = const Color(0xFF92400E);
        fontWeight = FontWeight.bold;
        indicatorColor = const Color(0xFFD97706);
      } else if (isOptionalHol) {
        // Optional Holiday: Purple / Lavender
        cellBg = const Color(0xFFF3E8FF);
        cellBorder = const Color(0xFFA855F7);
        textColor = const Color(0xFF6B21A8);
        fontWeight = FontWeight.bold;
        indicatorColor = const Color(0xFF9333EA);
      } else if (isTour) {
        cellBg = const Color(0xFFE0F2FE);
        cellBorder = const Color(0xFF0284C7);
        textColor = const Color(0xFF0369A1);
        fontWeight = FontWeight.bold;
        indicatorColor = const Color(0xFF0284C7);
      } else if (isApproved) {
        cellBg = const Color(0xFFDCFCE7);
        cellBorder = const Color(0xFF10B981);
        textColor = const Color(0xFF15803D);
        fontWeight = FontWeight.bold;
        indicatorColor = const Color(0xFF16A34A);
      } else {
        cellBg = const Color(0xFFDBEAFE);
        cellBorder = const Color(0xFF3B82F6);
        textColor = const Color(0xFF1D4ED8);
        fontWeight = FontWeight.bold;
        indicatorColor = const Color(0xFF2563EB);
      }
    }

    if (isSelected && !isOutside) {
      if (cellBg == null) {
        cellBg = AppColors.primary.withOpacity(0.12);
        cellBorder = AppColors.primary;
        textColor = AppColors.primary;
        fontWeight = FontWeight.bold;
      } else {
        cellBorder = AppColors.primary;
      }
    } else if (isToday && !isOutside) {
      if (cellBg == null) {
        cellBg = const Color(0xFFF1F5F9);
        cellBorder = AppColors.primary.withOpacity(0.5);
        textColor = AppColors.primary;
        fontWeight = FontWeight.bold;
      }
    }

    if (cellBg == null && !isOutside) {
      if (isSunday) {
        cellBg = const Color(0xFFFEF2F2).withOpacity(0.6);
        cellBorder = const Color(0xFFFEE2E2);
      } else if (isSaturday) {
        cellBg = const Color(0xFFF8FAFC);
        cellBorder = const Color(0xFFF1F5F9);
      }
    }

    return Container(
      margin: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        color: cellBg ?? Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: cellBorder ?? Colors.transparent,
          width: isSelected ? 2.0 : 1.0,
        ),
        boxShadow: isSelected && !isOutside
            ? [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.18),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (isToday && !isOutside && !isSelected)
            Positioned(
              top: 3,
              right: 4,
              child: Container(
                width: 4.5,
                height: 4.5,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          Center(
            child: Text(
              '${day.day}',
              style: TextStyle(
                color: textColor,
                fontWeight: fontWeight,
                fontSize: 13.5,
              ),
            ),
          ),
          if (indicatorColor != null)
            Positioned(
              bottom: 3,
              child: Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  color: indicatorColor,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<LeaveModel> _getEventsForDay(DateTime day, List<LeaveModel> leaves, [List<TourModel>? tours]) {
    final checkDay = DateTime(day.year, day.month, day.day);

    final list = leaves.where((leave) {
      final statusUpper = leave.status.trim().toUpperCase();
      if (statusUpper == 'WITHDRAWN' || statusUpper == 'DELETED' || statusUpper == 'REJECTED') {
        return false;
      }
      final lStart = DateTime(leave.startDate.year, leave.startDate.month, leave.startDate.day);
      final lEnd = DateTime(leave.endDate.year, leave.endDate.month, leave.endDate.day);
      return !checkDay.isBefore(lStart) && !checkDay.isAfter(lEnd);
    }).toList();

    if (tours != null) {
      for (var t in tours) {
        final statusUpper = t.status.trim().toUpperCase();
        final isApproved = statusUpper == 'APPROVED' || statusUpper == 'POSTED' || statusUpper == '1' || statusUpper == '2';
        if (isApproved && !day.isBefore(t.startDate) && !day.isAfter(t.endDate)) {
          list.insert(0, LeaveModel(
            id: t.id,
            employeeId: t.employeeId,
            leaveType: 'Official Tour (${t.destination})',
            startDate: t.startDate,
            startTime: '00:00:00',
            endDate: t.endDate,
            endTime: '00:00:00',
            duration: 'Tour',
            status: t.status,
            reason: t.travelPurpose,
            processor: t.reportingOfficerName,
            processor1: t.reportingOfficer1Name,
          ));
        }
      }
    }

    final dateKey = DateFormat('yyyy-MM-dd').format(day);
    String? holidayName;
    bool isOptional = false;
    try {
      final holCtrl = context.read<HolidayController>();
      final hol = holCtrl.getHoliday(day);
      if (hol != null) {
        holidayName = hol.name;
        isOptional = holCtrl.isOptionalHoliday(day);
      }
    } catch (_) {}
    if (holidayName == null && _mandatoryHolidays.containsKey(dateKey)) {
      holidayName = _mandatoryHolidays[dateKey];
      isOptional = false;
    }

    if (holidayName != null) {
      list.insert(0, LeaveModel(
        id: 'hol_$dateKey',
        employeeId: 'SYS',
        leaveType: isOptional ? 'Optional Holiday ($holidayName)' : 'Public Holiday ($holidayName)',
        startDate: day,
        startTime: '00:00:00',
        endDate: day,
        endTime: '00:00:00',
        duration: '1 Day',
        status: isOptional ? 'Optional Holiday' : 'Public Holiday',
        reason: holidayName,
        processor: 'System',
        processor1: 'System',
      ));
    }

    return list;
  }

  Widget _buildLegend() {
    return const GlassCard(
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.palette_outlined, size: 16, color: AppColors.primary),
              SizedBox(width: 6),
              Text(
                'Calendar Legend',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _LegendItem(
                color: Color(0xFFDBEAFE),
                borderColor: Color(0xFF3B82F6),
                textColor: Color(0xFF1D4ED8),
                label: 'Applied Leave',
                icon: Icons.schedule_rounded,
              ),
              _LegendItem(
                color: Color(0xFFDCFCE7),
                borderColor: Color(0xFF10B981),
                textColor: Color(0xFF15803D),
                label: 'Approved Leave',
                icon: Icons.check_circle_rounded,
              ),
              _LegendItem(
                color: Color(0xFFFEF3C7),
                borderColor: Color(0xFFF59E0B),
                textColor: Color(0xFF92400E),
                label: 'Public Holiday',
                icon: Icons.celebration_rounded,
              ),
              _LegendItem(
                color: Color(0xFFF3E8FF),
                borderColor: Color(0xFFA855F7),
                textColor: Color(0xFF6B21A8),
                label: 'Optional Holiday',
                icon: Icons.event_available_rounded,
              ),
              _LegendItem(
                color: Color(0xFFE0F2FE),
                borderColor: Color(0xFF0284C7),
                textColor: Color(0xFF0369A1),
                label: 'Official Travel',
                icon: Icons.flight_takeoff_rounded,
              ),
              _LegendItem(
                color: Color(0xFFFEF2F2),
                borderColor: Color(0xFFFEE2E2),
                textColor: Color(0xFFEF4444),
                label: 'Sunday / Off',
                icon: Icons.weekend_rounded,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedDayEvents(LeaveController controller, [List<TourModel>? tours]) {
    final day = _selectedDay!;
    final events = _getEventsForDay(day, controller.leaves, tours);
    final dateStr = DateFormat('EEEE, dd MMMM yyyy').format(day);

    if (events.isEmpty) {
      return GlassCard(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
        child: Center(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.08),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.event_available_outlined,
                  color: AppColors.primary,
                  size: 24,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                dateStr,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'No leaves, tours, or holidays recorded on this day',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(Icons.event_note_rounded, color: AppColors.primary, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        dateStr,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${events.length} ${events.length == 1 ? 'Event' : 'Events'}',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...events.map((e) {
            final isPublicHol = e.status.toUpperCase() == 'PUBLIC HOLIDAY' ||
                (e.status.toUpperCase() == 'HOLIDAY' && !e.leaveType.toUpperCase().contains('OPTIONAL'));
            final isOptionalHol = e.status.toUpperCase() == 'OPTIONAL HOLIDAY' ||
                e.leaveType.toUpperCase().contains('OPTIONAL');
            final isTour = e.leaveType.toUpperCase().contains('TOUR') ||
                e.leaveType.toUpperCase().contains('TRAVEL');
            final isApproved = e.status.toUpperCase() == 'APPROVED' ||
                e.status.toUpperCase() == 'POSTED';

            final Color accentColor = isPublicHol
                ? const Color(0xFFD97706)
                : (isOptionalHol
                    ? const Color(0xFF9333EA)
                    : (isTour
                        ? const Color(0xFF0284C7)
                        : (isApproved ? const Color(0xFF16A34A) : const Color(0xFF2563EB))));

            final IconData icon = isPublicHol
                ? Icons.celebration_rounded
                : (isOptionalHol
                    ? Icons.event_available_rounded
                    : (isTour ? Icons.flight_takeoff_rounded : Icons.event_note_rounded));

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: accentColor.withOpacity(0.35)),
                boxShadow: [
                  BoxShadow(
                    color: accentColor.withOpacity(0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: accentColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: accentColor, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          e.leaveType,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (e.reason != null && e.reason!.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            e.reason!,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12.5,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge(
                    status: (e.approvalStatus?.isNotEmpty == true)
                        ? e.approvalStatus!
                        : e.status,
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  DateTime? _parseFlexibleDate(dynamic dateVal) {
    if (dateVal == null) return null;
    final str = dateVal.toString().trim();
    if (str.isEmpty || str == 'null') return null;
    try {
      return DateTime.parse(str);
    } catch (_) {}
    try {
      final parts = str.split(RegExp(r'[-./]'));
      if (parts.length >= 3) {
        if (parts[0].length == 4) {
          return DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
        } else if (parts[2].length == 4) {
          return DateTime(int.parse(parts[2]), int.parse(parts[1]), int.parse(parts[0]));
        }
      }
    } catch (_) {}
    return null;
  }

  Color _getLeaveColor(String type, String status) {
    final upperType = type.toUpperCase();
    final upperStatus = status.toUpperCase();
    if (upperStatus == 'REJECTED') return AppColors.error;
    if (upperType.contains('CASUAL') || upperType.contains('CL')) return Colors.amber.shade700;
    if (upperType.contains('EARNED') || upperType.contains('EL')) return AppColors.primary;
    if (upperType.contains('HPL') || upperType.contains('HALF')) return Colors.purple.shade600;
    if (upperType.contains('OPTIONAL') || upperType.contains('OL')) return Colors.teal;
    if (upperType.contains('TOUR') || upperType.contains('TRAVEL')) return AppColors.officialTour;
    if (upperStatus == 'APPROVED' || upperStatus == 'POSTED') return AppColors.success;
    return AppColors.primary.withOpacity(0.7);
  }

  String _getLeaveBadgeCode(String type) {
    final upper = type.toUpperCase();
    if (upper.contains('CASUAL')) return 'CL';
    if (upper.contains('EARNED')) return 'EL';
    if (upper.contains('CHPL')) return 'CHPL';
    if (upper.contains('HPL')) return 'HPL';
    if (upper.contains('OPTIONAL')) return 'OL';
    if (upper.contains('SPECIAL')) return 'SL';
    if (upper.contains('TOUR')) return 'TR';
    return 'LV';
  }

  // ─── Team Calendar ────────────────────────────────────────────────
  Widget _buildTeamCalendar() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            children: [
              _buildTeamCalendarControls(),
              const SizedBox(height: 12),
              _buildTeamCalendarGrid(),
              const SizedBox(height: 12),
              _buildLegend(),
            ],
          ),
        ),
      ),
    );
  }

  List<String> _getWeekOptions(int year, int month) {
    final days = DateUtils.getDaysInMonth(year, month);
    final totalWeeks = (days / 7).ceil();
    return List.generate(totalWeeks, (i) {
      final start = i * 7 + 1;
      final end = ((i + 1) * 7 > days) ? days : (i + 1) * 7;
      return 'Week ${i + 1} ($start-$end)';
    });
  }

  Widget _buildTeamCalendarControls() {
    final currentYear = DateTime.now().year;
    final yearOptions = AppDateUtils.getDynamicYearStrings(preserveYear: _tempYear.toString());
    final weekOptions = _getWeekOptions(_tempYear, _tempMonth);
    final safeWeekIndex = (_tempWeek - 1).clamp(0, weekOptions.length - 1);
    final currentWeekStr = weekOptions[safeWeekIndex];

    return GlassCard(
      padding: const EdgeInsets.all(12),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _buildControlChip(
            label: 'View:', 
            value: _tempViewMode, 
            options: const ['Month', 'Week'],
            onSelect: (v) => setState(() => _tempViewMode = v),
          ),
          if (_tempViewMode == 'Week') ...[
            _buildControlChip(
              label: 'Week:',
              value: currentWeekStr,
              options: weekOptions,
              onSelect: (v) {
                final weekNum = int.tryParse(v.split(' ')[1]) ?? 1;
                setState(() => _tempWeek = weekNum);
              },
            ),
          ],
          _buildControlChip(
            label: 'Month:', 
            value: DateFormat('MMMM').format(DateTime(_tempYear, _tempMonth, 1)),
            options: List.generate(12, (i) => DateFormat('MMMM').format(DateTime(_tempYear, i + 1, 1))),
            onSelect: (v) {
              final monthIndex = DateFormat('MMMM').parse(v).month;
              setState(() => _tempMonth = monthIndex);
            },
          ),
          _buildControlChip(
            label: '', 
            value: yearOptions.contains(_tempYear.toString()) ? _tempYear.toString() : currentYear.toString(),
            options: yearOptions,
            onSelect: (v) => setState(() => _tempYear = int.parse(v)),
          ),
          InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: () {
              setState(() {
                _viewMode = _tempViewMode;
                _selectedWeek = _tempWeek;
                _focusedDay = DateTime(_tempYear, _tempMonth, 1);
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(6),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.25),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: const Text('Display', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlChip({
    required String label,
    required String value,
    required List<String> options,
    required void Function(String) onSelect,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label.isNotEmpty)
          Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
        if (label.isNotEmpty) const SizedBox(width: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.inputBg,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppColors.inputBorder),
          ),
          child: DropdownButton<String>(
            value: value,
            isDense: true,
            underline: const SizedBox(),
            dropdownColor: AppColors.cardBg,
            style: const TextStyle(color: AppColors.textPrimary, fontSize: 11),
            icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.textSecondary, size: 14),
            items: options.map((o) => DropdownMenuItem(value: o, child: Text(o))).toList(),
            onChanged: (v) => onSelect(v!),
          ),
        ),
      ],
    );
  }

  Widget _buildTeamCalendarGrid() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 600;
        final nameColWidth = isMobile ? 130.0 : 220.0;
        final daysInMonth = DateUtils.getDaysInMonth(_focusedDay.year, _focusedDay.month);
        final firstDay = DateTime(_focusedDay.year, _focusedDay.month, 1);

        int startDay = 1;
        int endDay = daysInMonth;
        if (_viewMode == 'Week') {
          startDay = ((_selectedWeek - 1) * 7 + 1).clamp(1, daysInMonth);
          endDay = (_selectedWeek * 7).clamp(1, daysInMonth);
        }

        final auth = context.read<AuthController>();
        final currentUser = auth.user;
        final cleanCurrentUserId = (currentUser?.employeeId ?? '').trim().replaceAll(RegExp('^0+'), '');

        final leaveController = context.watch<LeaveController>();
        final dbTeamCalendar = leaveController.teamCalendar;

        final List<Map<String, dynamic>> teamMembersWithLeaves = [];

        if (dbTeamCalendar.isNotEmpty) {
          for (var item in dbTeamCalendar) {
            final name = item['name']?.toString() ?? 'Unknown';
            final List<dynamic> leavesList = item['leaves'] ?? [];
            final Map<int, Map<String, String>> leaveDaysMap = {};

            for (var l in leavesList) {
              try {
                final start = _parseFlexibleDate(l['startDate']);
                final end = _parseFlexibleDate(l['endDate']);
                final type = l['leaveType']?.toString() ?? 'Earned leave';
                final status = l['status']?.toString() ?? 'Approved';
                final statusUpper = status.trim().toUpperCase();

                if (statusUpper == 'APPROVED' || statusUpper == 'POSTED') {
                  if (start != null && end != null) {
                    DateTime current = start;
                    while (current.isBefore(end) || current.isAtSameMomentAs(end)) {
                      if (current.year == _focusedDay.year && current.month == _focusedDay.month) {
                        leaveDaysMap[current.day] = {
                          'type': type,
                          'status': status,
                        };
                      }
                      current = current.add(const Duration(days: 1));
                    }
                  }
                }
              } catch (_) {}
            }

            teamMembersWithLeaves.add({
              'name': name,
              'leaveDaysMap': leaveDaysMap,
            });
          }
        } else {
          final List<String> teamList = cleanCurrentUserId.isEmpty
              ? []
              : ProfileController.rawEmployees
                  .where((emp) {
                    final ro = (emp['reportingOfficer']?.toString() ?? '').trim().replaceAll(RegExp('^0+'), '');
                    final ro1 = (emp['reportingOfficer1']?.toString() ?? '').trim().replaceAll(RegExp('^0+'), '');
                    return ro == cleanCurrentUserId || ro1 == cleanCurrentUserId;
                  })
                  .map((emp) => emp['name']?.toString() ?? 'Employee')
                  .toList();

          for (var name in teamList) {
            teamMembersWithLeaves.add({
              'name': name,
              'leaveDaysMap': <int, Map<String, String>>{},
            });
          }
        }

        return GlassCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: _viewMode == 'Week'
                    ? '${DateFormat('MMMM yyyy').format(_focusedDay)} Team Calendar - Week $_selectedWeek ($startDay-$endDay)'
                    : '${DateFormat('MMMM yyyy').format(_focusedDay)} Team Calendar',
                icon: Icons.people_outline_rounded,
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const ClampingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Date header row
                    _buildDateHeaderRow(startDay, endDay, firstDay, nameColWidth),
                    const Divider(height: 1, color: AppColors.cardBorder),
                    // Team member rows
                    if (teamMembersWithLeaves.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(20),
                        child: Text(
                          'No team members found',
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                        ),
                      )
                    else
                      ...teamMembersWithLeaves.asMap().entries.map((e) {
                        final name = e.value['name']?.toString() ?? '';
                        final leaveDaysMap = Map<int, Map<String, String>>.from(e.value['leaveDaysMap'] ?? {});
                        return _buildTeamMemberRow(name, leaveDaysMap, startDay, endDay, firstDay, e.key.isEven, nameColWidth);
                      }),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  bool _checkIsPublicHoliday(DateTime date, String dateKey) {
    try {
      final ctrl = context.read<HolidayController>();
      if (ctrl.isMandatoryHoliday(date)) return true;
    } catch (_) {}
    return _mandatoryHolidays.containsKey(dateKey);
  }

  bool _checkIsOptionalHoliday(DateTime date, String dateKey) {
    try {
      return context.read<HolidayController>().isOptionalHoliday(date);
    } catch (_) {}
    return false;
  }

  String _getHolidayTitle(DateTime date, String dateKey) {
    try {
      final name = context.read<HolidayController>().getHolidayName(date);
      if (name != null && name.isNotEmpty) return name;
    } catch (_) {}
    return _mandatoryHolidays[dateKey] ?? 'Holiday';
  }

  Widget _buildDateHeaderRow(int startDay, int endDay, DateTime firstDay, double nameColWidth) {
    final count = endDay - startDay + 1;
    final colWidth = _viewMode == 'Week' ? 44.0 : 32.0;

    return Container(
      color: AppColors.backgroundTertiary,
      child: Row(
        children: [
          // Name column
          Container(
            width: nameColWidth,
            padding: const EdgeInsets.all(8),
            child: const Text(
              'Name',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ),
          // Day columns
          ...List.generate(count, (i) {
            final day = startDay + i;
            final date = DateTime(firstDay.year, firstDay.month, day);
            final dateKey = DateFormat('yyyy-MM-dd').format(date);
            final isPubHol = _checkIsPublicHoliday(date, dateKey);
            final isOptHol = !isPubHol && _checkIsOptionalHoliday(date, dateKey);
            final isWeekend = date.weekday == DateTime.sunday;

            Color headerBg = Colors.transparent;
            Color textCol = isWeekend ? AppColors.error.withOpacity(0.7) : AppColors.textSecondary;
            Color numCol = isWeekend ? AppColors.error.withOpacity(0.7) : AppColors.textPrimary;
            String labelCode = DateFormat('E').format(date).substring(0, 3);
            FontWeight fontW = FontWeight.normal;

            if (isPubHol) {
              headerBg = const Color(0xFFFEF3C7);
              textCol = const Color(0xFFD97706);
              numCol = const Color(0xFF92400E);
              labelCode = 'PUB';
              fontW = FontWeight.bold;
            } else if (isOptHol) {
              headerBg = const Color(0xFFF3E8FF);
              textCol = const Color(0xFF9333EA);
              numCol = const Color(0xFF6B21A8);
              labelCode = 'OPT';
              fontW = FontWeight.bold;
            }

            return Container(
              width: colWidth,
              padding: const EdgeInsets.symmetric(vertical: 4),
              color: headerBg,
              child: Column(
                children: [
                  Text(
                    labelCode,
                    style: TextStyle(
                      color: textCol,
                      fontSize: 8,
                      fontWeight: fontW,
                    ),
                  ),
                  Text(
                    '$day',
                    style: TextStyle(
                      color: numCol,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildTeamMemberRow(String name, Map<int, Map<String, String>> leaveDaysMap, int startDay, int endDay, DateTime firstDay, bool isEven, double nameColWidth) {
    final count = endDay - startDay + 1;
    final colWidth = _viewMode == 'Week' ? 44.0 : 32.0;

    return Column(
      children: [
        Container(
          color: isEven ? AppColors.background.withOpacity(0.3) : Colors.transparent,
          child: Row(
            children: [
              // Name
              Container(
                width: nameColWidth,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                child: Text(
                  name,
                  style: const TextStyle(color: AppColors.textPrimary, fontSize: 11, fontWeight: FontWeight.w500),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              // Day cells
              ...List.generate(count, (i) {
                final day = startDay + i;
                final date = DateTime(firstDay.year, firstDay.month, day);
                final dateKey = DateFormat('yyyy-MM-dd').format(date);
                final isPubHol = _checkIsPublicHoliday(date, dateKey);
                final isOptHol = !isPubHol && _checkIsOptionalHoliday(date, dateKey);
                final isWeekend = date.weekday == DateTime.sunday;
                final leaveInfo = leaveDaysMap[day];

                if (isPubHol) {
                  final holName = _getHolidayTitle(date, dateKey);
                  return Tooltip(
                    message: '$holName (Public Holiday)',
                    child: Container(
                      width: colWidth,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7).withOpacity(0.7),
                        border: Border(
                          left: BorderSide(color: AppColors.cardBorder.withOpacity(0.3), width: 0.5),
                        ),
                      ),
                      child: Container(
                        width: 24,
                        height: 20,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF59E0B),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          'PUB',
                          style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  );
                }

                if (isOptHol) {
                  final holName = _getHolidayTitle(date, dateKey);
                  return Tooltip(
                    message: '$holName (Optional Holiday)',
                    child: Container(
                      width: colWidth,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3E8FF).withOpacity(0.7),
                        border: Border(
                          left: BorderSide(color: AppColors.cardBorder.withOpacity(0.3), width: 0.5),
                        ),
                      ),
                      child: Container(
                        width: 24,
                        height: 20,
                        decoration: BoxDecoration(
                          color: const Color(0xFFA855F7),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          'OPT',
                          style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  );
                }

                if (leaveInfo != null) {
                  final type = leaveInfo['type'] ?? 'Leave';
                  final status = leaveInfo['status'] ?? 'Approved';
                  final color = _getLeaveColor(type, status);
                  final badgeCode = _getLeaveBadgeCode(type);

                  return Tooltip(
                    message: '$name: $type ($status)',
                    child: Container(
                      width: colWidth,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        border: Border(
                          left: BorderSide(color: AppColors.cardBorder.withOpacity(0.3), width: 0.5),
                        ),
                      ),
                      child: Container(
                        width: 24,
                        height: 20,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          badgeCode,
                          style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  );
                }

                return Container(
                  width: colWidth,
                  height: 32,
                  decoration: BoxDecoration(
                    color: isWeekend ? AppColors.textHint.withOpacity(0.12) : Colors.transparent,
                    border: Border(
                      left: BorderSide(color: AppColors.cardBorder.withOpacity(0.3), width: 0.5),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        const Divider(height: 1, color: AppColors.cardBorder),
      ],
    );
  }
}

class _SubTab extends StatelessWidget {
  final String label;
  final int index;
  final TabController controller;

  const _SubTab({
    required this.label,
    required this.index,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final isSelected = controller.index == index;
        return GestureDetector(
          onTap: () => controller.animateTo(index),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.primary : Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isSelected ? AppColors.primary : AppColors.cardBorder,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: AppColors.primary.withOpacity(0.2),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : AppColors.textSecondary,
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final Color borderColor;
  final Color textColor;
  final String label;
  final IconData icon;

  const _LegendItem({
    required this.color,
    required this.borderColor,
    required this.textColor,
    required this.label,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: textColor),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
