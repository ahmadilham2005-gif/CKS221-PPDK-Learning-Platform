# PPDK Learning • Android sign-in

Run the Express API with PostgreSQL on the development machine. The starter health endpoint alone cannot authenticate users. Use synthetic demo accounts only.

From client, run `flutter pub get` and `flutter test`. For an Android emulator use

```
flutter run --dart-define=API_BASE=http://10.0.2.2:3000/api --dart-define=SUN_USER=child1 --dart-define=MOON_USER=child2
```

Change the two usernames to match the seed. The username is also editable. Never supply passwords or tokens as build arguments. Use an HTTPS API_BASE for deployment. Local HTTP is intended only for debug development.

The login endpoint must return non-empty string userId and token with role child, teacher or admin. Sessions are held in memory. Signing out discards the lesson and session. Server role checks remain mandatory.

Staff reports and persistent points are pending integration. The widget tests simulate the login API and do not verify database credentials.
