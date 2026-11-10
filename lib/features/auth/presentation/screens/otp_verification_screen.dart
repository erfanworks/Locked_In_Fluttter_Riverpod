import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:locked_in/core/router/route_names.dart';
import 'package:locked_in/core/theme/app_colors.dart';
import 'package:locked_in/features/auth/presentation/widgets/auth_layout.dart';
import 'package:locked_in/shared/widgets/common_button.dart';
import 'package:locked_in/shared/widgets/common_text.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:locked_in/core/utils/validators.dart';
import 'package:locked_in/core/utils/snackbar_utils.dart';
import 'package:locked_in/features/auth/presentation/providers/forgot_password_provider.dart';

class OTPVerificationScreen extends ConsumerStatefulWidget {
  const OTPVerificationScreen({super.key});

  @override
  ConsumerState<OTPVerificationScreen> createState() =>
      _OTPVerificationScreenState();
}

class _OTPVerificationScreenState extends ConsumerState<OTPVerificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _otpController = TextEditingController();
  Timer? _timer;
  int _secondsLeft = 180;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _secondsLeft = 180;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _secondsLeft <= 0) {
        t.cancel();
        return;
      }
      setState(() => _secondsLeft--);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  // Formatter to match 00.42 style
  String _formatTimer(int seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$mins.$secs';
  }

  @override
  Widget build(BuildContext context) {
    final timerSeconds = _secondsLeft;

    return AuthLayout(
      title: 'Verify OTP',
      subtitle: 'Enter the code sent to your email',
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 0.w),
              child: PinCodeTextField(
                appContext: context,
                length: 4,
                controller: _otpController,
                keyboardType: TextInputType.number,
                animationType: AnimationType.scale,
                cursorColor: AppColors.primary,
                pinTheme: PinTheme(
                  shape: PinCodeFieldShape.box,
                  borderRadius: BorderRadius.circular(12.r),
                  fieldHeight: 70.h,
                  fieldWidth: 80.w,
                  activeFillColor: Colors.white,
                  inactiveFillColor: Colors.white,
                  selectedFillColor: Colors.white,
                  activeColor: AppColors.primary,
                  inactiveColor: Colors.grey.shade100,
                  selectedColor: AppColors.primary,
                  borderWidth: 1,
                ),
                animationDuration: const Duration(milliseconds: 300),
                enableActiveFill: true,
                validator: Validators.validateOTP,
                onChanged: (value) {},
              ),
            ),
            SizedBox(height: 32.h),
            const CommonText(
              'A code has been sent to your email',
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: AppColors.white800,
            ),
            SizedBox(height: 12.h),
            CommonText(
              _formatTimer(timerSeconds),
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: AppColors.primary,
            ),
            SizedBox(height: 48.h),
            CommonButton(
              text: 'Verify OTP',
              onPressed: () async {
                if (!(_formKey.currentState?.validate() ?? false)) return;
                if (ref.read(forgotPasswordProvider).isLoading) return;

                final error = await ref
                    .read(forgotPasswordProvider.notifier)
                    .verifyOtp(_otpController.text);
                if (!mounted) return;

                if (error != null) {
                  if (mounted) AppSnackBar.showError(context, error);
                  return;
                }
                context.push(RoutePaths.resetPassword);
              },
            ),
            SizedBox(height: 24.h),
            Column(
              children: [
                const CommonText(
                  "Didn't get a code?",
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: AppColors.white800,
                ),
                SizedBox(height: 8.h),
                GestureDetector(
                  onTap: () async {
                    if (ref.read(forgotPasswordProvider).isLoading) return;

                    final error =
                        await ref.read(forgotPasswordProvider.notifier).resendOtp();
                    if (!mounted) return;

                    if (error != null) {
                      if (mounted) AppSnackBar.showError(context, error);
                      return;
                    }
                    _otpController.clear();
                    setState(_startTimer);
                    if (mounted) AppSnackBar.showSuccess(context, 'OTP sent to your email');
                  },
                  child: const Text(
                    'Resend',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w500,
                      decoration: TextDecoration.underline,
                      decorationColor: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
