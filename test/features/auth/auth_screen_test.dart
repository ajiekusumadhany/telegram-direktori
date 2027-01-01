import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:telegram_drive/features/auth/auth_screen.dart';

void main() {
  testWidgets('shows validation error for non-numeric api_id or empty api_hash', (tester) async {
    await tester.pumpWidget(MaterialApp(home: AuthScreen.forTest()));
    await tester.enterText(find.byKey(const Key('api_id_field')), 'abc');
    await tester.enterText(find.byKey(const Key('api_hash_field')), '');
    await tester.ensureVisible(find.byKey(const Key('submit_creds_button')));
    await tester.tap(find.byKey(const Key('submit_creds_button')));
    await tester.pump();

    expect(find.text('API ID must be a valid number'), findsOneWidget);
    expect(find.text('API Hash is required'), findsOneWidget);
  });
}
