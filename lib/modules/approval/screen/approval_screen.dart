// lib/modules/approval/screen/approval_screen.dart
// Multi-level approval screen for HOD, Reporting Officer, CMD
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../../utils/app_colors.dart';
import '../../bottom_nav_bar/controller/bottom_nav_bar_controller.dart';
import '../../leave/controller/leave_controller.dart';
import '../../tour/controller/tour_controller.dart';
import '../../../model/leave_model.dart';
import '../../../model/tour_model.dart';
import '../../../widgets/app_widgets.dart';
import 'approval_history_screen.dart';

class ApprovalScreen extends StatefulWidget {
  const ApprovalScreen({super.key});

  @override
  State<ApprovalScreen> createState() => _ApprovalScreenState();
}

class _ApprovalScreenState extends State<ApprovalScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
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
          title: 'Pending Approvals',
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
          actions: [
            IconButton(
              icon: const Icon(Icons.history_rounded, color: Colors.white),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ApprovalHistoryScreen(),
                  ),
                );
              },
              tooltip: 'Approval History',
            ),
          ],
        ),
      body: Column(
        children: [
          Container(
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
              indicatorPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              labelColor: Colors.white,
              unselectedLabelColor: const Color(0xFF64748B),
              labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              unselectedLabelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
              dividerColor: Colors.transparent,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              tabs: const [
                Tab(
                  height: 42,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.event_note_rounded, size: 16),
                      SizedBox(width: 8),
                      Text('Leave Approvals'),
                    ],
                  ),
                ),
                Tab(
                  height: 42,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.flight_takeoff_rounded, size: 16),
                      SizedBox(width: 8),
                      Text('Tour Approvals'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _LeaveApprovalList(),
                _TourApprovalList(),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
}

class _LeaveApprovalList extends StatefulWidget {
  @override
  State<_LeaveApprovalList> createState() => _LeaveApprovalListState();
}

class _LeaveApprovalListState extends State<_LeaveApprovalList> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String _searchQuery = '';
  DateTimeRange? _selectedDateRange;
  int _visibleCount = 10;
  static const int _pageSize = 10;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LeaveController>().fetchPendingApprovals();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _handleAction(String id, String action, String remarks) async {
    final controller = context.read<LeaveController>();
    bool success = false;
    if (action == 'approved') {
      success = await controller.approveLeave(id, remarks);
    } else {
      success = await controller.rejectLeave(id, remarks);
    }
    
    if (mounted) {
      final err = controller.lastError;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(success
            ? 'Leave request $action successfully!'
            : (err != null && err.isNotEmpty ? 'Failed: $err' : 'Failed to process request.')),
        backgroundColor: success && action == 'approved' ? AppColors.success : AppColors.error,
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  Future<void> _selectDateRange() async {
    final result = await showDialog<_DialogResult>(
      context: context,
      builder: (ctx) => _CompactDateRangeDialog(initialRange: _selectedDateRange),
    );

    if (result != null) {
      setState(() {
        if (result.isClear) {
          _selectedDateRange = null;
        } else {
          _selectedDateRange = result.range;
        }
        _visibleCount = _pageSize;
      });
    }
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _searchQuery = '';
      _selectedDateRange = null;
      _visibleCount = _pageSize;
    });
  }

  List<LeaveModel> _getFilteredLeaves(List<LeaveModel> leavesToShow) {
    return leavesToShow.where((leave) {
      // 1. Text / Word search
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchEmp = leave.employeeId.toLowerCase().contains(q);
        final matchType = leave.leaveType.toLowerCase().contains(q);
        final matchStatus = leave.status.toLowerCase().contains(q);
        final matchReason = (leave.reason ?? '').toLowerCase().contains(q);
        final matchDuration = leave.duration.toLowerCase().contains(q);
        if (!matchEmp && !matchType && !matchStatus && !matchReason && !matchDuration) {
          return false;
        }
      }

      // 2. Date range filter
      if (_selectedDateRange != null) {
        final start = DateTime(_selectedDateRange!.start.year, _selectedDateRange!.start.month, _selectedDateRange!.start.day);
        final end = DateTime(_selectedDateRange!.end.year, _selectedDateRange!.end.month, _selectedDateRange!.end.day, 23, 59, 59);
        final lStart = leave.startDate;
        final lEnd = leave.endDate;
        final overlaps = !(lEnd.isBefore(start) || lStart.isAfter(end));
        if (!overlaps) return false;
      }

      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final leaveController = context.watch<LeaveController>();
    final leavesToShow = leaveController.pendingApprovals;
    final bool isLoading = leaveController.approvalStatus == LeaveStatus.loading ||
        (!leaveController.approvalsFetched && leaveController.approvalStatus == LeaveStatus.initial);

    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (leavesToShow.isEmpty) {
      return RefreshIndicator(
        onRefresh: () async {
          _visibleCount = _pageSize;
          await context.read<LeaveController>().fetchPendingApprovals();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.6,
            child: const EmptyState(
              icon: Icons.done_all_rounded,
              title: 'All Clear!',
              subtitle: 'No pending leave approvals at this time.',
            ),
          ),
        ),
      );
    }

    // Apply active filters and 10-by-10 pagination
    final filteredLeaves = _getFilteredLeaves(leavesToShow);
    final displayedLeaves = filteredLeaves.take(_visibleCount).toList();
    final bool hasMore = filteredLeaves.length > displayedLeaves.length;
    final int remaining = filteredLeaves.length - displayedLeaves.length;
    final hasActiveFilter = _searchQuery.isNotEmpty || _selectedDateRange != null;

    return Column(
      children: [
        _ApprovalFilterHeader(
          searchController: _searchController,
          searchQuery: _searchQuery,
          onSearchChanged: (val) => setState(() {
            _searchQuery = val.trim();
            _visibleCount = _pageSize;
          }),
          selectedDateRange: _selectedDateRange,
          onSelectDateRange: _selectDateRange,
          onClearDateRange: () => setState(() {
            _selectedDateRange = null;
            _visibleCount = _pageSize;
          }),
          hasActiveFilter: hasActiveFilter,
          onClearAll: _clearFilters,
          showingCount: displayedLeaves.length,
          totalCount: filteredLeaves.length,
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              _visibleCount = _pageSize;
              await context.read<LeaveController>().fetchPendingApprovals();
            },
            child: filteredLeaves.isEmpty
                ? SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(height: 40),
                          Icon(Icons.filter_alt_off_rounded, size: 48, color: AppColors.textSecondary.withOpacity(0.5)),
                          const SizedBox(height: 12),
                          const Text(
                            'No matching leaves found',
                            style: TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Try adjusting your search keyword or date filters.',
                            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          TextButton.icon(
                            onPressed: _clearFilters,
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: const Text('Reset Filters'),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    itemCount: displayedLeaves.length + (hasMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index < displayedLeaves.length) {
                        return _LeaveApprovalCard(
                          key: ValueKey(displayedLeaves[index].id),
                          leave: displayedLeaves[index],
                          onApprove: (id, remarks) => _handleAction(id, 'approved', remarks),
                          onReject: (id, remarks) => _handleAction(id, 'rejected', remarks),
                        );
                      } else {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                setState(() {
                                  _visibleCount += _pageSize;
                                });
                              },
                              icon: const Icon(Icons.expand_more_rounded, size: 20),
                              label: Text(
                                'Read More ($remaining remaining)',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                side: const BorderSide(color: AppColors.primary, width: 1.4),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                              ),
                            ),
                          ),
                        );
                      }
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

class _LeaveApprovalCard extends StatefulWidget {
  final LeaveModel leave;
  final Future<void> Function(String, String) onApprove;
  final Future<void> Function(String, String) onReject;

  const _LeaveApprovalCard({
    super.key,
    required this.leave,
    required this.onApprove,
    required this.onReject,
  });

  @override
  State<_LeaveApprovalCard> createState() => _LeaveApprovalCardState();
}

class _LeaveApprovalCardState extends State<_LeaveApprovalCard> {
  late TextEditingController _remarksController;
  bool _isApproving = false;
  bool _isRejecting = false;

  @override
  void initState() {
    super.initState();
    _remarksController = TextEditingController();
  }

  @override
  void dispose() {
    _remarksController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDisabled = _isApproving || _isRejecting;

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              LeaveTypeBadge(type: widget.leave.leaveType),
              const Spacer(),
              StatusBadge(status: (widget.leave.approvalStatus?.isNotEmpty == true) ? widget.leave.approvalStatus! : widget.leave.status),
            ],
          ),
          const SizedBox(height: 12),
          InfoRow(label: 'Employee', value: widget.leave.employeeId),
          InfoRow(
            label: 'Duration',
            value: '${DateFormat('dd-MM-yyyy').format(widget.leave.startDate)} – ${DateFormat('dd-MM-yyyy').format(widget.leave.endDate)}',
          ),
          InfoRow(label: 'Type', value: widget.leave.duration),
          InfoRow(
            label: 'Reason / Note',
            value: (widget.leave.reason != null &&
                    widget.leave.reason!.trim().isNotEmpty &&
                    widget.leave.reason!.trim().toLowerCase() != 'null')
                ? widget.leave.reason!.trim()
                : 'N/A',
          ),
          const SizedBox(height: 14),
          const Divider(color: AppColors.cardBorder),
          const SizedBox(height: 10),
          TextField(
            controller: _remarksController,
            enabled: !isDisabled,
            style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
            decoration: const InputDecoration(
              hintText: 'Add remarks (optional)...',
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              isDense: true,
            ),
            maxLines: 2,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _ApproveBtn(
                  label: 'Approve',
                  color: AppColors.success,
                  icon: Icons.check_circle_outline,
                  isLoading: _isApproving,
                  onTap: isDisabled ? null : () async {
                    setState(() => _isApproving = true);
                    await widget.onApprove(widget.leave.id, _remarksController.text);
                    if (mounted) setState(() => _isApproving = false);
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ApproveBtn(
                  label: 'Reject',
                  color: AppColors.error,
                  icon: Icons.cancel_outlined,
                  isLoading: _isRejecting,
                  onTap: isDisabled ? null : () async {
                    setState(() => _isRejecting = true);
                    await widget.onReject(widget.leave.id, _remarksController.text);
                    if (mounted) setState(() => _isRejecting = false);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TourApprovalList extends StatefulWidget {
  @override
  State<_TourApprovalList> createState() => _TourApprovalListState();
}

class _TourApprovalListState extends State<_TourApprovalList> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String _searchQuery = '';
  DateTimeRange? _selectedDateRange;
  int _visibleCount = 10;
  static const int _pageSize = 10;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TourController>().fetchPendingApprovals();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _handleAction(String id, String action, String remarks) async {
    final controller = context.read<TourController>();
    bool success = false;
    if (action == 'approved') {
      success = await controller.approveTour(id, remarks);
    } else {
      success = await controller.rejectTour(id, remarks);
    }

    if (mounted) {
      final err = controller.errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(success
            ? 'Tour request $action successfully!'
            : (err != null && err.isNotEmpty ? 'Failed: $err' : 'Failed to process request.')),
        backgroundColor: success && action == 'approved' ? AppColors.success : AppColors.error,
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  Future<void> _selectDateRange() async {
    final result = await showDialog<_DialogResult>(
      context: context,
      builder: (ctx) => _CompactDateRangeDialog(initialRange: _selectedDateRange),
    );

    if (result != null) {
      setState(() {
        if (result.isClear) {
          _selectedDateRange = null;
        } else {
          _selectedDateRange = result.range;
        }
        _visibleCount = _pageSize;
      });
    }
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _searchQuery = '';
      _selectedDateRange = null;
      _visibleCount = _pageSize;
    });
  }

  List<TourModel> _getFilteredTours(List<TourModel> toursToShow) {
    return toursToShow.where((tour) {
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchEmp = tour.employeeId.toLowerCase().contains(q);
        final matchDest = tour.destination.toLowerCase().contains(q);
        final matchType = tour.tourType.toLowerCase().contains(q);
        final matchPurpose = tour.travelPurpose.toLowerCase().contains(q);
        final matchStatus = tour.status.toLowerCase().contains(q);
        if (!matchEmp && !matchDest && !matchType && !matchPurpose && !matchStatus) {
          return false;
        }
      }

      if (_selectedDateRange != null) {
        final start = DateTime(_selectedDateRange!.start.year, _selectedDateRange!.start.month, _selectedDateRange!.start.day);
        final end = DateTime(_selectedDateRange!.end.year, _selectedDateRange!.end.month, _selectedDateRange!.end.day, 23, 59, 59);
        final tStart = tour.startDate;
        final tEnd = tour.endDate;
        final overlaps = !(tEnd.isBefore(start) || tStart.isAfter(end));
        if (!overlaps) return false;
      }

      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final tourController = context.watch<TourController>();
    final toursToShow = tourController.pendingApprovals;
    final bool isLoading = tourController.approvalStatus == TourStatus.loading ||
        (!tourController.approvalsFetched && tourController.approvalStatus == TourStatus.initial);

    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (toursToShow.isEmpty) {
      return RefreshIndicator(
        onRefresh: () async {
          _visibleCount = _pageSize;
          await context.read<TourController>().fetchPendingApprovals();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.6,
            child: const EmptyState(
              icon: Icons.done_all_rounded,
              title: 'All Clear!',
              subtitle: 'No pending tour approvals at this time.',
            ),
          ),
        ),
      );
    }

    // Apply active filters and 10-by-10 pagination
    final filteredTours = _getFilteredTours(toursToShow);
    final displayedTours = filteredTours.take(_visibleCount).toList();
    final bool hasMore = filteredTours.length > displayedTours.length;
    final int remaining = filteredTours.length - displayedTours.length;
    final hasActiveFilter = _searchQuery.isNotEmpty || _selectedDateRange != null;

    return Column(
      children: [
        _ApprovalFilterHeader(
          searchController: _searchController,
          searchQuery: _searchQuery,
          onSearchChanged: (val) => setState(() {
            _searchQuery = val.trim();
            _visibleCount = _pageSize;
          }),
          selectedDateRange: _selectedDateRange,
          onSelectDateRange: _selectDateRange,
          onClearDateRange: () => setState(() {
            _selectedDateRange = null;
            _visibleCount = _pageSize;
          }),
          hasActiveFilter: hasActiveFilter,
          onClearAll: _clearFilters,
          showingCount: displayedTours.length,
          totalCount: filteredTours.length,
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              _visibleCount = _pageSize;
              await context.read<TourController>().fetchPendingApprovals();
            },
            child: filteredTours.isEmpty
                ? SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(height: 40),
                          Icon(Icons.filter_alt_off_rounded, size: 48, color: AppColors.textSecondary.withOpacity(0.5)),
                          const SizedBox(height: 12),
                          const Text(
                            'No matching tours found',
                            style: TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Try adjusting your search keyword or date filters.',
                            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          TextButton.icon(
                            onPressed: _clearFilters,
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: const Text('Reset Filters'),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    itemCount: displayedTours.length + (hasMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index < displayedTours.length) {
                        return _TourApprovalCard(
                          key: ValueKey(displayedTours[index].id),
                          tour: displayedTours[index],
                          onApprove: (id, remarks) => _handleAction(id, 'approved', remarks),
                          onReject: (id, remarks) => _handleAction(id, 'rejected', remarks),
                        );
                      } else {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                setState(() {
                                  _visibleCount += _pageSize;
                                });
                              },
                              icon: const Icon(Icons.expand_more_rounded, size: 20),
                              label: Text(
                                'Read More ($remaining remaining)',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                side: const BorderSide(color: AppColors.primary, width: 1.4),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                              ),
                            ),
                          ),
                        );
                      }
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

class _TourApprovalCard extends StatefulWidget {
  final TourModel tour;
  final Future<void> Function(String, String) onApprove;
  final Future<void> Function(String, String) onReject;

  const _TourApprovalCard({
    super.key,
    required this.tour,
    required this.onApprove,
    required this.onReject,
  });

  @override
  State<_TourApprovalCard> createState() => _TourApprovalCardState();
}

class _TourApprovalCardState extends State<_TourApprovalCard> {
  late TextEditingController _remarksController;
  bool _isApproving = false;
  bool _isRejecting = false;

  @override
  void initState() {
    super.initState();
    _remarksController = TextEditingController();
  }

  @override
  void dispose() {
    _remarksController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDisabled = _isApproving || _isRejecting;

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.primary.withOpacity(0.2)),
                ),
                child: Text(widget.tour.tourType, style: const TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.w600)),
              ),
              const Spacer(),
              StatusBadge(status: (widget.tour.approvalStatus?.isNotEmpty == true) ? widget.tour.approvalStatus! : widget.tour.status),
            ],
          ),
          const SizedBox(height: 12),
          InfoRow(label: 'Employee', value: widget.tour.employeeId),
          InfoRow(label: 'Destination', value: widget.tour.destination),
          InfoRow(
            label: 'Duration',
            value: '${DateFormat('dd-MM-yyyy').format(widget.tour.startDate)} – ${DateFormat('dd-MM-yyyy').format(widget.tour.endDate)}',
          ),
          InfoRow(label: 'Purpose', value: widget.tour.travelPurpose),
          InfoRow(label: 'Transport', value: widget.tour.transportMode),
          const SizedBox(height: 14),
          const Divider(color: AppColors.cardBorder),
          const SizedBox(height: 10),
          TextField(
            controller: _remarksController,
            enabled: !isDisabled,
            style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
            decoration: const InputDecoration(
              hintText: 'Add remarks (optional)...',
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              isDense: true,
            ),
            maxLines: 2,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _ApproveBtn(
                  label: 'Approve',
                  color: AppColors.success,
                  icon: Icons.check_circle_outline,
                  isLoading: _isApproving,
                  onTap: isDisabled ? null : () async {
                    setState(() => _isApproving = true);
                    await widget.onApprove(widget.tour.id, _remarksController.text);
                    if (mounted) setState(() => _isApproving = false);
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ApproveBtn(
                  label: 'Reject',
                  color: AppColors.error,
                  icon: Icons.cancel_outlined,
                  isLoading: _isRejecting,
                  onTap: isDisabled ? null : () async {
                    setState(() => _isRejecting = true);
                    await widget.onReject(widget.tour.id, _remarksController.text);
                    if (mounted) setState(() => _isRejecting = false);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ApproveBtn extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;
  final VoidCallback? onTap;
  final bool isLoading;

  const _ApproveBtn({
    required this.label, 
    required this.color, 
    required this.icon, 
    this.onTap,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isLoading ? color.withOpacity(0.15) : color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: isLoading
            ? Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: color, size: 18),
                  const SizedBox(width: 6),
                  Text(label, style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w600)),
                ],
              ),
      ),
    );
  }
}

class _ApprovalFilterHeader extends StatelessWidget {
  final TextEditingController searchController;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final DateTimeRange? selectedDateRange;
  final VoidCallback onSelectDateRange;
  final VoidCallback onClearDateRange;
  final bool hasActiveFilter;
  final VoidCallback onClearAll;
  final int showingCount;
  final int totalCount;

  const _ApprovalFilterHeader({
    required this.searchController,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.selectedDateRange,
    required this.onSelectDateRange,
    required this.onClearDateRange,
    required this.hasActiveFilter,
    required this.onClearAll,
    required this.showingCount,
    required this.totalCount,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasDate = selectedDateRange != null;
    final String dateBtnText = hasDate
        ? '${DateFormat('dd/MM').format(selectedDateRange!.start)} - ${DateFormat('dd/MM').format(selectedDateRange!.end)}'
        : 'Date';

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      decoration: BoxDecoration(
        color: AppColors.backgroundSecondary,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
        border: const Border(
          bottom: BorderSide(color: AppColors.cardBorder, width: 0.8),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row: Search Bar + Calendar Button (Side-by-Side)
          Row(
            children: [
              // Search Bar
              Expanded(
                child: Container(
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.inputBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.inputBorder),
                  ),
                  child: TextField(
                    controller: searchController,
                    onChanged: onSearchChanged,
                    style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'Search by employee name, ID, type...',
                      hintStyle: TextStyle(color: AppColors.textSecondary.withOpacity(0.7), fontSize: 12),
                      prefixIcon: const Icon(Icons.search_rounded, size: 19, color: AppColors.primary),
                      suffixIcon: searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 16, color: AppColors.textSecondary),
                              onPressed: () {
                                searchController.clear();
                                onSearchChanged('');
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      isDense: true,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Calendar Filter Button (Side of Search Bar)
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onSelectDateRange,
                  borderRadius: BorderRadius.circular(10),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: hasDate
                          ? AppColors.primary.withOpacity(0.12)
                          : AppColors.primaryLight.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: hasDate
                            ? AppColors.primary
                            : AppColors.primary.withOpacity(0.35),
                        width: hasDate ? 1.4 : 1.0,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.calendar_month_rounded,
                          size: 18,
                          color: hasDate ? AppColors.primaryDark : AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          dateBtnText,
                          style: TextStyle(
                            color: hasDate ? AppColors.primaryDark : AppColors.primary,
                            fontSize: 12,
                            fontWeight: hasDate ? FontWeight.w700 : FontWeight.w600,
                          ),
                        ),
                        if (hasDate) ...[
                          const SizedBox(width: 4),
                          GestureDetector(
                            onTap: onClearDateRange,
                            child: const Padding(
                              padding: EdgeInsets.all(2),
                              child: Icon(Icons.cancel_rounded, size: 16, color: AppColors.error),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),

          // Row: Active Filter Status / Reset & Request Counter
          const SizedBox(height: 8),
          Row(
            children: [
              if (hasActiveFilter) ...[
                InkWell(
                  onTap: onClearAll,
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.errorLight,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.error.withOpacity(0.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.restart_alt_rounded, size: 13, color: AppColors.error),
                        SizedBox(width: 4),
                        Text('Reset All', style: TextStyle(color: AppColors.error, fontSize: 11, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.backgroundTertiary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Showing $showingCount of $totalCount',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DialogResult {
  final bool isClear;
  final DateTimeRange? range;

  const _DialogResult.clear() : isClear = true, range = null;
  const _DialogResult.range(this.range) : isClear = false;
}

class _CompactDateRangeDialog extends StatefulWidget {
  final DateTimeRange? initialRange;

  const _CompactDateRangeDialog({this.initialRange});

  @override
  State<_CompactDateRangeDialog> createState() => _CompactDateRangeDialogState();
}

class _CompactDateRangeDialogState extends State<_CompactDateRangeDialog> {
  late DateTime _focusedDay;
  DateTime? _rangeStart;
  DateTime? _rangeEnd;

  @override
  void initState() {
    super.initState();
    _rangeStart = widget.initialRange?.start;
    _rangeEnd = widget.initialRange?.end;
    _focusedDay = _rangeStart ?? DateTime.now();
  }

  void _applyQuickRange(DateTime start, DateTime end) {
    setState(() {
      _rangeStart = DateTime(start.year, start.month, start.day);
      _rangeEnd = DateTime(end.year, end.month, end.day);
      _focusedDay = start;
    });
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 8,
      backgroundColor: AppColors.cardBg,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 350),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.calendar_month_rounded, size: 18, color: AppColors.primary),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Filter by Date Range',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20, color: AppColors.textSecondary),
                    onPressed: () => Navigator.of(context).pop(),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Selected Range Display Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: (_rangeStart != null)
                      ? AppColors.primary.withOpacity(0.08)
                      : AppColors.inputBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: (_rangeStart != null)
                        ? AppColors.primary.withOpacity(0.3)
                        : AppColors.inputBorder,
                  ),
                ),
                child: Text(
                  _rangeStart != null && _rangeEnd != null
                      ? '${DateFormat('dd MMM yy').format(_rangeStart!)}  ➔  ${DateFormat('dd MMM yy').format(_rangeEnd!)}'
                      : (_rangeStart != null
                          ? '${DateFormat('dd MMM yy').format(_rangeStart!)}  ➔  (Select end date)'
                          : 'Select date range on calendar'),
                  style: TextStyle(
                    color: _rangeStart != null ? AppColors.primary : AppColors.textSecondary,
                    fontSize: 11.5,
                    fontWeight: _rangeStart != null ? FontWeight.bold : FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 10),

              // Quick presets
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _presetChip('This Month', () {
                      final start = DateTime(now.year, now.month, 1);
                      final end = DateTime(now.year, now.month + 1, 0);
                      _applyQuickRange(start, end);
                    }),
                    const SizedBox(width: 6),
                    _presetChip('Last 30 Days', () {
                      final start = now.subtract(const Duration(days: 30));
                      _applyQuickRange(start, now);
                    }),
                    const SizedBox(width: 6),
                    _presetChip('This Year', () {
                      final start = DateTime(now.year, 1, 1);
                      final end = DateTime(now.year, 12, 31);
                      _applyQuickRange(start, end);
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // Small Compact Calendar
              TableCalendar(
                firstDay: DateTime(2020),
                lastDay: DateTime(2030),
                focusedDay: _focusedDay,
                rangeStartDay: _rangeStart,
                rangeEndDay: _rangeEnd,
                rangeSelectionMode: RangeSelectionMode.toggledOn,
                calendarFormat: CalendarFormat.month,
                headerStyle: const HeaderStyle(
                  formatButtonVisible: false,
                  titleCentered: true,
                  titleTextStyle: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                  leftChevronIcon: Icon(Icons.chevron_left_rounded, size: 20, color: AppColors.primary),
                  rightChevronIcon: Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.primary),
                  headerPadding: EdgeInsets.symmetric(vertical: 4),
                ),
                rowHeight: 32,
                daysOfWeekHeight: 20,
                daysOfWeekStyle: const DaysOfWeekStyle(
                  weekdayStyle: TextStyle(color: AppColors.textSecondary, fontSize: 10.5, fontWeight: FontWeight.w600),
                  weekendStyle: TextStyle(color: AppColors.error, fontSize: 10.5, fontWeight: FontWeight.w600),
                ),
                calendarStyle: CalendarStyle(
                  defaultTextStyle: const TextStyle(color: AppColors.textPrimary, fontSize: 11.5),
                  weekendTextStyle: const TextStyle(color: AppColors.error, fontSize: 11.5),
                  outsideDaysVisible: false,
                  rangeHighlightColor: AppColors.primary.withOpacity(0.14),
                  rangeStartDecoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  rangeEndDecoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  withinRangeTextStyle: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                    fontSize: 11.5,
                  ),
                  todayDecoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    shape: BoxShape.circle,
                  ),
                  todayTextStyle: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 11.5,
                  ),
                ),
                onRangeSelected: (start, end, focusedDay) {
                  setState(() {
                    _rangeStart = start;
                    _rangeEnd = end;
                    _focusedDay = focusedDay;
                  });
                },
                onPageChanged: (focusedDay) {
                  _focusedDay = focusedDay;
                },
              ),
              const SizedBox(height: 12),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        side: const BorderSide(color: AppColors.cardBorder),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        padding: const EdgeInsets.symmetric(vertical: 9),
                      ),
                      onPressed: () {
                        Navigator.of(context).pop(const _DialogResult.clear());
                      },
                      child: const Text('Clear', style: TextStyle(fontSize: 12)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        elevation: 0,
                      ),
                      onPressed: () {
                        if (_rangeStart != null) {
                          final range = DateTimeRange(
                            start: _rangeStart!,
                            end: _rangeEnd ?? _rangeStart!,
                          );
                          Navigator.of(context).pop(_DialogResult.range(range));
                        } else {
                          Navigator.of(context).pop();
                        }
                      },
                      child: const Text('Apply Filter', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _presetChip(String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.backgroundTertiary,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 10.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
