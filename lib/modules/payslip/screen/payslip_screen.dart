// lib/modules/payslip/screen/payslip_screen.dart
// Executive, Responsive MOIL Payslip Screen matching Application Theme & Design System

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/app_config.dart';
import '../../../utils/api_client.dart';
import '../../../widgets/app_widgets.dart';
import '../../auth/controller/auth_controller.dart';
import '../../bottom_nav_bar/controller/bottom_nav_bar_controller.dart';
import '../utils/payslip_pdf_helper.dart';

class PayslipScreen extends StatefulWidget {
  const PayslipScreen({super.key});

  @override
  State<PayslipScreen> createState() => _PayslipScreenState();
}

class _PayslipScreenState extends State<PayslipScreen> {
  List<Map<String, dynamic>> _payslips = [];
  String? _selectedMonth;
  bool _isLoadingPayslips = false;
  bool _isActionProcessing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchPayslipsFromApi();
    });
  }

  Future<void> _fetchPayslipsFromApi() async {
    setState(() => _isLoadingPayslips = true);
    try {
      final auth = context.read<AuthController>();
      final empId = auth.user?.employeeId ?? '';
      final cleanId = empId.trim().replaceAll(RegExp('^0+'), '');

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
            });
          }
          if (mounted) {
            setState(() {
              _payslips = fetchedList;
              if (_selectedMonth == null || !_payslips.any((p) => p['month'] == _selectedMonth)) {
                _selectedMonth = _payslips.first['month'];
              }
            });
          }
        } else {
          if (mounted) {
            setState(() {
              _payslips = [];
              _selectedMonth = null;
            });
          }
        }
      }
    } catch (e) {
      debugPrint('Error fetching payslips list: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoadingPayslips = false);
      }
    }
  }

  /// Fetch PDF bytes with triple fallback: Static URL -> API Route -> Native SAP Generator
  Future<Uint8List> _getPdfBytes(Map<String, dynamic> payslip) async {
    final String? downloadUrl = payslip['downloadUrl'];
    final String? fileName = payslip['fileName'];
    final String month = payslip['month'] ?? 'Current Month';
    final String currentEmpId = mounted ? (context.read<AuthController>().user?.employeeId ?? '4428') : '4428';

    // Attempt 1: Static public URL (Nginx cached)
    if (downloadUrl != null && downloadUrl.isNotEmpty) {
      try {
        final res = await http.get(
          Uri.parse(downloadUrl),
          headers: {'Accept': 'application/pdf, */*'},
        ).timeout(const Duration(seconds: 12));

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
        ).timeout(const Duration(seconds: 12));

        if (res.statusCode == 200 && res.bodyBytes.length > 100) {
          final header = String.fromCharCodes(res.bodyBytes.take(4));
          if (header == '%PDF') {
            return res.bodyBytes;
          }
        }
      } catch (e) {
        debugPrint('API download route error: $e');
      }
    }

    // Attempt 3: High-fidelity native SAP payslip generator fallback
    try {
      final generatedBytes = await PayslipPdfHelper.generatePayslipPdfBytes(
        month,
        employeeId: currentEmpId,
      );
      if (generatedBytes.isNotEmpty) {
        return generatedBytes;
      }
    } catch (e) {
      debugPrint('Local generator fallback error: $e');
    }

    throw Exception('Unable to load payslip PDF. Please check network connection.');
  }

  Future<void> _downloadPayslip(Map<String, dynamic>? payslip) async {
    if (payslip == null || _isActionProcessing) return;
    setState(() => _isActionProcessing = true);
    try {
      final pdfBytes = await _getPdfBytes(payslip);
      final String filename = payslip['fileName'] ?? 'Payslip_${payslip['month'].toString().replaceAll(' ', '_')}.pdf';
      await Printing.sharePdf(bytes: pdfBytes, filename: filename);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Download failed: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _isActionProcessing = false);
    }
  }

  Future<void> _printPayslip(Map<String, dynamic>? payslip) async {
    if (payslip == null || _isActionProcessing) return;
    setState(() => _isActionProcessing = true);
    try {
      final pdfBytes = await _getPdfBytes(payslip);
      final String filename = payslip['fileName'] ?? 'Payslip_${payslip['month'].toString().replaceAll(' ', '_')}.pdf';
      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdfBytes,
        name: filename,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Print failed: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _isActionProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, dynamic>? currentPayslip = _payslips.isNotEmpty
        ? _payslips.firstWhere(
            (p) => p['month'] == _selectedMonth,
            orElse: () => _payslips.first,
          )
        : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: CustomAppBar(
        title: 'Payslip',
        showLogo: true,
        showBack: true,
        onBackPressed: () {
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
            return;
          }
          try {
            final navBar = context.read<BottomNavBarController>();
            if (navBar.selectedIndex != 0) {
              navBar.setSelectedIndex(0);
            }
          } catch (_) {}
        },
      ),
      body: _isLoadingPayslips
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppColors.primary),
                  SizedBox(height: 14),
                  Text(
                    'Loading verified payslips...',
                    style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _fetchPayslipsFromApi,
              child: _payslips.isEmpty
                  ? Center(
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.08),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.receipt_long_rounded, size: 40, color: AppColors.primary),
                            ),
                            const SizedBox(height: 18),
                            const Text(
                              'No Payslips Available',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'No payslip documents found on server for this employee.\nPlease check back after the payroll processing cycle.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppColors.textSecondary, fontSize: 13.5, height: 1.4),
                            ),
                            const SizedBox(height: 20),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: _fetchPayslipsFromApi,
                              icon: const Icon(Icons.refresh_rounded, color: Colors.white, size: 18),
                              label: const Text('Check Server Again', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      ),
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final double maxWidth = constraints.maxWidth;
                        final bool isMobile = maxWidth < 700;

                        return Column(
                          children: [
                            // ─── 1. Top Control Bar (GlassCard) ───
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: isMobile ? 12 : 16,
                                vertical: isMobile ? 10 : 12,
                              ),
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 1000),
                                  child: _buildControlCard(currentPayslip, isMobile),
                                ),
                              ),
                            ),

                            // ─── 2. Full-View Official Payslip ───
                            Expanded(
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 1000),
                                  child: Container(
                                    margin: EdgeInsets.fromLTRB(
                                      isMobile ? 12 : 16,
                                      0,
                                      isMobile ? 12 : 16,
                                      isMobile ? 12 : 16,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: AppColors.cardBorder),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFF0F1538).withValues(alpha: 0.06),
                                          blurRadius: 16,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: PdfPreview(
                                      key: ValueKey('${currentPayslip?['fileName']}_${currentPayslip?['month']}'),
                                      build: (format) => _getPdfBytes(currentPayslip!),
                                      useActions: false,
                                      allowPrinting: false,
                                      allowSharing: false,
                                      canChangePageFormat: false,
                                      canChangeOrientation: false,
                                      canDebug: false,
                                      maxPageWidth: isMobile
                                          ? (maxWidth - 40).clamp(280.0, 750.0)
                                          : 780.0,
                                      scrollViewDecoration: const BoxDecoration(
                                        color: AppColors.background,
                                      ),
                                      pdfPreviewPageDecoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(8),
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(0xFF0F1538).withValues(alpha: 0.08),
                                            blurRadius: 12,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      loadingWidget: const Center(
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            CircularProgressIndicator(color: AppColors.primary),
                                            SizedBox(height: 14),
                                            Text(
                                              'Rendering official payslip...',
                                              style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
                                            ),
                                          ],
                                        ),
                                      ),
                                      onError: (context, error) => Center(
                                        child: Padding(
                                          padding: const EdgeInsets.all(24.0),
                                          child: Column(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              const Icon(Icons.error_outline_rounded, size: 48, color: Colors.amber),
                                              const SizedBox(height: 12),
                                              const Text(
                                                'Failed to load payslip PDF',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 16,
                                                  color: AppColors.textPrimary,
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              Text(
                                                '$error',
                                                textAlign: TextAlign.center,
                                                style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                                              ),
                                              const SizedBox(height: 16),
                                              ElevatedButton.icon(
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: AppColors.primary,
                                                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                                ),
                                                onPressed: () => setState(() {}),
                                                icon: const Icon(Icons.refresh_rounded, color: Colors.white, size: 18),
                                                label: const Text('Retry Loading', style: TextStyle(color: Colors.white)),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
            ),
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // Top Control Card (Month Selector & Actions)
  // ─────────────────────────────────────────────────────────────────
  Widget _buildControlCard(Map<String, dynamic>? currentPayslip, bool isMobile) {
    final monthDropdown = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.calendar_month_rounded, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedMonth,
              dropdownColor: AppColors.cardBg,
              icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textSecondary, size: 20),
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
              items: _payslips.map((p) {
                return DropdownMenuItem<String>(
                  value: p['month'],
                  child: Text(p['month']),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null && val != _selectedMonth) {
                  setState(() => _selectedMonth = val);
                }
              },
            ),
          ),
        ],
      ),
    );

    final refreshButton = IconButton(
      tooltip: 'Refresh list from server',
      icon: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: const Icon(Icons.refresh_rounded, size: 18, color: AppColors.primary),
      ),
      onPressed: _fetchPayslipsFromApi,
    );

    final statusPill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF10B981).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: Color(0xFF10B981),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '${_payslips.length} Verified Slip${_payslips.length > 1 ? 's' : ''}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF047857),
            ),
          ),
        ],
      ),
    );

    final downloadButton = ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      onPressed: _isActionProcessing ? null : () => _downloadPayslip(currentPayslip),
      icon: _isActionProcessing
          ? const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            )
          : const Icon(Icons.download_rounded, size: 17),
      label: const Text(
        'Download',
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
      ),
    );

    final printButton = OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        backgroundColor: Colors.white,
        side: const BorderSide(color: AppColors.cardBorder),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      onPressed: _isActionProcessing ? null : () => _printPayslip(currentPayslip),
      icon: const Icon(Icons.print_rounded, size: 17),
      label: const Text(
        'Print',
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
      ),
    );

    if (isMobile) {
      return GlassCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(child: monthDropdown),
                const SizedBox(width: 6),
                refreshButton,
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                statusPill,
                const Spacer(),
                Expanded(child: downloadButton),
                const SizedBox(width: 8),
                Expanded(child: printButton),
              ],
            ),
          ],
        ),
      );
    }

    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          monthDropdown,
          const SizedBox(width: 6),
          refreshButton,
          const SizedBox(width: 12),
          statusPill,
          const Spacer(),
          downloadButton,
          const SizedBox(width: 10),
          printButton,
        ],
      ),
    );
  }
}
