import 'weather.dart';

String temperatureCategory(double feelsLike) {
  if (feelsLike < 10) return 'Cold';
  if (feelsLike < 23) return 'Mild';
  return 'Hot';
}

// Simple if/else rules: the recommendation is not an AI prediction.
List<String> recommendOutfit(Weather weather) {
  final t = weather.feelsLike;
  final items = <String>[];
  if (t < 0) {
    items.addAll(['Winter coat', 'Thermal layers', 'Warm pants', 'Winter boots', 'Gloves and hat']);
  } else if (t < 10) {
    items.addAll(['Warm jacket', 'Sweater', 'Long pants', 'Closed shoes']);
  } else if (t < 18) {
    items.addAll(['Light jacket', 'Long-sleeve shirt', 'Long pants', 'Sneakers']);
  } else if (t < 23) {
    items.addAll(['T-shirt', 'Light pants', 'Sneakers']);
  } else {
    items.addAll(['Light T-shirt', 'Shorts or light pants', 'Breathable shoes']);
  }
  if (weather.snowy) {
    items.addAll(['Waterproof winter boots', 'Warm hat']);
  }
  if (weather.rainy) {
    items.addAll(['Waterproof jacket', 'Water-resistant shoes']);
    if (weather.wind < 35 && ![95, 96, 99].contains(weather.code)) {
      items.add('Umbrella');
    }
  }
  if (weather.wind >= 25) items.add('Windbreaker');
  if (weather.code == 0 || weather.code == 1) items.add('Sunglasses');
  if (weather.humidity >= 75 && t >= 23) items.add('Breathable fabric');
  return items;
}

class WardrobeItem {
  final String name;
  final String category;
  final int rating;
  const WardrobeItem(this.name, this.category, this.rating);

  factory WardrobeItem.fromJson(Map<String, dynamic> json) => WardrobeItem(
      json['name'] as String, json['category'] as String, json['rating'] as int);

  Map<String, dynamic> toJson() => {'name': name, 'category': category, 'rating': rating};
}

bool matchesWardrobe(WardrobeItem item, String filter, int minimumRating, Weather? weather) {
  final category = filter == 'Current weather'
      ? (weather == null ? 'All' : temperatureCategory(weather.feelsLike)) : filter;
  return (category == 'All' || item.category == 'All weather' || item.category == category)
      && item.rating >= minimumRating;
}
