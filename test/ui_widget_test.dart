import 'package:autocare/data/app_database.dart';
import 'package:autocare/features/reminders/reminder_form_screen.dart';
import 'package:autocare/features/services/service_form_screen.dart';
import 'package:autocare/features/vehicles/vehicle_detail_screen.dart';
import 'package:autocare/features/vehicles/vehicle_form_screen.dart';
import 'package:autocare/main.dart';
import 'package:autocare/models/reminder.dart';
import 'package:autocare/models/service_record.dart';
import 'package:autocare/models/vehicle.dart';
import 'package:autocare/state/app_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeDb implements AppDatabase {
  final List<Vehicle> _vehicles = [];
  final List<ServiceRecord> _services = [];
  final List<Reminder> _reminders = [];
  int _nextId = 1;

  @override
  Future<List<Vehicle>> vehicles() async => List.of(_vehicles);

  @override
  Future<int> insertVehicle(Vehicle v) async {
    final id = _nextId++;
    _vehicles.add(v.copyWith(id: id));
    return id;
  }

  @override
  Future<void> updateVehicle(Vehicle v) async {
    final i = _vehicles.indexWhere((x) => x.id == v.id);
    if (i >= 0) _vehicles[i] = v;
  }

  @override
  Future<void> deleteVehicle(int id) async {
    _vehicles.removeWhere((x) => x.id == id);
    _services.removeWhere((x) => x.vehicleId == id);
    _reminders.removeWhere((x) => x.vehicleId == id);
  }

  @override
  Future<List<ServiceRecord>> services() async => List.of(_services);

  @override
  Future<int> insertService(ServiceRecord s) async {
    final id = _nextId++;
    _services.add(ServiceRecord(
      id: id,
      vehicleId: s.vehicleId,
      type: s.type,
      date: s.date,
      mileage: s.mileage,
      cost: s.cost,
      notes: s.notes,
    ));
    return id;
  }

  @override
  Future<void> updateService(ServiceRecord s) async {
    final i = _services.indexWhere((x) => x.id == s.id);
    if (i >= 0) _services[i] = s;
  }

  @override
  Future<void> deleteService(int id) async =>
      _services.removeWhere((x) => x.id == id);

  @override
  Future<List<Reminder>> reminders() async => List.of(_reminders);

  @override
  Future<int> insertReminder(Reminder r) async {
    final id = _nextId++;
    _reminders.add(r.copyWith(id: id));
    return id;
  }

  @override
  Future<void> updateReminder(Reminder r) async {
    final i = _reminders.indexWhere((x) => x.id == r.id);
    if (i >= 0) _reminders[i] = r;
  }

  @override
  Future<void> deleteReminder(int id) async =>
      _reminders.removeWhere((x) => x.id == id);
}

Future<AppState> _buildPopulatedState() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final state = AppState(_FakeDb(), prefs);
  final now = DateTime.now();

  state.vehicles = [
    const Vehicle(
      id: 1,
      name: 'Daily Commuter',
      make: 'Toyota',
      model: 'Camry',
      year: 2021,
      plate: 'ABC-1234',
      mileage: 64250,
    ),
    const Vehicle(
      id: 2,
      name: 'Family SUV',
      make: 'Honda',
      model: 'CR-V',
      year: 2022,
      plate: 'FAM-8890',
      mileage: 41820,
    ),
  ];

  state.services = [
    ServiceRecord(
      id: 1,
      vehicleId: 1,
      type: 'oil_change',
      date: DateTime(now.year, now.month, 1),
      mileage: 62100,
      cost: 89.50,
      notes: '0W-20 synthetic oil & OEM filter replaced.',
    ),
    ServiceRecord(
      id: 2,
      vehicleId: 2,
      type: 'tire_rotation',
      date: DateTime(now.year, now.month, 2),
      mileage: 41000,
      cost: 125.00,
      notes: 'Rotated all 4 tires.',
    ),
  ];

  state.reminders = [
    Reminder(
      id: 1,
      vehicleId: 1,
      type: 'brake_check',
      dueDate: now.subtract(const Duration(days: 5)),
      repeatMonths: 24,
    ),
    Reminder(
      id: 2,
      vehicleId: 2,
      type: 'oil_change',
      dueDate: now.add(const Duration(days: 2)),
      dueMileage: 42200,
      repeatMonths: 6,
      repeatKm: 10000,
    ),
    Reminder(
      id: 3,
      vehicleId: 1,
      type: 'air_filter',
      dueDate: now.add(const Duration(days: 45)),
      repeatMonths: 12,
    ),
  ];

  return state;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeDateFormatting();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('dexterous.com/flutter/local_notifications'),
      (call) async => null,
    );
  });

  Future<void> setPhoneSize(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
  }

  testWidgets('All 4 main tabs render and switch cleanly without overflow',
      (tester) async {
    await setPhoneSize(tester);
    final state = await _buildPopulatedState();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(value: state, child: const AutoCareApp()),
    );
    await tester.pumpAndSettle();

    // Vehicles tab
    expect(find.text('Daily Commuter'), findsOneWidget);
    expect(find.text('Family SUV'), findsOneWidget);
    expect(find.text('My Garage'), findsOneWidget);

    // Reminders tab + filter interaction
    await tester.tap(find.text('Reminders'));
    await tester.pumpAndSettle();
    expect(find.text('Brake check'), findsOneWidget);
    expect(find.text('Oil change'), findsOneWidget);
    expect(find.text('Air filter'), findsOneWidget);

    // Tap Overdue summary card to filter
    await tester.tap(find.text('Overdue').first);
    await tester.pumpAndSettle();
    expect(find.text('Brake check'), findsOneWidget);
    expect(find.text('Air filter'), findsNothing);

    // Costs tab + toggles
    await tester.tap(find.text('Costs'));
    await tester.pumpAndSettle();
    expect(find.text('Spending Trend'), findsOneWidget);
    await tester.tap(find.text('Monthly'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('By category'), 200);
    await tester.tap(find.text('By category'));
    await tester.pumpAndSettle();

    // Settings tab + dark mode + Arabic RTL switch
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Local Garage'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Dark'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Dark'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(state.darkMode, isTrue);

    await tester.scrollUntilVisible(
      find.text('العربية'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('العربية'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();
    expect(state.lang, 'ar');
    expect(find.text('الإعدادات'), findsOneWidget);
  });

  testWidgets('Vehicle details and all form screens render cleanly',
      (tester) async {
    await setPhoneSize(tester);
    final state = await _buildPopulatedState();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(value: state, child: const AutoCareApp()),
    );
    await tester.pumpAndSettle();

    // Open Vehicle Details
    await tester.tap(find.text('Daily Commuter'));
    await tester.pumpAndSettle();
    expect(find.byType(VehicleDetailScreen), findsOneWidget);
    expect(find.text('Current Odometer'), findsOneWidget);
    expect(find.text('Oil change'), findsOneWidget);

    // Switch to Reminders tab in details
    await tester.tap(find.textContaining('Reminders'));
    await tester.pumpAndSettle();
    expect(find.text('Brake check'), findsOneWidget);

    // Open Reminder Form via FAB, tap Save Reminder, verify it saves & exits
    final remindersBefore = state.reminders.length;
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.byType(ReminderFormScreen), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Save Reminder'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Save Reminder'));
    await tester.pumpAndSettle();
    expect(find.byType(ReminderFormScreen), findsNothing);
    expect(state.reminders.length, remindersBefore + 1);

    // Switch back to History, open Service Form via FAB, tap Save Service, verify it saves & exits
    final servicesBefore = state.services.length;
    await tester.tap(find.textContaining('History'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.byType(ServiceFormScreen), findsOneWidget);
    expect(find.text('Log Maintenance'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Save Service'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Save Service'));
    await tester.pumpAndSettle();
    expect(find.byType(ServiceFormScreen), findsNothing);
    expect(state.services.length, servicesBefore + 1);

    // Navigate back to Vehicles and open Vehicle Form
    final detailCtx = tester.element(find.byType(VehicleDetailScreen));
    ScaffoldMessenger.of(detailCtx).clearSnackBars();
    Navigator.of(detailCtx).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.byType(VehicleFormScreen), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Save Vehicle'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Save Vehicle'), findsOneWidget);
  });
}
