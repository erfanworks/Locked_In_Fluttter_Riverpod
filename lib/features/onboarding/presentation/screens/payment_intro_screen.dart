import 'package:flutter/material.dart';
import 'package:locked_in/core/constants/app_images.dart';
import 'package:locked_in/core/theme/app_colors.dart';
import 'package:locked_in/shared/widgets/common_button.dart';

/// Payment screen (design only). No payment logic yet.
///
/// Not linked from any route or button. When the flow is decided, navigate to
/// it and pass [yearsLabel] (years the user can claim back) plus the two
/// callbacks. Until then both callbacks do nothing.
class PaymentIntroScreen extends StatelessWidget {
  final String yearsLabel;
  final VoidCallback? onContinue;
  final VoidCallback? onDecline;

  const PaymentIntroScreen({
    super.key,
    this.yearsLabel = '##',
    this.onContinue,
    this.onDecline,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset(AppImages.lockedInBlackText, height: 32),
                    const SizedBox(width: 8),
                    Image.asset(AppImages.logoLock, height: 32),
                  ],
                ),
                const SizedBox(height: 40),
                IntrinsicWidth(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _Benefit('unlimited focus sessions'),
                      _Benefit('claim back $yearsLabel years of your life'),
                      const _Benefit('ad free'),
                      const _Benefit('accountability partner'),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
                const Text(
                  'for just \$7.50/month',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  '(billed annually at \$90)',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 32),
                const Text(
                  'that’s just',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                    height: 1.1,
                  ),
                ),
                const Text(
                  '25c',
                  style: TextStyle(
                    fontSize: 96,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primary,
                    height: 1.0,
                  ),
                ),
                const Text(
                  'Per day!',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 40),
                CommonButton(
                  text: 'Continue \u2192',
                  onPressed: onContinue ?? () {},
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: onDecline ?? () {},
                  child: const Text(
                    'nah I’ll keep doomscrolling',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Benefit extends StatelessWidget {
  final String text;
  const _Benefit(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check_circle, color: AppColors.primary, size: 26),
          const SizedBox(width: 12),
          Text(
            text,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}