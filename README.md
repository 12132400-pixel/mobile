<<<<<<< HEAD
# Interactive Weather & Outfit Advisor
CSCI410 — Mobile Application | Project starter / first working version

A small Flutter/Dart app based on the seven-slide proposal. The design intentionally uses ordinary Material widgets, simple blue/white colors, four screens, and a few source files. It does not use a database, login, custom server, or AI service.

## 1. Preview without installing anything

Extract the ZIP first. Double-click `preview.html` to open it in Chrome or Edge. Click **Try sample weather (offline)** to try the weather view, outfit checklist, and wardrobe. You can also search for a real city if the browser and internet connection allow the API requests. The offline example uses Beirut, Lebanon. The sample numbers are fictional, and explicitly labeled as such.

Important: `preview.html` is an HTML/JavaScript companion that reproduces the Flutter app's screens and behavior. It is NOT compiled Flutter/Dart code. Browser storage may be unavailable for local files in some browsers; in that case the preview still works for the session. It is not part of the mobile application.

## 2. Run the actual Flutter app in a browser (no emulator)

You need Flutter SDK and Chrome or Microsoft Edge, but do not need Android Studio, an emulator, or a phone for this option.

1. Install Flutter using https://docs.flutter.dev/get-started/install (if not installed), and add `flutter/bin` to your PATH.
2. Open a terminal in the extracted `weather_outfit_advisor` folder (the folder containing `pubspec.yaml`).
3. Run:

```sh
flutter --version
flutter pub get
flutter run -d chrome
```

On Windows, `flutter run -d edge` is another option. `flutter run -d web-server` prints a local URL you can open manually. Keep the terminal open while using the app. If your Flutter installation requires platform metadata, run `flutter create --no-pub --platforms=web .` (without `--overwrite`) first; this creates missing standard project files.

To see the mobile-sized layout, shrink the browser window or use its developer tools device toolbar. For a shareable compiled web version use `flutter build web`; output is in `build/web/` and must be served over HTTP rather than opening `index.html` directly.

## 3. Run as a native mobile application (optional)

The ZIP contains the full handwritten Dart application, dependencies, web runner, and tests. Standard Android/iOS runner files are generated from your installed Flutter SDK to avoid shipping incompatible Gradle or Xcode templates. They are not prebuilt in this ZIP. These scripts create the native runner folders in the project and add Android's Internet permission without replacing the Dart source.

Windows (PowerShell, no Python needed):

```powershell
powershell -ExecutionPolicy Bypass -File .\setup_mobile.ps1
flutter pub get
```

macOS/Linux (or Windows with Python 3):

```sh
python3 tools/setup_mobile.py
flutter pub get
```

Or generate the standard runners with Flutter directly:

```sh
flutter create --no-pub --platforms=android,ios .
flutter pub get
```

If you use the manual method, insert the following in `android/app/src/main/AndroidManifest.xml`, immediately inside `<manifest>` and outside `<application>`:

```xml
<uses-permission android:name="android.permission.INTERNET" />
```

Android: install the Android SDK/build tools and connect a physical Android phone with USB debugging enabled; then run `flutter devices` and `flutter run -d DEVICE_ID` (replace DEVICE_ID with the listed ID). Use `flutter build apk` to build an installable APK at `build/app/outputs/flutter-apk/app-release.apk`. An emulator is not required. iOS: native build requires macOS/Xcode and suitable signing to install on an iPhone. Neither native SDK is required for browser preview.

## 4. Features implemented in source

| Proposal feature | Implementation |
|---|---|
| Home / location | Search city names, choose among matching results, refresh last location. |
| Real-time weather | Current temperature, apparent temperature, humidity, wind speed, precipitation, WMO condition, local weather time. |
| Outfit advisor | Simple temperature bands plus rain, snow, wind, humidity, and sunshine rules; checklist and reset button. |
| Wardrobe | Add/delete clothing items, weather category and 1–5 comfort rating, filter by current weather/category and minimum rating. |
| Caching | Save the most recent successful weather response; show clearly labeled cached data when offline. |
| UI | Standard Flutter Material controls and bottom navigation. |

No database is required. `shared_preferences` stores two small JSON strings locally: the last weather response and clothing list. The app fetches public weather information directly; no private backend or account is needed. The checklist is session-only and resets after a weather update. The current-weather wardrobe filter uses the apparent temperature (not all weather variables); it includes all-weather clothing. The wardrobe is a simple list, not a dated outfit history. No GPS permission is requested because users enter cities manually.

### Recommendation rules

| Feels-like temperature | Main suggestion |
|---|---|
| Below 0°C | Winter coat, thermal layers, warm pants, boots, gloves/hat |
| 0 to below 10°C | Warm jacket, sweater, long pants, closed shoes |
| 10 to below 18°C | Light jacket, long-sleeve shirt, long pants, sneakers |
| 18 to below 23°C | T-shirt, light pants, sneakers |
| 23°C and above | Light clothing and breathable shoes |

Rain adds waterproof items and an umbrella when wind is below 35 km/h and there is no thunderstorm; snow adds winter accessories; wind of at least 25 km/h adds a windbreaker; clear or mainly clear skies add sunglasses; hot/humid conditions add breathable fabric. These are intentionally simple, illustrative rules, not a scientifically validated comfort model. A thunderstorm notice discourages unnecessary outdoor activity. No AI/ML is involved.

## 5. Project files

```
weather_outfit_advisor/
  lib/
    main.dart           # App UI, screens, navigation and state
    weather.dart        # Weather/city models and HTTP requests
    outfit.dart         # Clothing rules and wardrobe filtering
    local_storage.dart  # Local preferences (no database)
  test/
    outfit_test.dart    # Rule, filter, serialization tests
    widget_test.dart    # Offline sample screen/checklist test
  web/
    index.html
    flutter_bootstrap.js
  tools/
    setup_mobile.py     # Optional standard native runner generator
    test_preview.py     # Optional browser preview smoke tests
  setup_mobile.ps1      # Windows native runner generator
  preview.html         # Separate no-install browser demo
  pubspec.yaml          # Flutter dependencies
  README.md
```

## 6. Testing and limitations

After installing Flutter, run:

```sh
flutter pub get
flutter analyze
flutter test
```

The Flutter SDK and Android/iOS build tools were not installed in the creation environment, and external network access was unavailable. Therefore the Dart source was reviewed but NOT compiled or executed, the Flutter tests were not run, native runners were not generated, and the live API was not tested end-to-end. No APK or compiled Flutter web build is included. The standalone browser preview was tested using Chromium/Playwright with mocked weather and local storage: search validation, sample weather, checklist, wardrobe add/filter/delete, simulated storage restoration, API response handling, and offline cache fallback passed. `tools/test_preview.py` contains that test. It is optional and not needed to use the application; it expects Python Playwright and Chromium (set CHROMIUM_PATH if needed).

Suggested manual Flutter checks: run the sample flow, search multiple cities, check rain/cold/hot suggestions, add a wardrobe item, restart to check persistence, and disconnect the internet to check cached weather fallback.

## 7. Technical references

- Flutter web setup: https://docs.flutter.dev/platform-integration/web/setup
- Flutter web building: https://docs.flutter.dev/platform-integration/web/building
- Flutter networking and Android Internet permission: https://docs.flutter.dev/cookbook/networking/fetch-data
- Open-Meteo forecast API: https://open-meteo.com/en/docs
- Open-Meteo location search: https://open-meteo.com/en/docs/geocoding-api
- Shared preferences: https://pub.dev/packages/shared_preferences

Open-Meteo's free non-commercial API does not need an API key. Current conditions are based on weather model data, not necessarily direct local station observations. Weather data attribution appears in the app. Internet is needed for fresh searches and updates. The app's only external data requests are to Open-Meteo's public geocoding and weather endpoints.
=======
# weather_outfit_advisor
>>>>>>> 37cbc767dd873e938013d7cfc62f9554b44290fa
