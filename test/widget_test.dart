import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:whatstatus/app.dart';

void main() {
  testWidgets('App boots and shows a loading indicator on cold start',
      (WidgetTester tester) async {
    await tester.pumpWidget(const WhatStatusApp());

    // On first pump, the startup router hasn't resolved which screen to
    // show yet (it's awaiting SharedPreferences), so it should render the
    // loading state without throwing.
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
