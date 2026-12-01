
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_web/api.dart';
import 'package:flutter_web/main.dart';

class FakeApi extends Api {
  FakeApi(String role) : super(role);

  @override
  Future<List<Appointment>> list() async => [];

  @override
  Future<List<Appointment>> reviewQueue() async => [];
}

void main() {
  testWidgets('Appointment form shows required field errors',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NewAppointment(
            api: FakeApi('student'),
            onCreated: () {},
          ),
        ),
      ),
    );

    await tester.ensureVisible(find.text('Create appointment'));
    await tester.tap(find.text('Create appointment'));
    await tester.pumpAndSettle();

    expect(find.text('Name is required.'), findsOneWidget);
    expect(find.text('Please choose a service.'), findsOneWidget);
  });

  testWidgets('Appointment form rejects names longer than 80 characters',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NewAppointment(
            api: FakeApi('student'),
            onCreated: () {},
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField), 'A' * 81);
    await tester.ensureVisible(find.text('Create appointment'));
    await tester.tap(find.text('Create appointment'));
    await tester.pumpAndSettle();

    expect(find.text('Use 80 characters or fewer.'), findsOneWidget);
  });

  testWidgets('Student sees Appointments and New navigation',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;

    await tester.pumpWidget(
      MaterialApp(
        home: Shell(apiFactory: FakeApi.new),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Appointment Reminders'), findsOneWidget);
    expect(find.text('Appointments'), findsWidgets);
    expect(find.text('New'), findsOneWidget);
    expect(find.text('Review queue'), findsNothing);

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });

  testWidgets('Staff can see the Review queue navigation',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(
      MaterialApp(
        home: Shell(apiFactory: FakeApi.new),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Student'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Staff').last);
    await tester.pumpAndSettle();

    expect(find.text('Review queue'), findsOneWidget);

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });
}
