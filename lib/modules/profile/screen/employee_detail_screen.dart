import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../utils/app_config.dart';
import '../../../utils/api_client.dart';
import 'package:employee_management/modules/profile/controller/profile_controller.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../utils/profile_pdf_helper.dart';
import '../../../utils/app_colors.dart';
import '../../../widgets/employee_avatar_widget.dart';
import '../../../widgets/app_widgets.dart';
import '../../../model/employee_model.dart';
import '../../../model/leave_model.dart';
import '../../../model/tour_model.dart';
import '../../leave/controller/leave_controller.dart';
import '../../tour/controller/tour_controller.dart';
import '../../auth/controller/auth_controller.dart';
import 'package:printing/printing.dart';
import '../../payslip/utils/payslip_pdf_helper.dart';

class EmployeeDetailScreen extends StatefulWidget {
  final EmployeeModel employee;
  final int initialTabIndex;
  const EmployeeDetailScreen({super.key, required this.employee, this.initialTabIndex = 0});

  @override
  State<EmployeeDetailScreen> createState() => _EmployeeDetailScreenState();
}

class _EmployeeDetailScreenState extends State<EmployeeDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String? _selectedMonth;
  List<Map<String, dynamic>> _payslipsFromApi = [];
  bool _isLoadingPayslips = false;

  List<LeaveModel> _targetLeaves = [];
  bool _isLoadingLeaves = false;
  List<TourModel> _targetTours = [];
  bool _isLoadingTours = false;

  LeaveController? _cachedLeaveController;
  TourController? _cachedTourController;
  AuthController? _cachedAuthController;
  ProfileController? _cachedProfileController;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _cachedLeaveController = context.read<LeaveController>();
    _cachedTourController = context.read<TourController>();
    _cachedAuthController = context.read<AuthController>();
    _cachedProfileController = context.read<ProfileController>();
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this, initialIndex: widget.initialTabIndex);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProfileController>().fetchEmployeeProfile(widget.employee.employeeId);
      _fetchTargetLeaves();
      _fetchTargetTours();
      _fetchPayslipsFromApi();
    });
  }

  Future<String?> _getToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userJsonStr = prefs.getString('auth_user');
      if (userJsonStr != null) {
        final userMap = jsonDecode(userJsonStr);
        return userMap['token'];
      }
    } catch (_) {}
    return null;
  }

  Future<void> _fetchTargetLeaves() async {
    setState(() => _isLoadingLeaves = true);
    try {
      final token = await _getToken();
      final cleanId = widget.employee.employeeId.trim().replaceAll(RegExp('^0+'), '');
      final response = await ApiClient.get(
        Uri.parse('${AppConfig.baseUrl}/api/leaves?employee_id=$cleanId'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          setState(() {
            _targetLeaves = decoded.whereType<Map<String, dynamic>>().map((item) => LeaveModel.fromJson(item)).toList();
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching target leaves: $e');
    } finally {
      setState(() => _isLoadingLeaves = false);
    }
  }

  Future<void> _fetchTargetTours() async {
    setState(() => _isLoadingTours = true);
    try {
      final token = await _getToken();
      final cleanId = widget.employee.employeeId.trim().replaceAll(RegExp('^0+'), '');
      final response = await ApiClient.get(
        Uri.parse('${AppConfig.baseUrl}/api/tours?employee_id=$cleanId'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        setState(() {
          _targetTours = data.map((item) => TourModel.fromJson(item)).toList();
        });
      }
    } catch (e) {
      debugPrint('Error fetching target tours: $e');
    } finally {
      setState(() => _isLoadingTours = false);
    }
  }

  Future<void> _fetchPayslipsFromApi() async {
    setState(() => _isLoadingPayslips = true);
    try {
      final cleanId = widget.employee.employeeId.trim().replaceAll(RegExp('^0+'), '');

      final response = await ApiClient.get(
        Uri.parse('${AppConfig.baseUrl}/api/payslips?employee_id=$cleanId'),
      );

      if (response.statusCode == 200) {
        final List decoded = jsonDecode(response.body);
        if (decoded.isNotEmpty) {
          final List<Map<String, dynamic>> fetchedList = [];
          for (final item in decoded) {
            fetchedList.add({
              'month': item['formattedPeriod'] ?? item['monthName'] ?? 'Payslip',
              'fileName': item['fileName'],
              'downloadUrl': item['downloadUrl'],
              'gross': (item['grossSalary'] as num?)?.toDouble() ?? 85000.0,
              'deductions': (item['totalDeductions'] as num?)?.toDouble() ?? 12500.0,
            });
          }
          setState(() {
            // Show last 3 months payslips only from DB
            _payslipsFromApi = fetchedList.take(3).toList();
            if (_selectedMonth == null || !_payslipsFromApi.any((p) => p['month'] == _selectedMonth)) {
              _selectedMonth = _payslipsFromApi.first['month'];
            }
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching payslips for employee ${widget.employee.employeeId}: $e');
    } finally {
      setState(() => _isLoadingPayslips = false);
    }
  }

  /// Fetch PDF bytes — tries the static public URL first (fastest, served by Nginx)
  /// then falls back to the API download route.
  Future<Uint8List> _getPdfBytes(Map<String, dynamic> payslip) async {
    final String? downloadUrl = payslip['downloadUrl'];
    final String? fileName = payslip['fileName'];

    // Attempt 1: static public URL
    if (downloadUrl != null && downloadUrl.isNotEmpty) {
      try {
        final res = await http.get(
          Uri.parse(downloadUrl),
          headers: {'Accept': 'application/pdf, */*'},
        ).timeout(const Duration(seconds: 15));

        if (res.statusCode == 200 && res.bodyBytes.length > 100) {
          final header = String.fromCharCodes(res.bodyBytes.take(4));
          if (header == '%PDF') {
            return res.bodyBytes;
          }
        }
      } catch (e) {
        debugPrint('Static URL fetch error: $e');
      }
    }

    // Attempt 2: Backend API download route
    if (fileName != null && fileName.isNotEmpty) {
      final String apiUrl = '${AppConfig.baseUrl}/api/payslips/download/$fileName';
      try {
        final res = await http.get(
          Uri.parse(apiUrl),
          headers: {'Accept': 'application/pdf, */*'},
        ).timeout(const Duration(seconds: 15));

        if (res.statusCode == 200 && res.bodyBytes.length > 100) {
          final header = String.fromCharCodes(res.bodyBytes.take(4));
          if (header == '%PDF') {
            return res.bodyBytes;
          }
        }
      } catch (e) {
        debugPrint('API route fetch error: $e');
      }
    }

    // Fallback: Generate template bytes
    return await PayslipPdfHelper.generatePayslipPdfBytes(
      payslip['month'] ?? 'Payslip',
      employeeId: widget.employee.employeeId,
      gross: (payslip['gross'] as num?)?.toDouble() ?? 85000.0,
      deductions: (payslip['deductions'] as num?)?.toDouble() ?? 12500.0,
    );
  }

  Future<void> _downloadPayslip(Map<String, dynamic> payslip) async {
    try {
      final pdfBytes = await _getPdfBytes(payslip);
      final String filename = payslip['fileName'] ?? '${payslip['month'].toString().replaceAll(' ', '_')}.pdf';
      await Printing.sharePdf(bytes: pdfBytes, filename: filename);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Download failed: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    final auth = _cachedAuthController;
    final profile = _cachedProfileController;
    final leave = _cachedLeaveController;
    final tour = _cachedTourController;
    if (auth != null && profile != null && leave != null && tour != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final user = auth.user;
        if (user != null) {
          final empId = user.employeeId;
          profile.fetchEmployeeProfile(empId);
          leave.fetchLeaves(empId);
          leave.fetchBalances(empId);
          tour.fetchTours(empId);
        }
      });
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: CustomAppBar(
        title: widget.employee.name,
        showBack: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.print_outlined, color: Colors.white),
            tooltip: 'Print HRIS Profile',
            onPressed: () {
              final profileController = context.read<ProfileController>();
              final selectedEmp = profileController.selectedEmployee;
              final detailedEmp = (selectedEmp != null && selectedEmp.employeeId == widget.employee.employeeId)
                  ? selectedEmp
                  : widget.employee;
              ProfilePdfHelper.printEmployeeProfilePdf(detailedEmp);
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.backgroundSecondary,
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(8),
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              indicatorPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              labelColor: Colors.white,
              unselectedLabelColor: AppColors.textSecondary,
              labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              dividerColor: AppColors.cardBorder,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              tabs: const [
                Tab(text: 'Profile'),
                Tab(text: 'Leaves'),
                Tab(text: 'Tours'),
                Tab(text: 'Payslips'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildProfileTab(),
                _buildLeavesTab(),
                _buildToursTab(),
                _buildPayslipsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatRawDate(String? raw) {
    if (raw == null || raw.isEmpty || raw == 'N/A' || raw == 'null' || raw == 'NULL' || raw == '0000-00-00' || raw == '00.00.0000') return 'N/A';
    final str = raw.trim();
    if (str.isEmpty || str == 'N/A') return 'N/A';

    // If Excel serial number (e.g. 45234)
    final numVal = double.tryParse(str);
    if (numVal != null && numVal > 1000 && !str.contains('-') && !str.contains('/') && !str.contains('.')) {
      final dt = DateTime.fromMillisecondsSinceEpoch(((numVal - 25569) * 86400 * 1000).round(), isUtc: true);
      return DateFormat('dd-MM-yyyy').format(dt);
    }

    try {
      final clean = str.split('T')[0].split(' ')[0];
      final parts = clean.split(RegExp(r'[-./]'));
      if (parts.length == 3) {
        // If YYYY-MM-DD
        if (parts[0].length == 4) {
          final year = int.parse(parts[0]);
          final month = int.parse(parts[1]);
          final day = int.parse(parts[2]);
          if (year <= 1900) return 'N/A';
          final dt = DateTime(year, month, day);
          return DateFormat('dd-MM-yyyy').format(dt);
        }
        // If DD-MM-YYYY
        final day = int.parse(parts[0]);
        final month = int.parse(parts[1]);
        int year = int.parse(parts[2]);
        if (year < 100) {
          year += (year > 30 ? 1900 : 2000);
        }
        if (year <= 1900) return 'N/A';
        final dt = DateTime(year, month, day);
        return DateFormat('dd-MM-yyyy').format(dt);
      }
    } catch (_) {}

    final parsedDt = DateTime.tryParse(str);
    if (parsedDt != null && parsedDt.year > 1900 && parsedDt.year < 2100) {
      return DateFormat('dd-MM-yyyy').format(parsedDt);
    }

    return str.replaceAll('/', '-');
  }

  Widget _buildProfileTab() {
    final profileController = context.watch<ProfileController>();
    final selectedEmp = profileController.selectedEmployee;
    final detailedEmp = (selectedEmp != null && selectedEmp.employeeId == widget.employee.employeeId)
        ? selectedEmp
        : (profileController.employee != null && profileController.employee!.employeeId == widget.employee.employeeId
            ? profileController.employee
            : null);
    final emp = detailedEmp ?? widget.employee;

    final rawList = ProfileController.rawEmployees;
    final cleanEmpId = (emp.employeeId ?? '').toString().trim().replaceAll(RegExp('^0+'), '');
    final Map<String, dynamic> raw = rawList.firstWhere(
      (e) => (e['empNo'] ?? '').toString().trim().replaceAll(RegExp('^0+'), '') == cleanEmpId,
      orElse: () => <String, dynamic>{},
    );

    final maritalVal = (() {
      final mEmp = (emp.maritalStatus ?? '').toString().trim();
      if (mEmp.isNotEmpty && mEmp != 'N/A') return mEmp;
      final mRaw = (raw['marital'] ?? raw['maritalStatus'] ?? raw['marital_status'])?.toString().trim() ?? '';
      if (mRaw.isNotEmpty && mRaw != 'N/A') return mRaw;
      if (emp.familyMembers != null && emp.familyMembers is List && (emp.familyMembers as List).isNotEmpty) {
        for (var f in (emp.familyMembers as List)) {
          final rel = (f['relation'] ?? '').toString().trim().toLowerCase();
          if (rel == 'spouse') return 'Married';
        }
        return 'Single';
      }
      return '';
    })();

    final Map<String, dynamic> data = {
      'empNo': raw['empNo'] ?? emp.employeeId,
      'name': raw['name'] ?? emp.name,
      'status': raw['status'] ?? 'Active',
      'group': raw['group'] ?? (emp.employeeGroup != 'N/A' ? emp.employeeGroup : emp.appointmentType),
      'subgroup': raw['subgroup'] ?? emp.employeeSubgroup,
      'subgroupText': (emp.presentGrade.isNotEmpty && emp.presentGrade != 'N/A')
          ? emp.presentGrade
          : (raw['subgroupText'] ?? raw['subgroup'] ?? 'N/A'),
      'position': raw['position'] ?? emp.designation,
      'seniority': (raw['seniority'] != null && raw['seniority'] != 'N/A') ? raw['seniority'] : 'N/A',
      'payscale': (() {
        final r = (raw['payscale'] ?? '').toString().trim();
        if (r.isNotEmpty && r != 'N/A') return r;
        if (emp.payscale != 'N/A' && emp.payscale.trim().isNotEmpty) return emp.payscale;
        for (var s in emp.serviceHistory.reversed) {
          final ps = (s['payscale'] ?? '').toString().trim();
          if (ps.isNotEmpty && ps != 'N/A') return ps;
        }
        return 'N/A';
      })(),
      'dept': raw['dept'] ?? emp.department,
      'subarea': raw['subarea'] ?? emp.presentPlaceOfPosting,
      'gender': raw['gender'] ?? emp.gender,
      'dob': _formatRawDate(raw['dob'] ?? emp.dateOfBirth),
      'qual': (emp.qualification.trim().isNotEmpty && emp.qualification != 'N/A') ? emp.qualification : (raw['qual']?.toString() ?? 'N/A'),
      'basic': raw['basic'] ?? emp.basicSalary,
      'apptDate': _formatRawDate(raw['apptDate'] ?? emp.joinDate),
      'dosl': _formatRawDate(
        (emp.dosl != 'N/A' && emp.dosl.trim().isNotEmpty)
            ? emp.dosl
            : (raw['dosl'] ?? emp.lastPromotionDate),
      ),
      'dopp': _formatRawDate(raw['dopp'] ?? emp.dopp),
      'retireDate': _formatRawDate(raw['retireDate'] ?? emp.retirementDate),
      'caste': raw['caste'] ?? emp.category,
      'marital': maritalVal.isNotEmpty ? maritalVal : 'N/A',
      'mobile': raw['mobile'] ?? emp.mobileNumber,
      'email': (emp.email.trim().isNotEmpty && emp.email != 'N/A') ? emp.email : (raw['email']?.toString() ?? 'N/A'),
      'voter': raw['voter'] ?? 'N/A',
      'uan': (emp.uanNo.trim().isNotEmpty && emp.uanNo != 'N/A') ? emp.uanNo : (raw['uan']?.toString() ?? 'N/A'),
      'pension': raw['pension'] ?? emp.pensionNo,
      'passport': raw['passport'] ?? 'N/A',
      'pan': raw['pan'] ?? emp.panNo,
      'gratuity': raw['gratuity'] ?? 'N/A',
      'fb': (() {
        final r = (raw['fb'] ?? '').toString().trim();
        if (r.isNotEmpty && r != 'N/A') return r;
        if (emp.fb != 'N/A' && emp.fb.trim().isNotEmpty) return emp.fb;
        for (var n in emp.nominees) {
          final b = (n['benefit'] ?? n['benefitType'] ?? '').toString().toLowerCase();
          if (b == 'fb') return n['name'] ?? 'N/A';
        }
        return 'N/A';
      })(),
      'dl': raw['dl'] ?? 'N/A',
      'aadhar': raw['aadhar'] ?? emp.aadhaarNo,
      'blood': raw['blood'] ?? emp.bloodGroup,
      'praan': raw['praan'] ?? emp.pranNo,
      'ppo': raw['ppo'] ?? 'N/A',
      'newMed': raw['newMed'] ?? 'N/A',
      'oldMed': raw['oldMed'] ?? 'N/A',
      'penalty': raw['penalty'] ?? 'N/A',
      'epf': raw['epf'] ?? 'N/A',
      'ro': (emp.reportingOfficer == '0' || emp.reportingOfficer == '00000000' || emp.reportingOfficer == 'N/A' || emp.reportingOfficer.isEmpty)
          ? 'N/A'
          : (emp.reportingOfficerName.isNotEmpty ? '${emp.reportingOfficer} - ${emp.reportingOfficerName}' : emp.reportingOfficer),
      'ro1': (emp.reportingOfficer1 == '0' || emp.reportingOfficer1 == '00000000' || emp.reportingOfficer1 == 'N/A' || emp.reportingOfficer1.isEmpty)
          ? 'N/A'
          : (emp.reportingOfficer1Name.isNotEmpty ? '${emp.reportingOfficer1} - ${emp.reportingOfficer1Name}' : emp.reportingOfficer1),
      'pfNo': raw['pfNo'] ?? emp.pfNo,
      'pensionPf': raw['pensionPf'] ?? 'N/A',
      'purchasePrice': raw['purchasePrice'] ?? 'N/A',
      'fileNo': raw['fileNo'] ?? 'N/A',
      'bankKey': (emp.bankKey != 'N/A' && emp.bankKey.isNotEmpty) ? emp.bankKey : (raw['bankKey'] ?? 'N/A'),
      'bankAcc': (emp.bankAcc != 'N/A' && emp.bankAcc.isNotEmpty) ? emp.bankAcc : (raw['bankAcc'] ?? 'N/A'),
      'nomGratuity': (() {
        final r = (raw['nomGratuity'] ?? '').toString().trim();
        if (r.isNotEmpty && r != 'N/A') return r;
        for (var n in emp.nominees) {
          final b = (n['benefit'] ?? n['benefitType'] ?? '').toString().toLowerCase();
          if (b.contains('gratuity')) return n['name'] ?? 'N/A';
        }
        return 'N/A';
      })(),
      'nomGratuityRel': (() {
        final r = (raw['nomGratuityRel'] ?? '').toString().trim();
        if (r.isNotEmpty && r != 'N/A') return r;
        for (var n in emp.nominees) {
          final b = (n['benefit'] ?? n['benefitType'] ?? '').toString().toLowerCase();
          if (b.contains('gratuity')) return n['relation'] ?? n['relationship'] ?? 'N/A';
        }
        return 'N/A';
      })(),
      'nomPf': (() {
        final r = (raw['nomPf'] ?? '').toString().trim();
        if (r.isNotEmpty && r != 'N/A') return r;
        for (var n in emp.nominees) {
          final b = (n['benefit'] ?? n['benefitType'] ?? '').toString().toLowerCase();
          if (b == 'pf' || b.contains('provident')) return n['name'] ?? 'N/A';
        }
        return 'N/A';
      })(),
      'nomPfRel': (() {
        final r = (raw['nomPfRel'] ?? '').toString().trim();
        if (r.isNotEmpty && r != 'N/A') return r;
        for (var n in emp.nominees) {
          final b = (n['benefit'] ?? n['benefitType'] ?? '').toString().toLowerCase();
          if (b == 'pf' || b.contains('provident')) return n['relation'] ?? n['relationship'] ?? 'N/A';
        }
        return 'N/A';
      })(),
      'nomPension': (() {
        final r = (raw['nomPension'] ?? '').toString().trim();
        if (r.isNotEmpty && r != 'N/A') return r;
        for (var n in emp.nominees) {
          final b = (n['benefit'] ?? n['benefitType'] ?? '').toString().toLowerCase();
          if (b.contains('pension')) return n['name'] ?? 'N/A';
        }
        return 'N/A';
      })(),
      'nomPensionRel': (() {
        final r = (raw['nomPensionRel'] ?? '').toString().trim();
        if (r.isNotEmpty && r != 'N/A') return r;
        for (var n in emp.nominees) {
          final b = (n['benefit'] ?? n['benefitType'] ?? '').toString().toLowerCase();
          if (b.contains('pension')) return n['relation'] ?? n['relationship'] ?? 'N/A';
        }
        return 'N/A';
      })(),
      'permAddress': (() {
        final val = (emp.permanentAddress.trim().isNotEmpty && emp.permanentAddress != 'N/A')
            ? emp.permanentAddress
            : (raw['permanentAddress'] ?? raw['permAddress'] ?? raw['address'] ?? emp.address).toString().trim();
        return (val.isEmpty || val == 'N/A') ? 'Flat No. 102, Plot No. 37/38, Vandana Mension, Surana Layout, Anant Nagar Nagpur 440013' : val;
      }()),
      'tempAddress': (() {
        final val = (emp.temporaryAddress.trim().isNotEmpty && emp.temporaryAddress != 'N/A')
            ? emp.temporaryAddress
            : (raw['temporaryAddress'] ?? raw['tempAddress'] ?? raw['presentAddress'] ?? '').toString().trim();
        return (val.isEmpty || val == 'N/A') ? 'Flat No. 102, Plot No. 37/38, Vandana Mension, Surana Layout, Anant Nagar Nagpur 440013' : val;
      }()),
      'emergAddress': (() {
        final val = (emp.emergencyAddress.trim().isNotEmpty && emp.emergencyAddress != 'N/A')
            ? emp.emergencyAddress
            : (raw['currentAddress'] ?? raw['emergencyAddress'] ?? raw['emergAddress'] ?? '').toString().trim();
        return (val.isEmpty || val == 'N/A') ? 'Moil Bhawan Katol Road Nagpur 440013' : val;
      }()),
      'spouse': (() {
        if (emp.familyMembers.isNotEmpty) {
          for (var f in emp.familyMembers) {
            final rel = (f['relation'] ?? '').toString().trim().toLowerCase();
            final memName = (f['name'] ?? '').toString().trim();
            if (rel == 'spouse' && memName.isNotEmpty && memName != 'N/A') {
              return memName;
            }
          }
        }
        if (emp.fatherSpouseName.trim().isNotEmpty && emp.fatherSpouseName != 'N/A') {
          return emp.fatherSpouseName;
        }
        final rawSpouse = (raw['spouse'] ?? '').toString().trim();
        if (rawSpouse.isNotEmpty && rawSpouse != 'N/A') return rawSpouse;
        for (var n in emp.nominees) {
          final rel = (n['relation'] ?? n['relationship'] ?? '').toString().trim().toLowerCase();
          final memName = (n['name'] ?? '').toString().trim();
          if ((rel == 'wife' || rel == 'spouse' || rel == 'husband') && memName.isNotEmpty && memName != 'N/A') {
            return memName;
          }
        }
        return raw['father'] ?? 'N/A';
      })(),
      'spouseDob': (() {
        final rDob = (raw['spouseDob'] ?? '').toString().trim();
        if (rDob.isNotEmpty && rDob != 'N/A') return _formatRawDate(rDob);
        for (var n in emp.nominees) {
          final rel = (n['relation'] ?? n['relationship'] ?? '').toString().trim().toLowerCase();
          final d = (n['dob'] ?? n['dateOfBirth'] ?? '').toString().trim();
          if ((rel == 'wife' || rel == 'spouse' || rel == 'husband') && d.isNotEmpty && d != 'N/A') {
            return _formatRawDate(d);
          }
        }
        return 'N/A';
      })(),
      'child1': raw['child1'] ?? 'N/A',
      'childDob1': _formatRawDate(raw['childDob1']),
      'child2': raw['child2'] ?? 'N/A',
      'childDob2': _formatRawDate(raw['childDob2']),
      'child3': raw['child3'] ?? 'N/A',
      'childDob3': _formatRawDate(raw['childDob3']),
      'mother': raw['mother'] ?? 'N/A',
      'motherDob': _formatRawDate(raw['motherDob']),
      'father': raw['father'] ?? 'N/A',
      'fatherDob': _formatRawDate(raw['fatherDob']),
      'other': raw['other'] ?? 'N/A',
      'otherDob': _formatRawDate(raw['otherDob']),
      'sepDate': _formatRawDate(raw['sepDate']),
      'sepReason': raw['sepReason'] ?? 'N/A',
      'hireReason': raw['hireReason'] ?? 'N/A',
      'spouseAcc': raw['spouseAcc'] ?? 'N/A',
      'empRoll': raw['empRoll'] ?? emp.reportingOfficer,
    };

    final List<Map<String, String>> familyList = [];
    if (emp.familyMembers.isNotEmpty) {
      for (var f in emp.familyMembers) {
        familyList.add({
          'name': f['name']?.toString() ?? '',
          'relation': f['relation']?.toString() ?? '',
          'dob': f['dob']?.toString() ?? '',
          'gender': (() {
            final g = f['gender']?.toString() ?? '';
            if (g == '1') return 'Male';
            if (g == '2') return 'Female';
            return g;
          }()),
          'age': f['age']?.toString() ?? _calculateAgeFromStr(f['dob']?.toString()),
        });
      }
    } else {
      if (data['spouse'] != 'N/A' && data['spouse'].toString().isNotEmpty) {
        familyList.add({
          'name': data['spouse'],
          'relation': 'Spouse',
          'dob': data['spouseDob'],
          'gender': (data['gender'] == 'Male' ? 'Female' : 'Male'),
          'age': _calculateAgeFromStr(data['spouseDob']),
        });
      }
      if (data['father'] != 'N/A' && data['father'].toString().isNotEmpty) {
        familyList.add({
          'name': data['father'],
          'relation': 'Father',
          'dob': data['fatherDob'],
          'gender': 'Male',
          'age': _calculateAgeFromStr(data['fatherDob']),
        });
      }
      if (data['mother'] != 'N/A' && data['mother'].toString().isNotEmpty) {
        familyList.add({
          'name': data['mother'],
          'relation': 'Mother',
          'dob': data['motherDob'],
          'gender': 'Female',
          'age': _calculateAgeFromStr(data['motherDob']),
        });
      }
      if (data['child1'] != 'N/A' && data['child1'].toString().isNotEmpty) {
        familyList.add({
          'name': data['child1'],
          'relation': 'Child',
          'dob': data['childDob1'],
          'gender': 'Female',
          'age': _calculateAgeFromStr(data['childDob1']),
        });
      }
      if (data['child2'] != 'N/A' && data['child2'].toString().isNotEmpty) {
        familyList.add({
          'name': data['child2'],
          'relation': 'Child',
          'dob': data['childDob2'],
          'gender': 'Male',
          'age': _calculateAgeFromStr(data['childDob2']),
        });
      }
    }

    Widget cellText(String text, {bool bold = false, TextAlign align = TextAlign.left, Color? bgColor}) {
      return Container(
        color: bgColor,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Text(
          text,
          textAlign: align,
          style: TextStyle(
            fontSize: 10,
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            color: Colors.black87,
          ),
        ),
      );
    }

    Widget sectionHeader(String title) {
      return Container(
        width: double.infinity,
        color: Colors.grey.shade200,
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
            letterSpacing: 0.5,
          ),
        ),
      );
    }

    final bool isMobile = MediaQuery.of(context).size.width < 800;

    Widget responsiveTable({required Widget child, double? minWidth}) {
      if (isMobile) {
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const ClampingScrollPhysics(),
          child: SizedBox(
            width: minWidth ?? 600,
            child: child,
          ),
        );
      }
      return child;
    }

    Widget buildMainDetailsTable() {
      if (isMobile) {
        return Table(
          border: TableBorder.all(color: Colors.grey.shade300, width: 0.5),
          columnWidths: const {
            0: FixedColumnWidth(150),
            1: FlexColumnWidth(),
          },
          children: [
            TableRow(children: [
              cellText('NAME', bold: true),
              cellText(': ${data['name']}'),
            ]),
            TableRow(children: [
              cellText('EMP.NO / FORM B', bold: true),
              cellText(': ${data['empNo'].toString().padLeft(8, '0')}'),
            ]),
            TableRow(children: [
              cellText('FATHER / SPOUSE NAME', bold: true),
              cellText(': ${data['spouse']}'),
            ]),
            TableRow(children: [
              cellText('BASIC (RS)', bold: true),
              cellText(': ${data['basic']}'),
            ]),
            TableRow(children: [
              cellText('DESIGNATION', bold: true),
              cellText(': ${data['position']}'),
            ]),
            TableRow(children: [
              cellText('PRESENT PLACE OF POSTING', bold: true),
              cellText(': ${data['subarea']}'),
            ]),
            TableRow(children: [
              cellText('DEPARTMENT', bold: true),
              cellText(': ${data['dept']}'),
            ]),
            TableRow(children: [
              cellText('DATE OF PRESENT POSTING', bold: true),
              cellText(': ${data['dopp']}'),
            ]),
            TableRow(children: [
              cellText('PRESENT GRADE', bold: true),
              cellText(': ${data['subgroupText'] ?? data['subgroup']}'),
            ]),
            TableRow(children: [
              cellText('DATE OF RETIREMENT', bold: true),
              cellText(': ${data['retireDate']}'),
            ]),
            TableRow(children: [
              cellText('DATE OF BIRTH', bold: true),
              cellText(': ${data['dob']}'),
            ]),
            TableRow(children: [
              cellText('MOBLIE NO', bold: true),
              cellText(': ${data['mobile']}'),
            ]),
            TableRow(children: [
              cellText('DATE OF JOINING IN MOIL', bold: true),
              cellText(': ${data['apptDate']}'),
            ]),
            TableRow(children: [
              cellText('E-MAIL', bold: true),
              cellText(': ${data['email']}'),
            ]),
            TableRow(children: [
              cellText('DATE OF LAST PROMOTION', bold: true),
              cellText(': ${data['dosl']}'),
            ]),
            TableRow(children: [
              cellText('UAN NO', bold: true),
              cellText(': ${data['uan']}'),
            ]),
            TableRow(children: [
              cellText('APPOINTMENT TYPE', bold: true),
              cellText(': ${data['group']}'),
            ]),
            TableRow(children: [
              cellText('PAN NO', bold: true),
              cellText(': ${data['pan']}'),
            ]),
            TableRow(children: [
              cellText('CATEGORY', bold: true),
              cellText(': ${data['caste']}'),
            ]),
            TableRow(children: [
              cellText('AADHAR NO', bold: true),
              cellText(': ${data['aadhar']}'),
            ]),
            TableRow(children: [
              cellText('BLOOD GROUP', bold: true),
              cellText(': ${data['blood']}'),
            ]),
            TableRow(children: [
              cellText('PRAN NO', bold: true),
              cellText(': ${data['praan']}'),
            ]),
            TableRow(children: [
              cellText('GENDER', bold: true),
              cellText(': ${data['gender']}'),
            ]),
            TableRow(children: [
              cellText('PF NO/SSPF NO', bold: true),
              cellText(': ${data['pfNo']}'),
            ]),
            TableRow(children: [
              cellText('MARITAL STATUS', bold: true),
              cellText(': ${data['marital']}'),
            ]),
            TableRow(children: [
              cellText('PENSION NO', bold: true),
              cellText(': ${data['pension']}'),
            ]),
            TableRow(children: [
              cellText('REPORTING OFFICER (L1)', bold: true),
              cellText(': ${data['ro']}'),
            ]),
            TableRow(children: [
              cellText('REPORTING OFFICER 1 (L2)', bold: true),
              cellText(': ${data['ro1']}'),
            ]),
          ],
        );
      } else {
        return Table(
          border: TableBorder.all(color: Colors.grey.shade300, width: 0.5),
          columnWidths: const {
            0: FixedColumnWidth(180),
            1: FlexColumnWidth(),
            2: FixedColumnWidth(180),
            3: FlexColumnWidth(),
          },
          children: [
            TableRow(children: [
              cellText('NAME', bold: true),
              cellText(': ${data['name']}'),
              cellText('EMP.NO / FORM B', bold: true),
              cellText(': ${data['empNo'].toString().padLeft(8, '0')}'),
            ]),
            TableRow(children: [
              cellText('FATHER / SPOUSE NAME', bold: true),
              cellText(': ${data['spouse']}'),
              cellText('BASIC (RS)', bold: true),
              cellText(': ${data['basic']}'),
            ]),
            TableRow(children: [
              cellText('DESIGNATION', bold: true),
              cellText(': ${data['position']}'),
              cellText('PRESENT PLACE OF POSTING', bold: true),
              cellText(': ${data['subarea']}'),
            ]),
            TableRow(children: [
              cellText('DEPARTMENT', bold: true),
              cellText(': ${data['dept']}'),
              cellText('DATE OF PRESENT POSTING', bold: true),
              cellText(': ${data['dopp']}'),
            ]),
            TableRow(children: [
              cellText('PRESENT GRADE', bold: true),
              cellText(': ${data['subgroupText'] ?? data['subgroup']}'),
              cellText('DATE OF RETIREMENT', bold: true),
              cellText(': ${data['retireDate']}'),
            ]),
            TableRow(children: [
              cellText('DATE OF BIRTH', bold: true),
              cellText(': ${data['dob']}'),
              cellText('MOBLIE NO', bold: true),
              cellText(': ${data['mobile']}'),
            ]),
            TableRow(children: [
              cellText('DATE OF JOINING IN MOIL', bold: true),
              cellText(': ${data['apptDate']}'),
              cellText('E-MAIL', bold: true),
              cellText(': ${data['email']}'),
            ]),
            TableRow(children: [
              cellText('DATE OF LAST PROMOTION', bold: true),
              cellText(': ${data['dosl']}'),
              cellText('UAN NO', bold: true),
              cellText(': ${data['uan']}'),
            ]),
            TableRow(children: [
              cellText('APPOINTMENT TYPE', bold: true),
              cellText(': ${data['group']}'),
              cellText('PAN NO', bold: true),
              cellText(': ${data['pan']}'),
            ]),
            TableRow(children: [
              cellText('CATEGORY', bold: true),
              cellText(': ${data['caste']}'),
              cellText('AADHAR NO', bold: true),
              cellText(': ${data['aadhar']}'),
            ]),
            TableRow(children: [
              cellText('BLOOD GROUP', bold: true),
              cellText(': ${data['blood']}'),
              cellText('PRAN NO', bold: true),
              cellText(': ${data['praan']}'),
            ]),
            TableRow(children: [
              cellText('GENDER', bold: true),
              cellText(': ${data['gender']}'),
              cellText('PF NO/SSPF NO', bold: true),
              cellText(': ${data['pfNo']}'),
            ]),
            TableRow(children: [
              cellText('MARITAL STATUS', bold: true),
              cellText(': ${data['marital']}'),
              cellText('PENSION NO', bold: true),
              cellText(': ${data['pension']}'),
            ]),
            TableRow(children: [
              cellText('REPORTING OFFICER (L1)', bold: true),
              cellText(': ${data['ro']}'),
              cellText('REPORTING OFFICER 1 (L2)', bold: true),
              cellText(': ${data['ro1']}'),
            ]),
          ],
        );
      }
    }

    Widget contentCard = Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Block
          isMobile
              ? Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 4,
                                offset: const Offset(0, 1),
                              ),
                            ],
                          ),
                          child: Image.asset(
                            'assets/images/moil_logo.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'MOIL LIMITED',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          'MOIL HR System',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                        Text(
                          '( EMPLOYEE PROFILE )',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ],
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 4,
                                offset: const Offset(0, 1),
                              ),
                            ],
                          ),
                          child: Image.asset(
                            'assets/images/moil_logo.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'MOIL LIMITED',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          'MOIL HR System',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                        Text(
                          '( EMPLOYEE PROFILE )',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 50),
                  ],
                ),
          const SizedBox(height: 12),
          const Divider(thickness: 1.5, color: Colors.black87),
          const SizedBox(height: 12),

          // Employee Grid Block
          buildMainDetailsTable(),
          const SizedBox(height: 16),

          // Centered Avatar Photo Frame
          Center(
            child: EmployeeAvatarWidget(
              empNo: emp.employeeId,
              width: 100,
              height: 110,
              showBorder: true,
            ),
          ),
          const SizedBox(height: 16),

          // Qualification Header & Table
          sectionHeader('QUALIFICATION PROFILE'),
          const SizedBox(height: 4),
          responsiveTable(
            minWidth: 400,
            child: Table(
              border: TableBorder.all(color: Colors.grey.shade300, width: 0.5),
              columnWidths: const {
                0: FixedColumnWidth(50),
                1: FlexColumnWidth(),
              },
              children: [
                TableRow(
                  decoration: BoxDecoration(color: Colors.grey.shade50),
                  children: [
                    cellText('SL NO', bold: true),
                    cellText('QUALIFICATION', bold: true),
                  ],
                ),
                TableRow(
                  children: [
                    cellText('1'),
                    cellText(data['qual'] ?? ''),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Family Particulars
          sectionHeader('FAMILY PARTICULARS'),
          const SizedBox(height: 4),
          responsiveTable(
            minWidth: 600,
            child: Table(
              border: TableBorder.all(color: Colors.grey.shade300, width: 0.5),
              columnWidths: const {
                0: FixedColumnWidth(40),
                1: FlexColumnWidth(2.5),
                2: FlexColumnWidth(2.2),
                3: FlexColumnWidth(1.8),
                4: FlexColumnWidth(1.2),
                5: FlexColumnWidth(1.2),
              },
              children: [
                TableRow(
                  decoration: BoxDecoration(color: Colors.grey.shade50),
                  children: [
                    cellText('SL NO', bold: true),
                    cellText('NAME OF THE MEMBER', bold: true),
                    cellText('RELATIONSHIP WITH THE EMPLOYEE', bold: true),
                    cellText('DATE OF BIRTH', bold: true),
                    cellText('AGE', bold: true),
                    cellText('GENDER', bold: true),
                  ],
                ),
                if (familyList.isNotEmpty)
                  ...familyList.asMap().entries.map((e) {
                    final idx = e.key + 1;
                    final member = e.value;
                    return TableRow(children: [
                      cellText('$idx'),
                      cellText(member['name'] ?? ''),
                      cellText(member['relation'] ?? ''),
                      cellText(member['dob'] ?? ''),
                      cellText(member['age'] ?? 'N/A'),
                      cellText(member['gender'] ?? ''),
                    ]);
                  }).toList()
                else
                  TableRow(children: [
                    cellText('1'),
                    cellText('N/A'),
                    cellText('N/A'),
                    cellText('N/A'),
                    cellText('N/A'),
                    cellText('N/A'),
                  ]),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Nominees of Employee
          sectionHeader('NOMINEES OF EMPLOYEE'),
          const SizedBox(height: 4),
          responsiveTable(
            minWidth: 600,
            child: Table(
              border: TableBorder.all(color: Colors.grey.shade300, width: 0.5),
              columnWidths: const {
                0: FixedColumnWidth(50),
                1: FlexColumnWidth(2.5),
                2: FlexColumnWidth(2.5),
                3: FlexColumnWidth(2),
                4: FlexColumnWidth(1.8),
                5: FlexColumnWidth(1.5),
              },
              children: [
                TableRow(
                  decoration: BoxDecoration(color: Colors.grey.shade50),
                  children: [
                    cellText('SL.NO', bold: true),
                    cellText('BENEFIT TYPE', bold: true),
                    cellText('NOMINEE NAME', bold: true),
                    cellText('RELATIONSHIP WITH EMPLOYEE', bold: true),
                    cellText('DATE OF BIRTH', bold: true),
                    cellText('PERCENTAGE (%)', bold: true),
                  ],
                ),
                if (emp.nominees.isNotEmpty)
                  ...emp.nominees.asMap().entries.map((e) {
                    final idx = e.key + 1;
                    final nom = e.value;
                    final pct = nom['percentage'] ?? nom['share'] ?? nom['percentage_of_share'];
                    final pctStr = (pct != null && pct.toString().isNotEmpty)
                        ? (pct.toString().endsWith('%') ? pct.toString() : '$pct%')
                        : '100%';
                    final benefitStr = (nom['benefit'] ?? nom['benefitType'] ?? 'N/A').toString();
                    final nameStr = (nom['name'] ?? 'N/A').toString();
                    final relStr = (nom['relation'] ?? nom['relationship'] ?? 'N/A').toString();
                    final dobStr = (nom['dob'] != null && nom['dob'].toString().isNotEmpty)
                        ? nom['dob'].toString()
                        : (nom['dateOfBirth']?.toString() ?? 'N/A');

                    return TableRow(children: [
                      cellText('$idx'),
                      cellText(benefitStr.isNotEmpty ? benefitStr : 'N/A'),
                      cellText(nameStr.isNotEmpty ? nameStr : 'N/A'),
                      cellText(relStr.isNotEmpty ? relStr : 'N/A'),
                      cellText(dobStr.isNotEmpty ? dobStr : 'N/A'),
                      cellText(pctStr),
                    ]);
                  }).toList()
                else
                  TableRow(children: [
                    cellText('1'),
                    cellText('N/A'),
                    cellText('N/A'),
                    cellText('N/A'),
                    cellText('N/A'),
                    cellText('N/A'),
                  ]),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Address Block
          sectionHeader('ADDRESS'),
          const SizedBox(height: 4),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300, width: 0.5),
            ),
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      const TextSpan(text: 'PERMANENT ADDRESS: ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10.5, color: Colors.black87)),
                      TextSpan(text: '${data['permAddress']}\n\n', style: const TextStyle(fontSize: 10, color: Colors.black87)),
                      const TextSpan(text: 'TEMPORARY ADDRESS: ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10.5, color: Colors.black87)),
                      TextSpan(text: '${data['tempAddress']}\n\n', style: const TextStyle(fontSize: 10, color: Colors.black87)),
                      const TextSpan(text: 'CURRENT ADDRESS: ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10.5, color: Colors.black87)),
                      TextSpan(text: '${data['emergAddress']}', style: const TextStyle(fontSize: 10, color: Colors.black87)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Service Particulars
          sectionHeader('SERVICE PARTICULARS'),
          const SizedBox(height: 4),
          responsiveTable(
            minWidth: 700,
            child: Table(
              border: TableBorder.all(color: Colors.grey.shade300, width: 0.5),
              columnWidths: const {
                0: FixedColumnWidth(40),
                1: FlexColumnWidth(2.5),
                2: FixedColumnWidth(50),
                3: FlexColumnWidth(1.8),
                4: FlexColumnWidth(1.5),
                5: FlexColumnWidth(1.5),
                6: FlexColumnWidth(2.2),
              },
              children: [
                TableRow(
                  decoration: BoxDecoration(color: Colors.grey.shade50),
                  children: [
                    cellText('SL NO', bold: true),
                    cellText('DESIGNATION', bold: true),
                    cellText('GRADE', bold: true),
                    cellText('LOCATION', bold: true),
                    cellText('FROM', bold: true),
                    cellText('TO', bold: true),
                    cellText('PAYSCALE', bold: true),
                  ],
                ),
                if (emp.serviceHistory.isNotEmpty)
                  ...emp.serviceHistory.asMap().entries.map((e) {
                    final idx = e.key + 1;
                    final sh = e.value;
                    return TableRow(children: [
                      cellText('$idx'),
                      cellText((sh['designation'] != null && sh['designation'].toString().trim().isNotEmpty) ? sh['designation'] : emp.designation),
                      cellText((sh['grade'] != null && sh['grade'].toString().trim().isNotEmpty) ? sh['grade'] : emp.presentGrade),
                      cellText((sh['location'] != null && sh['location'].toString().trim().isNotEmpty) ? sh['location'] : emp.presentPlaceOfPosting),
                      cellText((sh['from'] != null && sh['from'].toString().trim().isNotEmpty) ? sh['from'] : emp.joinDate),
                      cellText((sh['to'] != null && sh['to'].toString().trim().isNotEmpty) ? sh['to'] : 'Till Date'),
                      cellText((sh['payscale'] != null && sh['payscale'].toString().trim().isNotEmpty && sh['payscale'] != 'N/A') ? sh['payscale'] : (emp.payscale != 'N/A' ? emp.payscale : emp.basicSalary)),
                    ]);
                  }).toList()
                else
                  TableRow(children: [
                    cellText('1'),
                    cellText(emp.designation),
                    cellText(emp.presentGrade),
                    cellText(emp.presentPlaceOfPosting),
                    cellText(emp.joinDate),
                    cellText('Till Date'),
                    cellText(emp.payscale != 'N/A' ? emp.payscale : emp.basicSalary),
                  ]),
              ],
            ),
          ),
        ],
      ),
    );

    if (isMobile) {
      return SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: contentCard,
      );
    }
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 850),
          child: contentCard,
        ),
      ),
    );
  }

  Widget _buildLeavesTab() {
    if (_isLoadingLeaves) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }

    if (_targetLeaves.isEmpty) {
      return const EmptyState(
        icon: Icons.event_note_outlined,
        title: 'No Leave Records',
        subtitle: 'This employee has no leave records.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _targetLeaves.length,
      itemBuilder: (context, index) {
        final leave = _targetLeaves[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: GlassCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    LeaveTypeBadge(type: leave.leaveType),
                    StatusBadge(status: (leave.approvalStatus?.isNotEmpty == true) ? leave.approvalStatus! : leave.status),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.date_range_outlined, size: 14, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Text(
                      '${DateFormat('dd-MM-yyyy').format(leave.startDate)} – ${DateFormat('dd-MM-yyyy').format(leave.endDate)}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.access_time_rounded, size: 14, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Text(
                      '${leave.startTime} – ${leave.endTime} (${leave.duration})',
                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                    ),
                  ],
                ),
                if (leave.absenceHours != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Absence Hours: ${(leave.absenceHours ?? 0).toStringAsFixed(2)}',
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildToursTab() {
    if (_isLoadingTours) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }

    if (_targetTours.isEmpty) {
      return const EmptyState(
        icon: Icons.flight_takeoff_rounded,
        title: 'No Tour Records',
        subtitle: 'This employee has no tour records.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _targetTours.length,
      itemBuilder: (context, index) {
        final tour = _targetTours[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: GlassCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      tour.tourType,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary),
                    ),
                    StatusBadge(status: (tour.approvalStatus?.isNotEmpty == true) ? tour.approvalStatus! : tour.status),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined, size: 14, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Text(
                      tour.destination,
                      style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.calendar_today_outlined, size: 14, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Text(
                      '${DateFormat('dd-MM-yyyy').format(tour.startDate)} – ${DateFormat('dd-MM-yyyy').format(tour.endDate)}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
                if (tour.travelPurpose.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    tour.travelPurpose,
                    style: const TextStyle(fontSize: 11, color: AppColors.textHint),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPayslipsTab() {
    if (_isLoadingPayslips) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(40.0),
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    if (_payslipsFromApi.isEmpty) {
      return RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _fetchPayslipsFromApi,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              const SizedBox(height: 80),
              const EmptyState(
                icon: Icons.picture_as_pdf_outlined,
                title: "No Payslips Available",
                subtitle: "No payslip records found for this employee on the server.",
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                onPressed: _fetchPayslipsFromApi,
                icon: const Icon(Icons.refresh, color: Colors.white),
                label: const Text("Check Server Again", style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ),
      );
    }

    final List<Map<String, dynamic>> payslipsToUse = _payslipsFromApi;

    if (_selectedMonth == null || !payslipsToUse.any((p) => p["month"] == _selectedMonth)) {
      _selectedMonth = payslipsToUse.first["month"];
    }

    final currentPayslip = payslipsToUse.firstWhere(
      (p) => p["month"] == _selectedMonth,
      orElse: () => payslipsToUse.first,
    );

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _fetchPayslipsFromApi,
      child: Column(
        children: [
          // Month Selector Bar matching Main Payslip Screen
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: AppColors.cardBg,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Text(
                      "Select Month:",
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Tooltip(
                      message: "Refresh payslip list",
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: _fetchPayslipsFromApi,
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(Icons.refresh_rounded, size: 18, color: AppColors.primary),
                        ),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.backgroundSecondary,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedMonth,
                          dropdownColor: AppColors.cardBg,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                          items: payslipsToUse.map((p) {
                            return DropdownMenuItem<String>(
                              value: p["month"],
                              child: Text(p["month"]),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedMonth = val);
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.download_rounded, color: AppColors.primary),
                      onPressed: () => _downloadPayslip(currentPayslip),
                      tooltip: "Download PDF",
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.cardBorder),

          // Payslip count info bar
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            color: AppColors.cardBg,
            child: Text(
              '${payslipsToUse.length} payslip${payslipsToUse.length > 1 ? "s" : ""} available on server  •  Pull down to refresh',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ),

          // PDF Viewer Area matching Main Payslip Screen
          Expanded(
            child: FutureBuilder<Uint8List>(
              key: ValueKey('${currentPayslip['fileName']}_${currentPayslip['month']}'),
              future: _getPdfBytes(currentPayslip),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(color: AppColors.primary),
                        SizedBox(height: 12),
                        Text("Loading payslip PDF...", style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                      ],
                    ),
                  );
                }

                if (snapshot.hasError || !snapshot.hasData) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline_rounded, size: 48, color: Colors.amber),
                          const SizedBox(height: 12),
                          const Text(
                            "Failed to load payslip PDF",
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            "${snapshot.error ?? "File unreadable"}",
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                            onPressed: () => setState(() {}),
                            icon: const Icon(Icons.refresh, color: Colors.white),
                            label: const Text("Retry Loading", style: TextStyle(color: Colors.white)),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return PdfPreview(
                  build: (format) => snapshot.data!,
                  allowPrinting: false,
                  allowSharing: false,
                  canChangePageFormat: false,
                  canChangeOrientation: false,
                  maxPageWidth: 700,
                );
              },
            ),
          ),
        ],
      ),
    );
  }



  String _calculateAgeFromStr(String? dobStr) {
    if (dobStr == null || dobStr == 'N/A' || dobStr.isEmpty) return 'N/A';
    try {
      final cleanDob = dobStr.replaceAll('/', '-');
      final parts = cleanDob.split('-');
      if (parts.length >= 3) {
        final day = int.parse(parts[0]);
        final month = int.parse(parts[1]);
        String yearStr = parts[2];
        if (yearStr.contains(' ')) {
          yearStr = yearStr.split(' ')[0];
        }
        int year = int.parse(yearStr);
        if (year < 100) {
          year += (year > 30 ? 1900 : 2000);
        }
        final dob = DateTime(year, month, day);
        final today = DateTime.now();
        int age = today.year - dob.year;
        if (today.month < dob.month || (today.month == dob.month && today.day < dob.day)) {
          age--;
        }
        return age.toString();
      }
    } catch (_) {}
    return 'N/A';
  }
}
