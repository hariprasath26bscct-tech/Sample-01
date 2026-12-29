# Notifydesk

Notifydesk is an offline-first Flutter app for remembering birthdays and family
events. It is designed for older adults with high-contrast colors, large text,
large touch targets, screen-reader descriptions, and English/Tamil labels.

## Features

- Add, edit, search, filter, and delete recurring family events.
- Save event photos privately in app storage.
- See today's events and upcoming events in next-occurrence order.
- Schedule yearly notifications for the day before, the day of, or both.
- Apply local time-zone scheduling and observe February 29 events on February
  28 in non-leap years.
- Open an event from its notification and call the saved number using the
  device dialer.
- Adjust text size, language, and default reminder time in Settings.
- Store event data locally in SQLite on Android/iOS. The browser build uses
  browser storage instead.

## Requirements

- Flutter SDK (Dart 3.14 or newer)
- Android SDK 37 and a Java 17+ JDK for Android builds

## Run and test

```shell
flutter pub get
flutter analyze
flutter test
flutter run
```

Allow notifications when prompted. Camera, notification delivery, and calling
should be tested on a device with the required permissions and apps available.

## Build Android APK

```shell
flutter build apk --release
```

The checked-in APK is available at
[`apk/notifydesk-release.apk`](apk/notifydesk-release.apk). It uses Flutter's
debug signing configuration for local installation; configure a private upload
key before store distribution.

## Browser preview

```shell
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 5173
```

Open `http://127.0.0.1:5173`. Browser preview data is saved in browser storage;
system notifications are available in the Android and iOS apps.
