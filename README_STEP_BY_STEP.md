# Adi Shakti Business App — Flutter + Material 3

## Run it in Android Studio
1. Extract this ZIP.
2. Android Studio → File → Open → select the folder containing `pubspec.yaml`.
3. Wait for indexing to finish.
4. Open Terminal at the project root and run: `flutter pub get`
5. Choose an Android emulator or connected phone.
6. Open `lib/main.dart` and press Run ▶.

## Project includes
- Splash screen: logo for 2 seconds, then login page.
- Login: Admin/Customer selection, User ID, optional Sponsor ID, password visibility, demo Login, Forgot Password message and OTP demo message.
- Admin dashboard: metrics, quick action buttons, drawer navigation.
- Customers: Add, Search, Update, Delete with confirmation.
- Properties: Add, Search and detail dialog.
- Customer home and profile screens.
- Material 3 theme and reusable fields/buttons.
- GoRouter navigation and demo role storage.

## Important demo limitations
This is a UI starter, not connected to the real Adi Shakti website/server.
Any non-empty User ID and Password will pass the demo login. OTP and Forgot Password only show an informational message. Customer/property changes are held in screen memory and reset when app restarts. Real accounts, OTP, reports, bookings and persistent records require an official backend/API and database.
