// lib/modules/leave/screen/leave_apply_screen.dart
// Matches SAP Leave Applied form: Type of Leave + General Data

import 'package:employee_management/modules/profile/controller/profile_controller.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../utils/app_colors.dart';
import '../../../widgets/app_widgets.dart';
import '../../auth/controller/auth_controller.dart';
import '../../leave/controller/leave_controller.dart';
import '../../../model/leave_model.dart';
import '../../../services/sms_direct_service.dart';

class LeaveApplyScreen extends StatefulWidget {
  const LeaveApplyScreen({super.key});

  @override
  State<LeaveApplyScreen> createState() => _LeaveApplyScreenState();
}

class _LeaveApplyScreenState extends State<LeaveApplyScreen> {
  final _formKey = GlobalKey<FormState>();

  // Form values
  String _selectedLeaveType = 'Earned leave';
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now();
  String _beginTime = '00:00';
  String _endTime = '00:00';
  String _duration = 'Full-Day';
  String _processor = '-';
  String _processor1 = '-';
  final _noteController = TextEditingController();
  bool _isSubmitting = false;
  bool _isSubmitted = false;
  bool _showOverview = false;

  final List<String> _leaveTypes = [
    'Earned leave',
    'Casual Leave',
    'HPL',
    'CHPL',
    'Medical Leave - App.',
    'Study leave',
    'Maternity Leave',
    'LWP',
    'Authorised LWP (Sick)',
    'Special leave',
    'Optional Leave',
    'Special Sick Payment 100',
    'Transit Leave',
    'C-off',
    'Spl Sick 100',
    'Spl Sick 50%',
    'Spl Sick 25%',
    'Late Coming - CL',
    'Late Coming - EL',
    'Vocational Training',
    'Nursing Attendance',
    'Medical Leave GT/MT/NT',
    'Half Day LWP',
    'Paternity Leave',
    'Injured On Duty',
    'Sports Injury',
    'Casual Leave GT/MT/NT',
    'Suspension Absence (50%)',
    'Suspension Absence (75%)',
    'Suspension Absence (100%)',
    'Casual Leave - Consultant',
    'Optional Leave - Consult',
    'Authorised LWP',
  ];

  final List<String> _durations = ['Full-Day', 'Half-Day'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthController>();
      final u = auth.user;

      String processor = '-';
      String processor1 = '-';

      String resolveOfficerName(String? id, String? name) {
        final cleanName = (name ?? '').trim();
        if (cleanName.isNotEmpty && cleanName != '0' && cleanName.toLowerCase() != 'n/a' && !RegExp(r'^\d+$').hasMatch(cleanName)) {
          return cleanName;
        }
        final cleanId = (id ?? '').trim().replaceAll(RegExp('^0+'), '');
        if (cleanId.isEmpty || cleanId == '0' || cleanId == 'N/A') return '-';
        final match = ProfileController.rawEmployees.firstWhere(
          (e) => e['empNo'] == cleanId,
          orElse: () => <String, dynamic>{},
        );
        if (match.isNotEmpty && match['name'] != null && match['name'].toString().isNotEmpty) {
          return match['name'].toString();
        }
        return cleanId;
      }

      if (u != null) {
        processor = resolveOfficerName(u.reportingOfficer, u.reportingOfficerName);
        processor1 = resolveOfficerName(u.reportingOfficer1, u.reportingOfficer1Name);
      }

      setState(() {
        _processor = processor;
        _processor1 = processor1;
      });
    });
  }

  static const Map<String, Map<String, List<String>>> _disallowedConsecutiveLeaveMatrix = {
    'PR Worker': {
      'NA': ['CL', 'SPL', 'OPL', 'VTD', 'HPL', 'CHPL', 'C-OFF', 'MATERNITY', 'TRANSIT'],
      'CL': ['OPL', 'SPL', 'NA', 'VTD', 'C-OFF', 'MATERNITY', 'TRANSIT'],
      'EL': ['HPL', 'SPL', 'CHPL', 'NA', 'VTD', 'C-OFF', 'MATERNITY', 'TRANSIT'],
      'CHPL': ['HPL', 'EL', 'SPL', 'NA', 'VTD', 'C-OFF', 'MATERNITY', 'TRANSIT'],
      'HPL': ['CHPL', 'EL', 'SPL', 'NA', 'VTD', 'C-OFF', 'MATERNITY', 'TRANSIT'],
      'VTD': ['CL', 'NA', 'SPL', 'EL', 'CHPL', 'HPL', 'C-OFF', 'MATERNITY', 'TRANSIT'],
      'OPL': ['CL', 'NA', 'SPL', 'C-OFF', 'MATERNITY', 'TRANSIT'],
      'SPL': ['NA', 'VTD', 'EL', 'CHPL', 'HPL', 'OPL', 'C-OFF', 'MATERNITY', 'TRANSIT'],
    },
    'Executive': {
      'CL': ['OPL', 'SPL', 'C-OFF', 'MATERNITY', 'TRANSIT'],
      'EL': ['HPL', 'CHPL', 'SPL', 'C-OFF', 'MATERNITY', 'TRANSIT'],
      'CHPL': ['HPL', 'EL', 'SPL', 'C-OFF', 'MATERNITY', 'TRANSIT'],
      'HPL': ['CHPL', 'EL', 'SPL', 'C-OFF', 'MATERNITY', 'TRANSIT'],
      'OPL': ['CL', 'SPL', 'C-OFF', 'MATERNITY', 'TRANSIT'],
      'SPL': ['EL', 'CHPL', 'HPL', 'C-OFF', 'MATERNITY', 'TRANSIT'],
    },
    'Non Executive': {
      'CL': ['OPL', 'SPL', 'C-OFF', 'MATERNITY'],
      'EL': ['HPL', 'CHPL', 'SPL', 'C-OFF', 'MATERNITY'],
      'CHPL': ['HPL', 'EL', 'SPL', 'C-OFF', 'MATERNITY'],
      'HPL': ['CHPL', 'EL', 'SPL', 'C-OFF', 'MATERNITY'],
      'OPL': ['CL', 'C-OFF', 'SPL', 'MATERNITY'],
      'SPL': ['EL', 'CHPL', 'HPL', 'C-OFF', 'MATERNITY'],
    },
  };

  static const List<String> _publicClosedHolidays = [
    '2025-01-26', '2025-03-14', '2025-04-14', '2025-08-15', '2025-08-24', '2025-10-02', '2025-10-20', '2025-10-21',
    '2026-01-26', '2026-03-03', '2026-04-14', '2026-08-15', '2026-09-12', '2026-10-02', '2026-11-08', '2026-11-09'
  ];

  bool _areConsecutiveDates(DateTime d1, DateTime d2) {
    // d1 is earlier end date, d2 is later start date
    final diffDays = d2.difference(d1).inDays;
    if (diffDays <= 0) return false;
    if (diffDays == 1) return true;

    DateTime cur = d1.add(const Duration(days: 1));
    while (cur.isBefore(d2)) {
      final isWeekend = cur.weekday == DateTime.saturday || cur.weekday == DateTime.sunday;
      final dateStr = DateFormat('yyyy-MM-dd').format(cur);
      final isHoliday = _publicClosedHolidays.contains(dateStr);
      if (!isWeekend && !isHoliday) {
        return false;
      }
      cur = cur.add(const Duration(days: 1));
    }
    return true;
  }

  String _getEmployeeAppointmentCategory() {
    final auth = context.read<ProfileController>();
    final prof = context.read<ProfileController>();
    final user = auth.employee;
    final emp = prof.employee;

    final appt = '${user?.appointmentType ?? ''} ${emp?.appointmentType ?? ''}'.toLowerCase();
    final grp = '${user?.employeeGroup ?? ''} ${emp?.employeeGroup ?? ''}'.toLowerCase();
    final subgrp = '${user?.employeeSubgroup ?? ''} ${emp?.employeeSubgroup ?? ''}'.toLowerCase();
    final grade = '${user?.presentGrade ?? ''} ${emp?.presentGrade ?? ''}'.toLowerCase();
    final desig = '${user?.designation ?? ''} ${emp?.designation ?? ''}'.toLowerCase();

    final combined = '$appt $grp $subgrp $grade $desig';

    if (combined.contains('pr worker') || combined.contains('pr_worker') || combined.contains('piece rate') || combined.contains('pr ') || combined.startsWith('pr')) {
      return 'PR Worker';
    }
    if (combined.contains('non executive') || combined.contains('non-executive') || combined.contains('non_executive') || combined.contains('non exec') || combined.contains('non-exec') || combined.contains('workman') || combined.contains('worker') || combined.contains('staff')) {
      return 'Non Executive';
    }
    if (combined.contains('executive') || combined.contains('exec') || combined.contains('officer') || combined.contains('manager') || combined.contains('engineer') || combined.contains('director') || combined.contains('management')) {
      return 'Executive';
    }

    if (appt.contains('pr')) return 'PR Worker';
    if (appt.contains('non')) return 'Non Executive';
    return 'Executive';
  }

  String _normalizeLeaveCode(String nameOrCode) {
    final s = nameOrCode.trim().toLowerCase();
    if (s == '1001' || s.contains('casual leave') || s == 'cl') return 'CL';
    if (s == '1000' || s.contains('earned leave') || s == 'el') return 'EL';
    if (s == '1002' || s == 'hpl' || s.contains('half pay') || s.contains('hpl')) return 'HPL';
    if (s == '1003' || s == 'chpl' || s.contains('commuted half pay') || s.contains('chpl')) return 'CHPL';
    if (s == '1010' || s.contains('optional leave') || s == 'opl' || s.contains('optional')) return 'OPL';
    if (s == '1009' || s.contains('special leave') || s == 'spl') return 'SPL';
    if (s == '1020' || s.contains('nursing attendance') || s == 'na') return 'NA';
    if (s == '1019' || s.contains('vocational training') || s == 'vtd') return 'VTD';
    if (s == '1013' || s.contains('c-off') || s.contains('compensatory')) return 'C-OFF';
    if (s == '1006' || s.contains('maternity')) return 'MATERNITY';
    if (s == '1012' || s.contains('transit')) return 'TRANSIT';
    return s.toUpperCase();
  }

  bool _isCombinationDisallowed(String category, String firstCode, String secondCode) {
    if (firstCode == secondCode) return false;
    final catRules = _disallowedConsecutiveLeaveMatrix[category] ?? _disallowedConsecutiveLeaveMatrix['Executive']!;
    final allowedList = catRules[firstCode];
    if (allowedList != null) {
      return !allowedList.contains(secondCode);
    }
    final allowedReverse = catRules[secondCode];
    if (allowedReverse != null && !allowedReverse.contains(firstCode)) {
      return true;
    }
    return false;
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTypeOfLeaveSection(),
            const SizedBox(height: 16),
            _buildGeneralDataSection(),
            const SizedBox(height: 16),
            _buildOverviewSection(),
            const SizedBox(height: 20),
            _buildActionButtons(),
          ],
        ),
      ),
    );
  }

  // ─── Type of Leave ────────────────────────────────────────────────
  Widget _buildTypeOfLeaveSection() {
    return GlassCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Type of Leave',
            icon: Icons.category_outlined,
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Leave Type Dropdown
                _buildFormRow(
                  label: 'Type of Leave',
                  isRequired: true,
                  child: DropdownButtonFormField<String>(
                    value: _selectedLeaveType,
                    isExpanded: true,
                    menuMaxHeight: 320,
                    dropdownColor: AppColors.cardBg,
                    decoration: InputDecoration(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      filled: true,
                      fillColor: AppColors.inputBg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: AppColors.cardBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: AppColors.cardBorder),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                      ),
                    ),
                    style: const TextStyle(color: AppColors.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w500),
                    icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textSecondary),
                    items: _leaveTypes
                        .map((type) => DropdownMenuItem(
                              value: type,
                              child: Text(
                                type,
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setState(() {
                          _selectedLeaveType = v;
                          if (!v.toLowerCase().contains('casual leave')) {
                            _duration = 'Full-Day';
                          }
                        });
                      }
                    },
                  ),
                ),
                const SizedBox(height: 12),
                // Description
                _buildFormRow(
                  label: 'Description',
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.inputBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Text(
                      _selectedLeaveType,
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 13.5, fontWeight: FontWeight.w500),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── General Data ─────────────────────────────────────────────────
  Widget _buildGeneralDataSection() {
    final bool isCasualLeave = _selectedLeaveType.toLowerCase().contains('casual leave');
    final bool isSameDay = _startDate.year == _endDate.year && _startDate.month == _endDate.month && _startDate.day == _endDate.day;
    final bool showHalfDayOption = isCasualLeave && isSameDay;

    return GlassCard(
      padding: EdgeInsets.zero,
      child: Column(
      
        crossAxisAlignment: CrossAxisAlignment.start,
        
        children: [
          SectionHeader(
            title: 'General Data',
            icon: Icons.info_outline_rounded,
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Start Date
                _buildFormRow(
                  label: 'Start Date',
                  isRequired: true,
                  child: GestureDetector(
                    onTap: () => _pickDate(true),
                    child: _DateField(
                      value: DateFormat('dd-MM-yyyy').format(_startDate),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // End Date
                _buildFormRow(
                  label: 'End Date',
                  isRequired: true,
                  child: GestureDetector(
                    onTap: () => _pickDate(false),
                    child: _DateField(
                      value: DateFormat('dd-MM-yyyy').format(_endDate),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Leave Duration (Half-Day available only for single-day Casual Leave)
                _buildFormRow(
                  label: 'Leave Duration',
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: showHalfDayOption
                        ? Wrap(
                            alignment: WrapAlignment.start,
                            spacing: 8,
                            runSpacing: 8,
                            children: _durations.map((d) {
                              final isSelected = d == _duration;
                              return GestureDetector(
                                onTap: () => setState(() => _duration = d),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: isSelected ? AppColors.primary : AppColors.inputBg,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: isSelected ? AppColors.primary : AppColors.inputBorder,
                                    ),
                                  ),
                                  child: Text(
                                    d,
                                    style: TextStyle(
                                      color: isSelected ? Colors.white : AppColors.textSecondary,
                                      fontSize: 12,
                                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          )
                        : Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: AppColors.inputBg,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.cardBorder),
                            ),
                            child: const Text(
                              'Full-Day',
                              style: TextStyle(color: AppColors.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w500),
                            ),
                          ),
                  ),
                ),
                // Time selection (shown AFTER Leave Duration column for Half-Day Casual Leave only on single date)
                if (showHalfDayOption && _duration == 'Half-Day') ...[
                  const SizedBox(height: 12),
                  _buildFormRow(
                    label: 'Begin Time',
                    child: _TimeField(
                      value: _beginTime,
                      onTap: () => _pickTime(true),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildFormRow(
                    label: 'End Time',
                    child: _TimeField(
                      value: _endTime,
                      onTap: () => _pickTime(false),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                // Processor
                _buildFormRow(
                  label: 'Processor',
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.inputBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.inputBorder),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            _processor,
                            style: const TextStyle(color: AppColors.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w500),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.person_outline_rounded, color: AppColors.textSecondary, size: 18),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Processor 1
                _buildFormRow(
                  label: 'Processor 1',
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.inputBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.inputBorder),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            _processor1,
                            style: const TextStyle(color: AppColors.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w500),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.person_outline_rounded, color: AppColors.textSecondary, size: 18),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // New Note
                _buildFormRow(
                  label: 'New Note',
                  child: TextFormField(
                    controller: _noteController,
                    maxLines: 4,
                    style: const TextStyle(color: AppColors.textPrimary, fontSize: 13.5),
                    decoration: InputDecoration(
                      hintText: 'Enter reason or remarks...',
                      hintStyle: const TextStyle(color: AppColors.textHint, fontSize: 13),
                      contentPadding: const EdgeInsets.all(12),
                      filled: true,
                      fillColor: AppColors.inputBg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: AppColors.cardBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: AppColors.cardBorder),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormRow({
    required String label,
    required Widget child,
    bool isRequired = false,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 600;

        final labelWidget = RichText(
          textAlign: isMobile ? TextAlign.start : TextAlign.right,
          text: TextSpan(
            children: [
              if (isRequired)
                const TextSpan(
                  text: '* ',
                  style: TextStyle(
                    color: AppColors.error,
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              TextSpan(
                text: label,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );

        if (isMobile) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              labelWidget,
              const SizedBox(height: 6),
              child,
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 130,
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: labelWidget,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(child: child),
          ],
        );
      },
    );
  }

  Future<void> _pickDate(bool isStart) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart ? _startDate : _endDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(DateTime.now().year + 10),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppColors.primary,
            onPrimary: Colors.white,
            surface: AppColors.cardBg,
            onSurface: AppColors.textPrimary,
          ),
        ),
        child: child ?? const SizedBox(),
      ),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
          if (_endDate.isBefore(picked)) _endDate = picked;
        } else {
          _endDate = picked;
        }
        final isSameDay = _startDate.year == _endDate.year && _startDate.month == _endDate.month && _startDate.day == _endDate.day;
        if (!isSameDay) {
          _duration = 'Full-Day';
        }
      });
    }
  }

  Future<void> _pickTime(bool isBegin) async {
    final current = isBegin ? _beginTime : _endTime;
    final parts = current.split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.parse(parts[0]),
        minute: int.parse(parts[1]),
      ),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppColors.primary,
            onPrimary: Colors.white,
            surface: AppColors.cardBg,
            onSurface: AppColors.textPrimary,
          ),
        ),
        child: child ?? const SizedBox(),
      ),
    );
    if (picked != null) {
      final formatted = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      setState(() {
        if (isBegin) {
          _beginTime = formatted;
        } else {
          _endTime = formatted;
        }
      });
    }
  }

  Widget _buildOverviewSection() {
    if (!_showOverview) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary, width: 1.5),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () {
                  setState(() {
                    _showOverview = true;
                  });
                },
                icon: const Icon(Icons.visibility_rounded, size: 20),
                label: const Text(
                  'View Application',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () => _checkConflicts(showSuccessDialog: true),
                icon: const Icon(Icons.fact_check_outlined, size: 20),
                label: const Text(
                  'Check',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final daysCount = _endDate.difference(_startDate).inDays + 1;
    final isCasualLeave = _selectedLeaveType.toLowerCase().contains('casual leave');

    return GlassCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: SectionHeader(
                  title: 'Application Overview',
                  icon: Icons.assignment_outlined,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _showOverview = false;
                    });
                  },
                  icon: const Icon(Icons.visibility_off_rounded, size: 18, color: AppColors.textSecondary),
                  label: const Text('Hide', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildOverviewRow('Leave Type', _selectedLeaveType),
                const SizedBox(height: 6),
                _buildOverviewRow(
                  'Date Range',
                  '${DateFormat('dd-MM-yyyy').format(_startDate)} to ${DateFormat('dd-MM-yyyy').format(_endDate)} ($daysCount Day${daysCount > 1 ? 's' : ''})',
                ),
                const SizedBox(height: 6),
                _buildOverviewRow('Duration', _duration),
                if (isCasualLeave && _duration == 'Half-Day') ...[
                  const SizedBox(height: 6),
                  _buildOverviewRow('Timing', '$_beginTime to $_endTime'),
                ],
                const SizedBox(height: 6),
                _buildOverviewRow('Processing Officer (L1)', _processor),
                if (_processor1 != '-') ...[
                  const SizedBox(height: 6),
                  _buildOverviewRow('Processing Officer (L2)', _processor1),
                ],
                const SizedBox(height: 6),
                _buildOverviewRow(
                  'Reason / Note',
                  _noteController.text.trim().isNotEmpty ? _noteController.text.trim() : 'N/A',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 150,
          child: Text(
            '$label:',
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(color: AppColors.textPrimary, fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        Consumer<LeaveController>(
          builder: (context, controller, _) {
            return PrimaryButton(
              label: _isSubmitted ? 'Leave Request Submitted' : 'Submit Leave Request',
              icon: _isSubmitted ? Icons.check_circle_outline_rounded : Icons.send_rounded,
              isLoading: _isSubmitting,
              onPressed: (_isSubmitting || _isSubmitted) ? null : _submit,
            );
          },
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton.icon(
            onPressed: _resetForm,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Reset Form'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
              side: const BorderSide(color: AppColors.cardBorder),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  bool _checkConflicts({bool showSuccessDialog = true}) {
    final leaveCtrl = context.read<LeaveController>();

    // Duplicate check: Check if user has already applied for leave on the selected date(s)
    final startCal = DateTime(_startDate.year, _startDate.month, _startDate.day);
    final endCal = DateTime(_endDate.year, _endDate.month, _endDate.day, 23, 59, 59);

    final duplicateLeave = leaveCtrl.leaves.where((l) {
      final statusUpper = l.status.trim().toUpperCase();
      if (statusUpper == 'WITHDRAWN' || statusUpper == 'DELETED' || statusUpper == 'REJECTED') {
        return false;
      }
      final lStart = DateTime(l.startDate.year, l.startDate.month, l.startDate.day);
      final lEnd = DateTime(l.endDate.year, l.endDate.month, l.endDate.day, 23, 59, 59);
      return !(endCal.isBefore(lStart) || startCal.isAfter(lEnd));
    }).toList();

    if (duplicateLeave.isNotEmpty) {
      final dup = duplicateLeave.first;
      final dupStart = DateFormat('dd-MM-yyyy').format(dup.startDate);
      final dupEnd = DateFormat('dd-MM-yyyy').format(dup.endDate);
      AppPopupDialog.show(
        context: context,
        type: PopupType.error,
        title: 'Duplicate Application',
        message: 'A leave application already exists for the selected date(s). Overlapping leave applications are strictly restricted.',
        customContent: LeaveConflictPopupContent(
          leaveType: _selectedLeaveType,
          existingLeaveType: dup.leaveType,
          dateRange: '$dupStart to $dupEnd',
          status: dup.status,
        ),
        primaryButtonText: 'Understood',
      );
      return false;
    }

    // Appointment Type / Category Consecutive Leave Combination Check
    final category = _getEmployeeAppointmentCategory();
    final newLeaveCode = _normalizeLeaveCode(_selectedLeaveType);

    final consecutiveConflict = leaveCtrl.leaves.where((l) {
      final statusUpper = l.status.trim().toUpperCase();
      if (statusUpper == 'WITHDRAWN' || statusUpper == 'DELETED' || statusUpper == 'REJECTED') {
        return false;
      }
      final lStart = DateTime(l.startDate.year, l.startDate.month, l.startDate.day);
      final lEnd = DateTime(l.endDate.year, l.endDate.month, l.endDate.day);

      // Check if dates are consecutive across weekends/holidays in either direction
      final bool isAfterExisting = _areConsecutiveDates(lEnd, startCal);
      final bool isBeforeExisting = _areConsecutiveDates(endCal, lStart);

      if (!isAfterExisting && !isBeforeExisting) return false;

      final existLeaveCode = _normalizeLeaveCode(l.leaveType);
      if (isAfterExisting) {
        return _isCombinationDisallowed(category, existLeaveCode, newLeaveCode);
      } else {
        return _isCombinationDisallowed(category, newLeaveCode, existLeaveCode);
      }
    }).toList();

    if (consecutiveConflict.isNotEmpty) {
      final conflict = consecutiveConflict.first;
      final conflictStart = DateFormat('dd-MM-yyyy').format(conflict.startDate);
      final conflictEnd = DateFormat('dd-MM-yyyy').format(conflict.endDate);
      AppPopupDialog.show(
        context: context,
        type: PopupType.warning,
        title: 'Disallowed Combination',
        message: 'As per MOIL leave policy for $category employees, continuous combination of $_selectedLeaveType with ${conflict.leaveType} is not permitted.',
        customContent: LeaveConflictPopupContent(
          leaveType: _selectedLeaveType,
          existingLeaveType: conflict.leaveType,
          dateRange: '$conflictStart to $conflictEnd',
          status: conflict.status,
          ruleCategory: category,
        ),
        primaryButtonText: 'Understood',
      );
      return false;
    }

    if (showSuccessDialog) {
      AppPopupDialog.showSuccess(
        context: context,
        title: 'Validation Passed',
        message: 'No conflicts detected for the selected dates and leave type. You can proceed to submit your application.',
        buttonText: 'Proceed',
      );
    }

    return true;
  }

  Future<void> _submit() async {
    if (_isSubmitting || _isSubmitted) return;
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthController>();
    final ro = auth.user?.reportingOfficer?.trim();
    final ro1 = auth.user?.reportingOfficer1?.trim();
    final hasRo = ro != null && ro.isNotEmpty && ro != '0' && ro != 'N/A';
    final hasRo1 = ro1 != null && ro1.isNotEmpty && ro1 != '0' && ro1 != 'N/A';

    if (!hasRo && !hasRo1) {
      AppPopupDialog.showError(
        context: context,
        title: 'Missing Reporting Officer',
        message: 'No active Reporting Officer is configured for your account. Please connect with the Head Office HR Department to configure your reporting authority before applying for leave.',
        buttonText: 'OK',
      );
      return;
    }

    // Run conflict validation
    if (!_checkConflicts(showSuccessDialog: false)) return;

    final leaveCtrl = context.read<LeaveController>();

    setState(() => _isSubmitting = true);

    final request = LeaveApplicationRequest(
      employeeId: auth.user?.employeeId ?? '',
      leaveType: _selectedLeaveType,
      startDate: _startDate,
      endDate: _endDate,
      beginTime: _beginTime,
      endTime: _endTime,
      duration: _duration,
      processor: _processor,
      note: _noteController.text.isNotEmpty ? _noteController.text : null,
    );

    final emp = context.read<ProfileController>().employee;
    final empName = emp?.name ?? 'Mr. Employee';
    final empMobile = emp?.mobileNumber;

    final success = await leaveCtrl.applyLeave(request);

    if (success) {
      final lType = _selectedLeaveType;
      final sDate = DateFormat('dd.MM.yyyy').format(_startDate);
      final eDate = DateFormat('dd.MM.yyyy').format(_endDate);
      SmsDirectService.sendLeaveAppliedSms(
        applicantName: empName,
        leaveType: lType,
        startDate: sDate,
        endDate: eDate,
        mobileNumber: empMobile,
      );
    }

    setState(() {
      _isSubmitting = false;
      if (success) {
        _isSubmitted = true;
      }
    });

    if (mounted) {
      if (success) {
        final sDateStr = DateFormat('dd-MM-yyyy').format(_startDate);
        final eDateStr = DateFormat('dd-MM-yyyy').format(_endDate);
        final noteText = _noteController.text.trim();
        AppPopupDialog.show(
          context: context,
          type: PopupType.success,
          title: 'Application Submitted!',
          message: 'Your leave application has been recorded and submitted to your reporting officer.',
          customContent: LeaveSubmissionSuccessPopupContent(
            leaveType: _selectedLeaveType,
            startDate: sDateStr,
            endDate: eDateStr,
            duration: _duration,
            processor: _processor,
            note: noteText.isNotEmpty ? noteText : null,
          ),
          primaryButtonText: 'Done',
          onPrimaryPressed: () {
            Navigator.of(context).pop();
            _resetForm();
          },
          secondaryButtonText: 'Apply Another',
          onSecondaryPressed: () {
            Navigator.of(context).pop();
            _resetForm();
          },
        );
      } else {
        final errorMsg = leaveCtrl.lastError;
        AppPopupDialog.showError(
          context: context,
          title: 'Submission Failed',
          message: (errorMsg != null && errorMsg.isNotEmpty)
              ? errorMsg
              : 'Failed to submit leave request. Please check your connectivity and try again.',
          buttonText: 'OK',
        );
      }
    }
  }

  void _resetForm() {
    setState(() {
      _selectedLeaveType = 'Earned leave';
      _startDate = DateTime.now();
      _endDate = DateTime.now();
      _beginTime = '00:00';
      _endTime = '00:00';
      _duration = 'Full-Day';
      _noteController.clear();
      _showOverview = false;
      _isSubmitted = false;
    });
  }
}

// ─── Helper Widgets ───────────────────────────────────────────────
class _DateField extends StatelessWidget {
  final String value;
  const _DateField({required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.inputBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(value, style: const TextStyle(color: AppColors.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w500)),
          const Icon(Icons.calendar_today_outlined, color: AppColors.primary, size: 18),
        ],
      ),
    );
  }
}

class _TimeField extends StatelessWidget {
  final String value;
  final VoidCallback onTap;
  const _TimeField({required this.value, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.inputBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(value, style: const TextStyle(color: AppColors.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w500)),
            const Icon(Icons.access_time_rounded, color: AppColors.primary, size: 18),
          ],
        ),
      ),
    );
  }
}
