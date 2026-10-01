import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:locked_in/core/constants/app_colors.dart';
import 'package:locked_in/core/utils/snackbar_utils.dart';
import 'package:locked_in/features/notifications/domain/entities/notification_entity.dart';
import 'package:locked_in/features/notifications/presentation/providers/notification_provider.dart';

class NotificationScreen extends ConsumerStatefulWidget {
  const NotificationScreen({super.key});

  @override
  ConsumerState<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends ConsumerState<NotificationScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 200) {
      ref.read(notificationProvider.notifier).loadMore();
    }
  }

  Future<void> _markAllAsRead() async {
    final error = await ref
        .read(notificationProvider.notifier)
        .markAllAsRead();
    if (error != null && mounted) {
      AppSnackBar.showError(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationProvider);
    final hasUnread = state.unreadCount > 0 && !state.isMarkingAll;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        surfaceTintColor: Colors.transparent,
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF373737)),
          onPressed: () => Navigator.pop(context),
        ),
        toolbarHeight: 70.h,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Notifications',
              style: TextStyle(
                color: const Color(0xFF373737),
                fontSize: 18.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              'Stay updated with your activities',
              style: TextStyle(
                color: const Color(0xFF676E79),
                fontSize: 12.sp,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: hasUnread ? _markAllAsRead : null,
            child: Text(
              'Mark all as read',
              style: TextStyle(
                color: hasUnread ? AppColors.primary : Colors.grey.shade400,
                fontSize: 12.sp,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          SizedBox(width: 8.w),
        ],
      ),
      body: _buildBody(state),
    );
  }

  Widget _buildBody(NotificationState state) {
    final notifier = ref.read(notificationProvider.notifier);

    if (state.items.isEmpty) {
      if (state.status == NotificationStatus.initial ||
          state.status == NotificationStatus.loading) {
        return const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        );
      }

      final isError = state.status == NotificationStatus.failure;
      return RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => notifier.load(silent: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.6,
              child: Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 32.w),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isError
                            ? Icons.error_outline
                            : Icons.notifications_none_rounded,
                        size: 44.sp,
                        color: Colors.grey.shade300,
                      ),
                      SizedBox(height: 12.h),
                      Text(
                        isError
                            ? (state.errorMessage ?? 'Something went wrong')
                            : 'No notifications yet',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14.sp,
                          color: const Color(0xFF676E79),
                        ),
                      ),
                      if (isError) ...[
                        SizedBox(height: 12.h),
                        TextButton(
                          onPressed: notifier.load,
                          child: Text(
                            'Retry',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w600,
                            ),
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
      );
    }

    final rows = _buildRows(state.items);
    final itemCount = rows.length + (state.isLoadingMore ? 1 : 0);

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => notifier.load(silent: true),
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
        itemCount: itemCount,
        itemBuilder: (context, index) {
          if (index >= rows.length) {
            return Padding(
              padding: EdgeInsets.symmetric(vertical: 16.h),
              child: const Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    color: AppColors.primary,
                    strokeWidth: 2,
                  ),
                ),
              ),
            );
          }

          final row = rows[index];
          if (row is String) {
            return _buildSectionTitle(row, isFirst: index == 0);
          }
          final item = row as NotificationEntity;
          return _buildNotificationItem(
            item,
            onTap: () => notifier.markAsRead(item.id),
          );
        },
      ),
    );
  }

  // ─── Grouping (Today / Yesterday / Earlier) ───────────────────────────────

  List<Object> _buildRows(List<NotificationEntity> items) {
    final sorted = [...items]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final rows = <Object>[];
    String? current;
    for (final item in sorted) {
      final label = _sectionFor(item.createdAt);
      if (label != current) {
        rows.add(label);
        current = label;
      }
      rows.add(item);
    }
    return rows;
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _sectionFor(DateTime time) {
    final now = DateTime.now();
    if (_isSameDay(time, now)) return 'Today';
    if (_isSameDay(time, now.subtract(const Duration(days: 1)))) {
      return 'Yesterday';
    }
    return 'Earlier';
  }

  String _timeLabel(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes} min${diff.inMinutes == 1 ? '' : 's'} ago';
    }
    if (_isSameDay(time, now)) {
      return '${diff.inHours} hour${diff.inHours == 1 ? '' : 's'} ago';
    }
    if (_isSameDay(time, now.subtract(const Duration(days: 1)))) {
      return 'Yesterday, ${DateFormat('h:mm a').format(time)}';
    }
    return DateFormat('MMM d, h:mm a').format(time);
  }

  ({IconData icon, Color color}) _styleFor(String type) {
    switch (type) {
      case 'payment':
      case 'subscription':
        return (icon: Icons.workspace_premium_outlined, color: Colors.amber);
      case 'user':
        return (icon: Icons.person_outline, color: Colors.purple);
      case 'booking':
        return (icon: Icons.event_outlined, color: Colors.green);
      case 'review':
        return (icon: Icons.star_outline, color: Colors.orange);
      default:
        return (icon: Icons.notifications_none_rounded, color: Colors.blue);
    }
  }

  // ─── Widgets (same look as before) ────────────────────────────────────────

  Widget _buildSectionTitle(String title, {bool isFirst = false}) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12.h, top: isFirst ? 8.h : 20.h),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14.sp,
          fontWeight: FontWeight.w600,
          color: const Color(0xFF676E79),
        ),
      ),
    );
  }

  Widget _buildNotificationItem(
      NotificationEntity item, {
        required VoidCallback onTap,
      }) {
    final style = _styleFor(item.type);
    final isUnread = !item.isRead;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: EdgeInsets.only(bottom: 12.h),
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: isUnread ? const Color(0xFFFFF9F8) : Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: isUnread
                ? AppColors.primary.withOpacity(0.1)
                : Colors.grey.shade100,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: EdgeInsets.all(10.w),
              decoration: BoxDecoration(
                color: style.color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(style.icon, color: style.color, size: 20.sp),
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          style: TextStyle(
                            fontSize: 15.sp,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF373737),
                          ),
                        ),
                      ),
                      if (isUnread)
                        Container(
                          width: 8.w,
                          height: 8.w,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    item.message,
                    style: TextStyle(
                      fontSize: 13.sp,
                      color: const Color(0xFF676E79),
                      height: 1.4,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    _timeLabel(item.createdAt),
                    style: TextStyle(
                      fontSize: 11.sp,
                      color: Colors.grey.shade400,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}