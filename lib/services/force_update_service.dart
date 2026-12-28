// // lib/services/force_update_service.dart
// // Production Force Update Service for MOIL HR System (iOS & Android)

// import 'dart:convert';
// import 'dart:io';
// import 'package:flutter/foundation.dart';
// import 'package:flutter/material.dart';
// import 'package:http/http.dart' as http;
// import 'package:package_info_plus/package_info_plus.dart';
// import 'package:url_launcher/url_launcher.dart';
// import '../utils/app_colors.dart';
// import '../utils/app_config.dart';

// class ForceUpdateService {
//   ForceUpdateService._();

//   static bool _isDialogShowing = false;

//   /// Check app version against backend API and display force or optional update dialog
//   static Future<void> checkForUpdate(BuildContext context, {bool isManualCheck = false}) async {
//     // Force update check commented out / disabled
//     const bool isForceUpdateEnabled = false;
//     if (!isForceUpdateEnabled) return;

//     // Force update logic is primarily for mobile platforms (Android & iOS)
//     if (kIsWeb) return;

//     try {
//       final packageInfo = await PackageInfo.fromPlatform();
//       final currentVersion = packageInfo.version; // e.g. "1.0.0"

//       final String platformName = Platform.isAndroid ? 'android' : (Platform.isIOS ? 'ios' : 'android');
//       final Uri url = Uri.parse('${AppConfig.baseUrl}/api/app-version?platform=$platformName&version=$currentVersion');

//       final response = await http.get(url).timeout(const Duration(seconds: 6));

//       if (response.statusCode != 200) {
//         if (isManualCheck && context.mounted) {
//           _showSnackBar(context, 'Unable to check for updates. Please try again later.');
//         }
//         return;
//       }

//       final data = jsonDecode(response.body);
//       if (data == null || data['success'] != true) return;

//       // Extract version details
//       final String minVersion = (data['min_version'] ?? '1.0.0').toString();
//       final String latestVersion = (data['latest_version'] ?? currentVersion).toString();
//       final bool forceFlag = data['force_update'] == true;
//       final String storeUrl = (data['store_url'] ?? '').toString();
//       final String title = data['title']?.toString() ?? 'Update Required';
//       final String message = data['message']?.toString() ??
//           'A new version of MOIL HR System is available. Please update the application to continue.';
//       final List<String> releaseNotes = (data['release_notes'] is List)
//           ? List<String>.from(data['release_notes'].map((e) => e.toString()))
//           : [
//               'Brand new modern UI for Leaves, Tours, Holidays, and Payslips',
//               'Performance optimizations and stability fixes',
//               'Enhanced data security and authentication'
//             ];

//       final bool isLowerThanMin = compareVersions(currentVersion, minVersion) < 0;
//       final bool isLowerThanLatest = compareVersions(currentVersion, latestVersion) < 0;

//       final bool isForceUpdate = isLowerThanMin || (forceFlag && isLowerThanLatest);
//       final bool isFlexibleUpdate = !isForceUpdate && isLowerThanLatest;

//       if ((isForceUpdate || isFlexibleUpdate) && context.mounted) {
//         _showUpdateDialog(
//           context: context,
//           currentVersion: currentVersion,
//           latestVersion: latestVersion,
//           isForce: isForceUpdate,
//           title: isForceUpdate ? title : 'New Update Available',
//           message: message,
//           releaseNotes: releaseNotes,
//           storeUrl: storeUrl,
//         );
//       } else if (isManualCheck && context.mounted) {
//         _showSnackBar(context, 'You are on the latest version ($currentVersion).');
//       }
//     } catch (e) {
//       debugPrint('[ForceUpdateService] Error checking app version: $e');
//       if (isManualCheck && context.mounted) {
//         _showSnackBar(context, 'Error checking for updates. Please check your internet connection.');
//       }
//     }
//   }

//   /// Semver version comparison
//   /// Returns -1 if v1 < v2, 0 if v1 == v2, 1 if v1 > v2
//   static int compareVersions(String v1, String v2) {
//     try {
//       final clean1 = v1.split('+').first.trim();
//       final clean2 = v2.split('+').first.trim();

//       final parts1 = clean1.split('.').map((e) => int.tryParse(e) ?? 0).toList();
//       final parts2 = clean2.split('.').map((e) => int.tryParse(e) ?? 0).toList();

//       final maxLen = parts1.length > parts2.length ? parts1.length : parts2.length;
//       for (int i = 0; i < maxLen; i++) {
//         final p1 = i < parts1.length ? parts1[i] : 0;
//         final p2 = i < parts2.length ? parts2[i] : 0;
//         if (p1 < p2) return -1;
//         if (p1 > p2) return 1;
//       }
//       return 0;
//     } catch (_) {
//       return 0;
//     }
//   }

//   static Future<void> _launchStore(String storeUrl) async {
//     try {
//       String finalUrl = storeUrl.trim();
//       if (Platform.isAndroid) {
//         finalUrl = 'https://play.google.com/store/apps/details?id=com.moil.hrsystem';
//       } else if (finalUrl.isEmpty) {
//         if (Platform.isIOS) {
//           finalUrl = 'https://apps.apple.com/app/id6470000000';
//         }
//       }

//       final uri = Uri.parse(finalUrl);
//       if (await canLaunchUrl(uri)) {
//         await launchUrl(uri, mode: LaunchMode.externalApplication);
//       } else {
//         await launchUrl(uri, mode: LaunchMode.platformDefault);
//       }
//     } catch (e) {
//       debugPrint('[ForceUpdateService] Failed to launch store URL: $e');
//     }
//   }

//   static void _showUpdateDialog({
//     required BuildContext context,
//     required String currentVersion,
//     required String latestVersion,
//     required bool isForce,
//     required String title,
//     required String message,
//     required List<String> releaseNotes,
//     required String storeUrl,
//   }) {
//     if (_isDialogShowing) return;
//     _isDialogShowing = true;

//     showDialog(
//       context: context,
//       barrierDismissible: !isForce,
//       builder: (dialogCtx) {
//         return PopScope(
//           canPop: !isForce,
//           child: Dialog(
//             backgroundColor: Colors.transparent,
//             insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
//             child: Container(
//               constraints: const BoxConstraints(maxWidth: 420),
//               decoration: BoxDecoration(
//                 color: Colors.white,
//                 borderRadius: BorderRadius.circular(24),
//                 boxShadow: [
//                   BoxShadow(
//                     color: Colors.black.withValues(alpha: 0.18),
//                     blurRadius: 30,
//                     offset: const Offset(0, 10),
//                   ),
//                 ],
//               ),
//               child: Column(
//                 mainAxisSize: MainAxisSize.min,
//                 crossAxisAlignment: CrossAxisAlignment.stretch,
//                 children: [
//                   // Top Graphic Banner
//                   Container(
//                     padding: const EdgeInsets.symmetric(vertical: 24),
//                     decoration: const BoxDecoration(
//                       gradient: LinearGradient(
//                         colors: [Color(0xFF0F1538), Color(0xFF1B2261)],
//                         begin: Alignment.topLeft,
//                         end: Alignment.bottomRight,
//                       ),
//                       borderRadius: BorderRadius.only(
//                         topLeft: Radius.circular(24),
//                         topRight: Radius.circular(24),
//                       ),
//                     ),
//                     child: Column(
//                       children: [
//                         Container(
//                           width: 68,
//                           height: 68,
//                           padding: const EdgeInsets.all(10),
//                           decoration: BoxDecoration(
//                             shape: BoxShape.circle,
//                             color: Colors.white,
//                             boxShadow: [
//                               BoxShadow(
//                                 color: Colors.black.withValues(alpha: 0.18),
//                                 blurRadius: 10,
//                                 offset: const Offset(0, 3),
//                               ),
//                             ],
//                           ),
//                           child: Image.asset(
//                             'assets/images/moil_logo.png',
//                             fit: BoxFit.contain,
//                           ),
//                         ),
//                         const SizedBox(height: 12),
//                         Container(
//                           padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
//                           decoration: BoxDecoration(
//                             color: Colors.white.withValues(alpha: 0.15),
//                             borderRadius: BorderRadius.circular(20),
//                             border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
//                           ),
//                           child: Text(
//                             isForce ? 'CRITICAL UPDATE' : 'NEW RELEASE',
//                             style: const TextStyle(
//                               color: Colors.white,
//                               fontSize: 11,
//                               fontWeight: FontWeight.w800,
//                               letterSpacing: 1.2,
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),

//                   // Content Body
//                   Padding(
//                     padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Text(
//                           title,
//                           style: const TextStyle(
//                             fontSize: 20,
//                             fontWeight: FontWeight.w800,
//                             color: AppColors.textPrimary,
//                             letterSpacing: -0.3,
//                           ),
//                         ),
//                         const SizedBox(height: 6),
//                         Row(
//                           children: [
//                             Container(
//                               padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
//                               decoration: BoxDecoration(
//                                 color: const Color(0xFFF1F5F9),
//                                 borderRadius: BorderRadius.circular(6),
//                                 border: Border.all(color: const Color(0xFFCBD5E1)),
//                               ),
//                               child: Text(
//                                 'Installed: v$currentVersion',
//                                 style: const TextStyle(
//                                   color: Color(0xFF64748B),
//                                   fontSize: 11,
//                                   fontWeight: FontWeight.w600,
//                                 ),
//                               ),
//                             ),
//                             const SizedBox(width: 8),
//                             const Icon(Icons.arrow_forward_rounded, size: 14, color: Color(0xFF94A3B8)),
//                             const SizedBox(width: 8),
//                             Container(
//                               padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
//                               decoration: BoxDecoration(
//                                 color: AppColors.success.withValues(alpha: 0.12),
//                                 borderRadius: BorderRadius.circular(6),
//                                 border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
//                               ),
//                               child: Text(
//                                 'Available: v$latestVersion',
//                                 style: const TextStyle(
//                                   color: AppColors.success,
//                                   fontSize: 11,
//                                   fontWeight: FontWeight.w700,
//                                 ),
//                               ),
//                             ),
//                           ],
//                         ),
//                         const SizedBox(height: 14),
//                         Text(
//                           message,
//                           style: const TextStyle(
//                             fontSize: 13.5,
//                             color: AppColors.textSecondary,
//                             height: 1.45,
//                           ),
//                         ),
//                         if (releaseNotes.isNotEmpty) ...[
//                           const SizedBox(height: 14),
//                           Container(
//                             padding: const EdgeInsets.all(12),
//                             decoration: BoxDecoration(
//                               color: const Color(0xFFF8FAFC),
//                               borderRadius: BorderRadius.circular(12),
//                               border: Border.all(color: const Color(0xFFE2E8F0)),
//                             ),
//                             child: Column(
//                               crossAxisAlignment: CrossAxisAlignment.start,
//                               children: [
//                                 const Text(
//                                   "What's New:",
//                                   style: TextStyle(
//                                     fontSize: 12,
//                                     fontWeight: FontWeight.w700,
//                                     color: AppColors.textPrimary,
//                                   ),
//                                 ),
//                                 const SizedBox(height: 6),
//                                 ...releaseNotes.map(
//                                   (note) => Padding(
//                                     padding: const EdgeInsets.only(bottom: 4),
//                                     child: Row(
//                                       crossAxisAlignment: CrossAxisAlignment.start,
//                                       children: [
//                                         const Padding(
//                                           padding: EdgeInsets.only(top: 4, right: 6),
//                                           child: Icon(
//                                             Icons.check_circle_rounded,
//                                             size: 13,
//                                             color: AppColors.primary,
//                                           ),
//                                         ),
//                                         Expanded(
//                                           child: Text(
//                                             note,
//                                             style: const TextStyle(
//                                               fontSize: 12,
//                                               color: AppColors.textSecondary,
//                                               height: 1.35,
//                                             ),
//                                           ),
//                                         ),
//                                       ],
//                                     ),
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ),
//                         ],
//                         const SizedBox(height: 20),

//                         // Action Buttons
//                         Row(
//                           children: [
//                             if (!isForce) ...[
//                               Expanded(
//                                 child: OutlinedButton(
//                                   onPressed: () {
//                                     _isDialogShowing = false;
//                                     Navigator.of(dialogCtx).pop();
//                                   },
//                                   style: OutlinedButton.styleFrom(
//                                     side: const BorderSide(color: Color(0xFFCBD5E1)),
//                                     padding: const EdgeInsets.symmetric(vertical: 14),
//                                     shape: RoundedRectangleBorder(
//                                       borderRadius: BorderRadius.circular(12),
//                                     ),
//                                   ),
//                                   child: const Text(
//                                     'Later',
//                                     style: TextStyle(
//                                       color: Color(0xFF64748B),
//                                       fontSize: 14,
//                                       fontWeight: FontWeight.w700,
//                                     ),
//                                   ),
//                                 ),
//                               ),
//                               const SizedBox(width: 12),
//                             ],
//                             Expanded(
//                               flex: isForce ? 1 : 2,
//                               child: Container(
//                                 decoration: BoxDecoration(
//                                   gradient: const LinearGradient(
//                                     colors: [Color(0xFF232B8C), Color(0xFF3F51B5)],
//                                     begin: Alignment.centerLeft,
//                                     end: Alignment.centerRight,
//                                   ),
//                                   borderRadius: BorderRadius.circular(12),
//                                   boxShadow: [
//                                     BoxShadow(
//                                       color: const Color(0xFF232B8C).withValues(alpha: 0.35),
//                                       blurRadius: 12,
//                                       offset: const Offset(0, 4),
//                                     ),
//                                   ],
//                                 ),
//                                 child: ElevatedButton.icon(
//                                   onPressed: () => _launchStore(storeUrl),
//                                   icon: Icon(
//                                     Platform.isIOS ? Icons.apple_rounded : Icons.shop_rounded,
//                                     size: 18,
//                                     color: Colors.white,
//                                   ),
//                                   label: Text(
//                                     Platform.isIOS ? 'Update on App Store' : 'Update on Play Store',
//                                     style: const TextStyle(
//                                       color: Colors.white,
//                                       fontSize: 14,
//                                       fontWeight: FontWeight.w700,
//                                     ),
//                                   ),
//                                   style: ElevatedButton.styleFrom(
//                                     backgroundColor: Colors.transparent,
//                                     shadowColor: Colors.transparent,
//                                     padding: const EdgeInsets.symmetric(vertical: 14),
//                                     shape: RoundedRectangleBorder(
//                                       borderRadius: BorderRadius.circular(12),
//                                     ),
//                                   ),
//                                 ),
//                               ),
//                             ),
//                           ],
//                         ),
//                       ],
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         );
//       },
//     ).then((_) {
//       _isDialogShowing = false;
//     });
//   }

//   static void _showSnackBar(BuildContext context, String msg) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Text(msg),
//         behavior: SnackBarBehavior.floating,
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
//       ),
//     );
//   }
// }
