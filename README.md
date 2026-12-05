# AutoCare – Car Maintenance Log (Flutter)

Offline, bilingual (English / العربية) car maintenance log for Android (CS 526 project).

## Features (mapped to the proposal objectives)
| # | Objective | Where |
|---|-----------|-------|
| 1 | Add and manage one or more vehicles | `screens/vehicles_screen.dart`, `vehicle_form_screen.dart` |
| 2 | Log services (date, mileage, type, cost, notes) | `screens/service_form_screen.dart` |
| 3 | Reminders by date, mileage, or both (optionally repeating) | `screens/reminder_form_screen.dart`, `models/reminder.dart` |
| 4 | Notifications before a service is due, even with the app closed | `services/notification_service.dart`, `state/app_state.dart` |
| 5 | Service history + monthly/yearly cost summary with chart | `screens/vehicle_detail_screen.dart`, `costs_screen.dart` |
| 6 | Fully offline local SQLite database (sqflite, the Flutter equivalent of Room) | `data/database.dart` |
| 7 | Clean UI in Arabic (RTL) and English | `l10n/strings.dart`, Settings tab |

### How reminders work
- **Date reminders** are scheduled with Android's AlarmManager: one alert *N days before* and one on the due date (09:00). They fire with the app closed and are restored after a reboot (boot receiver in `AndroidManifest.xml`).
- **Mileage reminders** fire as soon as the odometer (updated manually or by logging a service) gets within *N km* of the due mileage.
- Logging a service of the same type, or pressing ✓, completes a reminder. Repeating reminders then create the next one automatically.

## Run
```bash
flutter pub get
flutter run
```
Build an APK:
```bash
flutter build apk --release
```
The APK is written to `build/app/outputs/flutter-apk/app-release.apk`.

Run the unit tests:
```bash
flutter test
```
