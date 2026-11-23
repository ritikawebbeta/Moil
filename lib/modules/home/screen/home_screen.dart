// lib/modules/home/screen/home_screen.dart
// Executive MOIL HR Portal Home Screen with brand-aligned luxury theme

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../utils/app_colors.dart';
import '../../../widgets/employee_avatar_widget.dart';
import '../../../widgets/app_widgets.dart';
import '../../auth/controller/auth_controller.dart';
import '../../bottom_nav_bar/controller/bottom_nav_bar_controller.dart';
import '../../leave/controller/leave_controller.dart';
import '../../notifications/controller/notification_controller.dart';
import '../../notifications/screen/notifications_screen.dart';
import '../../leave/screen/leave_screen.dart';
import '../../tour/screen/tour_screen.dart';
import '../../payslip/screen/payslip_screen.dart';
import '../../holiday/screen/holiday_screen.dart';
import '../../approval/screen/approval_screen.dart';
import '../../profile/screen/profile_screen.dart';
import '../../profile/screen/employee_directory_screen.dart';
import '../../../model/leave_model.dart';
import '../../profile/controller/profile_controller.dart';
import '../../tour/controller/tour_controller.dart';
import '../../../model/tour_model.dart';
import '../../../model/user_model.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const int _defaultLeavesCount = 5;
  static const int _defaultToursCount = 5;
  bool _isLeavesExpanded = false;
  bool _isToursExpanded = false;

  void _checkReportingOfficers(UserModel user) {
    final ro = (user.reportingOfficer ?? '').trim().replaceAll(RegExp('^0+'), '');
    final ro1 = (user.reportingOfficer1 ?? '').trim().replaceAll(RegExp('^0+'), '');

    final roName = (user.reportingOfficerName ?? '').trim();
    final ro1Name = (user.reportingOfficer1Name ?? '').trim();

    bool hasRo = ro.isNotEmpty && ro != '0' && ro != 'N/A';
    bool hasRo1 = ro1.isNotEmpty && ro1 != '0' && ro1 != 'N/A';

    bool isRoNameMissing = hasRo &&
        (roName.isEmpty || roName == ro || roName == '0' || roName.toLowerCase() == 'n/a');
    bool isRo1NameMissing = hasRo1 &&
        (ro1Name.isEmpty || ro1Name == ro1 || ro1Name == '0' || ro1Name.toLowerCase() == 'n/a');

    bool bothMissing = !hasRo && !hasRo1;
    bool nameMissing = isRoNameMissing || isRo1NameMissing;

    if (bothMissing || nameMissing) {
      if (!mounted) return;
      AppPopupDialog.showWarning(
        context: context,
        title: 'Reporting Officer Required',
        message:
            'Please contact Head Office to configure your assigned Reporting Officers for leave and workflow processing.',
        buttonText: 'Understood',
      );
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthController>();
      if (auth.user != null) {
        final profileCtrl = context.read<ProfileController>();
        if (profileCtrl.employee == null) {
          profileCtrl.fetchEmployeeProfile(auth.user!.employeeId);
        }
        final tourCtrl = context.read<TourController>();
        if (tourCtrl.tours.isEmpty) {
          tourCtrl.fetchTours(auth.user!.employeeId);
        }

        final leaveCtrl = context.read<LeaveController>();
        leaveCtrl.fetchLeaves(auth.user!.employeeId);
        leaveCtrl.fetchBalances(auth.user!.employeeId);

        _checkReportingOfficers(auth.user!);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: GradientBackground(
        child: SafeArea(
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: _buildHeader(context)),
              SliverToBoxAdapter(child: _buildWelcomeBanner(context)),
              SliverToBoxAdapter(child: _buildQuickStats(context)),
              SliverToBoxAdapter(child: _buildModuleGrid(context)),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: isDesktop
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _buildRecentLeaves(context)),
                            const SizedBox(width: 16),
                            Expanded(child: _buildRecentTours(context)),
                          ],
                        )
                      : Column(
                          children: [
                            _buildRecentLeaves(context),
                            const SizedBox(height: 12),
                            _buildRecentTours(context),
                          ],
                        ),
                ),
              ),
              const SliverToBoxAdapter(
                child: SizedBox(height: 32),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _navigateToLeaveQuota(BuildContext context) {
    final isWeb = MediaQuery.of(context).size.width >= 850;
    context.read<LeaveController>().setActiveTabIndex(1);

    final navCtrl = context.read<BottomNavBarController>();
    if (isWeb) {
      navCtrl.setSelectedIndex(11);
    } else {
      navCtrl.setSelectedIndex(1);
    }
  }

  // ─────────────────────────────────────────────────────────────────
  // 1. Executive Top Bar / Greeting
  // ─────────────────────────────────────────────────────────────────
  Widget _buildHeader(BuildContext context) {
    final user = context.watch<AuthController>().user;
    final notifController = context.watch<NotificationController>();

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // User Avatar with luxury outline
          GestureDetector(
            onTap: () {
              final navCtrl = context.read<BottomNavBarController>();
              navCtrl.setSelectedIndex(3);
            },
            child: Container(
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.accent],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.18),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: EmployeeAvatarWidget(
                empNo: user?.employeeId ?? '',
                width: 48,
                height: 48,
                borderRadius: BorderRadius.circular(24),
                showBorder: false,
              ),
            ),
          ),
          const SizedBox(width: 14),

          // Name, Greeting, and Personnel ID Pill
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      _getGreeting(),
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      _getGreetingIcon(),
                      color: const Color(0xFFF59E0B),
                      size: 16,
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      user?.name ?? 'MOIL Employee',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.primary.withOpacity(0.18)),
                      ),
                      child: Text(
                        '#${user?.employeeId ?? '000000'}',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  (user != null && user.designation.isNotEmpty)
                      ? user.designation
                      : 'MOIL Enterprise Employee',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Notifications Bell Button
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.cardBorder),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.notifications_outlined,
                    color: AppColors.primary,
                    size: 22,
                  ),
                ),
                if (notifController.unreadCount > 0)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.error.withOpacity(0.35),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                      child: Center(
                        child: Text(
                          '${notifController.unreadCount}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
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

  // ─────────────────────────────────────────────────────────────────
  // 2. Executive Welcome Banner Card
  // ─────────────────────────────────────────────────────────────────
  Widget _buildWelcomeBanner(BuildContext context) {
    final navCtrl = context.read<BottomNavBarController>();
    final isWeb = MediaQuery.of(context).size.width > 800;
    final today = DateFormat('EEEE, dd MMMM yyyy').format(DateTime.now());

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF141A4E), Color(0xFF232B8C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF232B8C).withOpacity(0.28),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Background decorative circular patterns
          Positioned(
            right: -24,
            top: -24,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.04),
              ),
            ),
          ),
          Positioned(
            right: 40,
            bottom: -30,
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.03),
              ),
            ),
          ),

          // Content
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          'assets/images/moil_logo.png',
                          width: 18,
                          height: 18,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'MOIL LIMITED',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'MOIL HR System',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                today,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.85),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        if (isWeb) {
                          navCtrl.setSelectedIndex(8);
                        } else {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const LeaveScreen(initialTabIndex: 2)),
                          );
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.add_circle_outline_rounded,
                                color: AppColors.primary, size: 18),
                            SizedBox(width: 6),
                            Text(
                              'Apply Leave',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Material(
                    color: Colors.white.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        context.read<TourController>().setStartInApplyMode(true);
                        if (isWeb) {
                          navCtrl.setSelectedIndex(2);
                        } else {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const TourScreen(initialApply: true)),
                          );
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.flight_takeoff_rounded,
                                color: Colors.white, size: 18),
                            SizedBox(width: 6),
                            Text(
                              'Request Tour',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // 3. Leave Balance Overview (2x2 Balanced Grid on Mobile)
  // ─────────────────────────────────────────────────────────────────
  Widget _buildQuickStats(BuildContext context) {
    final leaveController = context.watch<LeaveController>();
    final width = MediaQuery.of(context).size.width;

    double baseEl = 185.50;
    double baseCl = 10.50;
    double baseHpl = 107.00;
    double baseOp = 2.00;

    double baseElEnt = 215.50;
    double baseClEnt = 12.00;
    double baseHplEnt = 107.00;
    double baseOpEnt = 2.00;

    for (var b in leaveController.balances) {
      final name = b.timeAccount.toLowerCase();
      if (name.contains('earned')) {
        baseEl = b.entitlementMinusPlanned;
        baseElEnt = b.entitlement;
      } else if (name.contains('casual')) {
        baseCl = b.entitlementMinusPlanned;
        baseClEnt = b.entitlement;
      } else if (name.contains('hpl')) {
        baseHpl = b.entitlementMinusPlanned;
        baseHplEnt = b.entitlement;
      } else if (name.contains('optional')) {
        baseOp = b.entitlementMinusPlanned;
        baseOpEnt = b.entitlement;
      }
    }

    final cards = [
      _LeaveStatCard(
        code: 'EL',
        title: 'Earned Leave',
        balance: baseEl,
        entitlement: baseElEnt,
        icon: Icons.beach_access_rounded,
        color: AppColors.primary,
      ),
      _LeaveStatCard(
        code: 'CL',
        title: 'Casual Leave',
        balance: baseCl,
        entitlement: baseClEnt,
        icon: Icons.event_available_rounded,
        color: const Color(0xFFF59E0B),
      ),
      _LeaveStatCard(
        code: 'HPL',
        title: 'Half Pay Leave',
        balance: baseHpl,
        entitlement: baseHplEnt,
        icon: Icons.healing_rounded,
        color: const Color(0xFF10B981),
      ),
      _LeaveStatCard(
        code: 'RH',
        title: 'Optional Leave',
        balance: baseOp,
        entitlement: baseOpEnt,
        icon: Icons.celebration_rounded,
        color: const Color(0xFF8B5CF6),
      ),
    ];

    Widget layout;
    if (width >= 1100) {
      // 4 cards in a row
      layout = Row(
        children: cards
            .map((c) => Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: c,
                  ),
                ))
            .toList(),
      );
    } else {
      // 2x2 grid on mobile and tablet
      layout = Column(
        children: [
          Row(
            children: [
              Expanded(child: cards[0]),
              const SizedBox(width: 10),
              Expanded(child: cards[1]),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: cards[2]),
              const SizedBox(width: 10),
              Expanded(child: cards[3]),
            ],
          ),
        ],
      );
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 22, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.pie_chart_outline_rounded,
                      color: AppColors.primary, size: 21),
                  SizedBox(width: 8),
                  Text(
                    'Leave Balance',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 17.5,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
              InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: () => _navigateToLeaveQuota(context),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Details',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(width: 2),
                      Icon(Icons.chevron_right_rounded,
                          color: AppColors.primary, size: 18),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          layout,
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // 4. Quick Services / Modules Grid
  // ─────────────────────────────────────────────────────────────────
  Widget _buildModuleGrid(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isWeb = width > 800;

    final navBarController = context.read<BottomNavBarController>();
    final profileController = context.watch<ProfileController>();
    final isReportingOfficer = profileController.employees.isNotEmpty;

    final modules = [
      _ModuleItem(
        title: 'Leave',
        subtitle: 'Apply & Status',
        icon: Icons.event_note_rounded,
        color: AppColors.primary,
        onTap: () {
          if (isWeb) {
            navBarController.setSelectedIndex(1);
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LeaveScreen()),
            );
          }
        },
      ),
      _ModuleItem(
        title: 'Tour',
        subtitle: 'Travel Desk',
        icon: Icons.flight_takeoff_rounded,
        color: const Color(0xFF0284C7),
        onTap: () {
          if (isWeb) {
            navBarController.setSelectedIndex(2);
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TourScreen()),
            );
          }
        },
      ),
      _ModuleItem(
        title: 'Payslip',
        subtitle: 'Monthly Slips',
        icon: Icons.receipt_long_rounded,
        color: const Color(0xFF059669),
        onTap: () {
          if (isWeb) {
            navBarController.setSelectedIndex(5);
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PayslipScreen()),
            );
          }
        },
      ),
      _ModuleItem(
        title: 'Holiday',
        subtitle: 'MOIL 2026',
        icon: Icons.calendar_month_rounded,
        color: const Color(0xFFD97706),
        onTap: () {
          if (isWeb) {
            navBarController.setSelectedIndex(6);
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const HolidayScreen()),
            );
          }
        },
      ),
      if (isReportingOfficer)
        _ModuleItem(
          title: 'Directory',
          subtitle: 'Team Contacts',
          icon: Icons.groups_rounded,
          color: const Color(0xFF0F766E),
          onTap: () {
            if (isWeb) {
              navBarController.setSelectedIndex(4);
            } else {
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const EmployeeDirectoryScreen()),
              );
            }
          },
        ),
      if (isReportingOfficer)
        _ModuleItem(
          title: 'Approvals',
          subtitle: 'Pending Task',
          icon: Icons.verified_user_rounded,
          color: const Color(0xFF7C3AED),
          onTap: () {
            if (isWeb) {
              navBarController.setSelectedIndex(7);
            } else {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ApprovalScreen()),
              );
            }
          },
        ),
      _ModuleItem(
        title: 'Profile',
        subtitle: 'My Account',
        icon: Icons.badge_outlined,
        color: const Color(0xFFDB2777),
        onTap: () {
          if (isWeb) {
            navBarController.setSelectedIndex(3);
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfileScreen()),
            );
          }
        },
      ),
      _ModuleItem(
        title: 'Alerts',
        subtitle: 'Notices & SMS',
        icon: Icons.notifications_active_outlined,
        color: const Color(0xFFEA580C),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const NotificationsScreen()),
          );
        },
      ),
    ];

    final int crossAxisCount;
    final double childAspectRatio;
    final double iconBoxSize;
    final double iconSize;
    final double titleFontSize;
    final double subtitleFontSize;

    if (width >= 1100) {
      crossAxisCount = 8;
      childAspectRatio = 0.95;
      iconBoxSize = 46;
      iconSize = 24;
      titleFontSize = 13.5;
      subtitleFontSize = 11;
    } else if (width >= 650) {
      crossAxisCount = 4;
      childAspectRatio = 1.05;
      iconBoxSize = 46;
      iconSize = 24;
      titleFontSize = 13.5;
      subtitleFontSize = 11;
    } else if (width < 360) {
      // Very small mobile screens
      crossAxisCount = 3;
      childAspectRatio = 0.85;
      iconBoxSize = 40;
      iconSize = 22;
      titleFontSize = 12.5;
      subtitleFontSize = 10;
    } else {
      // Standard mobile screens (360px - 649px)
      crossAxisCount = 4;
      childAspectRatio = 0.68; // Guaranteed no vertical overflow
      iconBoxSize = 40;
      iconSize = 22;
      titleFontSize = 12.5;
      subtitleFontSize = 10;
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 22, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.grid_view_rounded, color: AppColors.primary, size: 21),
              SizedBox(width: 8),
              Text(
                'Quick Services',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 17.5,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: childAspectRatio,
            ),
            itemCount: modules.length,
            itemBuilder: (context, index) {
              final m = modules[index];
              return Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: m.onTap,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.cardBorder),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.02),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: iconBoxSize,
                          height: iconBoxSize,
                          decoration: BoxDecoration(
                            color: m.color.withOpacity(0.10),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(m.icon, color: m.color, size: iconSize),
                        ),
                        const SizedBox(height: 6),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              m.title,
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: titleFontSize,
                                fontWeight: FontWeight.w700,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              m.subtitle,
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: subtitleFontSize,
                                fontWeight: FontWeight.w500,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // 5. Recent Leaves Feed
  // ─────────────────────────────────────────────────────────────────
  Widget _buildRecentLeaves(BuildContext context) {
    final leaveController = context.watch<LeaveController>();
    final navCtrl = context.read<BottomNavBarController>();
    final isWeb = MediaQuery.of(context).size.width > 800;

    final recentLeaves = List<LeaveModel>.from(leaveController.leaves)
      ..sort((a, b) {
        final aTime = a.appliedOn ?? a.startDate;
        final bTime = b.appliedOn ?? b.startDate;
        return bTime.compareTo(aTime);
      });
    final leavesToShow = _isLeavesExpanded
        ? recentLeaves
        : recentLeaves.take(_defaultLeavesCount).toList();

    return Container(
      margin: const EdgeInsets.only(top: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.history_rounded, color: AppColors.primary, size: 21),
                  SizedBox(width: 8),
                  Text(
                    'Leaves Till Date',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 17.5,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
              InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: () {
                  if (isWeb) {
                    navCtrl.setSelectedIndex(1);
                  } else {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const LeaveScreen()),
                    );
                  }
                },
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Text(
                    'View All',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (recentLeaves.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: const Center(
                child: Column(
                  children: [
                    Icon(Icons.event_available_outlined,
                        color: AppColors.textHint, size: 36),
                    SizedBox(height: 8),
                    Text(
                      'No leave records found',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            Column(
              children: leavesToShow
                  .map((leave) => _LeaveListTile(
                        leave: leave,
                        onTap: () => _showLeaveDetailPopup(context, leave),
                      ))
                  .toList(),
            ),
            if (recentLeaves.length > _defaultLeavesCount) ...[
              const SizedBox(height: 8),
              Center(
                child: TextButton.icon(
                  onPressed: () => setState(() => _isLeavesExpanded = !_isLeavesExpanded),
                  icon: Icon(
                    _isLeavesExpanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: 20,
                    color: AppColors.primary,
                  ),
                  label: Text(
                    _isLeavesExpanded ? 'View Less' : 'View More',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // 6. Recent Tours Feed
  // ─────────────────────────────────────────────────────────────────
  Widget _buildRecentTours(BuildContext context) {
    final tourController = context.watch<TourController>();
    final navCtrl = context.read<BottomNavBarController>();
    final isWeb = MediaQuery.of(context).size.width > 800;

    final tours = tourController.tours;
    final toursToShow = _isToursExpanded
        ? tours
        : tours.take(_defaultToursCount).toList();

    return Container(
      margin: const EdgeInsets.only(top: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.travel_explore_rounded,
                      color: Color(0xFF0284C7), size: 21),
                  SizedBox(width: 8),
                  Text(
                    'Tours Till Date',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 17.5,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
              InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: () {
                  if (isWeb) {
                    navCtrl.setSelectedIndex(2);
                  } else {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const TourScreen()),
                    );
                  }
                },
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Text(
                    'View All',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (tours.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: const Center(
                child: Column(
                  children: [
                    Icon(Icons.flight_takeoff_outlined,
                        color: AppColors.textHint, size: 36),
                    SizedBox(height: 8),
                    Text(
                      'No tour records found',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            Column(
              children: toursToShow
                  .map((tour) => _TourListTile(
                        tour: tour,
                        onTap: () => _showTourDetailPopup(context, tour),
                      ))
                  .toList(),
            ),
            if (tours.length > _defaultToursCount) ...[
              const SizedBox(height: 8),
              Center(
                child: TextButton.icon(
                  onPressed: () => setState(() => _isToursExpanded = !_isToursExpanded),
                  icon: Icon(
                    _isToursExpanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: 20,
                    color: AppColors.primary,
                  ),
                  label: Text(
                    _isToursExpanded ? 'View Less' : 'View More',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // Helper Methods
  // ─────────────────────────────────────────────────────────────────
  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning,';
    if (hour < 17) return 'Good Afternoon,';
    return 'Good Evening,';
  }

  IconData _getGreetingIcon() {
    final hour = DateTime.now().hour;
    if (hour < 12) return Icons.wb_sunny_rounded;
    if (hour < 17) return Icons.wb_sunny_outlined;
    return Icons.nights_stay_rounded;
  }

  String _resolveOfficerName(String? val) {
    if (val == null) return '-';
    final clean = val.trim();
    if (clean.isEmpty || clean == '-' || clean == '0' || clean.toLowerCase() == 'n/a' || clean.toLowerCase() == 'null') {
      return '-';
    }
    if (clean.contains('(') && clean.contains(')')) {
      final namePart = clean.split('(').first.trim();
      if (namePart.isNotEmpty && !RegExp(r'^\d+$').hasMatch(namePart)) {
        return namePart;
      }
    }
    final cleanId = clean.replaceAll(RegExp('^0+'), '').replaceAll('(', '').replaceAll(')', '').trim();
    if (ProfileController.rawEmployees.isNotEmpty) {
      final match = ProfileController.rawEmployees.firstWhere(
        (e) => (e['empNo']?.toString().replaceAll(RegExp('^0+'), '') == cleanId),
        orElse: () => <String, dynamic>{},
      );
      if (match.isNotEmpty && match['name'] != null) {
        final name = match['name'].toString().trim();
        if (name.isNotEmpty && name != '0' && name.toLowerCase() != 'null' && name.toLowerCase() != 'n/a') {
          return name;
        }
      }
    }
    return clean;
  }

  Widget _buildPopupDetailRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 125,
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFF64748B),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const Text(
            ': ',
            style: TextStyle(
              color: Color(0xFF94A3B8),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: valueColor ?? AppColors.textPrimary,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showLeaveDetailPopup(BuildContext context, LeaveModel leave) {
    final startStr = DateFormat('dd MMM yyyy').format(leave.startDate);
    final endStr = DateFormat('dd MMM yyyy').format(leave.endDate);
    final isSameDate = leave.startDate.year == leave.endDate.year &&
        leave.startDate.month == leave.endDate.month &&
        leave.startDate.day == leave.endDate.day;
    final dateRange = isSameDate ? startStr : '$startStr – $endStr';

    final status = (leave.approvalStatus?.isNotEmpty == true)
        ? leave.approvalStatus!
        : leave.status;

    final authUser = context.read<AuthController>().user;
    final currentUserName = authUser?.name?.toLowerCase().trim() ?? '';
    final currentUserEmpId = authUser?.employeeId?.replaceAll(RegExp('^0+'), '').trim() ?? '';

    // Resolving Approving Officer 1 and Approving Officer 2
    String l1Name = _resolveOfficerName(leave.processor);
    if (l1Name == '-' || l1Name.isEmpty) {
      l1Name = _resolveOfficerName(authUser?.reportingOfficerName ?? authUser?.reportingOfficer);
    }
    String l2Name = _resolveOfficerName(leave.processor1);
    if (l2Name == '-' || l2Name.isEmpty) {
      l2Name = _resolveOfficerName(authUser?.reportingOfficer1Name ?? authUser?.reportingOfficer1);
    }

    final hasL2 = l2Name.isNotEmpty && l2Name != '-' && l2Name != '0' && l2Name.toLowerCase() != l1Name.toLowerCase();

    // Guard: approverName must NEVER be the applicant themselves
    String activeApprover = '';
    if (leave.approverName != null &&
        leave.approverName!.isNotEmpty &&
        leave.approverName != '-' &&
        leave.approverName != '0') {
      final appNameLower = leave.approverName!.toLowerCase().trim();
      final isSelf = (currentUserName.isNotEmpty && (appNameLower == currentUserName || appNameLower.contains(currentUserName) || currentUserName.contains(appNameLower))) ||
                     (currentUserEmpId.isNotEmpty && appNameLower == currentUserEmpId);
      if (!isSelf) {
        activeApprover = leave.approverName!;
      }
    }

    final rawStatus = leave.status.toLowerCase().trim();
    final isActioned = rawStatus.contains('approved') || rawStatus.contains('rejected') || rawStatus.contains('posted') || rawStatus.contains('pending l2') || rawStatus.contains('in process l2') || (leave.approvedOn != null);

    AppPopupDialog.show(
      context: context,
      type: PopupType.info,
      title: leave.leaveType.isNotEmpty ? leave.leaveType : 'Leave Application',
      message: 'Leave Application Details',
      customIcon: Icons.event_note_rounded,
      primaryButtonText: 'Close',
      customContent: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.52,
        ),
        child: SingleChildScrollView(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header Badge Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    StatusBadge(status: status),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        leave.duration.isNotEmpty ? leave.duration : 'Full Day',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 22, color: Color(0xFFE2E8F0)),

                if (leave.id.isNotEmpty && leave.id != '0')
                  _buildPopupDetailRow('Application ID', leave.id),
                _buildPopupDetailRow('Period', dateRange),
                if (leave.startTime != '00:00:00' && leave.startTime.isNotEmpty)
                  _buildPopupDetailRow('Time Range', '${leave.startTime} – ${leave.endTime}'),
                if (leave.used != null && leave.used!.isNotEmpty && leave.used != 'N/A')
                  _buildPopupDetailRow('Absence Days', leave.used!)
                else if (leave.absenceHours != null && leave.absenceHours! > 0)
                  _buildPopupDetailRow('Absence Hours', '${leave.absenceHours} hrs'),
                if (l1Name != '-' && l1Name.isNotEmpty)
                  _buildPopupDetailRow('Approving Officer 1', l1Name),
                if (hasL2)
                  _buildPopupDetailRow('Approving Officer 2', l2Name),
                if (isActioned && activeApprover.isNotEmpty && activeApprover != '-' && activeApprover != l1Name && activeApprover != l2Name)
                  _buildPopupDetailRow('Actioned By', activeApprover),
                if (leave.appliedOn != null)
                  _buildPopupDetailRow(
                    'Applied On',
                    DateFormat('dd MMM yyyy, hh:mm a').format(leave.appliedOn!.toLocal()),
                  ),
                if (isActioned && leave.approvedOn != null)
                  _buildPopupDetailRow(
                    'Actioned On',
                    DateFormat('dd MMM yyyy, hh:mm a').format(leave.approvedOn!.toLocal()),
                  )
                else if (!isActioned)
                  _buildPopupDetailRow(
                    'Actioned On',
                    'Pending Action',
                    valueColor: const Color(0xFFD97706),
                  ),

                // Reason / Notes Box
                const SizedBox(height: 10),
                const Text(
                  'Reason / Notes:',
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Text(
                    (leave.reason != null &&
                            leave.reason!.trim().isNotEmpty &&
                            leave.reason!.trim().toLowerCase() != 'null')
                        ? leave.reason!.trim()
                        : 'N/A',
                    style: TextStyle(
                      color: (leave.reason != null &&
                              leave.reason!.trim().isNotEmpty &&
                              leave.reason!.trim() != 'N/A' &&
                              leave.reason!.trim().toLowerCase() != 'null')
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                      fontSize: 13,
                      height: 1.4,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),

                // Remarks Box
                if (leave.remarks != null &&
                    leave.remarks!.trim().isNotEmpty &&
                    leave.remarks != 'N/A') ...[
                  const SizedBox(height: 10),
                  const Text(
                    'Approver Remarks:',
                    style: TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7).withOpacity(0.4),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Text(
                      leave.remarks!.trim(),
                      style: const TextStyle(
                        color: Color(0xFF92400E),
                        fontSize: 13,
                        height: 1.4,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showTourDetailPopup(BuildContext context, TourModel tour) {
    final startStr = DateFormat('dd MMM yyyy').format(tour.startDate);
    final endStr = DateFormat('dd MMM yyyy').format(tour.endDate);
    final isSameDate = tour.startDate.year == tour.endDate.year &&
        tour.startDate.month == tour.endDate.month &&
        tour.startDate.day == tour.endDate.day;
    final dateRange = isSameDate ? startStr : '$startStr – $endStr';
    final durationDays = tour.endDate.difference(tour.startDate).inDays + 1;

    final status = (tour.approvalStatus?.isNotEmpty == true)
        ? tour.approvalStatus!
        : tour.status;

    final authUser = context.read<AuthController>().user;
    final currentUserName = authUser?.name?.toLowerCase().trim() ?? '';
    final currentUserEmpId = authUser?.employeeId?.replaceAll(RegExp('^0+'), '').trim() ?? '';

    // Resolving Approving Officer 1 and Approving Officer 2
    String l1Name = (tour.reportingOfficerName?.isNotEmpty == true &&
            tour.reportingOfficerName != '-' &&
            tour.reportingOfficerName != '0')
        ? tour.reportingOfficerName!
        : _resolveOfficerName(tour.reportingOfficer ?? tour.processor);
    if (l1Name == '-' || l1Name.isEmpty) {
      l1Name = _resolveOfficerName(authUser?.reportingOfficerName ?? authUser?.reportingOfficer);
    }

    String l2Name = (tour.reportingOfficer1Name?.isNotEmpty == true &&
            tour.reportingOfficer1Name != '-' &&
            tour.reportingOfficer1Name != '0')
        ? tour.reportingOfficer1Name!
        : _resolveOfficerName(tour.reportingOfficer1);
    if (l2Name == '-' || l2Name.isEmpty) {
      l2Name = _resolveOfficerName(authUser?.reportingOfficer1Name ?? authUser?.reportingOfficer1);
    }

    final hasL2 = l2Name.isNotEmpty && l2Name != '-' && l2Name != '0' && l2Name.toLowerCase() != l1Name.toLowerCase();

    // Guard: approverName must NEVER be the applicant themselves
    String activeApprover = '';
    if (tour.approverName != null &&
        tour.approverName!.isNotEmpty &&
        tour.approverName != '-' &&
        tour.approverName != '0') {
      final appNameLower = tour.approverName!.toLowerCase().trim();
      final isSelf = (currentUserName.isNotEmpty && (appNameLower == currentUserName || appNameLower.contains(currentUserName) || currentUserName.contains(appNameLower))) ||
                     (currentUserEmpId.isNotEmpty && appNameLower == currentUserEmpId);
      if (!isSelf) {
        activeApprover = tour.approverName!;
      }
    }

    final rawStatus = status.toLowerCase().trim();
    final isActioned = rawStatus.contains('approved') || rawStatus.contains('rejected') || rawStatus.contains('posted');

    final destination =
        tour.destination.isNotEmpty ? tour.destination : 'Tour Travel';

    AppPopupDialog.show(
      context: context,
      type: PopupType.info,
      title: destination,
      message: tour.tourType.isNotEmpty ? tour.tourType : 'Travel Request Details',
      customIcon: Icons.flight_takeoff_rounded,
      primaryButtonColor: const Color(0xFF0284C7),
      primaryButtonText: 'Close',
      customContent: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.52,
        ),
        child: SingleChildScrollView(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header Badge Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    StatusBadge(status: status),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0284C7).withOpacity(0.08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '$durationDays Day(s)',
                        style: const TextStyle(
                          color: Color(0xFF0284C7),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 22, color: Color(0xFFE2E8F0)),

                if (tour.id.isNotEmpty && tour.id != '0')
                  _buildPopupDetailRow('Request ID', tour.id),
                _buildPopupDetailRow('Destination', destination),
                _buildPopupDetailRow('Travel Dates', dateRange),
                if (tour.transportMode.isNotEmpty)
                  _buildPopupDetailRow('Transport Mode', tour.transportMode),
                if (tour.activity.isNotEmpty)
                  _buildPopupDetailRow('Activity', tour.activity),
                if (tour.countryRegion.isNotEmpty && tour.countryRegion != 'India')
                  _buildPopupDetailRow('Country/Region', tour.countryRegion),
                if (tour.advances > 0)
                  _buildPopupDetailRow(
                    'Advance Claimed',
                    '₹${tour.advances.toStringAsFixed(2)}',
                    valueColor: const Color(0xFF0284C7),
                  ),
                if (l1Name != '-' && l1Name.isNotEmpty)
                  _buildPopupDetailRow('Approving Officer 1', l1Name),
                if (hasL2)
                  _buildPopupDetailRow('Approving Officer 2', l2Name),
                if (isActioned && activeApprover.isNotEmpty && activeApprover != '-' && activeApprover != l1Name && activeApprover != l2Name)
                  _buildPopupDetailRow('Actioned By', activeApprover),
                if (tour.appliedOn != null)
                  _buildPopupDetailRow(
                    'Applied On',
                    DateFormat('dd MMM yyyy, hh:mm a').format(tour.appliedOn!.toLocal()),
                  ),
                if (isActioned && tour.approvedOn != null)
                  _buildPopupDetailRow(
                    'Actioned On',
                    DateFormat('dd MMM yyyy, hh:mm a').format(tour.approvedOn!.toLocal()),
                  )
                else if (!isActioned)
                  _buildPopupDetailRow(
                    'Actioned On',
                    'Pending Action',
                    valueColor: const Color(0xFFD97706),
                  ),

                // Travel Purpose Box
                if (tour.travelPurpose.isNotEmpty && tour.travelPurpose != 'N/A') ...[
                  const SizedBox(height: 10),
                  const Text(
                    'Travel Purpose:',
                    style: TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Text(
                      tour.travelPurpose.trim(),
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        height: 1.4,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],

                // Remarks Box
                if (tour.remarks != null &&
                    tour.remarks!.trim().isNotEmpty &&
                    tour.remarks != 'N/A') ...[
                  const SizedBox(height: 10),
                  const Text(
                    'Remarks:',
                    style: TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7).withOpacity(0.4),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Text(
                      tour.remarks!.trim(),
                      style: const TextStyle(
                        color: Color(0xFF92400E),
                        fontSize: 13,
                        height: 1.4,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// Luxury Leave Stat Card (with visual progress bar)
// ─────────────────────────────────────────────────────────────────
class _LeaveStatCard extends StatelessWidget {
  final String code;
  final String title;
  final double balance;
  final double entitlement;
  final IconData icon;
  final Color color;

  const _LeaveStatCard({
    required this.code,
    required this.title,
    required this.balance,
    required this.entitlement,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isCompact = width < 380;

    final String valStr =
        balance % 1 == 0 ? '${balance.toInt()}' : balance.toStringAsFixed(1);
    final String entStr = entitlement % 1 == 0
        ? '${entitlement.toInt()}'
        : entitlement.toStringAsFixed(1);

    final double progress = entitlement > 0
        ? (balance / entitlement).clamp(0.0, 1.0)
        : 0.0;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        // onTap: () {
        //   final isWeb = MediaQuery.of(context).size.width >= 850;
        //   context.read<LeaveController>().setActiveTabIndex(1);

        //   final navCtrl = context.read<BottomNavBarController>();
        //   if (isWeb) {
        //     navCtrl.setSelectedIndex(11);
        //   } else {
        //     navCtrl.setSelectedIndex(1);
        //   }
        // },
        child: Container(
          padding: EdgeInsets.all(isCompact ? 10 : 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.cardBorder),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top row: code badge & icon
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: isCompact ? 6 : 8,
                      vertical: isCompact ? 2.5 : 3.5,
                    ),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      code,
                      style: TextStyle(
                        color: color,
                        fontSize: isCompact ? 11 : 12.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Icon(icon, color: color, size: isCompact ? 18 : 22),
                ],
              ),
              SizedBox(height: isCompact ? 6 : 8),

              // Numbers with FittedBox - 100% responsive, never overflows
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      valStr,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: isCompact ? 22 : 25,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '/ $entStr',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: isCompact ? 11 : 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Text(
                      'Ent.',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: isCompact ? 9.5 : 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 3),

              // Title
              Text(
                title,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: isCompact ? 12 : 13.5,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              SizedBox(height: isCompact ? 6 : 8),

              // Linear progress bar
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 5,
                  backgroundColor: color.withOpacity(0.12),
                  valueColor: AlwaysStoppedAnimation<Color>(color),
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
// Module Item Definition
// ─────────────────────────────────────────────────────────────────
class _ModuleItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  _ModuleItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });
}

// ─────────────────────────────────────────────────────────────────
// Luxury Recent Leave List Tile
// ─────────────────────────────────────────────────────────────────
class _LeaveListTile extends StatelessWidget {
  final LeaveModel leave;
  final VoidCallback? onTap;

  const _LeaveListTile({
    required this.leave,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final startStr = DateFormat('dd MMM').format(leave.startDate);
    final endStr = DateFormat('dd MMM yyyy').format(leave.endDate);
    final durationStr = leave.duration.isNotEmpty ? leave.duration : 'Full Day';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                // Calendar Date Badge
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        DateFormat('MMM').format(leave.startDate).toUpperCase(),
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        DateFormat('dd').format(leave.startDate),
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),

                // Leave Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        leave.leaveType,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.date_range_outlined,
                              color: AppColors.textMuted, size: 14),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              '$startStr – $endStr ($durationStr)',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),

                // Status Badge
                StatusBadge(
                  status: (leave.approvalStatus?.isNotEmpty == true)
                      ? leave.approvalStatus!
                      : leave.status,
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textMuted,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// Luxury Recent Tour List Tile
// ─────────────────────────────────────────────────────────────────
class _TourListTile extends StatelessWidget {
  final TourModel tour;
  final VoidCallback? onTap;

  const _TourListTile({
    required this.tour,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final startStr = DateFormat('dd MMM').format(tour.startDate);
    final endStr = DateFormat('dd MMM yyyy').format(tour.endDate);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                // Destination / Flight Icon Badge
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0284C7).withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.flight_takeoff_rounded,
                    color: Color(0xFF0284C7),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),

                // Tour Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tour.destination.isNotEmpty ? tour.destination : 'Tour Travel',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.schedule_rounded,
                              color: AppColors.textMuted, size: 14),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              '$startStr – $endStr',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),

                // Status Badge
                StatusBadge(
                  status: (tour.approvalStatus?.isNotEmpty == true)
                      ? tour.approvalStatus!
                      : tour.status,
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textMuted,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
