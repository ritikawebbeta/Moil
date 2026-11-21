// lib/modules/leave/screen/leave_screen.dart
// Main Leave screen with 4 tabs: Status, Balance, Apply, Calendar

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../utils/app_colors.dart';
import '../../auth/controller/auth_controller.dart';
import '../../bottom_nav_bar/controller/bottom_nav_bar_controller.dart';
import '../../leave/controller/leave_controller.dart';
import '../../../widgets/app_widgets.dart';
import 'leave_status_screen.dart';
import 'leave_balance_screen.dart';
import 'leave_apply_screen.dart';
import 'leave_encashment_screen.dart';
import 'leave_calendar_screen.dart';

class LeaveScreen extends StatefulWidget {
  final int initialTabIndex;
  const LeaveScreen({super.key, this.initialTabIndex = 0});

  @override
  State<LeaveScreen> createState() => _LeaveScreenState();
}

class _LeaveScreenState extends State<LeaveScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  LeaveController? _leaveController;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _leaveController = context.read<LeaveController>();
  }

  @override
  void initState() {
    super.initState();
    final leaveController = context.read<LeaveController>();
    final initialTab = widget.initialTabIndex != 0
        ? widget.initialTabIndex
        : leaveController.activeTabIndex;

    _tabController = TabController(
      length: 5,
      vsync: this,
      initialIndex: initialTab,
    );
    _tabController.addListener(_onTabChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthController>();
      final user = auth.user;
      if (user != null) {
        leaveController.fetchLeaves(user.employeeId);
        leaveController.fetchBalances(user.employeeId);
      }

      leaveController.setActiveTabIndex(initialTab);
      if (_tabController.index != initialTab) {
        _tabController.index = initialTab;
      }
      leaveController.addListener(_onLeaveControllerChanged);
    });
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _leaveController?.removeListener(_onLeaveControllerChanged);
    _leaveController?.resetFilters(notify: false);
    _tabController.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (!mounted || _tabController.indexIsChanging) return;
    final targetIndex = _tabController.index;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final controller = context.read<LeaveController>();
        if (controller.activeTabIndex != targetIndex) {
          controller.setActiveTabIndex(targetIndex);
        }
      }
    });
  }

  void _onLeaveControllerChanged() {
    if (!mounted) return;
    final controller = context.read<LeaveController>();
    if (_tabController.index != controller.activeTabIndex && !_tabController.indexIsChanging) {
      _tabController.animateTo(controller.activeTabIndex);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_tabController.index != 0) {
          _tabController.animateTo(0);
          return;
        }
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
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: CustomAppBar(
          title: 'Leave Management',
          showBack: true,
          onBackPressed: () {
            if (_tabController.index != 0) {
              _tabController.animateTo(0);
              return;
            }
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
        body: Column(
          children: [
            _buildTabBar(),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: const [
                  LeaveStatusScreen(),
                  LeaveBalanceScreen(),
                  LeaveApplyScreen(),
                  LeaveEncashmentScreen(),
                  LeaveCalendarScreen(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(
          bottom: BorderSide(color: Color(0xFFE2E8F0), width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TabBar(
        controller: _tabController,
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        indicator: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0F1538), Color(0xFF1B2261)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F1538).withValues(alpha: 0.25),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        indicatorPadding: const EdgeInsets.symmetric(horizontal: 3, vertical: 7),
        labelColor: Colors.white,
        unselectedLabelColor: const Color(0xFF64748B),
        labelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
        unselectedLabelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        dividerColor: Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        tabs: const [
          Tab(
            height: 44,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.assignment_outlined, size: 16),
                SizedBox(width: 6),
                Text('Leave Status'),
              ],
            ),
          ),
          Tab(
            height: 44,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.pie_chart_outline_rounded, size: 16),
                SizedBox(width: 6),
                Text('Leave Quota'),
              ],
            ),
          ),
          Tab(
            height: 44,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add_circle_outline_rounded, size: 16),
                SizedBox(width: 6),
                Text('Leave Apply'),
              ],
            ),
          ),
          Tab(
            height: 44,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.account_balance_wallet_outlined, size: 16),
                SizedBox(width: 6),
                Text('Leave Encashment'),
              ],
            ),
          ),
          Tab(
            height: 44,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.calendar_month_outlined, size: 16),
                SizedBox(width: 6),
                Text('Leave Calendar'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
