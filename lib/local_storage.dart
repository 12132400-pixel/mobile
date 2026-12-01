import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'outfit.dart';
import 'weather.dart';

// Only small JSON strings in device preferences. No database or backend.
class LocalStorage {
  final SharedPreferences preferences;
  LocalStorage(this.preferences);

  Weather? readWeather() {
    try {
      final value = preferences.getString('last_weather');
      return value == null ? null : Weather.fromJson(jsonDecode(value) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveWeather(Weather weather) async {
    final saved = await preferences.setString('last_weather', jsonEncode(weather.toJson()));
    if (!saved) throw Exception('Unable to save weather.');
  }

  List<WardrobeItem> readWardrobe() {
    try {
      final value = preferences.getString('wardrobe');
      if (value == null) return [];
      return (jsonDecode(value) as List).map((item) =>
        WardrobeItem.fromJson(item as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveWardrobe(List<WardrobeItem> items) async {
    final saved = await preferences.setString('wardrobe', jsonEncode(items.map((item) => item.toJson()).toList()));
    if (!saved) throw Exception('Unable to save wardrobe.');
  }
}
