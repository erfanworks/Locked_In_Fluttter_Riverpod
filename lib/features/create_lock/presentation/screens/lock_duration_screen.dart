import 'dart:io' show Platform;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:locked_in/core/router/route_names.dart';
import 'package:locked_in/features/create_lock/domain/entities/app_to_lock_entity.dart';
import 'package:locked_in/features/create_lock/presentation/providers/create_lock_notifier.dart';
import 'package:locked_in/features/create_lock/presentation/providers/create_lock_state.dart';
import 'package:locked_in/features/home/presentation/providers/home_notifier.dart';
import 'package:locked_in/shared/widgets/app_icon_widget.dart';

class LockDurationScreen extends ConsumerWidget {
  final List<AppToLockEntity> selectedApps;

  const LockDurationScreen({super.key, required this.selectedApps});

  String _formatDurationValue(int minutes) {
    if (minutes == 0) return '30 min';
    final hours = minutes ~/ 60;
    final remainingMinutes = minutes % 60;

    if (hours == 0) return '$remainingMinutes min';
    if (remainingMinutes == 0) return '$hours hour${hours > 1 ? 's' : ''}';
    return '$hours h $remainingMinutes min';
  }


  String _iosSelectionLabel(int apps, int categories) {
    final parts = <String>[];
    if (apps > 0) parts.add('$apps app${apps > 1 ? 's' : ''}');
    if (categories > 0) parts.add('$categories categor${categories > 1 ? 'ies' : 'y'}');
    return '${parts.join(', ')} selected';
  }

  void _showDurationPicker(
      BuildContext context,
      WidgetRef ref,
      String appId,
      int currentDurationMinutes,
      ) {
    int tempDuration = currentDurationMinutes == 0
        ? 30
        : currentDurationMinutes;

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF111111),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.only(top: 12, bottom: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        splashFactory: NoSplash.splashFactory,
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          color: Color(0xFFA1A1AA),
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const Text(
                      'Lock Duration',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: -0.3,
                      ),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        splashFactory: NoSplash.splashFactory,
                      ),
                      onPressed: () {
                        if (tempDuration < 30) {
                          tempDuration = 30;
                        }
                        if (appId.isEmpty) {
                          // iOS: single shared duration, no appId to key by
                          ref
                              .read(createLockProvider.notifier)
                              .setIosDuration(tempDuration);
                        } else {
                          ref
                              .read(createLockProvider.notifier)
                              .setDuration(appId, tempDuration);
                        }
                        Navigator.pop(context);
                      },
                      child: const Text(
                        'Save',
                        style: TextStyle(
                          color: Color(0xFFFE5A4E),
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 240,
                child: CupertinoTheme(
                  data: const CupertinoThemeData(
                    brightness: Brightness.dark,
                    textTheme: CupertinoTextThemeData(
                      pickerTextStyle: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  child: _MinDurationWheel(
                    initialMinutes: tempDuration,
                    onChanged: (minutes) => tempDuration = minutes,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(createLockProvider);

    if (Platform.isIOS) {
      return _buildIosScaffold(context, ref, state);
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: _appBar(context),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: selectedApps.length,
              itemBuilder: (context, index) {
                final app = selectedApps[index];
                final durationMinutes =
                    state.selectedAppDurations[app.id] ?? 30;
                return _AppDurationTile(
                  app: app,
                  selectedDuration: _formatDurationValue(durationMinutes),
                  onTap: () => _showDurationPicker(
                    context,
                    ref,
                    app.id,
                    durationMinutes,
                  ),
                );
              },
            ),
          ),
          _BottomButton(
            isLoading: state.status == CreateLockStatus.submitting,
            onPressed: () async {
              await ref.read(createLockProvider.notifier).confirmLock();
              final updatedState = ref.read(createLockProvider);
              if (updatedState.status == CreateLockStatus.success) {
                ref.read(homeProvider.notifier).loadData();
                context.goNamed(RouteNames.home);
              }
            },
          ),
        ],
      ),
    );
  }

  AppBar _appBar(BuildContext context) {
    return AppBar(
      surfaceTintColor: Colors.transparent,
      backgroundColor: Colors.white,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.black),
        onPressed: () => Navigator.pop(context),
      ),
      title: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Lock Duration',
            style: TextStyle(
              color: Colors.black,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            'How long should app be locked?',
            style: TextStyle(
              color: Color(0xFF676E79),
              fontSize: 12,
              fontWeight: FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  // ─── iOS: single shared duration, no per-app tile list ──────────────

  Widget _buildIosScaffold(BuildContext context, WidgetRef ref, CreateLockState state) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: _appBar(context),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey.withValues(alpha: 0.08)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 15,
                    spreadRadius: 2,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _iosSelectionLabel(state.iosSelectedAppCount, state.iosSelectedCategoryCount),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1F2937),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Set Restriction Timer',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF4B5563),
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: () => _showDurationPicker(
                      context,
                      ref,
                      '',
                      state.iosDurationMinutes,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFE5A4E).withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: const Color(0xFFFE5A4E).withValues(alpha: 0.2),
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                CupertinoIcons.timer,
                                size: 20,
                                color: Color(0xFFFE5A4E),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                _formatDurationValue(state.iosDurationMinutes),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFFE5A4E),
                                ),
                              ),
                            ],
                          ),
                          const Icon(
                            Icons.unfold_more_rounded,
                            color: Color(0xFFFE5A4E),
                            size: 22,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _BottomButton(
        isLoading: state.status == CreateLockStatus.submitting,
        onPressed: () async {
          await ref.read(createLockProvider.notifier).confirmIosLock();
          final updatedState = ref.read(createLockProvider);
          if (updatedState.status == CreateLockStatus.success) {
            ref.read(homeProvider.notifier).loadData();
            context.goNamed(RouteNames.home);
          }
        },
      ),
    );
  }
}

class _AppDurationTile extends StatelessWidget {
  final AppToLockEntity app;
  final String selectedDuration;
  final VoidCallback onTap;

  const _AppDurationTile({
    required this.app,
    required this.selectedDuration,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 15,
            spreadRadius: 2,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: AppIconWidget(app: app),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.name,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1F2937),
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      app.category,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF6B7280),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(
                  color: Color(0xFFFE5A4E),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check, color: Colors.white, size: 14),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'Set Restriction Timer',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF4B5563),
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFFE5A4E).withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFFFE5A4E).withValues(alpha: 0.2),
                  width: 1.5,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(
                        CupertinoIcons.timer,
                        size: 20,
                        color: Color(0xFFFE5A4E),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        selectedDuration,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFFE5A4E),
                        ),
                      ),
                    ],
                  ),
                  const Icon(
                    Icons.unfold_more_rounded,
                    color: Color(0xFFFE5A4E),
                    size: 22,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomButton extends StatelessWidget {
  final VoidCallback onPressed;
  final bool isLoading;

  const _BottomButton({required this.onPressed, this.isLoading = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: Colors.white),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
          child: SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: isLoading ? null : onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFE5A4E),
                disabledBackgroundColor: const Color(0xFFFE5A4E),
                foregroundColor: Colors.white,
                disabledForegroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: isLoading
                  ? const SizedBox(
                height: 24,
                width: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
                  : const Text(
                'Continue',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MinDurationWheel extends StatefulWidget {
  final int initialMinutes;
  final ValueChanged<int> onChanged;

  const _MinDurationWheel({
    required this.initialMinutes,
    required this.onChanged,
  });

  @override
  State<_MinDurationWheel> createState() => _MinDurationWheelState();
}

class _MinDurationWheelState extends State<_MinDurationWheel> {
  static const int _minTotalMinutes = 30;

  late int _hours;
  late int _minutes;
  late FixedExtentScrollController _hoursController;
  late FixedExtentScrollController _minutesController;

  bool get _atZeroHours => _hours == 0;
  int get _firstMinute => _atZeroHours ? _minTotalMinutes : 0;

  @override
  void initState() {
    super.initState();
    final total = widget.initialMinutes < _minTotalMinutes
        ? _minTotalMinutes
        : widget.initialMinutes;
    final h = total ~/ 60;
    _hours = h > 23 ? 23 : h;
    _minutes = total % 60;
    if (_hours == 0 && _minutes < _minTotalMinutes) {
      _minutes = _minTotalMinutes;
    }
    _hoursController = FixedExtentScrollController(initialItem: _hours);
    _minutesController = FixedExtentScrollController(
      initialItem: _minutes - _firstMinute,
    );
  }

  @override
  void dispose() {
    _hoursController.dispose();
    _minutesController.dispose();
    super.dispose();
  }

  void _notify() => widget.onChanged(_hours * 60 + _minutes);

  void _onHoursChanged(int hours) {
    final wasZero = _hours == 0;
    final nowZero = hours == 0;
    var minutes = _minutes;
    if (nowZero && minutes < _minTotalMinutes) minutes = _minTotalMinutes;

    setState(() {
      _hours = hours;
      _minutes = minutes;
    });

    // The minutes list changes (30-59 <-> 0-59), so it needs a new controller
    // pointing at the right row.
    if (wasZero != nowZero) {
      final old = _minutesController;
      _minutesController = FixedExtentScrollController(
        initialItem: _minutes - _firstMinute,
      );
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
    _notify();
  }

  void _onMinutesChanged(int index) {
    _minutes = _firstMinute + index;
    _notify();
  }

  @override
  Widget build(BuildContext context) {
    const numberStyle = TextStyle(
      color: Colors.white,
      fontSize: 22,
      fontWeight: FontWeight.w500,
    );
    const labelStyle = TextStyle(
      color: Colors.white,
      fontSize: 16,
      fontWeight: FontWeight.w600,
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: 90,
          child: CupertinoPicker(
            scrollController: _hoursController,
            itemExtent: 40,
            onSelectedItemChanged: _onHoursChanged,
            children: List.generate(
              24,
                  (h) => Center(child: Text('$h', style: numberStyle)),
            ),
          ),
        ),
        const Text('hours', style: labelStyle),
        const SizedBox(width: 20),
        SizedBox(
          width: 90,
          child: CupertinoPicker(
            key: ValueKey(_atZeroHours),
            scrollController: _minutesController,
            itemExtent: 40,
            onSelectedItemChanged: _onMinutesChanged,
            children: List.generate(
              60 - _firstMinute,
                  (i) => Center(
                child: Text('${_firstMinute + i}', style: numberStyle),
              ),
            ),
          ),
        ),
        const Text('min', style: labelStyle),
      ],
    );
  }
}