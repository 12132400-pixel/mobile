import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'weather.dart';
import 'outfit.dart';
import 'local_storage.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LocalStorage? storage;
  try {
    storage = LocalStorage(await SharedPreferences.getInstance());
  } catch (_) {
    // The app can still be used for this session if storage is unavailable.
  }
  runApp(WeatherApp(storage: storage));
}

class WeatherApp extends StatelessWidget {
  final LocalStorage? storage;
  const WeatherApp({super.key, this.storage});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Weather & Outfit Advisor',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff2866a6)),
      useMaterial3: true,
      scaffoldBackgroundColor: const Color(0xfff3f6fa),
      appBarTheme: const AppBarTheme(backgroundColor: Color(0xff2866a6),
        foregroundColor: Colors.white, centerTitle: true),
      inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder(),
        filled: true, fillColor: Colors.white),
    ),
    home: AdvisorHome(storage: storage),
  );
}

class AdvisorHome extends StatefulWidget {
  final LocalStorage? storage;
  const AdvisorHome({super.key, this.storage});
  @override
  State<AdvisorHome> createState() => _AdvisorHomeState();
}

class _AdvisorHomeState extends State<AdvisorHome> {
  final service = WeatherService();
  final searchController = TextEditingController();
  final checked = <String>{};
  List<City> cities = [];
  List<WardrobeItem> wardrobe = [];
  Weather? weather;
  Weather? cachedWeather;
  bool cached = false;
  bool sample = false;
  bool searching = false;
  bool loadingWeather = false;
  String searchError = '';
  String weatherError = '';
  String filter = 'All';
  int minimumRating = 1;
  int page = 0;
  bool savingWardrobe = false;

  @override
  void initState() {
    super.initState();
    cachedWeather = widget.storage?.readWeather();
    weather = cachedWeather;
    cached = weather != null;
    wardrobe = widget.storage?.readWardrobe() ?? [];
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void notify(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> search() async {
    if (searching || loadingWeather) return;
    final query = searchController.text.trim();
    if (query.length < 2) {
      setState(() { cities = []; searchError = 'Enter at least 2 characters.'; });
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() { searching = true; searchError = ''; cities = []; });
    try {
      final results = await service.searchCities(query);
      if (!mounted) return;
      setState(() {
        cities = results;
        if (results.isEmpty) searchError = 'No locations found. Try another city.';
      });
    } catch (_) {
      if (mounted) setState(() => searchError = 'Could not search. Check your internet connection.');
    } finally {
      if (mounted) setState(() => searching = false);
    }
  }

  Future<void> loadWeather(City city) async {
    if (loadingWeather || searching) return;
    setState(() { loadingWeather = true; weatherError = ''; searchError = ''; });
    try {
      final result = await service.fetchWeather(city);
      if (!mounted) return;
      setState(() {
        weather = result; cachedWeather = result; cached = false; sample = false;
        checked.clear(); page = 1;
      });
      try {
        await widget.storage?.saveWeather(result);
      } catch (_) {
        if (mounted) notify('Weather loaded, but could not be saved locally.');
      }
    } catch (_) {
      if (!mounted) return;
      final fallback = cachedWeather;
      if (fallback != null && fallback.city.sameAs(city)) {
        setState(() {
          weather = fallback; cached = true; sample = false; page = 1;
          checked.clear(); weatherError = 'Update failed. Showing the last saved weather.';
        });
      } else {
        final message = 'Could not load weather for ${city.name}. Check your connection and try again.';
        setState(() {
          weatherError = message;
          searchError = message;
        });
      }
    } finally {
      if (mounted) setState(() => loadingWeather = false);
    }
  }

  void openSample() {
    setState(() {
      weather = sampleWeather; sample = true; cached = false; page = 1;
      checked.clear(); weatherError = ''; searchError = '';
    });
  }

  Future<void> saveWardrobe() async {
    setState(() => savingWardrobe = true);
    try {
      if (widget.storage == null) {
        if (mounted) notify('Local storage unavailable. Changes are for this session only.');
      } else {
        await widget.storage!.saveWardrobe(wardrobe);
      }
    } catch (_) {
      if (mounted) notify('Could not save wardrobe. Changes are for this session only.');
    } finally {
      if (mounted) setState(() => savingWardrobe = false);
    }
  }

  Future<void> addItem() async {
    final item = await showDialog<WardrobeItem>(context: context,
      builder: (_) => const AddItemDialog());
    if (item == null || !mounted) return;
    setState(() => wardrobe.add(item));
    await saveWardrobe();
  }

  Future<void> deleteItem(WardrobeItem item) async {
    setState(() => wardrobe.remove(item));
    await saveWardrobe();
  }

  Widget heading(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(text, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
  );

  Widget message(String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(text, style: TextStyle(color: Theme.of(context).colorScheme.error)),
  );

  Widget panel(Widget child) => Card(
    color: Colors.white, margin: const EdgeInsets.only(bottom: 12),
    child: Padding(padding: const EdgeInsets.all(16), child: child),
  );

  Widget homePage() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    const SizedBox(height: 8),
    const Icon(Icons.wb_cloudy_outlined, size: 64, color: Color(0xff2866a6)),
    const SizedBox(height: 12),
    const Text('Dress for the weather', textAlign: TextAlign.center,
      style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
    const SizedBox(height: 8),
    const Text('Search for a city to check the weather and find a suitable outfit.',
      textAlign: TextAlign.center),
    const SizedBox(height: 24),
    TextField(controller: searchController, textInputAction: TextInputAction.search,
      onSubmitted: (_) => search(), decoration: const InputDecoration(
        labelText: 'City or location', prefixIcon: Icon(Icons.location_on_outlined),
        hintText: 'e.g. Beirut')),
    const SizedBox(height: 10),
    FilledButton.icon(onPressed: searching || loadingWeather ? null : search,
      icon: const Icon(Icons.search), label: const Text('Search')),
    if (searching || loadingWeather) const Padding(padding: EdgeInsets.all(12),
      child: LinearProgressIndicator()),
    if (searchError.isNotEmpty) message(searchError),
    for (final city in cities) Card(child: ListTile(
      leading: const Icon(Icons.location_city), title: Text(city.label),
      trailing: const Icon(Icons.chevron_right),
      onTap: searching || loadingWeather ? null : () => loadWeather(city))),
    const SizedBox(height: 14),
    if (cachedWeather != null) OutlinedButton.icon(
      onPressed: searching || loadingWeather ? null : () => loadWeather(cachedWeather!.city),
      icon: const Icon(Icons.refresh), label: Text('Refresh ${cachedWeather!.city.name}')),
    if (weather != null) TextButton(onPressed: () => setState(() => page = 1),
      child: const Text('View last displayed weather')),
    TextButton(onPressed: searching || loadingWeather ? null : openSample,
      child: const Text('Try sample weather (offline)')),
    const SizedBox(height: 12),
    const Text('Weather data: Open-Meteo', textAlign: TextAlign.center,
      style: TextStyle(fontSize: 12, color: Colors.black54)),
  ]);

  IconData weatherIcon(Weather w) {
    if (w.snowy) return Icons.ac_unit;
    if (w.rainy) return Icons.umbrella;
    if (w.code == 0) return Icons.wb_sunny;
    return Icons.cloud_outlined;
  }

  Widget emptyWeather(String text) => Column(children: [
    const SizedBox(height: 40), const Icon(Icons.cloud_outlined, size: 60),
    const SizedBox(height: 12), Text(text, textAlign: TextAlign.center),
    const SizedBox(height: 12), FilledButton(onPressed: () => setState(() => page = 0),
      child: const Text('Search for a city')),
  ]);

  Widget weatherPage() {
    final w = weather;
    if (w == null) return Column(children: [
      if (loadingWeather) const LinearProgressIndicator(),
      if (weatherError.isNotEmpty) message(weatherError),
      emptyWeather('No weather selected yet.'),
    ]);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      heading('Current weather'),
      if (sample || cached) panel(Text(sample ? 'Sample weather — not live data.' :
        'Saved weather — may be out of date.', style: const TextStyle(fontWeight: FontWeight.w600))),
      if (weatherError.isNotEmpty) message(weatherError),
      if (loadingWeather) const LinearProgressIndicator(),
      panel(Column(children: [
        Text(w.city.label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18,
          fontWeight: FontWeight.w600)),
        const SizedBox(height: 12), Icon(weatherIcon(w), color: const Color(0xff2866a6), size: 66),
        Text('${w.temperature.toStringAsFixed(1)} °C', style: const TextStyle(fontSize: 44,
          fontWeight: FontWeight.bold)),
        Text(w.condition, style: const TextStyle(fontSize: 18)),
        Text('Feels like ${w.feelsLike.toStringAsFixed(1)} °C'),
      ])),
      panel(Column(children: [
        weatherRow(Icons.water_drop_outlined, 'Humidity', '${w.humidity.toStringAsFixed(0)}%'),
        const Divider(), weatherRow(Icons.air, 'Wind speed', '${w.wind.toStringAsFixed(1)} km/h'),
        const Divider(), weatherRow(Icons.grain, 'Precipitation', '${w.precipitation.toStringAsFixed(1)} mm'),
      ])),
      Text(sample ? 'Illustrative values only.' : 'Weather time (local): ${w.time.replaceFirst('T', ' ')}',
        textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
      const SizedBox(height: 14),
      FilledButton.icon(onPressed: () => setState(() => page = 2),
        icon: const Icon(Icons.checkroom), label: const Text('View outfit advice')),
      OutlinedButton.icon(onPressed: searching || loadingWeather ? null : () => loadWeather(w.city),
        icon: const Icon(Icons.refresh), label: const Text('Refresh weather')),
      const Text('Source: Open-Meteo', textAlign: TextAlign.center, style: TextStyle(fontSize: 12)),
    ]);
  }

  Widget weatherRow(IconData icon, String label, String value) => Row(children: [
    Icon(icon, color: const Color(0xff2866a6)), const SizedBox(width: 12),
    Expanded(child: Text(label)), Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
  ]);

  Widget outfitPage() {
    final w = weather;
    if (w == null) return emptyWeather('Choose a city to get outfit recommendations.');
    final items = recommendOutfit(w);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      heading('Suggested outfit'),
      Text('${w.city.name} • Feels like ${w.feelsLike.toStringAsFixed(1)} °C • ${w.condition}'),
      if (sample || cached) Text(sample ? 'Based on sample weather.' : 'Based on saved weather.'),
      const SizedBox(height: 14),
      if ([95, 96, 99].contains(w.code)) panel(const Text('Thunderstorm: avoid unnecessary outdoor activity.')),
      panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${checked.length} of ${items.length} items ready', style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8), LinearProgressIndicator(value: checked.length / items.length),
        const SizedBox(height: 8),
        for (final item in items) CheckboxListTile(contentPadding: EdgeInsets.zero,
          title: Text(item, style: TextStyle(decoration: checked.contains(item) ? TextDecoration.lineThrough : null)),
          value: checked.contains(item), onChanged: (value) => setState(() {
            if (value == true) { checked.add(item); } else { checked.remove(item); }
          })),
      ])),
      OutlinedButton(onPressed: checked.isEmpty ? null : () => setState(checked.clear),
        child: const Text('Reset checklist')),
      TextButton(onPressed: () => setState(() { filter = 'Current weather'; page = 3; }),
        child: const Text('Find suitable items in my wardrobe')),
      const Text('General clothing suggestions based on temperature, wind and precipitation.',
        style: TextStyle(fontSize: 12, color: Colors.black54)),
    ]);
  }

  Widget wardrobePage() {
    final items = wardrobe.where((item) => matchesWardrobe(item, filter, minimumRating, weather)).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      heading('My wardrobe'),
      const Text('Log clothing items and rate how comfortable they are.'), const SizedBox(height: 14),
      FilledButton.icon(onPressed: savingWardrobe ? null : addItem,
        icon: const Icon(Icons.add), label: const Text('Add clothing item')),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(value: filter, isExpanded: true,
        decoration: const InputDecoration(labelText: 'Weather suitability'),
        items: ['All', 'Current weather', 'Cold', 'Mild', 'Hot', 'All weather'].map((value) =>
          DropdownMenuItem(value: value, child: Text(value))).toList(),
        onChanged: (value) { if (value != null) setState(() => filter = value); }),
      if (filter == 'Current weather') Padding(padding: const EdgeInsets.only(top: 6),
        child: Text(weather == null ? 'No weather selected; showing all categories.' :
          'Matching ${temperatureCategory(weather!.feelsLike).toLowerCase()} weather and all-weather items.')),
      const SizedBox(height: 12),
      DropdownButtonFormField<int>(value: minimumRating,
        decoration: const InputDecoration(labelText: 'Minimum comfort rating'),
        items: [1, 2, 3, 4, 5].map((value) => DropdownMenuItem(value: value,
          child: Text(value == 1 ? 'Any rating' : '$value stars or higher'))).toList(),
        onChanged: (value) { if (value != null) setState(() => minimumRating = value); }),
      const SizedBox(height: 14), Text('${items.length} of ${wardrobe.length} items'),
      if (items.isEmpty) panel(Text(wardrobe.isEmpty ? 'Your wardrobe is empty. Add your first item.' :
        'No items match the selected filters.')),
      for (final item in items) Card(child: ListTile(
        leading: const Icon(Icons.checkroom, color: Color(0xff2866a6)),
        title: Text(item.name), subtitle: Text('${item.category} • ${item.rating}/5 comfort'),
        trailing: IconButton(tooltip: 'Delete ${item.name}', icon: const Icon(Icons.delete_outline),
          onPressed: savingWardrobe ? null : () => deleteItem(item)))),
      const Text('Items are saved only on this device, not in a database.',
        style: TextStyle(fontSize: 12, color: Colors.black54)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [homePage, weatherPage, outfitPage, wardrobePage];
    return Scaffold(
      appBar: AppBar(title: const Text('Weather & Outfit Advisor', style: TextStyle(fontSize: 20))),
      body: SafeArea(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 520),
        child: ListView(key: PageStorageKey<int>(page), padding: const EdgeInsets.all(16),
          children: [pages[page]()])))),
      bottomNavigationBar: BottomNavigationBar(type: BottomNavigationBarType.fixed,
        currentIndex: page, selectedItemColor: const Color(0xff2866a6),
        onTap: (index) => setState(() => page = index), items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_outlined), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.cloud_outlined), label: 'Weather'),
          BottomNavigationBarItem(icon: Icon(Icons.checkroom), label: 'Outfit'),
          BottomNavigationBarItem(icon: Icon(Icons.inventory_2_outlined), label: 'Wardrobe'),
        ]),
    );
  }
}

class AddItemDialog extends StatefulWidget {
  const AddItemDialog({super.key});
  @override
  State<AddItemDialog> createState() => _AddItemDialogState();
}

class _AddItemDialogState extends State<AddItemDialog> {
  final controller = TextEditingController();
  String category = 'All weather';
  int rating = 3;
  String? error;
  @override
  void dispose() { controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Add clothing item'),
    content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      TextField(controller: controller, maxLength: 60,
        decoration: InputDecoration(labelText: 'Item name', errorText: error)),
      const SizedBox(height: 8),
      DropdownButtonFormField<String>(value: category, isExpanded: true,
        decoration: const InputDecoration(labelText: 'Suitable weather'),
        items: ['All weather', 'Cold', 'Mild', 'Hot'].map((value) =>
          DropdownMenuItem(value: value, child: Text(value))).toList(),
        onChanged: (value) { if (value != null) setState(() => category = value); }),
      const SizedBox(height: 12),
      DropdownButtonFormField<int>(value: rating,
        decoration: const InputDecoration(labelText: 'Comfort rating'),
        items: [1, 2, 3, 4, 5].map((value) => DropdownMenuItem(value: value,
          child: Text('$value / 5'))).toList(),
        onChanged: (value) { if (value != null) setState(() => rating = value); }),
    ])),
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
      FilledButton(onPressed: () {
        final name = controller.text.trim();
        if (name.isEmpty) { setState(() => error = 'Enter an item name.'); return; }
        Navigator.pop(context, WardrobeItem(name, category, rating));
      }, child: const Text('Save'))],
  );
}
