import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/firebase/firebase_bootstrap.dart';
import 'core/theme/theme_provider.dart';
import 'features/auth/presentation/providers/auth_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final results = await Future.wait<Object>(<Future<Object>>[
    SharedPreferences.getInstance(),
    bootstrapFirebase(),
  ]);

  final prefs = results[0] as SharedPreferences;
  final bootstrap = results[1] as FirebaseBootstrapResult;

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        firebaseBootstrapProvider.overrideWithValue(bootstrap),
      ],
      child: const StudyBuddyApp(),
    ),
  );
}
