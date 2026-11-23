import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:employee_management/modules/auth/controller/auth_controller.dart';
import 'package:employee_management/modules/auth/screen/login_screen.dart';
import 'package:employee_management/modules/tour/controller/tour_controller.dart';
import 'package:employee_management/modules/tour/screen/tour_screen.dart';
import 'package:employee_management/modules/profile/controller/profile_controller.dart';
import 'package:employee_management/modules/bottom_nav_bar/controller/bottom_nav_bar_controller.dart';

void main() {
  testWidgets('LoginScreen renders MOIL HR System and responsive layout', (WidgetTester tester) async {
    // 1. Mobile screen test
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthController()),
          ChangeNotifierProvider(create: (_) => BottomNavBarController()),
        ],
        child: const MaterialApp(
          home: LoginScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('MOIL HR System'), findsOneWidget);
    expect(find.text('Sign In'), findsNWidgets(2));
    expect(find.text('Employee ID'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);

    // 2. Desktop screen test
    tester.view.physicalSize = const Size(1200, 900);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthController()),
          ChangeNotifierProvider(create: (_) => BottomNavBarController()),
        ],
        child: const MaterialApp(
          home: LoginScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('MOIL HR System'), findsOneWidget);
    expect(find.text('Sign In'), findsNWidgets(2));
    expect(find.text('OFFICIAL EMPLOYEE PORTAL'), findsOneWidget);
  });

  testWidgets('TourScreen with initialApply/setStartInApplyMode opens New Travel Request without exceptions', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final tourCtrl = TourController();
    tourCtrl.setStartInApplyMode(true);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthController()),
          ChangeNotifierProvider.value(value: tourCtrl),
          ChangeNotifierProvider(create: (_) => ProfileController()),
          ChangeNotifierProvider(create: (_) => BottomNavBarController()),
        ],
        child: const MaterialApp(
          home: TourScreen(),
        ),
      ),
    );

    // Pump frame without any setState() during build exception
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Verify New Travel Request screen is shown
    expect(find.text('New Travel Request'), findsOneWidget);
    expect(find.text('Save and Send'), findsOneWidget);
    expect(find.text('Save and Draft'), findsOneWidget);
    expect(find.text('General Data'), findsNWidgets(2));
    expect(find.text('Destination'), findsOneWidget);
    expect(find.text('Activity (Planning):'), findsOneWidget);
  });

  testWidgets('LoginScreen responds cleanly across mobile, tablet, and desktop', (WidgetTester tester) async {
    final sizes = [
      const Size(375, 667),   // Mobile portrait
      const Size(768, 1024),  // Tablet portrait
      const Size(1440, 900),  // Desktop widescreen
    ];

    for (final size in sizes) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => AuthController()),
            ChangeNotifierProvider(create: (_) => BottomNavBarController()),
          ],
          child: const MaterialApp(
            home: LoginScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('MOIL HR System'), findsOneWidget);
      expect(find.text('Employee ID'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
    }
  });
}
