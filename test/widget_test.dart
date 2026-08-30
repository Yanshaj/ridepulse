import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:group_ride_flutter/main.dart';

void main() {
  testWidgets('RidePulseApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: RidePulseApp()));
    expect(find.text('RidePulse'), findsWidgets);
  });
}
