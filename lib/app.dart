import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/app_constants.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';
import 'core/widgets/firebase_setup_screen.dart';
import 'features/auth/presentation/providers/auth_providers.dart';

class StudyBuddyApp extends ConsumerWidget {
  const StudyBuddyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bootstrap = ref.watch(firebaseBootstrapProvider);
    final themeMode = ref.watch(themeModeProvider);

    if (!bootstrap.isReady) {
      return MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeMode,
        home: FirebaseSetupScreen(
          isUnconfigured: bootstrap.isUnconfigured,
          errorMessage: bootstrap.errorMessage ??
              'Firebase could not be initialized.',
        ),
      );
    }

    // Sync remote Firestore theme preference whenever profile updates.
    ref.listen(userProfileProvider, (_, next) {
      final remoteTheme = next.asData?.value?.themeMode;
      if (remoteTheme != null) {
        ref.read(themeModeProvider.notifier).syncFromRemote(remoteTheme);
      }
    });

    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
