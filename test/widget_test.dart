import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tankwar/main.dart';

void main() {
  testWidgets('TankWar app boots', (WidgetTester tester) async {
    await tester.pumpWidget(const TankWarApp());
    await tester.pump();
    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.textContaining('SKOR'), findsOneWidget);
  });
}
