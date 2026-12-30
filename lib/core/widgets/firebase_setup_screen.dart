import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../constants/app_spacing.dart';
import 'app_card.dart';

/// Diagnostic screen displayed when Firebase is not yet configured
/// (`lib/firebase_options.dart` missing) or when Firebase/App Check init fails.
class FirebaseSetupScreen extends StatelessWidget {
  const FirebaseSetupScreen({
    super.key,
    required this.errorMessage,
    this.isUnconfigured = true,
  });

  final String errorMessage;
  final bool isUnconfigured;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isUnconfigured
                            ? Icons.cloud_off_rounded
                            : Icons.warning_amber_rounded,
                        size: 40,
                        color: scheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    isUnconfigured
                        ? '${AppConstants.appName} Setup Required'
                        : 'Firebase Initialization Failed',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    errorMessage,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Complete Firebase Setup',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        const _SetupStep(
                          number: '1',
                          title: 'Install & run FlutterFire CLI',
                          command:
                              'dart pub global activate flutterfire_cli\nflutterfire configure',
                        ),
                        const _SetupStep(
                          number: '2',
                          title: 'Enable Firebase services (Spark plan)',
                          description:
                              'In Firebase Console enable Email/Password Auth, '
                              'Cloud Firestore, Firebase AI Logic (Gemini Developer API), '
                              'and App Check.',
                        ),
                        const _SetupStep(
                          number: '3',
                          title: 'Deploy Firestore security rules',
                          command: 'firebase deploy --only firestore:rules',
                        ),
                        const _SetupStep(
                          number: '4',
                          title: 'Enable the generated options in bootstrap',
                          description:
                              'Uncomment the firebase_options.dart import in '
                              'lib/core/firebase/firebase_bootstrap.dart and set '
                              'kIsFirebaseConfigured = true, then restart the app.',
                        ),
                        const _SetupStep(
                          number: '5',
                          title: 'Register your App Check debug token',
                          description:
                              'Run once in debug mode, copy the printed debug token '
                              'from the console, and add it under App Check > Apps > '
                              'Manage debug tokens in Firebase Console.',
                          isLast: true,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SetupStep extends StatelessWidget {
  const _SetupStep({
    required this.number,
    required this.title,
    this.command,
    this.description,
    this.isLast = false,
  });

  final String number;
  final String title;
  final String? command;
  final String? description;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Text(
              number,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: scheme.primary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (description != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    description!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (command != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.xs),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.sm + 2),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                    ),
                    child: SelectableText(
                      command!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
