# TrackingApp
Fitness Tracking App for calories and Makros

Schlanker Kalorien- und Makro-Tracker ohne Werbung und ohne Schnickschnack.
Alle Daten bleiben lokal auf dem Gerät.

## Entwicklung

Voraussetzungen: Flutter (stable), Android Studio mit Android SDK.

```powershell
flutter pub get
flutter run
```

Nach Änderungen an den Datenbanktabellen (`lib/core/database/tables.dart`)
den generierten Code neu erzeugen:

```powershell
dart run build_runner build
```

Tests und Analyse:

```powershell
flutter test
flutter analyze
```

## Aufbau

```
lib/
  main.dart, app.dart     Einstieg, Theme, Sprache
  core/                   Datenbank, Navigation, gemeinsame Typen (LocalDay)
  features/
    diary/                Tagebuch (Einträge pro Tag und Mahlzeit)
    weight/               Gewicht und Verlauf
    meals/                Eigene Mahlzeiten und Lebensmittel
    profile/              Ziele, Streak, Einstellungen
    goals/domain/         Makro-Berechnung
    streak/domain/        Streak-Berechnung
  shared/                 Wiederverwendbare Widgets
```
