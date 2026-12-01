import 'package:flutter_test/flutter_test.dart';
import 'package:weather_outfit_advisor/outfit.dart';
import 'package:weather_outfit_advisor/weather.dart';

Weather example(double t, {int code = 0, double wind = 0, double humidity = 50, double rain = 0}) => Weather(
  city: sampleWeather.city, temperature: t, feelsLike: t, humidity: humidity,
  wind: wind, precipitation: rain, code: code, time: '2026-11-30T12:00');

void main() {
  test('Cold weather suggests winter layers', () {
    expect(recommendOutfit(example(-5)), contains('Winter coat'));
    expect(temperatureCategory(-5), 'Cold');
  });
  test('Rain adds waterproof clothing and an umbrella', () {
    expect(recommendOutfit(example(15, code: 61)), containsAll(['Waterproof jacket', 'Umbrella']));
  });
  test('Strong winds and thunderstorms do not suggest umbrellas', () {
    expect(recommendOutfit(example(15, code: 61, wind: 40)), isNot(contains('Umbrella')));
    expect(recommendOutfit(example(15, code: 95)), isNot(contains('Umbrella')));
  });
  test('Snow is not classified as rain', () {
    final w = example(-5, code: 73, rain: 1);
    expect(w.snowy, isTrue);
    expect(w.rainy, isFalse);
    expect(recommendOutfit(w), contains('Waterproof winter boots'));
  });
  test('Hot humid weather suggests breathable fabric', () {
    expect(recommendOutfit(example(30, humidity: 80)), contains('Breathable fabric'));
  });
  test('Wardrobe filters use comfort and temperature', () {
    const jacket = WardrobeItem('Coat', 'Cold', 4);
    expect(matchesWardrobe(jacket, 'Current weather', 4, example(2)), isTrue);
    expect(matchesWardrobe(jacket, 'Current weather', 5, example(2)), isFalse);
    expect(matchesWardrobe(jacket, 'Hot', 1, null), isFalse);
    expect(matchesWardrobe(jacket, 'Current weather', 1, null), isTrue);
    expect(matchesWardrobe(const WardrobeItem('Shoes', 'All weather', 5), 'Hot', 4, null), isTrue);
  });
  test('Weather JSON can be saved and restored', () {
    final w = Weather.fromJson(sampleWeather.toJson());
    expect(w.city.label, sampleWeather.city.label);
    expect(w.temperature, 12);
    expect(w.city.label, 'Beirut, Lebanon');
    expect(w.condition, 'Rain');
    expect(w.city.sameAs(sampleWeather.city), isTrue);
  });
}
