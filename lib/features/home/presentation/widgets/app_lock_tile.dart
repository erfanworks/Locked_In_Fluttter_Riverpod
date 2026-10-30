import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:locked_in/core/constants/app_colors.dart';
import 'package:locked_in/core/router/route_names.dart';
import 'package:locked_in/features/home/domain/entities/locked_app_entity.dart';
import 'package:locked_in/shared/widgets/app_icon_widget.dart';
import 'package:locked_in/features/create_lock/domain/entities/app_to_lock_entity.dart';

class AppLockTile extends StatelessWidget {
  final LockedAppEntity item;

  const AppLockTile({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final remaining = item.lockUntil.difference(DateTime.now());
    if (remaining.isNegative) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () =>
            context.pushNamed(RouteNames.appLockedDetail, extra: item),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFEEEEEE)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 6,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            children: [
              if (Platform.isIOS && item.iosAppCount == 1)
                const SizedBox(
                  width: 44,
                  height: 44,
                  child: IgnorePointer(
                    child: _IosNativeLabel(mode: 'tileIcon'),
                  ),
                )
              else if (item.iosAppCount != null)
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.lock_rounded, color: AppColors.primary),
                )
              else
                AppIconWidget(
                  app: AppToLockEntity(
                    id: item.id,
                    name: item.name,
                    category: item.category,
                    iconKey: item.iconKey,
                    iconBytes: item.iconBytes,
                  ),
                ),
              const SizedBox(width: 14),
              Expanded(
                child: (Platform.isIOS && item.iosAppCount == 1)
                    ? const SizedBox(
                        height: 24,
                        child: IgnorePointer(
                          child: _IosNativeLabel(mode: 'tileName'),
                        ),
                      )
                    : _AppInfo(
                        name: item.name,
                        category: item.iosAppCount != null
                            ? ''
                            : item.category,
                      ),
              ),
              _TimeBadge(lockUntil: item.lockUntil),
            ],
          ),
        ),
      ),
    );
  }
}

class _AppInfo extends StatelessWidget {
  final String name;
  final String category;
  const _AppInfo({required this.name, required this.category});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.black,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          category,
          style: const TextStyle(fontSize: 12, color: AppColors.gray),
        ),
      ],
    );
  }
}

class _TimeBadge extends StatefulWidget {
  final DateTime lockUntil;
  const _TimeBadge({required this.lockUntil});

  @override
  State<_TimeBadge> createState() => _TimeBadgeState();
}

class _TimeBadgeState extends State<_TimeBadge> {
  Timer? _timer;
  late Duration _remaining;

  @override
  void initState() {
    super.initState();
    _calculateRemaining();
    _startTimer();
  }

  void _calculateRemaining() {
    _remaining = widget.lockUntil.difference(DateTime.now());
    if (_remaining.isNegative) _remaining = Duration.zero;
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {
          _calculateRemaining();
        });
        if (_remaining == Duration.zero) {
          _timer?.cancel();
        }
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String hours = twoDigits(duration.inHours);
    String minutes = twoDigits(duration.inMinutes.remainder(60));
    String seconds = twoDigits(duration.inSeconds.remainder(60));
    if (duration.inHours > 0) return "$hours:$minutes:$seconds";
    return "$minutes:$seconds";
  }

  @override
  Widget build(BuildContext context) {
    if (_remaining == Duration.zero) return const SizedBox.shrink();

    return Row(
      children: [
        Icon(
          Icons.access_time_rounded,
          size: 14,
          color: AppColors.primary.withOpacity(0.8),
        ),
        const SizedBox(width: 4),
        Text(
          _formatDuration(_remaining),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.primary.withOpacity(0.9),
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _IosNativeLabel extends StatelessWidget {
  final String mode;
  const _IosNativeLabel({required this.mode});

  @override
  Widget build(BuildContext context) {
    return UiKitView(
      viewType: 'locked_in/selected_apps',
      creationParams: {'mode': mode},
      creationParamsCodec: const StandardMessageCodec(),
    );
  }
}
