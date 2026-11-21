import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lift_log/core/constants/app_keys.dart';
import 'package:lift_log/core/extensions/localization_extension.dart';
import 'package:lift_log/core/extensions/theme_extension.dart';
import 'package:lift_log/core/router/app_router.dart';
import 'package:lift_log/core/services/storage_service.dart';
import 'package:lift_log/core/services/supabase_service.dart';
import 'package:lift_log/core/theme/app_spacing.dart';
import 'package:lift_log/core/utils/app_padding.dart';
import 'package:lift_log/core/widgets/app_button.dart';
import 'package:lift_log/core/widgets/app_text.dart';

class AuthRequiredView extends StatelessWidget {
  const AuthRequiredView({super.key});

  static bool isSessionError(String message) {
    final normalized = message.toLowerCase();
    return normalized.contains('user is not logged in') ||
        normalized.contains('jwt expired') ||
        normalized.contains('invalid jwt');
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: AppPadding.horizontal,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.lock_outline_rounded,
              size: 48,
              color: context.theme.colorScheme.primary,
            ),
            SizedBox(height: AppSpacing.sm),
            AppText(
              'session_expired'.tr,
              fontWeight: FontWeight.bold,
              textAlign: TextAlign.center,
            ),
            SizedBox(height: AppSpacing.xs),
            AppText(
              'session_expired_description'.tr,
              textAlign: TextAlign.center,
              color: context.appColors.subtitle,
            ),
            SizedBox(height: AppSpacing.md),
            AppButton(
              title: 'login_again',
              width: 190,
              onPressed: () async {
                await SupabaseService.client.auth.signOut();
                await StorageService.remove(AppKeys.userId);
                if (context.mounted) context.go(AppRoutes.login);
              },
            ),
          ],
        ),
      ),
    );
  }
}
