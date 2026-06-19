/// MoneyTrace - MaterialApp Configuration
///
/// Root widget with auth-gated routing:
/// - Unauthenticated → LoginScreen
/// - Authenticated → DashboardScreen
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'config/theme/app_theme.dart';
import 'config/theme/app_colors.dart';
import 'config/theme/app_text_styles.dart';
import 'providers/auth_provider.dart';
import 'providers/theme_provider.dart';
import 'features/auth/login_screen.dart';
import 'screens/main_screen.dart';

class MoneyTraceApp extends ConsumerWidget {
  const MoneyTraceApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);

    final primaryColor = ref.watch(themeColorProvider);

    return MaterialApp(
      title: 'MoneyTrace',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkThemeWithColor(primaryColor),
      home: authState.when(
        data: (user) {
          if (user != null) {
            return const MainScreen();
          }
          return const LoginScreen();
        },
        loading: () => Scaffold(
          backgroundColor: AppColors.background,
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'MoneyTrace',
                  style: AppTextStyles.heroAmount.copyWith(
                    fontSize: 28,
                  ),
                ),
                const SizedBox(height: 24),
                const CircularProgressIndicator(
                  color: AppColors.primaryAction,
                  strokeWidth: 2,
                ),
              ],
            ),
          ),
        ),
        error: (_, __) => const LoginScreen(),
      ),
    );
  }
}
