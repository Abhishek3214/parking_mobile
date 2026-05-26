import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parking_spot/main.dart';
import 'package:parking_spot/home_screen.dart';
import 'package:parking_spot/navigation_screen.dart';
import 'package:parking_spot/digital_pass_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Smart Stadium App launcher gatekeeper smoke test', (WidgetTester tester) async {
    // Mock local storage parameters
    SharedPreferences.setMockInitialValues({});

    // Build our app and trigger a frame.
    await tester.pumpWidget(const SmartStadiumApp());
    
    // Advance clock to resolve asynchronous SharedPreferences loads
    await tester.pump(const Duration(milliseconds: 500));

    // Verify that the launcher boots into the Gatekeeper Sign In Screen.
    expect(find.text('WEMBLEY SMART PASS'), findsOneWidget);
    expect(find.text('DIGITAL PASS IDENTIFIER'), findsOneWidget);
  });

  testWidgets('Smart Stadium Home Dashboard smoke test', (WidgetTester tester) async {
    // Mock local storage parameters
    SharedPreferences.setMockInitialValues({});

    // Build the HomeScreen directly and trigger a frame.
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    
    // Advance clock to resolve asynchronous SharedPreferences loads
    await tester.pump(const Duration(milliseconds: 500));

    // Verify that the main Stadium Hub title and welcome banner are displayed.
    expect(find.text('WEMBLEY SMART HUB'), findsOneWidget);
    expect(find.text('Welcome to the Game!'), findsOneWidget);

    // Verify that the empty spot state is displayed on the dashboard initially.
    expect(find.text('No Spot Saved'), findsOneWidget);
  });

  testWidgets('Smart Stadium Digital Pass screen smoke test', (WidgetTester tester) async {
    // Mock local storage parameters
    SharedPreferences.setMockInitialValues({});

    // Build the DigitalPassScreen and trigger a frame.
    await tester.pumpWidget(const MaterialApp(home: DigitalPassScreen()));

    // Advance clock to resolve async loading
    await tester.pump(const Duration(milliseconds: 500));

    // Verify ticket layout and header instructions are visible.
    expect(find.text('Activate Stadium Pass'), findsOneWidget);
    expect(find.text('TICKET SEAT EMAIL'), findsOneWidget);
  });

  testWidgets('Smart Stadium Navigation empty state smoke test', (WidgetTester tester) async {
    // Mock local storage parameters
    SharedPreferences.setMockInitialValues({});

    // Build the NavigationScreen and trigger a frame.
    await tester.pumpWidget(const MaterialApp(home: NavigationScreen()));

    // Advance clock to resolve async loading without triggering infinite repeat animation timeouts
    await tester.pump(const Duration(milliseconds: 500));

    // Verify that the fallback 'No Active Parking Saved' message is displayed because no parking spot is mock-persisted yet.
    expect(find.text('No Active Parking Saved'), findsOneWidget);
  });
}
