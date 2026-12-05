# Mobile Application Programming
# AutoCare – Car Maintenance Log (Android App)

**Report Submitted to:** Prof. Nasro Min Allah, CCSIT-IAU

**Submitted by:**
- Name: Ibrahim Yousef Alyahya | Student ID: 2240002989 | Group: 7MS2
- Name: Kadem Saleh Alhadab | Student ID: 224006941 | Group: 7MS2
- Name: Mohammed Rubayyi Alabdrabulridha | Student ID: 2240002910 | Group: 7MS2
- Name: Habeeb Riyadh Alfardan | Student ID: 2240007191 | Group: 7MS2
- Name: Ali Mohammed Alrubh | Student ID: 2240001145 | Group: 7MS2

---

## List of Figures / Tables

- Figure 1: Vehicles tab – Home screen
- Figure 2: Add / Edit Vehicle screen
- Figure 3: Vehicle Details – History and Reminders tabs
- Figure 4: Log Maintenance (Add / Edit Service) screen
- Figure 5: Reminders tab and Add / Edit Reminder screen
- Figure 6: Costs tab – Monthly / Yearly summary and chart
- Figure 7: Settings tab and Reminder notification
- Table 1: Functional requirements (SRS)
- Table 2: Non-functional requirements
- Table 3: Main classes
- Table 4: SQLite table – `vehicles`
- Table 5: SQLite table – `services`
- Table 6: SQLite table – `reminders`
- Table 7: Comparison with similar applications
- Table 8: Android components, receivers, screens, and navigation

---

## Abstract

AutoCare is an offline, bilingual (Arabic/English) Android application that helps private car owners keep a complete maintenance log for one or more vehicles. Users record each service with its date, odometer reading, type, cost (in SAR), and notes, and set reminders that are triggered by date, by mileage, or by both. Date-based reminders are scheduled through Android's `AlarmManager` via `flutter_local_notifications` so local notifications fire even when the app is closed or after the device restarts, while mileage-based reminders fire immediately once the odometer enters the configured warning window. All data is stored locally in an offline SQLite database (`sqflite`), and a cost summary screen visualises monthly and yearly spending with an interactive bar chart and category breakdown. The app was developed in Dart using **Flutter** (Material 3) with `Provider` state management, and this report describes its requirements, user interfaces, platform, limitations, and the Android components, background notifications, and SQLite database used.

---

## 1. Introduction

Car owners often forget routine services such as oil changes, tire rotation, brake checks, battery replacement, air filters, and periodic inspection (Fahs), insurance (Tameeni), or registration (Istimara) renewals. Records are usually scattered across paper receipts, memory, and chat messages, which leads to missed maintenance, higher repair costs, and unsafe vehicles. Most existing apps focus on fuel tracking, require an online account, include ads/paywalls, or do not offer a proper Arabic interface.

AutoCare addresses this problem with a simple, fully offline Android app that keeps every service record for every vehicle in one place and reminds the user before maintenance is due. It supports both date-based reminders (e.g. registration renewal) and mileage-based reminders (e.g. oil change every 5,000 km), and it is available in both Arabic (RTL) and English (LTR) with light and dark theme modes. The target users are private car owners and drivers, including university students and families.

Similar applications already exist, such as Drivvo, Fuelio, Simply Auto, and CARFAX Car Care. These apps are discussed and compared with AutoCare in Section 4.

### Project Goals, Objectives, and Deliverables

**Objectives (product characteristics and requirements):**
- Add and manage one or more vehicles.
- Log each service with date, mileage, type, cost, and notes.
- Set reminders by date, by mileage, or both (with optional repeat intervals).
- Send timely notifications before a service is due, even when the app is closed.
- Show per-vehicle service history and a monthly/yearly cost summary with charts.
- Work fully offline using a local SQLite database (`sqflite`).
- Provide a clean Material 3 UI in Arabic (RTL) and English (LTR), with light and dark modes.

**Deliverables:**
- A working Android application (APK) built with Flutter (Dart) and a local SQLite database.
- Vehicle management, service logging, service history, and dedicated reminders screens.
- A date- and mileage-based reminder engine with local notifications and reboot persistence.
- A cost summary screen with interactive monthly bar chart and category breakdown.
- Unit and widget test suites (`test/reminder_test.dart`, `test/ui_widget_test.dart`).
- This final report, presentation slides, and a live demo.

**Success criteria:** The app installs and runs without crashes; a user can add a vehicle, log a service, and view it in history in under one minute; reminders fire on the due date or mileage threshold even when the app is closed; all data persists after closing the app and restarting the device; and test users rate the app as easy to use.

---

## 2. Application Requirements for Mobile Devices

### 2.1 Hardware and Software Requirements
- **Android version:** Android 5.0 (API 21) or higher (`minSdk = 21`); `compileSdk = 34`, `targetSdk = 34`.
- **Storage:** Approximately 23 MB for the release APK and a few MB for the local SQLite database.
- **Connectivity:** No internet connection or user account required (100% offline).
- **Permissions:** `POST_NOTIFICATIONS` (Android 13+), `RECEIVE_BOOT_COMPLETED` (to restore scheduled reminders after reboot), and `VIBRATE`.

### 2.2 Software Requirements Specification (SRS)

| ID | Requirement | Description |
|---|---|---|
| FR1 | Manage vehicles | Add, edit, and delete vehicles (name, make, model, year, plate number, current odometer). |
| FR2 | Log services | Record a service with vehicle, service type (9 built-in types), date, odometer reading, cost in SAR, and notes. Higher mileage updates the odometer automatically. |
| FR3 | Service history | List all services of a vehicle, newest first; tap any record to edit or delete it. |
| FR4 | Reminders | Create, edit, delete, and complete reminders by date, by mileage, or both, with optional repeat intervals (months and/or km). |
| FR5 | Notifications | Notify the user a configurable number of days or kilometres before a service is due, plus an on-the-day alert at 09:00 local time. |
| FR6 | Update odometer | Update a vehicle's current mileage manually (or automatically via service logging) so mileage-based reminders are evaluated immediately. |
| FR7 | Cost summary | Show monthly and yearly spending with an interactive bar chart, vehicle/year filters, average monthly spend, and a category breakdown with progress bars. |
| FR8 | Settings | Switch between Arabic (RTL) and English (LTR), toggle Light/Dark mode, configure default reminder lead times (days/km), and send a test notification. |

*Table 1: Functional requirements (SRS)*

| ID | Category | Requirement |
|---|---|---|
| NFR1 | Availability | Works 100% offline; all data stored locally on the device. |
| NFR2 | Usability | Adding a vehicle and logging a service takes under one minute. |
| NFR3 | Reliability | Data persists after closing the app and restarting the device; scheduled date reminders survive reboot. |
| NFR4 | Performance | Screens load in under one second for typical data sizes. |
| NFR5 | Localisation | Full Arabic (RTL) and English (LTR) support, including date/number formatting and notification text. |

*Table 2: Non-functional requirements*

### 2.3 Main Classes

The app uses a clean layered Flutter architecture built around `Provider` (`ChangeNotifier`) for reactive state management, `sqflite` for local SQLite storage, and `NotificationService` for Android local notifications.

| Layer | Class / File | Responsibility |
|---|---|---|
| Models | `Vehicle`, `ServiceRecord`, `Reminder` (`lib/models/`) | Immutable data models, `toMap`/`fromMap` SQLite serialization, reminder status (`overdue`, `dueSoon`, `upcoming`), and repeat-rollover logic. |
| Data | `AppDatabase` (`lib/data/database.dart`) | Opens `autocare.db`, creates tables/indexes, enables foreign keys, and executes CRUD queries via `sqflite`. |
| State | `AppState` (`lib/state/app_state.dart`) | `ChangeNotifier` holding vehicles, services, reminders, and persisted preferences (`SharedPreferences`: language, dark mode, default lead times); keeps SQLite and notifications in sync. |
| Services | `NotificationService` (`lib/services/notification_service.dart`) | Singleton wrapper around `flutter_local_notifications` and `timezone` for immediate and scheduled alerts on the `autocare_reminders` channel. |
| Localization | `tr()`, `trLang()`, `serviceTypes` (`lib/l10n/strings.dart`) | English and Arabic string tables and service type definitions. |
| Theme & Widgets | `AppColors`, `buildTheme()` (`lib/theme.dart`), `common.dart`, `ReminderTile` | Material 3 light/dark themes and reusable UI components (`BrandAppBar`, `SurfaceCard`, `Pill`, `StatusChip`, `PillToggle`, `ServiceTypePicker`). |
| UI Screens | `HomeScreen`, `VehiclesScreen`, `VehicleDetailScreen`, `VehicleFormScreen`, `ServiceFormScreen`, `RemindersScreen`, `ReminderFormScreen`, `CostsScreen`, `SettingsScreen` | All application views described in Section 3. |

*Table 3: Main classes*

### 2.4 SQLite Tables (`autocare.db`, schema version 1)

| Column | Type | Notes |
|---|---|---|
| `id` | `INTEGER` | Primary key, auto-increment |
| `name` | `TEXT` | Required nickname, e.g. "Daily Commuter" |
| `make` | `TEXT` | Optional manufacturer |
| `model` | `TEXT` | Optional model |
| `year` | `INTEGER` | Optional model year |
| `plate` | `TEXT` | Optional plate number |
| `mileage` | `INTEGER` | Current odometer in km (`DEFAULT 0`) |

*Table 4: SQLite table – `vehicles`*

| Column | Type | Notes |
|---|---|---|
| `id` | `INTEGER` | Primary key, auto-increment |
| `vehicle_id` | `INTEGER` | Foreign key → `vehicles(id) ON DELETE CASCADE` (indexed) |
| `type` | `TEXT` | One of 9 keys: `oil_change`, `tire_rotation`, `brake_check`, `battery`, `air_filter`, `inspection`, `insurance`, `registration`, `other` |
| `date` | `INTEGER` | Service date (epoch ms) |
| `mileage` | `INTEGER` | Odometer reading at service (`DEFAULT 0`) |
| `cost` | `REAL` | Cost in SAR (`DEFAULT 0`) |
| `notes` | `TEXT` | Optional notes (workshop, parts, observations) |

*Table 5: SQLite table – `services`*

| Column | Type | Notes |
|---|---|---|
| `id` | `INTEGER` | Primary key, auto-increment |
| `vehicle_id` | `INTEGER` | Foreign key → `vehicles(id) ON DELETE CASCADE` (indexed) |
| `type` | `TEXT` | Service type key |
| `due_date` | `INTEGER` | Nullable epoch ms – used for date-based reminders |
| `due_mileage` | `INTEGER` | Nullable km – used for mileage-based reminders |
| `notify_days_before` | `INTEGER` | Days before due date to alert (`DEFAULT 3`) |
| `notify_km_before` | `INTEGER` | Kilometres before due mileage to alert (`DEFAULT 500`) |
| `repeat_months` | `INTEGER` | Optional repeat interval in months |
| `repeat_km` | `INTEGER` | Optional repeat interval in km |
| `done` | `INTEGER` | `0` = active, `1` = completed |
| `mileage_notified` | `INTEGER` | `0`/`1` flag preventing duplicate mileage alerts |

*Table 6: SQLite table – `reminders`*

---

## 3. User Interfaces

AutoCare uses **Material 3** design principles with a clean `#F7F9FB` light canvas, `#004D99` / `#1565C0` brand blues, crisp white bordered cards, tabular numerals for mileage/costs, semantic status pills (red = Overdue, amber = Due Soon, blue/green = Upcoming/Healthy), and a 4-tab bottom `NavigationBar` (**Vehicles**, **Reminders**, **Costs**, **Settings**) with an attention count badge on Reminders. All screens support Arabic (RTL), English (LTR), and Light/Dark themes.

**[Insert screenshot – Figure 1]**
*Figure 1: Vehicles tab – Home screen*
Displays top summary cards (**My Garage** vehicle count and **Fleet Health** alert status) followed by vehicle cards featuring a gradient banner, plate badge, health/due pill, current odometer, and next-service hint. Tapping a card opens `VehicleDetailScreen`; the floating action button (`+`) opens `VehicleFormScreen`.

**[Insert screenshot – Figure 2]**
*Figure 2: Add / Edit Vehicle screen*
Card-based form for vehicle nickname, make, model, year, plate number, and current odometer with input validation. Saving inserts or updates a row in the `vehicles` table.

**[Insert screenshot – Figure 3]**
*Figure 3: Vehicle Details – History and Reminders tabs*
Shows a header card with the vehicle's make/model/year, plate and health pills, and a tappable odometer bar with a circular progress indicator toward the next mileage-based service. A pill toggle switches between **History** (service cards with icon, date, mileage, cost, and notes; tap any card to edit/delete) and **Reminders** (active reminders for that vehicle). The FAB logs a new service on the History tab or adds a reminder on the Reminders tab.

**[Insert screenshot – Figure 4]**
*Figure 4: Log Maintenance (Add / Edit Service) screen*
Card-based form with a vehicle selector (showing current mileage), chip-based Service Type picker, side-by-side Date (with a `Today` shortcut pill) and Cost (SAR) inputs, Odometer field (with auto-update note), and Notes field. Saving a service automatically updates the vehicle's odometer if higher, completes any matching open reminders (rolling repeating ones forward), or prompts the user to create a reminder for the next service.

**[Insert screenshot – Figure 5]**
*Figure 5: Reminders tab and Add / Edit Reminder screen*
The Reminders tab shows three interactive count cards (**Overdue**, **Due Soon**, **Upcoming**) that filter the list on tap. Each reminder card shows a status pill, quick-complete (`✓`) button, service type, vehicle, due text, and repeat badge. Tapping a card or `+` opens `ReminderFormScreen`, where the user picks the service type, mode (Date / Mileage / Both), due values, advance warning (pre-filled from Settings defaults), and optional repeat interval.

**[Insert screenshot – Figure 6]**
*Figure 6: Costs tab – Monthly / Yearly summary and chart*
Includes a **Monthly / Yearly** toggle, year selector, summary card (total spent, monthly average, comparison badge, vehicle filter menu, and service count), an interactive `fl_chart` bar chart where tapping any month highlights its total, and a switchable **Recent Expenses** / **By Category** (progress bar) breakdown.

**[Insert screenshot – Figure 7]**
*Figure 7: Settings tab and Reminder notification*
Shows a **Local Garage** offline status card, **English / العربية** language switcher with RTL notice, **Service Alerts** card with a **Test Notification** button and editable default warning thresholds (days before / km before), **Light / Dark** theme toggle, and an **About** card. Local notifications display the service type, vehicle name, and due status.

---

## 4. Platform, Languages, Limitations, and Similar Applications

### 4.1 Platform and Languages
- **Platform:** Android 5.0 (API 21) and above (`targetSdk = 34`); tested via Flutter unit/widget tests and on an Android emulator.
- **Framework & Language:** **Flutter** (Dart SDK `>=3.4.0 <4.0.0`), with a thin Kotlin Android host (`MainActivity.kt`) and Gradle 8.3.
- **Database & Preferences:** `sqflite` (local SQLite) and `shared_preferences` (language, theme mode, default lead times).
- **Libraries:** `provider` (state management), `flutter_local_notifications` + `timezone` (local/scheduled notifications), `fl_chart` (monthly bar chart), `intl` + `flutter_localizations` (i18n and date/number formatting).
- **Localisation:** Bilingual string table in `lib/l10n/strings.dart` (English and Arabic) with automatic RTL layout via Flutter's `MaterialApp.locale`.

### 4.2 Limitations of the Application
- Mileage is entered manually (or via logged services); the app cannot read the car's odometer via OBD-II, so mileage reminders depend on the user keeping the odometer updated.
- Data is stored strictly on the device; there is no cloud backup or multi-device sync.
- Built and configured for Android only (no iOS build target configured).
- Scheduled date notifications use `AndroidScheduleMode.inexactAllowWhileIdle` (to avoid requiring Android 12+ exact-alarm special permissions), and aggressive OEM battery savers may slightly delay notification delivery.
- No integration with workshops or government services (e.g. Absher / Tameeni) for automatic renewal dates.

### 4.3 Similar Applications

| Feature | Drivvo | Fuelio | Simply Auto | AutoCare |
|---|---|---|---|---|
| Main focus | Fuel, expenses, services | Fuel log and costs | Fuel, mileage, services | Service log and reminders |
| Date & mileage reminders | Yes | Limited | Yes | Yes |
| Works fully offline | Partly (account for sync) | Yes | Partly | Yes |
| Arabic interface | Partial | Partial | No / limited | Full Arabic + RTL |
| Ads / paid features | Ads, premium tier | Ads, paid add-ons | Ads, premium tier | None |
| Cost charts | Yes | Yes | Yes | Yes |

*Table 7: Comparison with similar applications*

Compared to these apps, AutoCare is narrower in scope (it does not track fuel consumption), but it is simpler, 100% offline, free of ads, supports dark mode, and is tailored for Arabic- and English-speaking users with combined date and mileage reminders.

---

## 5. Android Components, Navigation, Notifications, and SQLite

### 5.1 Android Components and Flutter Screens

Because AutoCare is built with Flutter, the Android layer uses a **single `MainActivity`** (`FlutterActivity`), **2 broadcast receivers** (registered by `flutter_local_notifications` in `AndroidManifest.xml`), and **1 SQLite database** (`autocare.db`) with 3 tables, while navigation happens inside Flutter across **9 screens**.

| Component | Type | Purpose |
|---|---|---|
| `MainActivity` | Android Activity (launcher) | Hosts the Flutter engine and renders all app screens. |
| `ScheduledNotificationReceiver` | BroadcastReceiver | Fires scheduled date reminders via Android `AlarmManager` even when the app is closed. |
| `ScheduledNotificationBootReceiver` | BroadcastReceiver | Listens for `BOOT_COMPLETED`, `MY_PACKAGE_REPLACED`, and `QUICKBOOT_POWERON` to restore scheduled reminders after a device reboot. |
| `HomeScreen` | Flutter Screen (4 tabs) | Bottom `NavigationBar` shell switching between `VehiclesScreen`, `RemindersScreen`, `CostsScreen`, and `SettingsScreen`. |
| `VehicleDetailScreen` | Flutter Screen | Receives `vehicleId`; shows odometer card, History tab, and Reminders tab. |
| `VehicleFormScreen` | Flutter Screen | Add or edit a vehicle (optional `Vehicle` parameter). |
| `ServiceFormScreen` | Flutter Screen | Log or edit a service record (`vehicleId`, optional `ServiceRecord`). |
| `ReminderFormScreen` | Flutter Screen | Create or edit a reminder (`vehicleId`, optional `Reminder` / `initialType`). |

*Table 8: Android components, receivers, and screens*

### 5.2 Navigation and Intents
- **In-app navigation:** Flutter's `Navigator.push` with `MaterialPageRoute` transitions between screens and passes lightweight arguments (`vehicleId` or model objects) directly in Dart.
- **Android system intents:** `AndroidManifest.xml` declares the `MAIN`/`LAUNCHER` intent filter on `MainActivity` and broadcast intent filters (`BOOT_COMPLETED`, `MY_PACKAGE_REPLACED`, `QUICKBOOT_POWERON`) on `ScheduledNotificationBootReceiver` so date reminders survive reboots and app updates.

### 5.3 Background Notifications
Instead of a persistent background `Service`, AutoCare uses Android's `AlarmManager` through `flutter_local_notifications` on the high-importance channel `autocare_reminders` ("Service reminders"):
- **Date reminders:** Each active reminder schedules up to two alerts at **09:00 local time**: an early alert (`id * 10`) `notifyDaysBefore` days prior, and a due-day alert (`id * 10 + 1`) on the due date. Because they are registered with `AlarmManager` and backed by the boot receiver, they fire reliably even when the app is closed or after a reboot.
- **Mileage reminders:** Evaluated immediately whenever the odometer is updated or a service/reminder is saved. Once `currentMileage >= dueMileage - notifyKmBefore`, an immediate notification (`id * 10 + 2`) is shown and `mileage_notified` is set to `1` so it does not repeat. If the odometer is corrected downward below the threshold, the flag resets to `0`.
- **Automatic rescheduling:** Changing the app language or renaming a vehicle automatically reschedules all active notifications so their text stays accurate.

### 5.4 SQLite Database (`sqflite`)
All data is stored in a single SQLite file (`autocare.db`) inside Android internal storage via `sqflite`. On open, `PRAGMA foreign_keys = ON` is executed so `ON DELETE CASCADE` automatically removes a vehicle's services and reminders when a vehicle is deleted. Indexes (`idx_services_vehicle`, `idx_reminders_vehicle`) speed up per-vehicle lookups. `AppState` loads all records at startup, writes every create/update/delete asynchronously to SQLite, notifies listening widgets via `ChangeNotifier`, and computes monthly, yearly, and per-category cost totals in Dart for the Costs screen.

---

## References

1. Flutter Documentation, "Build apps for any screen," https://docs.flutter.dev
2. `sqflite` package documentation (SQLite plugin for Flutter), https://pub.dev/packages/sqflite
3. `provider` package documentation (State management), https://pub.dev/packages/provider
4. `flutter_local_notifications` package documentation, https://pub.dev/packages/flutter_local_notifications
5. `fl_chart` package documentation (Charts for Flutter), https://pub.dev/packages/fl_chart
6. Android Developers, "Create a notification" & "Schedule alarms," https://developer.android.com/develop/ui/views/notifications

---

## Attachments

- **Source code:** Complete Flutter project and release APK (`build/app/outputs/flutter-apk/app-release.apk`).
- **User manual:** Below.

### User Manual
1. Install the AutoCare APK and open the app; allow notifications when prompted (Android 13+).
2. On the **Vehicles** tab, tap `+` and enter your vehicle's details and current odometer, then tap **Save Vehicle**.
3. Tap a vehicle card to open **Vehicle Details**. Tap `+` on the **History** tab to log a service (type, date, cost, odometer, notes).
4. Switch to the **Reminders** tab (inside Vehicle Details or from the bottom bar) and tap `+` to add a reminder by **Date**, **Mileage**, or **Both**, with optional repeat intervals.
5. Tap the odometer bar on **Vehicle Details** anytime to update mileage so mileage-based reminders fire on time.
6. Open the **Costs** tab from the bottom navigation bar to view monthly/yearly totals, tap bars to inspect a month, or switch to **By category**.
7. Open the **Settings** tab to switch between **English** and **العربية (RTL)**, toggle **Light / Dark** mode, adjust default reminder lead times, or send a **Test Notification**.
