import 'dart:convert';
import 'package:http/http.dart' as http;

class City {
  final String name;
  final String region;
  final String country;
  final double latitude;
  final double longitude;

  const City(this.name, this.region, this.country, this.latitude, this.longitude);

  String get label => [name, region, country]
      .where((part) => part.isNotEmpty).toSet().join(', ');

  factory City.fromJson(Map<String, dynamic> json) => City(
        json['name'] as String,
        json['admin1'] as String? ?? '',
        json['country'] as String? ?? '',
        (json['latitude'] as num).toDouble(),
        (json['longitude'] as num).toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'name': name, 'admin1': region, 'country': country,
        'latitude': latitude, 'longitude': longitude,
      };

  bool sameAs(City other) =>
      latitude == other.latitude && longitude == other.longitude;
}

class Weather {
  final City city;
  final double temperature;
  final double feelsLike;
  final double humidity;
  final double wind;
  final double precipitation;
  final int code;
  final String time;

  const Weather({required this.city, required this.temperature,
    required this.feelsLike, required this.humidity, required this.wind,
    required this.precipitation, required this.code, required this.time});

  factory Weather.fromCurrent(City city, Map<String, dynamic> current) => Weather(
        city: city,
        temperature: (current['temperature_2m'] as num).toDouble(),
        feelsLike: (current['apparent_temperature'] as num).toDouble(),
        humidity: (current['relative_humidity_2m'] as num).toDouble(),
        wind: (current['wind_speed_10m'] as num).toDouble(),
        precipitation: (current['precipitation'] as num).toDouble(),
        code: (current['weather_code'] as num).toInt(),
        time: current['time'] as String,
      );

  factory Weather.fromJson(Map<String, dynamic> json) => Weather.fromCurrent(
        City.fromJson(Map<String, dynamic>.from(json['city'] as Map)),
        Map<String, dynamic>.from(json['current'] as Map),
      );

  Map<String, dynamic> toJson() => {
        'city': city.toJson(),
        'current': {
          'temperature_2m': temperature, 'apparent_temperature': feelsLike,
          'relative_humidity_2m': humidity, 'wind_speed_10m': wind,
          'precipitation': precipitation, 'weather_code': code, 'time': time,
        },
      };

  bool get snowy => [71, 73, 75, 77, 85, 86].contains(code);
  bool get rainy => [51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 80, 81, 82,
    95, 96, 99].contains(code) || (precipitation > 0 && !snowy);

  String get condition {
    if (code == 0) return 'Clear';
    if (code == 1 || code == 2) return 'Partly cloudy';
    if (code == 3) return 'Overcast';
    if (code == 45 || code == 48) return 'Fog';
    if ([95, 96, 99].contains(code)) return 'Thunderstorm';
    if ([56, 57, 66, 67].contains(code)) return 'Freezing rain';
    if (snowy) return 'Snow';
    if ([51, 53, 55].contains(code)) return 'Drizzle';
    if (rainy) return 'Rain';
    return 'Unknown conditions';
  }
}

class WeatherService {
  Future<Map<String, dynamic>> _get(Uri uri) async {
    final response = await http.get(uri).timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) {
      throw Exception('Weather service unavailable (${response.statusCode}).');
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<List<City>> searchCities(String name) async {
    final data = await _get(Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': name, 'count': '8', 'language': 'en', 'format': 'json',
    }));
    final results = data['results'] as List? ?? [];
    return results.map((item) => City.fromJson(item as Map<String, dynamic>)).toList();
  }

  Future<Weather> fetchWeather(City city) async {
    final data = await _get(Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': city.latitude.toString(),
      'longitude': city.longitude.toString(),
      'current': 'temperature_2m,relative_humidity_2m,apparent_temperature,'
          'precipitation,weather_code,wind_speed_10m',
      'temperature_unit': 'celsius', 'wind_speed_unit': 'kmh',
      'precipitation_unit': 'mm', 'timezone': 'auto', 'forecast_days': '1',
    }));
    return Weather.fromCurrent(city, data['current'] as Map<String, dynamic>);
  }
}

// Example values for offline demonstrations, not actual weather observations.
const sampleWeather = Weather(
  city: City('Beirut', '', 'Lebanon', 33.89, 35.50),
  temperature: 12, feelsLike: 9, humidity: 78, wind: 22,
  precipitation: 0.8, code: 61, time: 'Sample data',
);
