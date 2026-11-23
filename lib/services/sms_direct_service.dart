import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../utils/app_config.dart';

/// Direct MyVI Gateway SMS Service with automatic Web CORS fallback (Postman-style server proxy)
class SmsDirectService {
  static const String authUrl = 'https://cts.myvi.in:8443/ManageSms/api/AuthJwt/Authenticate';
  static const String sendSmsUrl = 'https://cts.myvi.in:8443/ManageSms/api/sms/Createsms/json/apikey=ng6q1u';

  static const String authUsername = 'managesms';
  static const String authPassword = 'f9e5f1dbcb1d155c505be2b925b32ac9237a3e8d';

  static const String defaultMobile = '';
  static const String senderId = 'MOILHO';

  static String? _cachedToken;
  static DateTime? _tokenExpiry;

  /// Obtain JWT Auth Token directly from MyVI Gateway Auth API, or via proxy on Web
  static Future<String?> getAuthToken() async {
    if (_cachedToken != null &&
        _tokenExpiry != null &&
        DateTime.now().isBefore(_tokenExpiry!)) {
      return _cachedToken;
    }

    if (kIsWeb) {
      try {
        final proxyRes = await http.get(Uri.parse('${AppConfig.baseUrl}/api/sms/token'));
        if (proxyRes.statusCode == 200) {
          final decoded = jsonDecode(proxyRes.body);
          final token = decoded['token']?.toString().trim() ?? '';
          if (token.isNotEmpty) {
            _cachedToken = token;
            _tokenExpiry = DateTime.now().add(const Duration(minutes: 50));
            return token;
          }
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('[SMS Auth Proxy Exception] $e');
        }
      }
      return null;
    }

    try {
      final response = await http.post(
        Uri.parse(authUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': authUsername,
          'password': authPassword,
        }),
      );

      if (response.statusCode == 200) {
        final token = response.body.trim().replaceAll('"', '');
        if (token.isNotEmpty) {
          _cachedToken = token;
          _tokenExpiry = DateTime.now().add(const Duration(minutes: 50));
          return token;
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[SMS Auth Direct Exception] $e');
      }
    }

    return null;
  }

  /// Helper to sanitize and resolve actual 10-digit mobile number
  static String? resolveMobile(String? mobileNumber) {
    if (mobileNumber == null || mobileNumber.trim().isEmpty) return null;
    final digits = mobileNumber.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 10) return digits;
    if (digits.length > 10 && digits.startsWith('91')) return digits.substring(digits.length - 10);
    if (digits.length >= 10) return digits.substring(digits.length - 10);
    return digits.isNotEmpty ? digits : null;
  }

  /// Direct SMS dispatch directly to MyVI API, or via proxy on Web
  static Future<bool> sendSms({
    required String script,
    required String dltTemplateId,
    String? mobileNumber,
  }) async {
    final targetPhone = resolveMobile(mobileNumber);
    if (targetPhone == null || targetPhone.isEmpty) {
      if (kDebugMode) {
        debugPrint('[SMS Direct Service] No valid mobile number provided. Skipping SMS.');
      }
      return false;
    }

    if (kIsWeb) {
      try {
        final proxyRes = await http.post(
          Uri.parse('${AppConfig.baseUrl}/api/send-sms'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'mobile': targetPhone,
            'script': script,
            'dlt_template_id': dltTemplateId,
          }),
        );
        if (kDebugMode) {
          debugPrint('[SMS Proxy Response] Code: ${proxyRes.statusCode} | Body: ${proxyRes.body}');
        }
        return proxyRes.statusCode == 200;
      } catch (e) {
        if (kDebugMode) {
          debugPrint('[SMS Proxy Dispatch Exception] $e');
        }
        return false;
      }
    }

    try {
      final token = await getAuthToken();
      final headers = <String, String>{
        'Content-Type': 'application/json',
      };
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final payload = {
        'msisdn': targetPhone,
        'script': script,
        'unicode': '0',
        'senderid': senderId,
        'pingbackurl': '',
        'DLTTemplateid': dltTemplateId,
      };

      final response = await http.post(
        Uri.parse(sendSmsUrl),
        headers: headers,
        body: jsonEncode(payload),
      );

      if (response.statusCode == 200) {
        if (kDebugMode) {
          debugPrint('[SMS Direct Success] To: $targetPhone | Response: ${response.body}');
        }
        return true;
      } else {
        if (kDebugMode) {
          debugPrint('[SMS Direct Failed] Code: ${response.statusCode} | Body: ${response.body}');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[SMS Dispatch Exception] $e');
      }
    }
    return false;
  }

  // Format Helper: Name with Salutation (e.g. Mr. Raja Talathoti)
  static String formatName(String? name) {
    if (name == null || name.trim().isEmpty) return 'Mr. Employee';
    final trimmed = name.trim();
    if (RegExp(r'^(Mr|Ms|Mrs|Dr)\b', caseSensitive: false).hasMatch(trimmed)) {
      return trimmed;
    }
    return 'Mr. $trimmed';
  }

  // Format Helper: Date as DD.MM.YYYY
  static String formatDate(dynamic dateInput) {
    if (dateInput == null) return '01.01.2026';
    final str = dateInput.toString().trim();
    if (RegExp(r'^\d{2}\.\d{2}\.\d{4}$').hasMatch(str)) return str;
    if (RegExp(r'^\d{4}[-/]\d{2}[-/]\d{2}').hasMatch(str)) {
      final parts = str.split('T')[0].split(' ')[0].split(RegExp(r'[-/]'));
      return '${parts[2]}.${parts[1]}.${parts[0]}';
    }
    if (RegExp(r'^\d{2}[-/]\d{2}[-/]\d{4}').hasMatch(str)) {
      final parts = str.split('T')[0].split(' ')[0].split(RegExp(r'[-/]'));
      return '${parts[0]}.${parts[1]}.${parts[2]}';
    }
    final d = DateTime.tryParse(str);
    if (d == null) return str;
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    return '$day.$month.${d.year}';
  }

  // Format Helper: Days count
  static String formatDays(dynamic days) {
    final num = int.tryParse(days.toString()) ?? 1;
    return num.toString();
  }

  // ───────────────────────────────────────────────────────────────────────────
  // MOIL DLT SMS TEMPLATES (1 - 9)
  // ───────────────────────────────────────────────────────────────────────────

  /// Template 1: Leave Applied (to Approver)
  /// DLT ID: 1107163177301329708
  /// Script: {#var#} has applied for {#var#} from {#var#} to {#var#} through ESS. Kindly take necessary action in this regard. MOIL Limited
  static Future<bool> sendLeaveAppliedSms({
    required String applicantName,
    required String leaveType,
    required String startDate,
    required String endDate,
    String? mobileNumber,
  }) async {
    final name = formatName(applicantName);
    final sDate = formatDate(startDate);
    final eDate = formatDate(endDate);
    final script = '$name has applied for $leaveType from $sDate to $eDate through ESS. Kindly take necessary action in this regard. MOIL Limited';
    const dltTemplateId = '1107163177301329708';

    return await sendSms(script: script, dltTemplateId: dltTemplateId, mobileNumber: mobileNumber);
  }

  /// Template 2: Leave Approved (to Applicant)
  /// DLT ID: 1107163177311027634
  /// Script: {#var#} has approved your application for {#var#} from {#var#} to {#var#} through ESS. This is for your information. MOIL Limited
  static Future<bool> sendLeaveApprovedSms({
    required String approverName,
    required String leaveType,
    required String startDate,
    required String endDate,
    String? mobileNumber,
  }) async {
    final name = formatName(approverName);
    final sDate = formatDate(startDate);
    final eDate = formatDate(endDate);
    final script = '$name has approved your application for $leaveType from $sDate to $eDate through ESS. This is for your information. MOIL Limited';
    const dltTemplateId = '1107163177311027634';

    return await sendSms(script: script, dltTemplateId: dltTemplateId, mobileNumber: mobileNumber);
  }

  /// Template 3: Leave Rejected (to Applicant)
  /// DLT ID: 1107163177318779886
  /// Script: {#var#} has rejected your application for {#var#} from {#var#} to {#var#} through ESS. This is for your information. MOIL Limited
  static Future<bool> sendLeaveRejectedSms({
    required String approverName,
    required String leaveType,
    required String startDate,
    required String endDate,
    int? stage = 1,
    String? mobileNumber,
  }) async {
    final name = formatName(approverName);
    final sDate = formatDate(startDate);
    final eDate = formatDate(endDate);
    final script = '$name has rejected your application for $leaveType from $sDate to $eDate through ESS. This is for your information. MOIL Limited';
    const dltTemplateId = '1107163177318779886';

    return await sendSms(script: script, dltTemplateId: dltTemplateId, mobileNumber: mobileNumber);
  }

  /// Template 4: Leave Encashment Approved
  /// DLT ID: 1107165717011044676
  /// Script: {#var#} leave encashment request for {#var#} days has been approved by {#var#} Kindly process. MOIL Limited
  static Future<bool> sendLeaveEncashApprovedSms({
    required String applicantName,
    required String approverName,
    required dynamic days,
    String? mobileNumber,
  }) async {
    final appName = formatName(applicantName);
    final apprName = formatName(approverName);
    final d = formatDays(days);
    final script = '$appName leave encashment request for $d days has been approved by $apprName Kindly process. MOIL Limited';
    const dltTemplateId = '1107165717011044676';

    return await sendSms(script: script, dltTemplateId: dltTemplateId, mobileNumber: mobileNumber);
  }

  /// Template 5: Leave Encashment Rejected
  /// DLT ID: 1107165717016334079
  /// Script: Your leave encashment request for {#var#}days has been Rejected. This is for your information. MOIL Limited
  static Future<bool> sendLeaveEncashRejectedSms({
    required dynamic days,
    String? applicantName,
    String? approverName,
    String? mobileNumber,
  }) async {
    final d = formatDays(days);
    final script = 'Your leave encashment request for ${d}days has been Rejected. This is for your information. MOIL Limited';
    const dltTemplateId = '1107165717016334079';

    return await sendSms(script: script, dltTemplateId: dltTemplateId, mobileNumber: mobileNumber);
  }

  /// Template 6: Leave Encashment Applied (Variant A)
  /// DLT ID: 1107165717026952826
  /// Script: {#var#}has applied for{#var#} &lv_days& days encashment of leave through ESS.  This is for your needful. MOIL Limited
  static Future<bool> sendLeaveEncashAppliedVariantSms({
    required String applicantName,
    required dynamic days,
    String? mobileNumber,
  }) async {
    final appName = formatName(applicantName);
    final d = formatDays(days);
    final script = '${appName}has applied for $d days encashment of leave through ESS.  This is for your needful. MOIL Limited';
    const dltTemplateId = '1107165717026952826';

    return await sendSms(script: script, dltTemplateId: dltTemplateId, mobileNumber: mobileNumber);
  }

  /// Template 7: Leave Encashment Applied (Variant B - Standard)
  /// DLT ID: 1107165901001503660
  /// Script: {#var#} has applied for {#var#} days encashment of leave through ESS.  This is for your needful. MOIL Limited
  static Future<bool> sendLeaveEncashAppliedSms({
    required String applicantName,
    required dynamic days,
    String? mobileNumber,
  }) async {
    final appName = formatName(applicantName);
    final d = formatDays(days);
    final script = '$appName has applied for $d days encashment of leave through ESS.  This is for your needful. MOIL Limited';
    const dltTemplateId = '1107165901001503660';

    return await sendSms(script: script, dltTemplateId: dltTemplateId, mobileNumber: mobileNumber);
  }

  /// Template 8: Leave L1 Approved (Sent to L2)
  /// DLT ID: 1107165916221536406
  /// Script: {#var#}   {#var#} has applied for {#var#} from  {#var#} to {#var#} through ESS, which is approved by  {#var#} {#var#}. This is for your needful. MOIL Limited
  static Future<bool> sendLeaveL1ApprovedSms({
    required String applicantName,
    required String leaveType,
    required String startDate,
    required String endDate,
    required String l1Name,
    String? title,
    String? l1Title,
    String? mobileNumber,
  }) async {
    final appTitle = title ?? 'Mr.';
    final appName = applicantName.trim();
    final sDate = formatDate(startDate);
    final eDate = formatDate(endDate);
    final apprTitle = l1Title ?? 'Mr.';
    final apprName = l1Name.trim();

    final script = '$appTitle   $appName has applied for $leaveType from  $sDate to $eDate through ESS, which is approved by  $apprTitle $apprName. This is for your needful. MOIL Limited';
    const dltTemplateId = '1107165916221536406';

    return await sendSms(script: script, dltTemplateId: dltTemplateId, mobileNumber: mobileNumber);
  }

  /// Template 9: Application Noted
  /// DLT ID: 1107177547706676415
  /// Script: {#alp#} has noted your application for {#alp#} from {#alp#} to {#alp#} through ESS. This is for your information. MOIL Limited
  static Future<bool> sendApplicationNotedSms({
    required String actorName,
    required String leaveType,
    required String startDate,
    required String endDate,
    String? mobileNumber,
  }) async {
    final name = formatName(actorName);
    final sDate = formatDate(startDate);
    final eDate = formatDate(endDate);
    final script = '$name has noted your application for $leaveType from $sDate to $eDate through ESS. This is for your information. MOIL Limited';
    const dltTemplateId = '1107177547706676415';

    return await sendSms(script: script, dltTemplateId: dltTemplateId, mobileNumber: mobileNumber);
  }
}
