// lib/modules/bottom_nav_bar/screen/bottom_nav_bar_screen.dart
// Executive Responsive Navigation System with Senior-Friendly Typography & Luxury Web Sidebar

import 'package:employee_management/modules/notifications/screen/notifications_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../utils/app_colors.dart';
import '../../../widgets/app_widgets.dart';
import '../../../widgets/employee_avatar_widget.dart';
import '../../notifications/controller/notification_controller.dart';
import '../../leave/controller/leave_controller.dart';
import '../../auth/controller/auth_controller.dart';
import '../controller/bottom_nav_bar_controller.dart';
import '../../home/screen/home_screen.dart';
import '../../leave/screen/leave_screen.dart';
import '../../leave/screen/leave_status_screen.dart';
import '../../leave/screen/leave_apply_screen.dart';
import '../../leave/screen/leave_encashment_screen.dart';
import '../../leave/screen/leave_calendar_screen.dart';
import '../../leave/screen/leave_balance_screen.dart';
import '../../tour/screen/tour_screen.dart';
import '../../profile/screen/profile_screen.dart';
import '../../profile/controller/profile_controller.dart';
import '../../profile/screen/employee_directory_screen.dart';
import '../../payslip/screen/payslip_screen.dart';
import '../../holiday/screen/holiday_screen.dart';
import '../../approval/screen/approval_screen.dart';
import '../../../model/user_model.dart';
// import '../../../services/force_update_service.dart';

class BottomNavBarScreen extends StatefulWidget {
  const BottomNavBarScreen({super.key});

  @override
  State<BottomNavBarScreen> createState() => _BottomNavBarScreenState();
}

class _BottomNavBarScreenState extends State<BottomNavBarScreen> {
  bool _isSidebarCollapsed = false;
  bool _isLeaveMenuExpanded = false;
  bool _userHasToggled = false;

  @override
  void initState() {
    super.initState();
    // WidgetsBinding.instance.addPostFrameCallback((_) {
    //   if (mounted) {
    //     ForceUpdateService.checkForUpdate(context);
    //   }
    // });
  }

  void _showLogoutConfirmation(BuildContext context) async {
    final confirmed = await AppPopupDialog.showConfirm(
      context: context,
      title: 'Confirm Logout',
      message:
          'Are you sure you want to log out of Moil HR System? You will need to sign in again to access your account.',
      confirmText: 'Logout',
      cancelText: 'Cancel',
      isDestructive: true,
      icon: Icons.logout_rounded,
    );

    if (confirmed == true && context.mounted) {
      context.read<AuthController>().logout();
      context.read<BottomNavBarController>().reset();
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final navBarController = context.watch<BottomNavBarController>();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWeb = constraints.maxWidth >= 850;
        final isTablet = constraints.maxWidth >= 850 && constraints.maxWidth <= 1100;

        if (!_userHasToggled && isTablet && !_isSidebarCollapsed) {
          _isSidebarCollapsed = true;
        }

        int selectedIndex = navBarController.selectedIndex;
        if (!isWeb && selectedIndex > 3) {
          selectedIndex = 0;
        }

               final pages = [
          const HomeScreen(),
          isWeb ? const LeaveStatusScreen() : const LeaveScreen(),
          const TourScreen(),
          const ProfileScreen(),
          const EmployeeDirectoryScreen(),
          const PayslipScreen(),
          const HolidayScreen(),
          const ApprovalScreen(),
          // Separate Leave pages for Web
          const LeaveApplyScreen(),
          const LeaveEncashmentScreen(),
          const LeaveCalendarScreen(),
          const LeaveBalanceScreen(),
        ];

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (bool didPop, dynamic result) async {
            if (didPop) return;
            if (navBarController.selectedIndex != 0) {
              navBarController.setSelectedIndex(0);
              return;
            }
            if (kIsWeb) return;

            final shouldExit = await AppPopupDialog.showConfirm(
              context: context,
              title: 'Exit Application',
              message: 'Are you sure you want to exit the Moil HR System application?',
              confirmText: 'Exit',
              cancelText: 'Stay',
              icon: Icons.exit_to_app_rounded,
            );
            if (shouldExit == true) {
              SystemNavigator.pop();
            }
          },
          child: Scaffold(
            backgroundColor: AppColors.background,
            body: Row(
              children: [
                if (isWeb) _buildSidebar(navBarController, selectedIndex),
                Expanded(
                  child: Container(
                    color: AppColors.background,
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1440),
                      child: IndexedStack(
                        index: selectedIndex,
                        children: pages,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            bottomNavigationBar:
                isWeb ? null : _buildBottomNav(navBarController, selectedIndex),
          ),
        );
      },
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // Luxury Web Sidebar
  // ─────────────────────────────────────────────────────────────────
  Widget _buildSidebar(BottomNavBarController navBarController, int selectedIndex) {
    final user = context.watch<AuthController>().user;
    final profileController = context.watch<ProfileController>();
    final notifController = context.watch<NotificationController>();
    final isReportingOfficer = profileController.employees.isNotEmpty;

    final double sidebarWidth = _isSidebarCollapsed ? 76 : 280;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeInOut,
      width: sidebarWidth,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0F1538), Color(0xFF1B2261), Color(0xFF141944)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 16,
            offset: Offset(4, 0),
          ),
        ],
      ),
      child: Column(
        children: [
          // ─── 1. Sidebar Brand Header ───
          Container(
            padding: EdgeInsets.symmetric(
              vertical: 18,
              horizontal: _isSidebarCollapsed ? 12 : 16,
            ),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Colors.white12, width: 1),
              ),
            ),
            child: _isSidebarCollapsed
                ? Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.15),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                        child: Image.asset(
                          'assets/images/moil_logo.png',
                          width: 24,
                          height: 24,
                        ),
                      ),
                      const SizedBox(height: 12),
                      IconButton(
                        tooltip: 'Expand Sidebar',
                        icon: const Icon(Icons.menu_open_rounded, color: Colors.white70, size: 22),
                        onPressed: () => setState(() {
                          _isSidebarCollapsed = false;
                          _userHasToggled = true;
                        }),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.15),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                        child: Image.asset(
                          'assets/images/moil_logo.png',
                          width: 28,
                          height: 28,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'MOIL Limited',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.2,
                              ),
                            ),
                            Text(
                              'HR Enterprise Portal',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Collapse Sidebar',
                        icon: const Icon(Icons.menu_rounded, color: Colors.white70, size: 22),
                        onPressed: () => setState(() {
                          _isSidebarCollapsed = true;
                          _userHasToggled = true;
                        }),
                      ),
                    ],
                  ),
          ),

          // ─── 2. User Identity Mini Card (when expanded) ───
          if (!_isSidebarCollapsed)
            Container(
              margin: const EdgeInsets.fromLTRB(14, 14, 14, 6),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withOpacity(0.10)),
              ),
              child: Row(
                children: [
                  EmployeeAvatarWidget(
                    empNo: user?.employeeId ?? '',
                    width: 42,
                    height: 42,
                    borderRadius: BorderRadius.circular(21),
                    showBorder: true,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.name ?? 'Employee',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF59E0B).withOpacity(0.2),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                '#${user?.employeeId ?? '000000'}',
                                style: const TextStyle(
                                  color: Color(0xFFFBBF24),
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                user?.designation ?? '',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w400,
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
                ],
              ),
            ),

          const SizedBox(height: 8),

          // ─── 3. Nav Menu Items (Large & Senior-Friendly) ───
          Expanded(
            child: ListView(
              padding: EdgeInsets.symmetric(
                horizontal: _isSidebarCollapsed ? 8 : 12,
                vertical: 4,
              ),
              children: [
                if (!_isSidebarCollapsed) _buildSectionHeader('MAIN SERVICES'),

                _buildSidebarTile(
                  icon: Icons.dashboard_outlined,
                  activeIcon: Icons.dashboard_rounded,
                  label: 'Dashboard',
                  isSelected: selectedIndex == 0,
                  onTap: () => navBarController.setSelectedIndex(0),
                ),

                _buildLeaveSubmenuTile(navBarController, selectedIndex),

                _buildSidebarTile(
                  icon: Icons.flight_takeoff_outlined,
                  activeIcon: Icons.flight_takeoff_rounded,
                  label: 'Tour Request',
                  isSelected: selectedIndex == 2,
                  onTap: () => navBarController.setSelectedIndex(2),
                ),

                _buildSidebarTile(
                  icon: Icons.receipt_long_outlined,
                  activeIcon: Icons.receipt_long_rounded,
                  label: 'Payslips & Salary',
                  isSelected: selectedIndex == 5,
                  onTap: () => navBarController.setSelectedIndex(5),
                ),

                _buildSidebarTile(
                  icon: Icons.calendar_month_outlined,
                  activeIcon: Icons.calendar_month_rounded,
                  label: 'Holiday Calendar',
                  isSelected: selectedIndex == 6,
                  onTap: () => navBarController.setSelectedIndex(6),
                ),

                if (isReportingOfficer) ...[
                  if (!_isSidebarCollapsed) _buildSectionHeader('MANAGEMENT'),
                  _buildSidebarTile(
                    icon: Icons.groups_outlined,
                    activeIcon: Icons.groups_rounded,
                    label: 'Employee Directory',
                    isSelected: selectedIndex == 4,
                    onTap: () => navBarController.setSelectedIndex(4),
                  ),
                  _buildSidebarTile(
                    icon: Icons.verified_user_outlined,
                    activeIcon: Icons.verified_user_rounded,
                    label: 'Pending Approvals',
                    isSelected: selectedIndex == 7,
                    onTap: () => navBarController.setSelectedIndex(7),
                  ),
                ],

                if (!_isSidebarCollapsed) _buildSectionHeader('MY ACCOUNT'),

                _buildSidebarTile(
                  icon: Icons.person_outline_rounded,
                  activeIcon: Icons.person_rounded,
                  label: 'My Profile',
                  isSelected: selectedIndex == 3,
                  onTap: () => navBarController.setSelectedIndex(3),
                ),

                _buildSidebarTile(
                  icon: Icons.notifications_none_rounded,
                  activeIcon: Icons.notifications_active_rounded,
                  label: 'Notifications',
                  badgeCount: notifController.unreadCount,
                  isSelected: false,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                    );
                  },
                ),
              ],
            ),
          ),

          // ─── 4. Logout Action ───
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: _isSidebarCollapsed ? 8 : 12,
              vertical: 8,
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                hoverColor: AppColors.error.withOpacity(0.12),
                onTap: () => _showLogoutConfirmation(context),
                child: Container(
                  height: 48,
                  padding: EdgeInsets.symmetric(horizontal: _isSidebarCollapsed ? 0 : 16),
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisAlignment: _isSidebarCollapsed
                        ? MainAxisAlignment.center
                        : MainAxisAlignment.start,
                    children: [
                      const Icon(Icons.logout_rounded, color: Color(0xFFFCA5A5), size: 22),
                      if (!_isSidebarCollapsed) ...[
                        const SizedBox(width: 14),
                        const Text(
                          'Logout',
                          style: TextStyle(
                            color: Color(0xFFFCA5A5),
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ─── 5. Footer ───
          if (!_isSidebarCollapsed)
            Container(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: const Text(
                'v2.0.0 · MOIL HR System',
                style: TextStyle(color: Colors.white38, fontSize: 11),
              ),
            ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // Sidebar Sub-Widgets
  // ─────────────────────────────────────────────────────────────────
  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.white38,
          fontSize: 11.5,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildSidebarTile({
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    int badgeCount = 0,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: isSelected ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        elevation: isSelected ? 2 : 0,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          hoverColor: isSelected ? Colors.white : Colors.white.withOpacity(0.08),
          onTap: onTap,
          child: Container(
            height: 48,
            padding: EdgeInsets.symmetric(horizontal: _isSidebarCollapsed ? 0 : 14),
            child: Row(
              mainAxisAlignment: _isSidebarCollapsed
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.start,
              children: [
                // Active golden accent indicator on the left
                if (!_isSidebarCollapsed && isSelected)
                  Container(
                    width: 4,
                    height: 22,
                    margin: const EdgeInsets.only(right: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                Icon(
                  isSelected ? activeIcon : icon,
                  color: isSelected ? AppColors.primary : Colors.white,
                  size: 22,
                ),
                if (!_isSidebarCollapsed) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        color: isSelected ? AppColors.primary : Colors.white,
                        fontSize: 15,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (badgeCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$badgeCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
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

  Widget _buildLeaveSubmenuTile(
      BottomNavBarController navBarController, int selectedIndex) {
    final isSelected = selectedIndex == 1 ||
        selectedIndex == 8 ||
        selectedIndex == 9 ||
        selectedIndex == 10 ||
        selectedIndex == 11;

    if (_isSidebarCollapsed) {
      return _buildSidebarTile(
        icon: Icons.event_note_outlined,
        activeIcon: Icons.event_note_rounded,
        label: 'Leave Management',
        isSelected: isSelected,
        onTap: () => navBarController.setSelectedIndex(1),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Material(
            color: isSelected ? Colors.white.withOpacity(0.12) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              hoverColor: Colors.white.withOpacity(0.08),
              onTap: () {
                setState(() => _isLeaveMenuExpanded = !_isLeaveMenuExpanded);
                navBarController.setSelectedIndex(1);
              },
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    Icon(
                      isSelected ? Icons.event_note_rounded : Icons.event_note_outlined,
                      color: isSelected ? Colors.white : Colors.white70,
                      size: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Leave Services',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        ),
                      ),
                    ),
                    Icon(
                      _isLeaveMenuExpanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: Colors.white70,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (_isLeaveMenuExpanded)
          Padding(
            padding: const EdgeInsets.only(left: 18, bottom: 6),
            child: Column(
              children: [
                _buildSubmenuItem(
                  label: 'Leave Status & History',
                  isSelected: selectedIndex == 1,
                  onTap: () => navBarController.setSelectedIndex(1),
                ),
                _buildSubmenuItem(
                  label: 'Apply for Leave',
                  isSelected: selectedIndex == 8,
                  onTap: () => navBarController.setSelectedIndex(8),
                ),
                _buildSubmenuItem(
                  label: 'Leave Balance / Quota',
                  isSelected: selectedIndex == 11,
                  onTap: () => navBarController.setSelectedIndex(11),
                ),
                _buildSubmenuItem(
                  label: 'Leave Encashment',
                  isSelected: selectedIndex == 9,
                  onTap: () => navBarController.setSelectedIndex(9),
                ),
                _buildSubmenuItem(
                  label: 'Department Calendar',
                  isSelected: selectedIndex == 10,
                  onTap: () => navBarController.setSelectedIndex(10),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildSubmenuItem({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: isSelected ? Colors.white.withOpacity(0.18) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          hoverColor: Colors.white10,
          onTap: onTap,
          child: Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected ? const Color(0xFFF59E0B) : Colors.white38,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: isSelected ? Colors.white : Colors.white70,
                      fontSize: 14,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // Senior-Friendly Mobile Bottom Navigation
  // ─────────────────────────────────────────────────────────────────
  Widget _buildBottomNav(BottomNavBarController navBarController, int selectedIndex) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(
          top: BorderSide(color: AppColors.cardBorder, width: 1.2),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: SizedBox(
          height: 68,
          child: BottomNavigationBar(
            currentIndex: selectedIndex,
            onTap: (index) => navBarController.setSelectedIndex(index),
            backgroundColor: Colors.transparent,
            selectedItemColor: AppColors.primary,
            unselectedItemColor: const Color(0xFF64748B),
            type: BottomNavigationBarType.fixed,
            elevation: 0,
            selectedFontSize: 13,
            unselectedFontSize: 12,
            selectedLabelStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.2,
            ),
            unselectedLabelStyle: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
            items: const [
              BottomNavigationBarItem(
                icon: Padding(
                  padding: EdgeInsets.only(bottom: 3),
                  child: Icon(Icons.dashboard_outlined, size: 24),
                ),
                activeIcon: Padding(
                  padding: EdgeInsets.only(bottom: 3),
                  child: Icon(Icons.dashboard_rounded, size: 26),
                ),
                label: 'Dashboard',
              ),
              BottomNavigationBarItem(
                icon: Padding(
                  padding: EdgeInsets.only(bottom: 3),
                  child: Icon(Icons.event_note_outlined, size: 24),
                ),
                activeIcon: Padding(
                  padding: EdgeInsets.only(bottom: 3),
                  child: Icon(Icons.event_note_rounded, size: 26),
                ),
                label: 'Leave',
              ),
              BottomNavigationBarItem(
                icon: Padding(
                  padding: EdgeInsets.only(bottom: 3),
                  child: Icon(Icons.flight_takeoff_outlined, size: 24),
                ),
                activeIcon: Padding(
                  padding: EdgeInsets.only(bottom: 3),
                  child: Icon(Icons.flight_takeoff_rounded, size: 26),
                ),
                label: 'Tour',
              ),
              BottomNavigationBarItem(
                icon: Padding(
                  padding: EdgeInsets.only(bottom: 3),
                  child: Icon(Icons.person_outline_rounded, size: 24),
                ),
                activeIcon: Padding(
                  padding: EdgeInsets.only(bottom: 3),
                  child: Icon(Icons.person_rounded, size: 26),
                ),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
