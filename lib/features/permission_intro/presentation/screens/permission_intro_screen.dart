import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:locked_in/core/constants/app_images.dart';
import 'package:locked_in/core/services/shield_service.dart';
import 'package:locked_in/core/theme/app_colors.dart';
import 'package:locked_in/features/permission_intro/presentation/providers/permission_intro_provider.dart';
import 'package:locked_in/shared/widgets/common_button.dart';

class PermissionIntroScreen extends ConsumerStatefulWidget {
  const PermissionIntroScreen({super.key});

  @override
  ConsumerState<PermissionIntroScreen> createState() =>
      _PermissionIntroScreenState();
}

class _PermissionIntroScreenState extends ConsumerState<PermissionIntroScreen> {
  bool _loading = false;

  Future<void> _onContinue() async {
    if (_loading) return;
    final notifier = ref.read(permissionIntroProvider.notifier);
    setState(() => _loading = true);
    try {
      if (Platform.isIOS) {
        await ShieldService().requestAuthorization();
      } else {
        await Permission.notification.request();
      }
    } catch (_) {}
    await notifier.complete();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w),
          child: Column(
            children: [
              const Spacer(),
              Image.asset(AppImages.lock, width: 96.w, height: 96.w),
              SizedBox(height: 32.h),
              Text(
                'Locked In will ask to use your analytics, please accept in order to be able to block distracting apps',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w600,
                  height: 1.5,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              CommonButton(
                text: 'Continue',
                isLoading: _loading,
                onPressed: _onContinue,
              ),
              SizedBox(height: 24.h),
            ],
          ),
        ),
      ),
    );
  }
}
