// lib/widgets/app_popups.dart
// Luxury enterprise popups and dialogs for MOIL HR System

import 'dart:async';
import 'package:flutter/material.dart';
import '../utils/app_colors.dart';

enum PopupType { success, error, warning, info, confirm }

class AppPopupDialog extends StatelessWidget {
  final PopupType type;
  final String title;
  final String message;
  final Widget? customContent;
  final String primaryButtonText;
  final VoidCallback? onPrimaryPressed;
  final String? secondaryButtonText;
  final VoidCallback? onSecondaryPressed;
  final IconData? customIcon;
  final Color? primaryButtonColor;
  final bool isDestructive;

  const AppPopupDialog({
    super.key,
    required this.type,
    required this.title,
    required this.message,
    this.customContent,
    this.primaryButtonText = 'OK',
    this.onPrimaryPressed,
    this.secondaryButtonText,
    this.onSecondaryPressed,
    this.customIcon,
    this.primaryButtonColor,
    this.isDestructive = false,
  });

  // ─────────────────────────────────────────────────────────────────
  // Static Helper Methods
  // ─────────────────────────────────────────────────────────────────

  static Future<T?> show<T>({
    required BuildContext context,
    required PopupType type,
    required String title,
    required String message,
    Widget? customContent,
    String primaryButtonText = 'OK',
    VoidCallback? onPrimaryPressed,
    String? secondaryButtonText,
    VoidCallback? onSecondaryPressed,
    IconData? customIcon,
    Color? primaryButtonColor,
    bool barrierDismissible = true,
    bool isDestructive = false,
  }) {
    return showGeneralDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierLabel: 'AppPopupDialog',
      barrierColor: Colors.black.withOpacity(0.55),
      transitionDuration: const Duration(milliseconds: 260),
      transitionBuilder: (context, anim1, anim2, child) {
        final curved = CurvedAnimation(parent: anim1, curve: Curves.easeOutBack);
        return ScaleTransition(
          scale: Tween<double>(begin: 0.85, end: 1.0).animate(curved),
          child: FadeTransition(
            opacity: Tween<double>(begin: 0.0, end: 1.0).animate(anim1),
            child: child,
          ),
        );
      },
      pageBuilder: (context, anim1, anim2) {
        return Center(
          child: AppPopupDialog(
            type: type,
            title: title,
            message: message,
            customContent: customContent,
            primaryButtonText: primaryButtonText,
            onPrimaryPressed: onPrimaryPressed,
            secondaryButtonText: secondaryButtonText,
            onSecondaryPressed: onSecondaryPressed,
            customIcon: customIcon,
            primaryButtonColor: primaryButtonColor,
            isDestructive: isDestructive,
          ),
        );
      },
    );
  }

  static Future<void> showSuccess({
    required BuildContext context,
    required String title,
    required String message,
    Widget? customContent,
    String buttonText = 'Got It',
    VoidCallback? onPressed,
  }) {
    return show(
      context: context,
      type: PopupType.success,
      title: title,
      message: message,
      customContent: customContent,
      primaryButtonText: buttonText,
      onPrimaryPressed: onPressed,
    );
  }

  static Future<void> showError({
    required BuildContext context,
    required String title,
    required String message,
    Widget? customContent,
    String buttonText = 'Dismiss',
    VoidCallback? onPressed,
  }) {
    return show(
      context: context,
      type: PopupType.error,
      title: title,
      message: message,
      customContent: customContent,
      primaryButtonText: buttonText,
      onPrimaryPressed: onPressed,
      isDestructive: true,
    );
  }

  static Future<void> showWarning({
    required BuildContext context,
    required String title,
    required String message,
    Widget? customContent,
    String buttonText = 'Understood',
    VoidCallback? onPressed,
  }) {
    return show(
      context: context,
      type: PopupType.warning,
      title: title,
      message: message,
      customContent: customContent,
      primaryButtonText: buttonText,
      onPrimaryPressed: onPressed,
    );
  }

  static Future<void> showInfo({
    required BuildContext context,
    required String title,
    required String message,
    Widget? customContent,
    String buttonText = 'OK',
    VoidCallback? onPressed,
  }) {
    return show(
      context: context,
      type: PopupType.info,
      title: title,
      message: message,
      customContent: customContent,
      primaryButtonText: buttonText,
      onPrimaryPressed: onPressed,
    );
  }

  static Future<bool?> showConfirm({
    required BuildContext context,
    required String title,
    required String message,
    String confirmText = 'Confirm',
    String cancelText = 'Cancel',
    bool isDestructive = false,
    IconData? icon,
    Widget? customContent,
  }) {
    return show<bool>(
      context: context,
      type: isDestructive ? PopupType.error : PopupType.confirm,
      title: title,
      message: message,
      customContent: customContent,
      primaryButtonText: confirmText,
      secondaryButtonText: cancelText,
      isDestructive: isDestructive,
      customIcon: icon,
      onPrimaryPressed: () => Navigator.of(context).pop(true),
      onSecondaryPressed: () => Navigator.of(context).pop(false),
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // Visual Configurations
  // ─────────────────────────────────────────────────────────────────

  LinearGradient get _badgeGradient {
    switch (type) {
      case PopupType.success:
        return const LinearGradient(
          colors: [Color(0xFF10B981), Color(0xFF059669)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case PopupType.error:
        return const LinearGradient(
          colors: [Color(0xFFEF4444), Color(0xFFDC2626)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case PopupType.warning:
        return const LinearGradient(
          colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case PopupType.info:
        return const LinearGradient(
          colors: [Color(0xFF232B8C), Color(0xFF3F51B5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case PopupType.confirm:
        return const LinearGradient(
          colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
    }
  }

  Color get _glowColor {
    switch (type) {
      case PopupType.success:
        return const Color(0xFF10B981);
      case PopupType.error:
        return const Color(0xFFEF4444);
      case PopupType.warning:
        return const Color(0xFFF59E0B);
      case PopupType.info:
        return const Color(0xFF232B8C);
      case PopupType.confirm:
        return const Color(0xFF3B82F6);
    }
  }

  IconData get _icon {
    if (customIcon != null) return customIcon!;
    switch (type) {
      case PopupType.success:
        return Icons.check_circle_rounded;
      case PopupType.error:
        return Icons.error_rounded;
      case PopupType.warning:
        return Icons.warning_amber_rounded;
      case PopupType.info:
        return Icons.info_rounded;
      case PopupType.confirm:
        return Icons.help_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      elevation: 0,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.12),
                blurRadius: 32,
                offset: const Offset(0, 16),
              ),
              BoxShadow(
                color: _glowColor.withOpacity(0.06),
                blurRadius: 20,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top decorative accent line
              Container(
                height: 5,
                decoration: BoxDecoration(
                  gradient: _badgeGradient,
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Elevated Glowing Icon Badge
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: _badgeGradient,
                        boxShadow: [
                          BoxShadow(
                            color: _glowColor.withOpacity(0.35),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                        border: Border.all(color: Colors.white, width: 3),
                      ),
                      child: Center(
                        child: Icon(
                          _icon,
                          color: Colors.white,
                          size: 34,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Dialog Title
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Dialog Message
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13.5,
                        height: 1.45,
                        fontWeight: FontWeight.w400,
                      ),
                    ),

                    // Optional Custom Content (e.g. details card, chips)
                    if (customContent != null) ...[
                      const SizedBox(height: 16),
                      customContent!,
                    ],

                    const SizedBox(height: 24),

                    // Buttons Row
                    Row(
                      children: [
                        if (secondaryButtonText != null) ...[
                          Expanded(
                            child: Material(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(12),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: onSecondaryPressed ?? () => Navigator.of(context).pop(),
                                child: Container(
                                  height: 44,
                                  alignment: Alignment.center,
                                  child: Text(
                                    secondaryButtonText!,
                                    style: const TextStyle(
                                      color: Color(0xFF475569),
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            child: Ink(
                              height: 44,
                              decoration: BoxDecoration(
                                gradient: isDestructive
                                    ? const LinearGradient(
                                        colors: [Color(0xFFEF4444), Color(0xFFDC2626)],
                                      )
                                    : (primaryButtonColor != null
                                        ? LinearGradient(
                                            colors: [primaryButtonColor!, primaryButtonColor!],
                                          )
                                        : _badgeGradient),
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: (isDestructive ? const Color(0xFFEF4444) : _glowColor).withOpacity(0.3),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: onPrimaryPressed ?? () => Navigator.of(context).pop(),
                                child: Container(
                                  alignment: Alignment.center,
                                  child: Text(
                                    primaryButtonText,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// Domain-Specific Attractive Popup Helpers
// ─────────────────────────────────────────────────────────────────

class LeaveConflictPopupContent extends StatelessWidget {
  final String leaveType;
  final String existingLeaveType;
  final String dateRange;
  final String status;
  final String? ruleCategory;

  const LeaveConflictPopupContent({
    super.key,
    required this.leaveType,
    required this.existingLeaveType,
    required this.dateRange,
    required this.status,
    this.ruleCategory,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.error.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.rule_rounded, color: AppColors.error, size: 16),
              ),
              const SizedBox(width: 8),
              const Text(
                'Policy Conflict Details',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _detailRow('New Request:', leaveType),
          const SizedBox(height: 6),
          _detailRow('Conflicting With:', existingLeaveType),
          const SizedBox(height: 6),
          _detailRow('Existing Dates:', dateRange),
          const SizedBox(height: 6),
          _detailRow('Current Status:', status, isStatus: true),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value, {bool isStatus = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              color: isStatus ? AppColors.warning : AppColors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class LeaveSubmissionSuccessPopupContent extends StatelessWidget {
  final String leaveType;
  final String startDate;
  final String endDate;
  final String duration;
  final String processor;
  final String? note;

  const LeaveSubmissionSuccessPopupContent({
    super.key,
    required this.leaveType,
    required this.startDate,
    required this.endDate,
    required this.duration,
    required this.processor,
    this.note,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFBBF7D0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.check_circle_outline, color: AppColors.success, size: 16),
              ),
              const SizedBox(width: 8),
              const Text(
                'Application Summary',
                style: TextStyle(
                  color: Color(0xFF166534),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _itemRow('Leave Type:', leaveType),
          const SizedBox(height: 6),
          _itemRow('Duration:', '$startDate to $endDate ($duration)'),
          const SizedBox(height: 6),
          _itemRow('Approver:', processor),
          if (note != null && note!.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            _itemRow('Reason:', note!),
          ],
        ],
      ),
    );
  }

  Widget _itemRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 85,
          child: Text(
            label,
            style: const TextStyle(
              color: Color(0xFF15803D),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: Color(0xFF14532D),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
