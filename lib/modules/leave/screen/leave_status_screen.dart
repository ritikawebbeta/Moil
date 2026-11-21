// lib/modules/leave/screen/leave_status_screen.dart
// Matches SAP Leave Status layout: Leave Data Overview + Time Accounts Overview

import 'package:employee_management/model/employee_model.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/app_date_utils.dart';
import '../../../widgets/app_widgets.dart';
import '../../bottom_nav_bar/controller/bottom_nav_bar_controller.dart';
import '../controller/leave_controller.dart';
import '../../../model/leave_model.dart';
import '../../profile/controller/profile_controller.dart';
import '../../auth/controller/auth_controller.dart';

class LeaveStatusScreen extends StatefulWidget {
  const LeaveStatusScreen({super.key});

  @override
  State<LeaveStatusScreen> createState() => _LeaveStatusScreenState();
}

class _LeaveStatusScreenState extends State<LeaveStatusScreen> {
  DateTime? _tempShowFrom;
  String? _tempTimeAccount;
  DateTime? _tempTimeAccountShowFrom;
  int _leaveCurrentPage = 1;

  final ScrollController _leaveTableScrollController = ScrollController();
  final ScrollController _timeAccountScrollController = ScrollController();

  bool _isDisplayingLeaves = false;
  bool _isDisplayingTimeAccounts = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthController>();
      final empId = auth.user?.employeeId ?? '';
      if (empId.isNotEmpty) {
        context.read<LeaveController>().fetchLeaves(empId);
        context.read<LeaveController>().fetchBalances(empId);
      }
      final profileCtrl = context.read<ProfileController>();
      if (ProfileController.rawEmployees.isEmpty) {
        profileCtrl.fetchAllEmployees();
      }
    });
  }

  @override
  void dispose() {
    _leaveTableScrollController.dispose();
    _timeAccountScrollController.dispose();
    super.dispose();
  }

  String _getEmployeeName(String empId) {
    final cleanId = empId.split(' ').first.replaceAll('(', '').replaceAll(')', '').trim().replaceAll(RegExp('^0+'), '');
    final auth = context.read<AuthController>();
    final cleanUserEmpId = (auth.user?.employeeId ?? '').trim().replaceAll(RegExp('^0+'), '');
    if (auth.user != null && (cleanUserEmpId == cleanId || auth.user!.employeeId == empId)) {
      return auth.user!.name;
    }
    final match = ProfileController.rawEmployees.firstWhere(
      (e) => (e['empNo']?.toString().replaceAll(RegExp('^0+'), '') == cleanId),
      orElse: () => <String, dynamic>{},
    );
    if (match.isNotEmpty && match['name'] != null && match['name'].toString().isNotEmpty) {
      return match['name'].toString();
    }
    return cleanId.isNotEmpty ? 'Employee $cleanId' : 'Employee';
  }

  String _getAbsentDays(LeaveModel leave) {
    if (leave.used != null && leave.used!.isNotEmpty && leave.used != 'N/A') {
      return leave.used!;
    }
    if (leave.duration.isNotEmpty) {
      return leave.duration;
    }
    final days = leave.endDate.difference(leave.startDate).inDays + 1;
    return '$days Day(s)';
  }

  Map<String, String> _getProcessorNames(LeaveModel leave) {
    String p = (leave.processor ?? '').trim();
    String p1 = (leave.processor1 ?? '').trim();

    String resolveName(String val) {
      if (val.isEmpty || val == '-' || val == '0' || val == '00000000' || val.toLowerCase() == 'n/a' || val.toLowerCase() == 'null') {
        return '-';
      }
      String cleanVal = val.trim();
      if (cleanVal.contains('(') && cleanVal.contains(')')) {
        final namePart = cleanVal.split('(').first.trim();
        if (namePart.isNotEmpty && !RegExp(r'^\d+$').hasMatch(namePart)) {
          return namePart;
        }
      }

      final cleanId = cleanVal.replaceAll(RegExp('^0+'), '').replaceAll('(', '').replaceAll(')', '').trim();

      // Look up in ProfileController.rawEmployees
      if (ProfileController.rawEmployees.isNotEmpty) {
        final match = ProfileController.rawEmployees.firstWhere(
          (e) => (e['empNo']?.toString().replaceAll(RegExp('^0+'), '') == cleanId),
          orElse: () => <String, dynamic>{},
        );
        if (match.isNotEmpty && match['name'] != null && match['name'].toString().trim().isNotEmpty) {
          final n = match['name'].toString().trim();
          if (n.isNotEmpty && n != '0' && n.toLowerCase() != 'null' && n.toLowerCase() != 'n/a') {
            return n;
          }
        }
      }

      // Look up in ProfileController.employees
      try {
        final profileCtrl = context.read<ProfileController>();
        final empMatch = profileCtrl.employees.firstWhere(
          (e) => e.employeeId.replaceAll(RegExp('^0+'), '') == cleanId,
          orElse: () => const EmployeeModel(
            id: '', name: '', fatherSpouseName: '', designation: '', department: '',
            presentGrade: '', dateOfBirth: '', joinDate: '', lastPromotionDate: '',
            appointmentType: '', category: '', bloodGroup: '', gender: '', maritalStatus: '',
            employeeId: '', basicSalary: '', presentPlaceOfPosting: '', presentPostingDate: '',
            retirementDate: '', mobileNumber: '', email: '', uanNo: '', panNo: '', aadhaarNo: '',
            pranNo: '', pfNo: '', pensionNo: '', reportingOfficer: '', reportingOfficer1: '',
            reportingOfficerName: '', reportingOfficer1Name: '', address: '', emergencyContact: '',
            nominees: [], serviceHistory: [], familyMembers: [], permanentAddress: '',
            temporaryAddress: '', emergencyAddress: '', employeeGroup: '', employeeSubgroup: '',
            dopp: '', dosl: '', qualification: '', bankAcc: '', bankKey: '', payscale: '', fb: '',
          ),
        );
        if (empMatch.name.isNotEmpty && empMatch.name != 'N/A') {
          return empMatch.name;
        }
      } catch (_) {}

      // If it's purely numbers and couldn't be resolved, check auth.user reporting officer name
      if (RegExp(r'^\d+$').hasMatch(cleanId)) {
        final auth = context.read<AuthController>();
        final user = auth.user;
        if (user != null) {
          final userRo = (user.reportingOfficer ?? '').replaceAll(RegExp('^0+'), '').trim();
          final userRo1 = (user.reportingOfficer1 ?? '').replaceAll(RegExp('^0+'), '').trim();
          if (cleanId == userRo && (user.reportingOfficerName ?? '').isNotEmpty && user.reportingOfficerName != userRo && user.reportingOfficerName != '0') {
            return user.reportingOfficerName!;
          }
          if (cleanId == userRo1 && (user.reportingOfficer1Name ?? '').isNotEmpty && user.reportingOfficer1Name != userRo1 && user.reportingOfficer1Name != '0') {
            return user.reportingOfficer1Name!;
          }
        }
        return '-';
      }

      return cleanVal;
    }

    p = resolveName(p);
    p1 = resolveName(p1);

    if (p == '-' || p1 == '-') {
      final auth = context.read<AuthController>();
      final user = auth.user;
      if (user != null) {
        if (p == '-' && (user.reportingOfficerName ?? '').isNotEmpty && user.reportingOfficerName != '0' && user.reportingOfficerName != 'N/A') {
          p = user.reportingOfficerName!;
        }
        if (p1 == '-' && (user.reportingOfficer1Name ?? '').isNotEmpty && user.reportingOfficer1Name != '0' && user.reportingOfficer1Name != 'N/A') {
          p1 = user.reportingOfficer1Name!;
        }
      }

      if (p == '-' || p1 == '-') {
        final empId = leave.employeeId.split(' ').first.replaceAll('(', '').replaceAll(')', '').trim();
        final empMap = ProfileController.rawEmployees.firstWhere(
          (e) => e['empNo']?.toString().replaceAll(RegExp('^0+'), '') == empId.replaceAll(RegExp('^0+'), ''),
          orElse: () => <String, dynamic>{},
        );

        if (empMap.isNotEmpty) {
          final roId = empMap['reportingOfficer']?.toString() ?? '';
          final ro1Id = empMap['reportingOfficer1']?.toString() ?? '';

          final roMap = ProfileController.rawEmployees.firstWhere(
            (e) => e['empNo']?.toString().replaceAll(RegExp('^0+'), '') == roId.replaceAll(RegExp('^0+'), ''),
            orElse: () => <String, dynamic>{},
          );
          final ro1Map = ProfileController.rawEmployees.firstWhere(
            (e) => e['empNo']?.toString().replaceAll(RegExp('^0+'), '') == ro1Id.replaceAll(RegExp('^0+'), ''),
            orElse: () => <String, dynamic>{},
          );

          final roName = roMap.isNotEmpty ? (roMap['name']?.toString() ?? '-') : '-';
          final ro1Name = ro1Map.isNotEmpty ? (ro1Map['name']?.toString() ?? '-') : '-';

          if (p == '-') p = roName;
          if (p1 == '-') p1 = ro1Name;
        }
      }
    }

    if (p == '0' || p.toLowerCase() == 'null' || p.toLowerCase() == 'n/a') p = '-';
    if (p1 == '0' || p1.toLowerCase() == 'null' || p1.toLowerCase() == 'n/a') p1 = '-';

    return {'processor1': p1, 'processor': p};
  }

  String _formatDisplayStatus(String rawStatus) {
    final s = rawStatus.trim();
    final lower = s.toLowerCase();
    if (lower.contains('pending l2') || lower == 'sent_l2' || lower == 'l1_approved') {
      return 'In Process L2';
    }
    if (lower.contains('pending') || lower == 'sent' || lower == 'in process' || lower == 'in_process' || lower == 'inprocess') {
      return 'In Process L1';
    }
    if (lower.contains('reject l2') || lower == 'rejected_l2') return 'Reject L2';
    if (lower.contains('reject') || lower == 'rejected') return 'Reject L1';
    if (lower == 'approved') return 'Approved';
    if (lower == 'withdrawn') return 'Withdrawn';
    if (lower == 'draft') return 'Draft';
    if (lower == 'deleted') return 'Deleted';
    return s;
  }

  String _formatWorkflowStatus(LeaveModel leave) {
    final raw = leave.status.trim();
    final lower = raw.toLowerCase();
    final wf = (leave.approvalStatus ?? '').toLowerCase();
    final procInfo = _getProcessorNames(leave);
    final l1Name = procInfo['processor'] ?? leave.processor ?? '';
    final l2Name = procInfo['processor1'] ?? leave.processor1 ?? '';
    final hasL2 = l2Name.isNotEmpty && l2Name != '-' && l2Name != 'N/A' && l2Name != l1Name;

    if (lower == 'draft') return 'Draft';
    if (lower == 'withdrawn') return 'Withdrawn';
    if (lower == 'approved' || wf.startsWith('approved —') || wf.startsWith('approved -') || wf == 'approved') {
      return 'Approved';
    }
    if (lower == 'rejected' || wf.startsWith('rejected')) {
      final approver = (leave.approverName ?? '').trim().toLowerCase();
      final l2Lower = l2Name.toLowerCase().trim();
      final isL2Approver = hasL2 && approver.isNotEmpty && l2Lower.isNotEmpty && (l2Lower == approver || l2Lower.contains(approver) || approver.contains(l2Lower));
      final isL2Stage = wf.contains('l2') || raw == 'rejected_l2';
      if (isL2Approver || isL2Stage) {
        return 'Reject L2';
      }
      return 'Reject L1';
    }
    if (hasL2 && (lower.contains('pending l2') || lower == 'sent_l2' || lower == 'l1_approved' || wf.contains('pending from l2') || wf.contains('pending l2') || wf.contains('approved by l1'))) {
      return 'In Process L2';
    }
    return 'In Process L1';
  }

  bool _canWithdraw(LeaveModel leave) {
    final raw = leave.status.toLowerCase();
    final wf = _formatWorkflowStatus(leave).toLowerCase();
    return raw.contains('pending') ||
        raw.contains('in process') ||
        raw == 'sent' ||
        raw == 'sent_l2' ||
        raw == 'l1_approved' ||
        wf.contains('in process') ||
        wf.contains('pending');
  }

  Future<void> _printLeavePdf(LeaveModel leave) async {
    final doc = pw.Document();
    final procInfo = _getProcessorNames(leave);
    final cleanEmpId = leave.employeeId.split(' ').first.replaceAll('(', '').replaceAll(')', '').trim();

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Padding(
            padding: const pw.EdgeInsets.all(30),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Center(
                  child: pw.Text(
                    'MOIL LIMITED',
                    style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, color: PdfColor.fromInt(0xFF0F2080)),
                  ),
                ),
                pw.Center(
                  child: pw.Text(
                    'LEAVE APPLICATION REQUISITION SHEET',
                    style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, decoration: pw.TextDecoration.underline),
                  ),
                ),
                pw.SizedBox(height: 25),
                _buildPdfRow('Leave ID:', leave.id),
                _buildPdfRow('Employee ID:', cleanEmpId),
                _buildPdfRow('Employee Name:', _getEmployeeName(leave.employeeId)),
                _buildPdfRow('Leave Type:', leave.leaveType),
                _buildPdfRow('Duration:', leave.duration),
                _buildPdfRow('Start Date:', DateFormat('dd-MM-yyyy').format(leave.startDate)),
                _buildPdfRow('End Date:', DateFormat('dd-MM-yyyy').format(leave.endDate)),
                _buildPdfRow('Absent Days:', _getAbsentDays(leave)),
                _buildPdfRow('Reason:', leave.reason ?? 'N/A'),
                _buildPdfRow('Status:', _formatWorkflowStatus(leave)),
                _buildPdfRow('Processing Officer (L1):', procInfo['processor'] ?? '-'),
                _buildPdfRow('Processing Officer (L2):', procInfo['processor1'] ?? '-'),
                pw.Divider(height: 20),
                _buildPdfRow('Applied Time:', leave.appliedOn != null ? DateFormat('dd-MM-yyyy HH:mm:ss').format(leave.appliedOn!.toLocal()) : 'N/A'),
                _buildPdfRow('Approval Time:', leave.approvedOn != null ? DateFormat('dd-MM-yyyy HH:mm:ss').format(leave.approvedOn!.toLocal()) : 'N/A'),
                _buildPdfRow('Approver Comments:', leave.remarks ?? 'N/A'),
                pw.SizedBox(height: 40),
                pw.Center(
                  child: pw.Text(
                    'This is a system generated PDF and requires no signature.',
                    style: pw.TextStyle(fontSize: 9, fontStyle: pw.FontStyle.italic, color: PdfColor.fromInt(0xFF7F7F7F)),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => doc.save(),
      name: 'Leave_Application_${leave.id}.pdf',
    );
  }

  pw.Widget _buildPdfRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      child: pw.Row(
        children: [
          pw.SizedBox(width: 160, child: pw.Text(label, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10))),
          pw.Expanded(child: pw.Text(value, style: const pw.TextStyle(fontSize: 10))),
        ],
      ),
    );
  }

  void _viewLeaveDetails(LeaveModel leave) {
    final procInfo = _getProcessorNames(leave);
    final cleanEmpId = leave.employeeId.split(' ').first.replaceAll('(', '').replaceAll(')', '').trim();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.8,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, scrollController) {
            return Container(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Fixed Header Row: Separated from scrollable area so scrollbar never touches the close button
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Leave Application Requisition',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      StatusBadge(status: _formatWorkflowStatus(leave)),
                      const SizedBox(width: 12),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary, size: 22),
                        tooltip: 'Close',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                  const Divider(height: 20, color: AppColors.cardBorder),
                  // Scrollable Body
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.only(right: 8, bottom: 12),
                      children: [
                        _buildDetailRow('Leave ID', leave.id),
                        _buildDetailRow('Employee ID', cleanEmpId),
                        _buildDetailRow('Employee Name', _getEmployeeName(leave.employeeId)),
                        _buildDetailRow('Leave Type', leave.leaveType),
                        _buildDetailRow('Duration', leave.duration),
                        _buildDetailRow(
                          'Date Range',
                          '${DateFormat('dd-MM-yyyy').format(leave.startDate)} to ${DateFormat('dd-MM-yyyy').format(leave.endDate)}',
                        ),
                        _buildDetailRow('Absent Days', _getAbsentDays(leave)),
                        _buildDetailRow('Reason', leave.reason ?? 'N/A'),
                        _buildDetailRow('Status', _formatWorkflowStatus(leave)),
                        _buildDetailRow('Processing Officer (L1)', procInfo['processor'] ?? '-'),
                        _buildDetailRow('Processing Officer (L2)', procInfo['processor1'] ?? '-'),
                        const Divider(height: 24, color: AppColors.cardBorder),
                        _buildDetailRow(
                          'Applied Time',
                          leave.appliedOn != null ? DateFormat('dd-MM-yyyy HH:mm:ss').format(leave.appliedOn!.toLocal()) : 'N/A',
                        ),
                        _buildDetailRow(
                          'Approval Time',
                          leave.approvedOn != null ? DateFormat('dd-MM-yyyy HH:mm:ss').format(leave.approvedOn!.toLocal()) : 'N/A',
                        ),
                        _buildDetailRow('Approver Comments', leave.remarks ?? 'N/A'),
                        const SizedBox(height: 20),
                        PrimaryButton(
                          label: 'Print Requisition Form',
                          icon: Icons.print_rounded,
                          onPressed: () {
                            Navigator.pop(context);
                            _printLeavePdf(leave);
                          },
                        ),
                        if (_canWithdraw(leave)) ...[
                          const SizedBox(height: 12),
                          PrimaryButton(
                            label: 'Withdraw Leave Request',
                            icon: Icons.cancel_outlined,
                            color: AppColors.error,
                            onPressed: () {
                              Navigator.pop(context);
                              _withdrawLeave(leave);
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _withdrawLeave(LeaveModel leave) async {
    final sDateStr = DateFormat('dd-MM-yyyy').format(leave.startDate);
    final eDateStr = DateFormat('dd-MM-yyyy').format(leave.endDate);

    final confirmed = await AppPopupDialog.showConfirm(
      context: context,
      title: 'Withdraw Leave Request',
      message: 'Are you sure you want to withdraw your leave application for $sDateStr to $eDateStr? This action cannot be undone.',
      confirmText: 'Withdraw',
      cancelText: 'Keep Request',
      isDestructive: true,
      icon: Icons.cancel_outlined,
    );

    if (confirmed == true) {
      final auth = context.read<AuthController>();
      final success = await context.read<LeaveController>().withdrawLeave(leave.id, auth.user?.employeeId ?? '');
      if (mounted) {
        if (success) {
          AppPopupDialog.showSuccess(
            context: context,
            title: 'Request Withdrawn',
            message: 'Your leave application ($sDateStr to $eDateStr) has been withdrawn successfully.',
            buttonText: 'Done',
          );
        } else {
          final errorMsg = context.read<LeaveController>().lastError ?? 'Failed to withdraw leave request';
          AppPopupDialog.showError(
            context: context,
            title: 'Withdrawal Failed',
            message: errorMsg,
            buttonText: 'Dismiss',
          );
        }
      }
    }
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              '$label:',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<LeaveController>(
      builder: (context, controller, _) {
        _tempShowFrom ??= controller.showFrom;
        _tempTimeAccount ??= controller.selectedTimeAccount;
        _tempTimeAccountShowFrom ??= controller.timeAccountShowFrom;

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildLeaveDataOverview(controller),
              const SizedBox(height: 16),
              _buildTimeAccountsOverview(controller),
            ],
          ),
        );
      },
    );
  }

  // ─── Leave Data Overview ─────────────────────────────────────────
  Widget _buildLeaveDataOverview(LeaveController controller) {
    return GlassCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Section Header
          SectionHeader(
            title: 'Leave Data Overview',
            icon: Icons.list_alt_rounded,
            trailing: _buildNewButton(),
          ),
          // Filter Row
          _buildFilterRow(controller),
          if (_isDisplayingLeaves)
            const LinearProgressIndicator(
              minHeight: 3,
              color: AppColors.primary,
              backgroundColor: AppColors.backgroundTertiary,
            ),
          // Data Table
          _buildLeaveTable(controller),
        ],
      ),
    );
  }

  Widget _buildNewButton() {
    return GestureDetector(
      onTap: () {
        final isWeb = MediaQuery.of(context).size.width > 800;
        if (isWeb) {
          try {
            context.read<BottomNavBarController>().setSelectedIndex(8);
          } catch (_) {
            context.read<LeaveController>().setActiveTabIndex(2);
          }
        } else {
          context.read<LeaveController>().setActiveTabIndex(2);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add, color: Colors.white, size: 14),
            SizedBox(width: 4),
            Text(
              'New',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static List<String> get _yearOptions => AppDateUtils.getDynamicYearStrings();

  Widget _buildFilterRow(LeaveController controller) {
    final currentYear = (_tempShowFrom?.year ?? controller.showFrom.year).toString();
    final yearOptions = AppDateUtils.getDynamicYearStrings(preserveYear: currentYear);
    final selectedVal = yearOptions.contains(currentYear) ? currentYear : yearOptions.first;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: AppColors.backgroundTertiary,
        border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Row(
        children: [
          const Text(
            'Show from',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
          const SizedBox(width: 8),
          _DropdownChip(
            value: selectedVal,
            items: yearOptions,
            onChanged: (v) {
              if (v != null) {
                final year = int.tryParse(v) ?? DateTime.now().year;
                setState(() {
                  _tempShowFrom = DateTime(year, 1, 1);
                });
              }
            },
          ),
          const SizedBox(width: 12),
          _ApplyButton(
            isLoading: _isDisplayingLeaves,
            onTap: () async {
              if (_isDisplayingLeaves) return;
              setState(() => _isDisplayingLeaves = true);
              final targetDate = _tempShowFrom ?? controller.showFrom;
              setState(() {
                _tempShowFrom = targetDate;
              });
              final auth = context.read<AuthController>();
              final empId = auth.user?.employeeId ?? '';
              controller.updateShowFrom(targetDate);
              await controller.fetchLeaves(empId, showFromDate: targetDate);
              if (mounted) {
                setState(() => _isDisplayingLeaves = false);
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLeaveTable(LeaveController controller) {
    final selectedYear = controller.showFrom.year;
    final yearStart = DateTime(selectedYear, 1, 1, 0, 0, 0);
    final yearEnd = DateTime(selectedYear, 12, 31, 23, 59, 59);

    final filteredLeaves = controller.leaves.where((leave) {
      final leaveStart = DateTime(leave.startDate.year, leave.startDate.month, leave.startDate.day);
      final leaveEnd = DateTime(leave.endDate.year, leave.endDate.month, leave.endDate.day, 23, 59, 59);
      return !leaveEnd.isBefore(yearStart) && !leaveStart.isAfter(yearEnd);
    }).toList();

    // Sort descending by application creation date and time (latest application first)
    filteredLeaves.sort((a, b) {
      final aTime = a.appliedOn ?? a.startDate;
      final bTime = b.appliedOn ?? b.startDate;
      return bTime.compareTo(aTime);
    });

    final totalCount = filteredLeaves.length;
    final totalPages = (totalCount / 5).ceil().clamp(1, 9999);
    if (_leaveCurrentPage > totalPages) {
      _leaveCurrentPage = totalPages;
    }
    final startIndex = (totalCount == 0) ? 0 : (_leaveCurrentPage - 1) * 5;
    final endIndex = (startIndex + 5).clamp(0, totalCount);
    final displayedLeaves = totalCount > 0 ? filteredLeaves.sublist(startIndex, endIndex) : <LeaveModel>[];

    Widget buildPaginationBar() {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: const BoxDecoration(
          color: AppColors.backgroundTertiary,
          border: Border(top: BorderSide(color: AppColors.cardBorder)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              totalCount > 0 ? 'Showing ${startIndex + 1}-$endIndex of $totalCount' : 'No records found',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w500),
            ),
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left, size: 20),
                  color: _leaveCurrentPage > 1 ? AppColors.primary : AppColors.textHint,
                  onPressed: _leaveCurrentPage > 1 ? () => setState(() => _leaveCurrentPage--) : null,
                ),
                Text(
                  'Page $_leaveCurrentPage of $totalPages',
                  style: const TextStyle(color: AppColors.textPrimary, fontSize: 12, fontWeight: FontWeight.w600),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right, size: 20),
                  color: _leaveCurrentPage < totalPages ? AppColors.primary : AppColors.textHint,
                  onPressed: _leaveCurrentPage < totalPages ? () => setState(() => _leaveCurrentPage++) : null,
                ),
              ],
            ),
          ],
        ),
      );
    }

    final isMobile = MediaQuery.of(context).size.width < 900;

    if (isMobile) {
      if (_isDisplayingLeaves || (controller.status == LeaveStatus.loading && controller.leaves.isEmpty)) {
        return const Padding(
          padding: EdgeInsets.all(32.0),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2.5),
                SizedBox(height: 12),
                Text('Loading leave records...', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
              ],
            ),
          ),
        );
      }
      if (filteredLeaves.isEmpty) {
        return const Padding(
          padding: EdgeInsets.all(24.0),
          child: Center(
            child: Text(
              'No leave records found',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
        );
      }
      return Column(
        children: [
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: displayedLeaves.length,
            itemBuilder: (context, index) {
              final leave = displayedLeaves[index];
              final procInfo = _getProcessorNames(leave);
              final cleanEmpId = leave.employeeId.split(' ').first.replaceAll('(', '').replaceAll(')', '').trim();

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: AppColors.cardBg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: AppColors.cardBorder, width: 1),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Leave ID: ${leave.id}',
                              style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textPrimary, fontSize: 13),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                          const SizedBox(width: 8),
                          StatusBadge(status: _formatWorkflowStatus(leave)),
                        ],
                      ),
                      const Divider(height: 16, color: AppColors.cardBorder),
                      _buildMobileRow('Employee', '$cleanEmpId - ${_getEmployeeName(leave.employeeId)}'),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Leave Type', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                          LeaveTypeBadge(type: leave.leaveType),
                        ],
                      ),
                      const SizedBox(height: 6),
                      _buildMobileRow('Duration', leave.duration),
                      const SizedBox(height: 6),
                      _buildMobileRow('Dates', '${DateFormat('dd-MM-yyyy').format(leave.startDate)} to ${DateFormat('dd-MM-yyyy').format(leave.endDate)}'),
                      const SizedBox(height: 6),
                      _buildMobileRow('Absent Days', leave.duration),
                      const SizedBox(height: 6),
                      _buildMobileRow('Reason', leave.reason ?? 'N/A'),
                      const SizedBox(height: 6),
                      _buildMobileRow('Processor', procInfo['processor'] ?? '-'),
                      const SizedBox(height: 6),
                      _buildMobileRow('Process 1', procInfo['processor1'] ?? '-'),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.visibility_outlined, color: AppColors.primary, size: 20),
                            onPressed: () => _viewLeaveDetails(leave),
                            tooltip: 'View Details',
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(Icons.print_outlined, color: AppColors.primary, size: 20),
                            onPressed: () => _printLeavePdf(leave),
                            tooltip: 'Print Requisition',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          buildPaginationBar(),
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        const baseTotal = 1760.0;
        final totalWidth = constraints.maxWidth > baseTotal ? constraints.maxWidth : baseTotal;
        final extraWidth = totalWidth - baseTotal;
        
        final actionsWidth = 80.0;
        final leaveIdWidth = 200.0; // Full Leave ID
        final empIdWidth = 100.0;
        final empNameWidth = 150.0 + extraWidth * 0.15;
        final typeWidth = 130.0 + extraWidth * 0.1;
        final durationWidth = 90.0;
        final startDateWidth = 95.0;
        final endDateWidth = 95.0;
        final absentDaysWidth = 100.0;
        final reasonWidth = 160.0 + extraWidth * 0.35;
        final statusWidth = 260.0;
        final processorWidth = 150.0 + extraWidth * 0.2;
        final processor1Width = 150.0 + extraWidth * 0.2;

        return Column(
          children: [
            RawScrollbar(
              controller: _leaveTableScrollController,
              thumbVisibility: true,
              trackVisibility: true,
              interactive: true,
              thickness: 6,
              radius: const Radius.circular(6),
              thumbColor: Colors.grey.shade400,
              trackColor: Colors.grey.shade100,
              trackBorderColor: Colors.transparent,
              child: SingleChildScrollView(
                controller: _leaveTableScrollController,
                scrollDirection: Axis.horizontal,
                physics: const ClampingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Table Header
                    Container(
                      color: AppColors.backgroundTertiary,
                      child: Row(
                        children: [
                          _TableHeaderCell(text: 'Actions', width: actionsWidth),
                          _TableHeaderCell(text: 'Leave ID', width: leaveIdWidth),
                          _TableHeaderCell(text: 'Employee ID', width: empIdWidth),
                          _TableHeaderCell(text: 'Employee Name', width: empNameWidth),
                          _TableHeaderCell(text: 'Leave Type', width: typeWidth),
                          _TableHeaderCell(text: 'Duration', width: durationWidth),
                          _TableHeaderCell(text: 'Start Date', width: startDateWidth),
                          _TableHeaderCell(text: 'End Date', width: endDateWidth),
                          _TableHeaderCell(text: 'Absent Days', width: absentDaysWidth),
                          _TableHeaderCell(text: 'Reason', width: reasonWidth),
                          _TableHeaderCell(text: 'Status', width: statusWidth),
                          _TableHeaderCell(text: 'Processing Officer', width: processorWidth),
                          _TableHeaderCell(text: 'Processing Officer 1', width: processor1Width),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.cardBorder),
                    // Table Rows
                    if (_isDisplayingLeaves || (controller.status == LeaveStatus.loading && controller.leaves.isEmpty))
                      SizedBox(
                        width: totalWidth,
                        height: 120,
                        child: const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2.5),
                              SizedBox(height: 10),
                              Text('Loading leave records...', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                            ],
                          ),
                        ),
                      )
                    else if (displayedLeaves.isEmpty)
                      SizedBox(
                        width: totalWidth,
                        height: 80,
                        child: const Center(
                          child: Text(
                            'No leave records found',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      )
                    else
                      ...displayedLeaves.asMap().entries.map((e) {
                        final leave = e.value;
                        final isEven = e.key.isEven;
                        final procInfo = _getProcessorNames(leave);
                        final cleanEmpId = leave.employeeId.split(' ').first.replaceAll('(', '').replaceAll(')', '').trim();

                        return Container(
                          width: totalWidth,
                          color: isEven
                              ? AppColors.background.withOpacity(0.3)
                              : Colors.transparent,
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  SizedBox(
                                    width: actionsWidth,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                                      child: Row(
                                        children: [
                                          Tooltip(
                                            message: 'View Details',
                                            child: _ActionIcon(
                                              icon: Icons.visibility_outlined,
                                              color: AppColors.primary,
                                              onTap: () => _viewLeaveDetails(leave),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Tooltip(
                                            message: 'Print Requisition',
                                            child: _ActionIcon(
                                              icon: Icons.print_outlined,
                                              color: AppColors.primary,
                                              onTap: () => _printLeavePdf(leave),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  _TableCell(
                                    text: leave.id,
                                    width: leaveIdWidth,
                                    bold: true,
                                  ),
                                  _TableCell(text: cleanEmpId, width: empIdWidth),
                                  _TableCell(text: _getEmployeeName(leave.employeeId), width: empNameWidth),
                                  _TableCell(
                                    child: LeaveTypeBadge(type: leave.leaveType),
                                    width: typeWidth,
                                  ),
                                  _TableCell(text: leave.duration, width: durationWidth),
                                  _TableCell(
                                    text: DateFormat('dd-MM-yyyy').format(leave.startDate),
                                    width: startDateWidth,
                                  ),
                                  _TableCell(
                                    text: DateFormat('dd-MM-yyyy').format(leave.endDate),
                                    width: endDateWidth,
                                  ),
                                  _TableCell(text: _getAbsentDays(leave), width: absentDaysWidth),
                                  _TableCell(text: leave.reason ?? 'N/A', width: reasonWidth),
                                  _TableCell(
                                    child: StatusBadge(status: _formatWorkflowStatus(leave)),
                                    width: statusWidth,
                                  ),
                                  _TableCell(text: procInfo['processor'] ?? '-', width: processorWidth),
                                  _TableCell(text: procInfo['processor1'] ?? '-', width: processor1Width),
                                ],
                              ),
                              const Divider(height: 1, color: AppColors.cardBorder),
                            ],
                          ),
                        );
                      }),
                    const SizedBox(height: 14),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 4),
            buildPaginationBar(),
          ],
        );
      },
    );
  }

  // ─── Time Accounts Overview ──────────────────────────────────────
  Widget _buildTimeAccountsOverview(LeaveController controller) {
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

    return GlassCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: 'Time Accounts Overview',
            icon: Icons.account_balance_wallet_outlined,
          ),
          // Filter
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
                  _DropdownChip(
                    value: currentDropdownValue,
                    items: timeAccountOptions,
                    onChanged: (v) {
                      if (v != null) {
                        setState(() {
                          _tempTimeAccount = v;
                        });
                      }
                    },
                  ),
                  const SizedBox(width: 16),
                  const Text('Show from', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                  const SizedBox(width: 8),
                  Builder(
                    builder: (context) {
                      final timeYearOptions = AppDateUtils.getDynamicYearStrings(preserveYear: currentYearValue);
                      final selectedVal = timeYearOptions.contains(currentYearValue) ? currentYearValue : timeYearOptions.first;
                      return _DropdownChip(
                        value: selectedVal,
                        items: timeYearOptions,
                        onChanged: (v) {
                          if (v != null) {
                            final year = int.tryParse(v) ?? DateTime.now().year;
                            setState(() {
                              _tempTimeAccountShowFrom = DateTime(year, 1, 1);
                            });
                          }
                        },
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  _ApplyButton(
                    isLoading: _isDisplayingTimeAccounts,
                    onTap: () async {
                      if (_isDisplayingTimeAccounts) return;
                      setState(() => _isDisplayingTimeAccounts = true);
                      final selAccount = _tempTimeAccount ?? controller.selectedTimeAccount;
                      final selDate = _tempTimeAccountShowFrom ?? controller.timeAccountShowFrom;
                      setState(() {
                        _tempTimeAccount = selAccount;
                        _tempTimeAccountShowFrom = selDate;
                      });
                      controller.updateSelectedTimeAccount(selAccount);
                      controller.updateTimeAccountShowFrom(selDate);
                      final auth = context.read<AuthController>();
                      final empId = auth.user?.employeeId ?? '';
                      if (empId.isNotEmpty) {
                        await controller.fetchBalances(empId);
                      }
                      await Future.delayed(const Duration(milliseconds: 300));
                      if (mounted) {
                        setState(() => _isDisplayingTimeAccounts = false);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          if (_isDisplayingTimeAccounts)
            const LinearProgressIndicator(
              minHeight: 3,
              color: AppColors.primary,
              backgroundColor: AppColors.backgroundTertiary,
            ),
          // Time Accounts Table
          _buildTimeAccountsTable(controller),
        ],
      ),
    );
  }

  Widget _buildTimeAccountsTable(LeaveController controller) {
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

    final isMobile = MediaQuery.of(context).size.width < 900;

    if (isMobile) {
      if (filteredBalances.isEmpty) {
        return const Padding(
          padding: EdgeInsets.all(24.0),
          child: Center(
            child: Text(
              'No matching records found',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
          ),
        );
      }
      return ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: filteredBalances.length,
        itemBuilder: (context, index) {
          final b = filteredBalances[index];
          final color = _getLeaveColor(b.timeAccount);

          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: AppColors.cardBg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: AppColors.cardBorder, width: 1),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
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
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 16, color: AppColors.cardBorder),
                  _buildMobileRow('Deduction From', DateFormat('dd-MM-yyyy').format(b.deductionFrom)),
                  const SizedBox(height: 6),
                  _buildMobileRow('Deduction To', DateFormat('dd-MM-yyyy').format(b.deductionTo)),
                  const SizedBox(height: 6),
                  _buildMobileRow('Entitlement', '${b.entitlement.toStringAsFixed(2)} Days', valueColor: AppColors.success),
                  const SizedBox(height: 6),
                  _buildMobileRow('Entitlement - Planned', '${b.entitlementMinusPlanned.toStringAsFixed(2)} Days', valueColor: AppColors.primary),
                ],
              ),
            ),
          );
        },
      );
    }

    final colWidths = [160.0, 130.0, 130.0, 130.0, 180.0];
    final baseTotal = colWidths.reduce((a, b) => a + b);

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.maxWidth > baseTotal ? constraints.maxWidth : baseTotal;
        final extraWidth = totalWidth - baseTotal;
        
        final col0 = 160.0 + extraWidth * 0.4;
        final col1 = 130.0 + extraWidth * 0.15;
        final col2 = 130.0 + extraWidth * 0.15;
        final col3 = 130.0 + extraWidth * 0.15;
        final col4 = 180.0 + extraWidth * 0.15;

        return RawScrollbar(
          controller: _timeAccountScrollController,
          thumbVisibility: true,
          trackVisibility: true,
          interactive: true,
          thickness: 6,
          radius: const Radius.circular(6),
          thumbColor: Colors.grey.shade400,
          trackColor: Colors.grey.shade100,
          trackBorderColor: Colors.transparent,
          child: SingleChildScrollView(
            controller: _timeAccountScrollController,
            scrollDirection: Axis.horizontal,
            physics: const ClampingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Container(
                  color: AppColors.backgroundTertiary,
                  child: Row(
                    children: [
                      _TableHeaderCell(text: 'Time Account', width: col0),
                      _TableHeaderCell(text: 'Deduction from', width: col1),
                      _TableHeaderCell(text: 'Deduction to', width: col2),
                      _TableHeaderCell(text: 'Entitlement', width: col3),
                      _TableHeaderCell(text: 'Entitlement Minus Planned', width: col4),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.cardBorder),
                // Rows
                if (_isDisplayingTimeAccounts)
                  SizedBox(
                    width: totalWidth,
                    height: 100,
                    child: const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2.5),
                          SizedBox(height: 10),
                          Text('Loading time accounts...', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                        ],
                      ),
                    ),
                  )
                else if (filteredBalances.isEmpty)
                  SizedBox(
                    width: totalWidth,
                    height: 60,
                    child: const Center(
                      child: Text(
                        'No matching records found',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                      ),
                    ),
                  )
                else
                  ...filteredBalances.asMap().entries.map((e) {
                    final b = e.value;
                    final isEven = e.key.isEven;
                    return Column(
                      children: [
                        Container(
                          width: totalWidth,
                          color: isEven ? AppColors.background.withOpacity(0.3) : Colors.transparent,
                          child: Row(
                            children: [
                              _TableCell(
                                width: col0,
                                child: Row(
                                  children: [
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: _getLeaveColor(b.timeAccount),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        b.timeAccount,
                                        style: TextStyle(
                                          color: _getLeaveColor(b.timeAccount),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              _TableCell(text: DateFormat('dd-MM-yyyy').format(b.deductionFrom), width: col1),
                              _TableCell(text: DateFormat('dd-MM-yyyy').format(b.deductionTo), width: col2),
                              _TableCell(text: '${b.entitlement.toStringAsFixed(2)} Days', width: col3, valueColor: AppColors.success),
                              _TableCell(text: '${b.entitlementMinusPlanned.toStringAsFixed(2)} Days', width: col4, valueColor: AppColors.primary),
                            ],
                          ),
                        ),
                        const Divider(height: 1, color: AppColors.cardBorder),
                      ],
                    );
                  }),
                const SizedBox(height: 14),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMobileRow(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              color: valueColor ?? AppColors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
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
}

// ─── Helper Widgets ───────────────────────────────────────────────
class _TableHeaderCell extends StatelessWidget {
  final String text;
  final double width;
  const _TableHeaderCell({required this.text, required this.width});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.3,
        ),
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _TableCell extends StatelessWidget {
  final String? text;
  final Widget? child;
  final double width;
  final Color? valueColor;
  final bool bold;

  const _TableCell({
    this.text,
    this.child,
    required this.width,
    this.valueColor,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: child ??
          Text(
            text ?? '',
            style: TextStyle(
              color: valueColor ?? AppColors.textPrimary,
              fontSize: 12,
              fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
            ),
            overflow: TextOverflow.ellipsis,
          ),
    );
  }
}

class _ActionIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionIcon({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(icon, color: color, size: 15),
      ),
    );
  }
}

class _ApplyButton extends StatelessWidget {
  final VoidCallback onTap;
  final bool isLoading;
  const _ApplyButton({required this.onTap, this.isLoading = false});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.08),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: AppColors.primary.withOpacity(0.2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isLoading) ...[
              const SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 6),
            ],
            const Text(
              'Display',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DropdownChip extends StatefulWidget {
  final String value;
  final List<String> items;
  final ValueChanged<String>? onChanged;
  const _DropdownChip({required this.value, required this.items, this.onChanged});

  @override
  State<_DropdownChip> createState() => _DropdownChipState();
}

class _DropdownChipState extends State<_DropdownChip> {
  late String _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.value;
  }

  @override
  void didUpdateWidget(covariant _DropdownChip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _selected = widget.value;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.inputBg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: DropdownButton<String>(
        value: _selected,
        isDense: true,
        underline: const SizedBox(),
        dropdownColor: AppColors.cardBg,
        style: const TextStyle(color: AppColors.textPrimary, fontSize: 12),
        icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.textSecondary, size: 16),
        items: widget.items
            .map((i) => DropdownMenuItem(value: i, child: Text(i)))
            .toList(),
        onChanged: (v) {
          if (v != null) {
            setState(() => _selected = v);
            if (widget.onChanged != null) widget.onChanged!(v);
          }
        },
      ),
    );
  }
}
