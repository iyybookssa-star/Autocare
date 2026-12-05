# AutoCare – Project Overview

**AutoCare** is an offline, bilingual (English / العربية) **car maintenance log** for Android, built with **Flutter**. It was made as a CS 526 course project. Users can keep track of one or more vehicles, record each service, see what they spend, and get reminders when maintenance is due, either by **date**, by **mileage**, or by both.

---

## 1. Key Features

| Feature | Description |
|---|---|
| 🚗 **Multiple vehicles** | Add, edit, and delete vehicles (name, make, model, year, plate, current odometer). |
| 🔧 **Service log** | Record services with type, date, mileage, cost, and notes. Logging a service at a higher mileage updates the vehicle's odometer automatically. |
| ⏰ **Smart reminders** | Due by date, by mileage, or both. You set how early to be warned (days or km), and reminders can repeat every *N* months and/or *N* km. |
| 🔔 **Notifications** | Date reminders are scheduled through Android's AlarmManager, so they fire even when the app is closed and come back after a reboot. Mileage reminders fire once the odometer gets close enough to the due mileage. |
| 📊 **Cost summary** | Monthly and yearly spending, shown as a bar chart (`fl_chart`). |
| 📜 **Vehicle history** | A per-vehicle detail screen with two tabs: **History** and **Reminders**. |
| 🌐 **Bilingual UI** | Full English and Arabic support, including right-to-left layout. You can switch language at runtime from Settings, and your choice is saved. |
| 🌙 **Theming** | Material 3 with light and dark themes, seeded from blue `#1565C0`. |
| 📴 **Fully offline** | All data is stored in a local SQLite database. No network or account is needed. |

### Built-in service types
Oil change · Tire rotation · Brake check · Battery · Air filter · Periodic inspection · Insurance renewal · Registration renewal · Other

---

## 2. Tech Stack

| Concern | Package |
|---|---|
| Framework | Flutter (Dart SDK `>=3.4.0 <4.0.0`), Material 3 |
| Local database | `sqflite` + `path` (Flutter's counterpart to Android Room) |
| State management | `provider` (`ChangeNotifier`) |
| Settings persistence | `shared_preferences` (saves the chosen language) |
| Notifications | `flutter_local_notifications` + `timezone` |
| Charts | `fl_chart` |
| Formatting / i18n | `intl`, `flutter_localizations` |
| Testing / lint | `flutter_test`, `flutter_lints` |

Android package: `com.autocare.app`

---

## 3. Architecture

```mermaid
flowchart TD
    UI["Screens and Widgets"] -->|"context.watch / read"| State["AppState (ChangeNotifier)"]
    State --> DB["AppDatabase (sqflite)"]
    State --> Notif["NotificationService"]
    State --> Prefs["SharedPreferences"]
    DB --> SQLite[("autocare.db")]
    Notif --> Android["Android AlarmManager + Boot receiver"]
    L10n["l10n/strings.dart"] --> UI
    L10n --> State
```

- **`AppState`** is the single source of truth. On startup it loads every vehicle, service, and reminder into memory, then makes the necessary database writes and keeps notifications in sync.
- **`AppDatabase`** is a thin CRUD layer over SQLite. It turns on foreign keys, so deleting a vehicle also deletes its services and reminders (cascade).
- **`NotificationService`** is a singleton wrapper around `flutter_local_notifications`. It handles immediate and scheduled alerts on the `autocare_reminders` channel.

### Startup sequence (`main.dart`)
1. Set up date formatting and notifications.
2. Open the SQLite database and load `SharedPreferences`.
3. Create `AppState`, then `load()` data, reschedule all date alerts, and check mileage thresholds.
4. Run the app with `ChangeNotifierProvider`.
5. Ask for notification permission (needed on Android 13+).

---

## 4. Project Structure

```
mobile project/
├── pubspec.yaml                  # Dependencies & metadata
├── README.md                     # Features → file mapping, run/build instructions
├── android/                      # Android host project (manifest, Gradle, MainActivity.kt)
├── lib/
│   ├── main.dart                 # Entry point, MaterialApp, themes, locales
│   ├── data/
│   │   └── database.dart         # SQLite schema + CRUD
│   ├── models/
│   │   ├── vehicle.dart          # Vehicle model
│   │   ├── service_record.dart   # ServiceRecord model
│   │   └── reminder.dart         # Reminder model, status logic, repeat logic
│   ├── state/
│   │   └── app_state.dart        # Central state + notification orchestration
│   ├── services/
│   │   └── notification_service.dart
│   ├── l10n/
│   │   └── strings.dart          # English & Arabic string tables, tr()/trLang()
│   ├── screens/
│   │   ├── home_screen.dart          # Bottom NavigationBar shell
│   │   ├── vehicles_screen.dart      # Vehicle list
│   │   ├── vehicle_form_screen.dart  # Add/edit vehicle
│   │   ├── vehicle_detail_screen.dart# History + Reminders tabs
│   │   ├── service_form_screen.dart  # Add/edit service
│   │   ├── reminders_screen.dart     # All active reminders
│   │   ├── reminder_form_screen.dart # Add/edit reminder
│   │   ├── costs_screen.dart         # Monthly/yearly cost chart
│   │   └── settings_screen.dart      # Language, test notification
│   └── widgets/
│       ├── common.dart           # EmptyState, StatusChip, DateField
│       └── reminder_tile.dart    # Reminder list item
└── test/
    └── reminder_test.dart        # Unit tests for reminder logic
```

---

## 5. Data Model (SQLite `autocare.db`, schema v1)

```mermaid
erDiagram
    VEHICLES ||--o{ SERVICES : has
    VEHICLES ||--o{ REMINDERS : has
    VEHICLES {
        int id PK
        text name
        text make
        text model
        int year
        text plate
        int mileage
    }
    SERVICES {
        int id PK
        int vehicle_id FK
        text type
        int date
        int mileage
        real cost
        text notes
    }
    REMINDERS {
        int id PK
        int vehicle_id FK
        text type
        int due_date
        int due_mileage
        int notify_days_before
        int notify_km_before
        int repeat_months
        int repeat_km
        int done
        int mileage_notified
    }
```

Dates are stored as milliseconds since the epoch. Booleans are stored as `0`/`1`. Defaults are a 3-day warning, a 500 km warning, and not done.

---

## 6. Reminder Logic

**Status** (`Reminder.status`), from most to least urgent:
- **Overdue**: the due date has passed, *or* the odometer has reached the due mileage.
- **Due soon**: the due date is within `notifyDaysBefore` days, *or* the odometer is within `notifyKmBefore` km of the due mileage.
- **Upcoming**: anything else.

Active reminders are sorted by status first, then by due date.

**Notifications.** Each reminder uses three notification IDs (`id*10`, `id*10+1`, `id*10+2`):
- *Early alert*: at 09:00, `notifyDaysBefore` days before the due date.
- *Due alert*: at 09:00 on the due date.
- *Mileage alert*: shown right away when the odometer enters the warning window. It fires only once, thanks to the `mileage_notified` flag. If the odometer is later corrected downward, the flag is cleared so the alert can fire again.

**Completion.** A reminder is completed when you tap ✓ or log a service of the same type. If the reminder repeats, the next one is created from the completion date plus `repeatMonths` and/or the current mileage plus `repeatKm`.

When you change the language or rename a vehicle, all scheduled notifications are rebuilt so their text stays correct.

---

## 7. Android Configuration

`AndroidManifest.xml` declares:
- Permissions: `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, `VIBRATE`
- `ScheduledNotificationReceiver`, which fires scheduled alerts while the app is closed
- `ScheduledNotificationBootReceiver`, which restores alerts after a reboot or app update

---

## 8. Testing

`test/reminder_test.dart` covers:
- Date-based status (overdue / due soon / upcoming)
- Mileage-based status and the warning threshold
- Repeating reminders rolling forward (date and km)
- Non-repeating reminders producing no next occurrence

---

## 9. Build & Run

```bash
flutter pub get          # install dependencies
flutter run              # run on a device/emulator
flutter test             # run unit tests
flutter build apk --release
# → build/app/outputs/flutter-apk/app-release.apk
```
