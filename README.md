# Work Register

Flutter MVP app for work time tracking with local storage, hourly reminders, and CSV export.

## Implemented Scope (Option A)

- Data model for work sessions: clock in, clock out, note, optional latitude/longitude fields.
- Main screen with clock in and clock out actions.
- History screen grouped by date.
- Hourly local reminder switch.
- CSV export and share flow.
- iOS settings guidance screen with deep-link to system settings.

## Project Structure

- `lib/main.dart`: app shell, UI tabs, action handlers, theme.
- `lib/models/work_session.dart`: session model.
- `lib/data/work_session_repository.dart`: Sqflite repository.
- `lib/services/notification_service.dart`: local notifications.
- `lib/services/csv_export_service.dart`: CSV file generator.

## Run

```bash
flutter pub get
flutter run
```

## iPhone 15 Real Device Test Checklist

This cannot be executed from this Windows environment directly. Use a Mac with Xcode for iOS deployment.

1. Open the project on macOS and run `flutter doctor`.
2. Open `ios/Runner.xcworkspace` in Xcode.
3. Set your Apple Team in Signing & Capabilities.
4. Connect iPhone 15 and trust the computer.
5. Build and run from Xcode once.
6. In app, enable hourly reminders.
7. On iPhone: Settings -> Notifications -> Work Register -> Allow Notifications.
8. On iPhone: Settings -> General -> Background App Refresh -> On.
9. Verify workflow:
	- Tap Clock In.
	- Tap Clock Out.
	- Confirm entry appears in History.
	- Export CSV and open/share to Excel.

## Notes on Hourly Behavior (iOS)

- The app uses local hourly notifications.
- iOS background execution timing is controlled by the system and is not guaranteed to be exact for arbitrary background tasks.
