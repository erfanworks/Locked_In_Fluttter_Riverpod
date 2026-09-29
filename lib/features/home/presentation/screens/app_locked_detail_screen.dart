import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:locked_in/core/constants/app_colors.dart';
import 'package:locked_in/core/router/route_names.dart';
import 'package:locked_in/features/create_lock/domain/entities/app_to_lock_entity.dart';
import 'package:locked_in/features/home/domain/entities/locked_app_entity.dart';
import 'package:locked_in/features/home/presentation/providers/home_notifier.dart';
import 'package:locked_in/shared/widgets/app_icon_widget.dart';

class AppLockedDetailScreen extends ConsumerStatefulWidget {
  final LockedAppEntity app;

  const AppLockedDetailScreen({super.key, required this.app});

  @override
  ConsumerState<AppLockedDetailScreen> createState() =>
      _AppLockedDetailScreenState();
}

class _AppLockedDetailScreenState
    extends ConsumerState<AppLockedDetailScreen> {
  Timer? _timer;
  late Duration _remaining;

  @override
  void initState() {
    super.initState();
    _calculateRemaining();
    _startTimer();
  }

  void _calculateRemaining() {
    _remaining = widget.app.lockUntil.difference(DateTime.now());
    if (_remaining.isNegative) _remaining = Duration.zero;
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _calculateRemaining());
        if (_remaining == Duration.zero) _timer?.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    if (d.inHours > 0) {
      return '${twoDigits(d.inHours)}:${twoDigits(d.inMinutes.remainder(60))}:${twoDigits(d.inSeconds.remainder(60))}';
    }
    return '${twoDigits(d.inMinutes)}:${twoDigits(d.inSeconds.remainder(60))}';
  }

  String _getFormattedTitle(int count, String appName) {
    if (count > 1) {
      return '$count apps are locked';
    }

    var cleanName = appName.trim();
    if (cleanName.toLowerCase().endsWith(' is locked')) {
      return cleanName;
    }
    if (cleanName.toLowerCase().endsWith(' locked')) {
      cleanName =
          cleanName.substring(0, cleanName.length - ' locked'.length).trim();
    }

    if (cleanName.isEmpty) {
      return '1 app is locked';
    }
    return '$cleanName is locked';
  }

  Widget _buildTopIcon(int count, LockedAppEntity app) {
    if (Platform.isIOS && app.iosAppCount == 1) {
      return const SizedBox(
        width: 96,
        height: 96,
        child: _IosNativeSelectedApps(mode: 'icon'),
      );
    }
    if (count == 1) {
      final appEntity = AppToLockEntity(
        id: app.id,
        name: app.name,
        category: app.category,
        iconKey: app.iconKey,
        iconBytes: app.iconBytes,
      );
      return AppIconWidget(app: appEntity, size: 96.w);
    }
    return Icon(
      Icons.grid_view_rounded,
      size: 56.w,
      color: const Color(0xFF8E8E93),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeLocks = ref.watch(homeProvider).activeLocks;

    final int count;
    final List<LockedAppEntity> selectedApps;

    if (widget.app.iosAppCount != null && widget.app.iosAppCount! > 0) {
      count = widget.app.iosAppCount!;
      selectedApps = [widget.app];
    } else {
      final gid = widget.app.groupId;
      final session = gid == null
          ? <LockedAppEntity>[]
          : activeLocks.where((a) => a.groupId == gid).toList();
      selectedApps = session.isNotEmpty ? session : [widget.app];
      count = selectedApps.length;
    }

    final displayApp = widget.app;
    final titleText = _getFormattedTitle(count, displayApp.name);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF373737)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 24.w),
          child: Column(
            children: [
              SizedBox(height: 20.h),

              // ─── App Icon with lock badge ─────────────────────────────
              Stack(
                alignment: Alignment.bottomRight,
                children: [
                  Container(
                    width: 140.w,
                    height: 140.w,
                    padding: EdgeInsets.all(20.w),
                    decoration: const BoxDecoration(
                      color: Color(0xFFFEF2F1),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: _buildTopIcon(count, displayApp),
                    ),
                  ),
                  Container(
                    width: 36.w,
                    height: 36.w,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3.w),
                    ),
                    child: Center(
                      child: Icon(
                        Icons.lock_outline,
                        size: 18.w,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),

              SizedBox(height: 20.h),

              // ─── App name / Status title ──────────────────────────────
              if (Platform.isIOS && count == 1 && widget.app.iosAppCount != null)
                const SizedBox(
                  height: 32,
                  width: double.infinity,
                  child: _IosNativeSelectedApps(mode: 'title'),
                )
              else
                Text(
                  titleText,
                  style: TextStyle(
                    fontSize: 22.sp,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF373737),
                  ),
                  textAlign: TextAlign.center,
                ),

              if (count == 1 && displayApp.category.isNotEmpty) ...[
                SizedBox(height: 6.h),
                Text(
                  displayApp.category,
                  style: TextStyle(fontSize: 13.sp, color: AppColors.gray),
                ),
              ],

              SizedBox(height: 36.h),

              // ─── Countdown section ────────────────────────────────────
              Text(
                'This app will be available in:',
                style: TextStyle(
                  fontSize: 15.sp,
                  color: const Color(0xFF676E79),
                ),
              ),

              SizedBox(height: 16.h),

              _CountdownDisplay(
                remaining: _remaining,
                formattedTime: _formatDuration(_remaining),
                lockUntil: widget.app.lockUntil,
              ),

              SizedBox(height: 32.h),

              // ─── Selected Apps List ───────────────────────────────────
              _buildSelectedAppsSection(
                selectedApps,
                count,
                widget.app.iosAppCount,
              ),

              SizedBox(height: 32.h),

              // ─── Emergency unlock ─────────────────────────────────────
              _EmergencyUnlockButton(
                onPressed: () => context.pushNamed(
                  RouteNames.emergencyUnlock,
                  extra: widget.app,
                ),
              ),
              SizedBox(height: 40.h),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSelectedAppsSection(
    List<LockedAppEntity> apps,
    int count,
    int? iosAppCount,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Selected Apps',
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF373737),
            ),
          ),
        ),
        SizedBox(height: 12.h),
        if (Platform.isIOS && iosAppCount != null && iosAppCount > 0)
          SizedBox(
            height: iosAppCount * 62.0,
            child: const _IosNativeSelectedApps(mode: 'list'),
          )
        else
          ...apps.map((app) => _SelectedAppItemTile(app: app)),
      ],
    );
  }
}

// ─── Countdown Display ────────────────────────────────────────────────────────

class _CountdownDisplay extends StatelessWidget {
  final Duration remaining;
  final String formattedTime;
  final DateTime lockUntil;

  const _CountdownDisplay({
    required this.remaining,
    required this.formattedTime,
    required this.lockUntil,
  });

  String _unlockTimeLabel(DateTime lockUntil) {
    final hour = lockUntil.hour;
    final minute = lockUntil.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return 'Unlocks at $displayHour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    if (remaining == Duration.zero) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(vertical: 32.h),
        decoration: BoxDecoration(
          color: const Color(0xFFF0FDF4),
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: const Color(0xFFBBF7D0), width: 0.5.w),
        ),
        child: Column(
          children: [
            Icon(Icons.check_circle_outline, color: Colors.green, size: 36.sp),
            SizedBox(height: 8.h),
            Text(
              'Lock Expired',
              style: TextStyle(
                fontSize: 20.sp,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 32.h),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F1),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: const Color(0xFFFECACA), width: 0.5.w),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.access_time, color: AppColors.primary, size: 28),
              SizedBox(width: 8.w),
              Text(
                formattedTime,
                style: TextStyle(
                  fontSize: 36.sp,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Text(
            _unlockTimeLabel(lockUntil),
            style: TextStyle(fontSize: 13.sp, color: const Color(0xFF676E79)),
          ),
        ],
      ),
    );
  }
}

// ─── Emergency Unlock Button ──────────────────────────────────────────────────

class _EmergencyUnlockButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _EmergencyUnlockButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: Size(double.infinity, 54.h),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10.r),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.info_outline, color: Color(0xFF676E79)),
          SizedBox(width: 10.w),
          Text(
            'Emergency Unlock',
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF676E79),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Selected App Item Tile ────────────────────────────────────────────────────

class _SelectedAppItemTile extends StatelessWidget {
  final LockedAppEntity app;

  const _SelectedAppItemTile({required this.app});

  @override
  Widget build(BuildContext context) {
    final appEntity = AppToLockEntity(
      id: app.id,
      name: app.name,
      category: app.category,
      iconKey: app.iconKey,
      iconBytes: app.iconBytes,
    );

    return Container(
      margin: EdgeInsets.only(bottom: 10.h),
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: const Color(0xFFEEEEEE)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: [
          AppIconWidget(app: appEntity, size: 40.w),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  app.name,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF373737),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (app.category.isNotEmpty) ...[
                  SizedBox(height: 2.h),
                  Text(
                    app.category,
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: AppColors.gray,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F1),
              borderRadius: BorderRadius.circular(20.r),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_rounded, size: 12.w, color: AppColors.primary),
                SizedBox(width: 4.w),
                Text(
                  'Locked',
                  style: TextStyle(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── iOS Selected Summary Card ────────────────────────────────────────────────

class _IosSelectedSummaryCard extends StatelessWidget {
  final int count;

  const _IosSelectedSummaryCard({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: const Color(0xFFEEEEEE)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40.w,
            height: 40.w,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.apps_rounded,
              color: AppColors.primary,
              size: 20.w,
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$count Apps Selected',
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF373737),
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  'Locked via iOS Screen Time',
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: AppColors.gray,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F1),
              borderRadius: BorderRadius.circular(20.r),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_rounded, size: 12.w, color: AppColors.primary),
                SizedBox(width: 4.w),
                Text(
                  'Locked',
                  style: TextStyle(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IosNativeSelectedApps extends StatelessWidget {
  final String mode;
  const _IosNativeSelectedApps({required this.mode});

  @override
  Widget build(BuildContext context) {
    return UiKitView(
      viewType: 'locked_in/selected_apps',
      creationParams: {'mode': mode},
      creationParamsCodec: const StandardMessageCodec(),
    );
  }
}
