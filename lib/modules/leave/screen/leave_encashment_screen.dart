import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../../../utils/app_config.dart';
import '../../../utils/api_client.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/app_date_utils.dart';
import '../../../widgets/app_widgets.dart';
import '../../auth/controller/auth_controller.dart';
import '../../profile/controller/profile_controller.dart';
import '../../../services/sms_direct_service.dart';

class LeaveEncashmentScreen extends StatefulWidget {
  const LeaveEncashmentScreen({super.key});

  @override
  State<LeaveEncashmentScreen> createState() => _LeaveEncashmentScreenState();
}

class _LeaveEncashmentScreenState extends State<LeaveEncashmentScreen> {
  int _serviceDays = 0;
  int _currentStep = 1; // 1 = Employee Search, 2 = Employee Details, 3 = Completed

  // Step 1 Controllers
  final _employeeCodeSearchCtrl = TextEditingController(text: '00000000');
  late String _selectedYear;
  static List<String> get _calendarYears {
    return AppDateUtils.getDynamicYearStrings();
  }

  // Step 2 Controllers & Fields
  final _daysToEncashCtrl = TextEditingController(text: '00000');
  String _employeeCode = '';
  String _employeeName = '';
  String _docNumber = '';
  String _docStatus = '';
  String _createdOn = '';
  String _leaveBalance = '';
  String _approver = '';
  List<Map<String, dynamic>> _existingEncashments = [];

  bool _isSearching = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _selectedYear = _calendarYears.first;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthController>();
      final empId = auth.user?.employeeId ?? '';
      if (empId.isNotEmpty && _employeeCodeSearchCtrl.text == '00000000') {
        _employeeCodeSearchCtrl.text = empId.padLeft(8, '0');
      }
    });
  }

  @override
  void dispose() {
    _employeeCodeSearchCtrl.dispose();
    _daysToEncashCtrl.dispose();
    super.dispose();
  }

  Map<String, dynamic>? get _selectedYearEncashment {
    if (_existingEncashments.isEmpty) return null;
    final match = _existingEncashments.firstWhere(
      (e) => e['year']?.toString() == _selectedYear && e['documentStatus']?.toString().toUpperCase() != 'REJECTED',
      orElse: () => <String, dynamic>{},
    );
    return match.isNotEmpty ? match : null;
  }

  void _handleSearch() async {
    setState(() {
      _isSearching = true;
    });

    final searchCode = _employeeCodeSearchCtrl.text.trim();
    if (searchCode.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Please enter an Employee Number.'),
          backgroundColor: AppColors.error,
        ));
      }
      setState(() {
        _isSearching = false;
      });
      return;
    }

    final cleanSearchCode = searchCode.trim().replaceAll(RegExp('^0+'), '');

    try {
      // Fetch employee leave details from leave_quota table via API
      final prefs = await SharedPreferences.getInstance();
      final userJsonStr = prefs.getString('auth_user');
      String? token;
      if (userJsonStr != null) {
        token = jsonDecode(userJsonStr)['token'];
      }

      if (token == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Session expired. Please login again.'),
            backgroundColor: AppColors.error,
          ));
        }
        setState(() => _isSearching = false);
        return;
      }

      final response = await ApiClient.get(
        Uri.parse('${AppConfig.baseUrl}/api/employee-leave-details/$cleanSearchCode'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode != 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Employee $cleanSearchCode not found in database.'),
            backgroundColor: AppColors.error,
          ));
        }
        setState(() => _isSearching = false);
        return;
      }

      final data = jsonDecode(response.body);

      // Extract employee name from database
      final empName = data['employeeName']?.toString() ?? 'Employee $cleanSearchCode';

      // Extract earned leave balance from leave_quota table
      final earnedLeaveBalance = double.tryParse(data['earnedLeaveBalance']?.toString() ?? '0') ?? 0.0;

      // Extract reporting officers
      String resolvedApprover = 'Please contact Head Office';
      final ro = data['reportingOfficer'];
      final ro1 = data['reportingOfficer1'];
      if (ro != null && ro1 != null) {
        resolvedApprover = '${ro1['name']} & ${ro['name']}';
      } else if (ro != null) {
        resolvedApprover = ro['name']?.toString() ?? '-';
      } else if (ro1 != null) {
        resolvedApprover = ro1['name']?.toString() ?? '-';
      }

      // Extract existing encashments
      List<Map<String, dynamic>> existingList = [];
      if (data['existingEncashments'] is List) {
        for (var item in data['existingEncashments']) {
          if (item is Map) {
            existingList.add(Map<String, dynamic>.from(item));
          }
        }
      }

      // Calculate service days from profile data
      final profileController = context.read<ProfileController>();
      if (profileController.employees.isEmpty) {
        await profileController.fetchAllEmployees();
      }
      final empList = profileController.employees;
      final hasMatch = empList.any((e) => e.employeeId == searchCode || e.employeeId == cleanSearchCode);
      final emp = hasMatch
          ? empList.firstWhere((e) => e.employeeId == searchCode || e.employeeId == cleanSearchCode)
          : null;

      DateTime joinDateParsed;
      final joinDateStr = emp?.joinDate ?? '22/06/2018';
      try {
        final cleanDoj = joinDateStr.replaceAll('/', '-');
        joinDateParsed = DateFormat('dd-MM-yyyy').parse(cleanDoj);
      } catch (_) {
        joinDateParsed = DateTime.now().subtract(const Duration(days: 365));
      }
      final serviceDays = DateTime.now().difference(joinDateParsed).inDays;

      setState(() {
        _employeeCode = cleanSearchCode;
        _employeeName = empName;
        _docNumber = '${22200 + cleanSearchCode.hashCode % 1000}';
        _createdOn = DateFormat('dd-MM-yyyy').format(DateTime.now());
        _leaveBalance = earnedLeaveBalance.toStringAsFixed(2);
        _approver = resolvedApprover;
        _docStatus = 'NEW';
        _serviceDays = serviceDays;
        _existingEncashments = existingList;
        _daysToEncashCtrl.text = '00000';
        _isSearching = false;
        _currentStep = 2;
      });
    } catch (e) {
      debugPrint('Error fetching employee leave details: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error fetching details: $e'),
          backgroundColor: AppColors.error,
        ));
      }
      setState(() => _isSearching = false);
    }
  }

  void _handleSubmit() async {
    final balance = double.tryParse(_leaveBalance) ?? 0.0;

    // Rule 15a: Earned Leave balance must be at least 20 days
    if (balance < 20) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Not eligible: Earned Leave balance is less than 20 days (${balance.toStringAsFixed(0)} days). Minimum 20 days required.'),
        backgroundColor: AppColors.error,
      ));
      return;
    }

    if (_serviceDays <= 30) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Not eligible: Service period is only $_serviceDays days (Up to 30 days is restricted).'),
        backgroundColor: AppColors.error,
      ));
      return;
    }

    final curCalYear = (DateTime.now().year < 2026 ? 2026 : DateTime.now().year).toString();
    if (_selectedYear != curCalYear) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Not eligible: Leave encashment is only permitted for the current calendar year ($curCalYear).'),
        backgroundColor: AppColors.error,
      ));
      return;
    }

    // Rule 14: Check existing application for selected year
    if (_selectedYearEncashment != null) {
      final encDate = _selectedYearEncashment!['createdOn'] ?? _selectedYearEncashment!['startDate'] ?? '';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Note: You ($_employeeCode) have already encashed leave on $encDate. You are not eligible to apply for leave encashment again in calendar year $_selectedYear.'),
        backgroundColor: AppColors.error,
      ));
      return;
    }

    final days = int.tryParse(_daysToEncashCtrl.text) ?? 0;

    // Rule 15b: Minimum 10 days
    if (days < 10) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Not eligible: The minimum permitted leave encashment is 10 days.'),
        backgroundColor: AppColors.error,
      ));
      return;
    }

    // Rule 15c: Maximum 30 days
    if (days > 30) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Not eligible: The maximum permitted leave encashment is 30 days.'),
        backgroundColor: AppColors.error,
      ));
      return;
    }

    if (days > balance) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Requested days exceed current Earned Leave Balance of ${balance.toStringAsFixed(0)}.'),
        backgroundColor: AppColors.error,
      ));
      return;
    }

    // Rule 15d: Max 50% of available EL balance
    final halfBalance = (balance * 0.5).toInt();
    final maxAllowed = halfBalance < 30 ? halfBalance : 30;

    if (days > maxAllowed) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Not eligible: You can only encash up to 50% of your total balance (Max: $maxAllowed days for balance of ${balance.toStringAsFixed(0)}).'),
        backgroundColor: AppColors.error,
      ));
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final userJsonStr = prefs.getString('auth_user');
      String? token;
      if (userJsonStr != null) {
        token = jsonDecode(userJsonStr)['token'];
      }

      final empMobile = context.read<ProfileController>().employee?.mobileNumber;

      final response = await ApiClient.post(
        Uri.parse('${AppConfig.baseUrl}/api/leave-encashment'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'employee_id': _employeeCode,
          'days': days,
          'year': _selectedYear,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body);
        final returnedDocNum = decoded['docNumber']?.toString() ?? 'ENC${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}';
        
        final newRemaining = balance - days;

        setState(() {
          _docNumber = returnedDocNum;
          _leaveBalance = newRemaining.toStringAsFixed(2);
          _currentStep = 3;
          _isSubmitting = false;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Your leave encashed successfully!'),
            backgroundColor: AppColors.success,
          ));
        }

        SmsDirectService.sendLeaveEncashAppliedSms(
          applicantName: _employeeName,
          days: _daysToEncashCtrl.text,
          mobileNumber: empMobile,
        );
      } else {
        final decoded = jsonDecode(response.body);
        final errorMsg = decoded['error']?.toString() ?? decoded['message']?.toString() ?? 'Failed to process leave encashment';
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(errorMsg),
            backgroundColor: AppColors.error,
          ));
        }
        setState(() => _isSubmitting = false);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error: $e'),
          backgroundColor: AppColors.error,
        ));
      }
      setState(() => _isSubmitting = false);
    }
  }

  void _handleBack() {
    setState(() {
      _currentStep = 1;
      _employeeCode = '';
      _employeeName = '';
      _docNumber = '';
      _docStatus = '';
      _createdOn = '';
      _leaveBalance = '';
      _approver = '';
      _serviceDays = 0;
      _existingEncashments = [];
      _daysToEncashCtrl.text = '00000';
      _selectedYear = _calendarYears.first;
      final auth = context.read<AuthController>();
      final empId = auth.user?.employeeId ?? '';
      _employeeCodeSearchCtrl.text = empId.isNotEmpty ? empId.padLeft(8, '0') : '00000000';
    });
  }

  void _resetForm() {
    _handleBack();
  }

  // ─── Custom SAP Layout Elements ──────────────────────────────────
  Widget _buildSapTitleBanner() {
    return Container(
      width: double.infinity,
      color: AppColors.primary.withOpacity(0.08),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      margin: const EdgeInsets.only(bottom: 12),
      child: const Text(
        'Leave Encashment',
        style: TextStyle(
          color: AppColors.primary,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildStepHeader() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildStepCircle('1', 'Search', _currentStep >= 1, onTap: () {
              if (_currentStep > 1) {
                _handleBack();
              }
            }),
            _buildConnector(_currentStep >= 2),
            _buildStepCircle('2', 'Apply Details', _currentStep >= 2, onTap: () {
              if (_employeeCode.isNotEmpty && _currentStep == 1) {
                setState(() => _currentStep = 2);
              }
            }),
            _buildConnector(_currentStep >= 3),
            _buildStepCircle('3', 'Completed', _currentStep >= 3),
          ],
        ),
      ),
    );
  }

  Widget _buildStepCircle(String num, String label, bool isDone, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isDone ? AppColors.primary : Colors.grey.shade300,
            ),
            child: Center(
              child: Text(
                num,
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: isDone ? AppColors.primary : AppColors.textSecondary,
              fontSize: 11,
              fontWeight: isDone ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConnector(bool active) {
    return Container(
      width: 20,
      height: 2,
      color: active ? AppColors.primary : Colors.grey.shade300,
      margin: const EdgeInsets.symmetric(horizontal: 6),
    );
  }

  // ─── Step 1: Employee Search ────────────────────────────────────
  Widget _buildSearchForm() {
    final existingEncashment = _selectedYearEncashment;

    return GlassCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            color: AppColors.primary.withOpacity(0.06),
            child: const Row(
              children: [
                Icon(Icons.arrow_drop_down, color: AppColors.primary),
                SizedBox(width: 4),
                Text(
                  'Employee Search',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (existingEncashment != null) ...[
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.warning.withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline_rounded, color: AppColors.warning, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Note: You (${_employeeCode.isNotEmpty ? _employeeCode : _employeeCodeSearchCtrl.text.trim().replaceAll(RegExp('^0+'), '')}) have already encashed leave on ${existingEncashment['createdOn'] ?? existingEncashment['startDate']}. You are not eligible to apply for leave encashment again in calendar year $_selectedYear.',
                            style: const TextStyle(color: AppColors.textPrimary, fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  color: AppColors.primary.withOpacity(0.04),
                  child: const Text(
                    'Search Criteria',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
                  ),
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final bool useVertical = constraints.maxWidth < 600;
                    if (useVertical) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Employee Number:',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black87),
                          ),
                          const SizedBox(height: 4),
                          TextFormField(
                            controller: _employeeCodeSearchCtrl,
                            style: const TextStyle(fontSize: 12, color: Colors.black87),
                            decoration: InputDecoration(
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
                            ),
                          ),
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const SizedBox(
                          width: 120,
                          child: Text(
                            'Employee Number:',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black87),
                            textAlign: TextAlign.end,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _employeeCodeSearchCtrl,
                            style: const TextStyle(fontSize: 12, color: Colors.black87),
                            decoration: InputDecoration(
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 10),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final bool useVertical = constraints.maxWidth < 600;
                    if (useVertical) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Calendar Year:',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black87),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            height: 40,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade400),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _selectedYear,
                                isDense: true,
                                isExpanded: true,
                                menuMaxHeight: 280,
                                style: const TextStyle(fontSize: 12, color: Colors.black87),
                                items: _calendarYears.map((year) {
                                  final hasYearRecord = _existingEncashments.any((e) => e['year']?.toString() == year && e['documentStatus']?.toString().toUpperCase() != 'REJECTED');
                                  return DropdownMenuItem(
                                    value: year,
                                    child: Text(hasYearRecord ? '$year (Applied)' : year),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() {
                                      _selectedYear = val;
                                    });
                                  }
                                },
                              ),
                            ),
                          ),
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const SizedBox(
                          width: 120,
                          child: Text(
                            'Calendar Year:',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black87),
                            textAlign: TextAlign.end,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            height: 40,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade400),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _selectedYear,
                                isDense: true,
                                isExpanded: true,
                                menuMaxHeight: 280,
                                style: const TextStyle(fontSize: 12, color: Colors.black87),
                                items: _calendarYears.map((year) {
                                  final hasYearRecord = _existingEncashments.any((e) => e['year']?.toString() == year && e['documentStatus']?.toString().toUpperCase() != 'REJECTED');
                                  return DropdownMenuItem(
                                    value: year,
                                    child: Text(hasYearRecord ? '$year (Applied)' : year),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() {
                                      _selectedYear = val;
                                    });
                                  }
                                },
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const SizedBox(width: 12),
                    ElevatedButton.icon(
                      onPressed: _isSearching ? null : _handleSearch,
                      icon: _isSearching
                          ? const SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(strokeWidth: 1.5, color: Colors.black54),
                            )
                          : const Icon(Icons.search, size: 14),
                      label: const Text('SEARCH', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Step 2: Employee Details Form ──────────────────────────────
  Widget _buildDetailsForm() {
    final balance = double.tryParse(_leaveBalance) ?? 0.0;
    final bool balanceTooLow = balance < 20.0;
    final existingEncashment = _selectedYearEncashment;
    final bool hasExistingEncashment = existingEncashment != null;

    return Column(
      children: [
        if (balanceTooLow)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.error.withOpacity(0.08),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.error.withOpacity(0.2)),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Not Eligible: Earned Leave balance is ${balance.toStringAsFixed(0)} days. A minimum balance of 20 days is required for leave encashment.',
                    style: const TextStyle(color: AppColors.error, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        if (hasExistingEncashment)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.warning.withOpacity(0.1),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.warning.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline_rounded, color: AppColors.warning, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Note: You ($_employeeCode) have already encashed leave on ${existingEncashment['createdOn'] ?? existingEncashment['startDate']}. You are not eligible to apply for leave encashment again in calendar year $_selectedYear.',
                    style: const TextStyle(color: AppColors.textPrimary, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        if (_serviceDays <= 30)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.error.withOpacity(0.08),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.error.withOpacity(0.15)),
            ),
            child: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Not Eligible: Service period is up to 30 days (Current: $_serviceDays days). Leave encashment is not allowed.',
                    style: const TextStyle(color: AppColors.error, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.primary.withOpacity(0.2)),
          ),
          child: Row(
            children: [
              const Icon(Icons.person_outline, color: AppColors.primary, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Employee: $_employeeName ($_employeeCode)',
                      style: const TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Earned Leave Days Balance: $_leaveBalance Days  |  Selected Year: $_selectedYear',
                      style: const TextStyle(color: AppColors.success, fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        GlassCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                color: AppColors.primary.withOpacity(0.06),
                child: const Row(
                  children: [
                    Icon(Icons.arrow_drop_down, color: AppColors.primary),
                    SizedBox(width: 4),
                    Text(
                      'Employee Details',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final bool isWide = constraints.maxWidth > 600;
                    if (isWide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _buildDetailsLeftColumn()),
                          const SizedBox(width: 24),
                          Expanded(child: _buildDetailsRightColumn()),
                        ],
                      );
                    } else {
                      return Column(
                        children: [
                          _buildDetailsLeftColumn(),
                          const Divider(height: 24),
                          _buildDetailsRightColumn(),
                        ],
                      );
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDetailsLeftColumn() {
    return Column(
      children: [
        _buildStaticRow('* Employee Number:', _employeeCode),
        const SizedBox(height: 8),
        _buildStaticRow('* Calendar Year:', _selectedYear),
        const SizedBox(height: 8),
        _buildStaticRow('* Document Number:', _docNumber),
        const SizedBox(height: 8),
        _buildStaticRow('* Created On:', _createdOn),
      ],
    );
  }

  Widget _buildDetailsRightColumn() {
    final balance = double.tryParse(_leaveBalance) ?? 0.0;
    final halfBalance = (balance * 0.5).toInt();
    final maxAllowed = halfBalance < 30 ? halfBalance : 30;
    final bool balanceTooLow = balance < 20.0;
    final bool hasExistingEncashment = _selectedYearEncashment != null;

    return Column(
      children: [
        _buildStaticRow('* Employee Name:', _employeeName),
        const SizedBox(height: 8),
        _buildStaticRow('* Document Status:', hasExistingEncashment ? 'Encashed' : _docStatus),
        const SizedBox(height: 8),
        _buildStaticRow('* Earned Leave Balance:', _leaveBalance),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final bool useVertical = constraints.maxWidth < 600;
            if (useVertical) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '* No. of days to be Encashed (10–30 days):',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.black87),
                  ),
                  const SizedBox(height: 4),
                  TextFormField(
                    controller: _daysToEncashCtrl,
                    enabled: !balanceTooLow && !hasExistingEncashment,
                    style: const TextStyle(fontSize: 12, color: Colors.black87),
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
                      helperText: 'Eligible: 10 to $maxAllowed days (Min: 10, Max: 30, up to 50% balance)',
                      helperStyle: const TextStyle(fontSize: 10, color: Colors.blueGrey),
                    ),
                  ),
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(
                  width: 140,
                  child: Text(
                    '* Days to Encash (10–30):',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.black87),
                    textAlign: TextAlign.end,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _daysToEncashCtrl,
                    enabled: !balanceTooLow && !hasExistingEncashment,
                    style: const TextStyle(fontSize: 12, color: Colors.black87),
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
                      helperText: 'Eligible: 10 to $maxAllowed days (Min: 10, Max: 30, up to 50% balance)',
                      helperStyle: const TextStyle(fontSize: 10, color: Colors.blueGrey),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            ElevatedButton.icon(
              onPressed: _handleBack,
              icon: const Icon(Icons.arrow_back, size: 14),
              label: const Text('BACK', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey.shade200,
                foregroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                  side: BorderSide(color: AppColors.primary.withOpacity(0.3)),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              ),
            ),
            const SizedBox(width: 12),
            ElevatedButton.icon(
              onPressed: (_isSubmitting || _serviceDays <= 30 || balanceTooLow || hasExistingEncashment) ? null : _handleSubmit,
              icon: _isSubmitting
                  ? const SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(strokeWidth: 1.5, color: Colors.black54),
                    )
                  : const Icon(Icons.save, size: 14),
              label: const Text('SUBMIT', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: (balanceTooLow || hasExistingEncashment) ? Colors.grey.shade300 : AppColors.primary,
                foregroundColor: (balanceTooLow || hasExistingEncashment) ? Colors.black45 : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStaticRow(String label, String value) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool useVertical = constraints.maxWidth < 420;
        if (useVertical) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.black87),
              ),
              const SizedBox(height: 4),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  value,
                  style: const TextStyle(fontSize: 12, color: Colors.black87, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 140,
              child: Text(
                label,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.black87),
                textAlign: TextAlign.end,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  value,
                  style: const TextStyle(fontSize: 12, color: Colors.black87, fontWeight: FontWeight.w500),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // ─── Step 3: Success Confirmation Screen ─────────────────────────
  Widget _buildSuccessView() {
    return GlassCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.success.withOpacity(0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_circle_outline, color: AppColors.success, size: 48),
          ),
          const SizedBox(height: 18),
          const Text(
            'Your leave encashed successfully',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.success,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Leave encashment request has been processed and deducted from Earned Leave quota.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 24),
          // Encashment Details Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.backgroundSecondary,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Encashment Details',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
                const Divider(height: 16, color: AppColors.cardBorder),
                _buildSummaryDetailRow('Document Number', _docNumber),
                _buildSummaryDetailRow('Employee Code', _employeeCode),
                _buildSummaryDetailRow('Employee Name', _employeeName),
                _buildSummaryDetailRow('Calendar Year', _selectedYear),
                _buildSummaryDetailRow('Encashed Days', '${_daysToEncashCtrl.text} Day(s)'),
                _buildSummaryDetailRow('Remaining Earned Leave Quota', '$_leaveBalance Days'),
                _buildSummaryDetailRow('Applied Date', _createdOn),
                _buildSummaryDetailRow('Status', 'Approved'),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton(
                onPressed: _resetForm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
                child: const Text('Process Another Encashment'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
          Text(value, style: const TextStyle(fontSize: 12, color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildSapTitleBanner(),
          _buildStepHeader(),
          const SizedBox(height: 16),
          if (_currentStep == 1)
            _buildSearchForm()
          else if (_currentStep == 2)
            _buildDetailsForm()
          else if (_currentStep == 3)
            _buildSuccessView(),
        ],
      ),
    );
  }
}
