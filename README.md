# MaidUp mobile app

Home and office cleaning service booking app, made with Flutter.
COMSATS University Islamabad, Wah Campus.

Eman Nasir Malik (FA24-BCS-027) and Mahnoor Sajjad (FA24-BCS-053)

## Try it online

Every upload to this repository builds the app again. The website link is under Settings, Pages, and the Android app is under Releases. Online, each visitor has their own demo data, saved in their browser.

![All screens](screenshots/All%20screens.png)

## Run it on your laptop

You need [Flutter](https://docs.flutter.dev/get-started/install) (version 3.50 or newer, the version this project was started with) and the internet for the first run.

**In VS Code:** open the `app` folder, choose your phone or emulator at the bottom right, open Terminal and type:

```bash
flutter pub get
flutter run
```

The first Android run takes several minutes, because Gradle downloads its files once.

To use a real phone, turn on Developer options and USB debugging, connect the cable and accept the message on the phone.

To make an APK for sharing: `flutter build apk`. You will find it at `app/build/app/outputs/flutter-apk/app-release.apk`.

## Demo logins

The login screen has a one-tap button for each. The password is `Maidup@123` for all three.

| Role | Email |
| --- | --- |
| Customer | customer@maidup.pk |
| Cleaner | cleaner@maidup.pk |
| Admin | admin@maidup.pk |

## A five-minute demo

1. Swipe through the welcome pages with Chamak. The music starts with your first tap.
2. Log in as **customer**. Tap the floor on the home screen and Chamak mops up the mud.
3. Find a cleaner, open Ayesha Khan, press Book now, choose a time, drop a pin on the map and confirm.
4. Settings, Log out. Log in as **cleaner**, accept the request, start it and mark it as completed.
5. Log in as **customer** again and leave a review.
6. Log in as **admin**. Approve Zainab Raza and change a price.

Settings, "Start over with demo data" resets everything before the next demo.

## What is in this folder

| Folder | What it holds |
| --- | --- |
| `app` | The Flutter app for Android and Chrome |
| `screenshots` | A picture of the main screens |
| `.github` | Builds the app and puts it online |

## Two ways to keep data

**On the phone (default).** `app/lib/local_server.dart` is a small backend inside the app. It checks logins, roles, prices and free times, and saves everything on the phone. Only the map needs the internet.

**On a server.** The app can also use a Node.js, Express and MongoDB server, so several phones share the same bookings (Settings, Change server).

## The code

| File in `app/lib` | What it does |
| --- | --- |
| `main.dart` | Start, splash screen and bottom bar |
| `chamak.dart` | Chamak, drawn and animated in code |
| `sound.dart` | Music and sound effects |
| `app_state.dart` | Login and requests to the backend |
| `local_server.dart`, `seed.dart` | The backend inside the app and its demo data |
| `auth_screens.dart` | Welcome, login, sign up, forgot password |
| `customer_screens.dart`, `my_screens.dart` | Home, search, booking, my bookings, settings |
| `cleaner_screens.dart` | Jobs, working hours, profile |
| `admin_screens.dart` | Approvals, services, bookings, users |

Tests: `flutter test` in `app`.

## Credits

Chamak, the drawings, the music and the sound effects were made for this project. Fonts: Baloo 2 and Figtree (SIL Open Font License, included in `app/assets/fonts`). Map: OpenStreetMap contributors. Its free map server is fine for a class project, but a published app needs its own map service.
