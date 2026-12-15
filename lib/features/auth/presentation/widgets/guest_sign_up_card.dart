import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/app_button.dart';

/// Where a guest would see their own coins, coupons or details: what an
/// account gives them, and the two ways in. Never blocks the page it is on.
class GuestSignUpCard extends StatelessWidget {
  const GuestSignUpCard({super.key, required this.icon, required this.title, required this.message});

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: AppGradients.warmWash,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.orangeBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: AppSize.avatarMd,
                  height: AppSize.avatarMd,
                  decoration: const BoxDecoration(color: AppColors.orangeTintStrong, shape: BoxShape.circle),
                  child: Icon(icon, size: AppIconSize.md, color: AppColors.orangeDeep),
                ),
                const SizedBox(width: AppSpacing.smd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(message, style: AppTypography.caption),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(label: 'Free Sign Up & Start Saving', onPressed: () => context.push('/register')),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: 'Sign in',
              variant: AppButtonVariant.secondary,
              onPressed: () => context.push('/login'),
            ),
          ],
        ),
      ),
    );
  }
}
