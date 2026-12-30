import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_buddy/core/widgets/firebase_setup_screen.dart';

void main() {
  testWidgets('FirebaseSetupScreen displays setup instructions cleanly',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: FirebaseSetupScreen(
          isUnconfigured: true,
          errorMessage: 'Firebase has not been configured yet.',
        ),
      ),
    );

    expect(find.text('BuDDy Setup Required'), findsOneWidget);
    expect(find.text('Firebase has not been configured yet.'), findsOneWidget);
    expect(find.textContaining('flutterfire configure'), findsWidgets);
    expect(
      find.textContaining('firebase deploy --only firestore:rules'),
      findsOneWidget,
    );
  });
}
