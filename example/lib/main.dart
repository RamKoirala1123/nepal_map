import 'package:flutter/material.dart';
import 'package:nepal_map/nepal_map.dart';

void main() => runApp(const ExampleApp());

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'nepal_map example',
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.indigo),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const BusinessLocationsDemo(),
      const InteractiveSelectionDemo(),
      const CustomColorsDemo(),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('nepal_map examples')),
      body: pages[_tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.store), label: 'Locations'),
          NavigationDestination(icon: Icon(Icons.touch_app), label: 'Select'),
          NavigationDestination(icon: Icon(Icons.palette), label: 'Colors'),
        ],
      ),
    );
  }
}

/// USE CASE 1 — "We're present here": a business shows the districts it
/// operates in, with a pin dropped on each, and those districts highlighted.
class BusinessLocationsDemo extends StatefulWidget {
  const BusinessLocationsDemo({super.key});
  @override
  State<BusinessLocationsDemo> createState() => _BusinessLocationsDemoState();
}

class _BusinessLocationsDemoState extends State<BusinessLocationsDemo> {
  late final NepalMapController _controller;

  // Pretend "branch" data. In a real app this would come from your backend,
  // keyed by district id (district_1..district_77 until you supply real
  // names via applyNameOverrides).
  final _branches = const [
    ('district_1', 'Flagship Store'),
    ('district_15', 'Warehouse & Depot'),
    ('district_40', 'Regional Office'),
    ('district_60', 'Partner Outlet'),
  ];

  @override
  void initState() {
    super.initState();
    _controller = NepalMapController(
      level: MapLevel.district,
      multiSelect: true,
      initialSelection: _branches.map((b) => b.$1).toList(),
    )..setMarkers([
        for (final b in _branches)
          NepalMapMarker.onDistrict(
            b.$1,
            id: 'marker_${b.$1}',
            label: b.$2,
            color: Colors.deepOrange,
          ),
      ]);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.all(12),
          child: Text(
            'Districts where we operate are highlighted with a pin. '
            'Great for "store locator" / "where we are present" screens.',
            textAlign: TextAlign.center,
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: NepalMap(
              controller: _controller,
              showMarkers: true,
              enableSelection: false, // markers/highlight are data-driven
              onMarkerTap: (m) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('${m.label} — tap to view details')),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// USE CASE 2 — Tap a district to open a bottom sheet with information
/// about it (population, notes, whatever your app needs).
class InteractiveSelectionDemo extends StatefulWidget {
  const InteractiveSelectionDemo({super.key});
  @override
  State<InteractiveSelectionDemo> createState() =>
      _InteractiveSelectionDemoState();
}

class _InteractiveSelectionDemoState extends State<InteractiveSelectionDemo> {
  late final NepalMapController _controller;
  MapLevel _level = MapLevel.province;

  @override
  void initState() {
    super.initState();
    _controller = NepalMapController(level: _level);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openSheet(String id, MapLevel level) {
    final name = level == MapLevel.district
        ? _controller.district(id)?.name
        : _controller.province(id)?.name;
    showModalBottomSheet(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name ?? id, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            const Text('Plug in whatever info you want here: population, '
                'branch details, weather, a "view report" button, etc.'),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: SegmentedButton<MapLevel>(
            segments: const [
              ButtonSegment(value: MapLevel.province, label: Text('Provinces')),
              ButtonSegment(value: MapLevel.district, label: Text('Districts')),
            ],
            selected: {_level},
            onSelectionChanged: (s) => setState(() {
              _level = s.first;
              _controller.level = _level;
              _controller.clearSelection();
            }),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: NepalMap(
              controller: _controller,
              onTap: _openSheet,
              showHoverTooltip: true,
            ),
          ),
        ),
      ],
    );
  }
}

/// USE CASE 3 — Full color customization: swap the palette, or color
/// individual regions programmatically (e.g. a choropleth of sales data).
class CustomColorsDemo extends StatefulWidget {
  const CustomColorsDemo({super.key});
  @override
  State<CustomColorsDemo> createState() => _CustomColorsDemoState();
}

class _CustomColorsDemoState extends State<CustomColorsDemo> {
  late final NepalMapController _controller;
  bool _dark = false;

  @override
  void initState() {
    super.initState();
    _controller = NepalMapController(level: MapLevel.province)
      ..setRegionColor('bagmati', Colors.teal)
      ..setRegionColor('koshi', Colors.amber.shade700);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = _dark
        ? const NepalMapStyle(
            defaultFillColor: Color(0xFF2A2E37),
            hoverFillColor: Color(0xFF3A3F4B),
            selectedFillColor: Color(0xFF7C9CFF),
            borderColor: Color(0xFF565C6B),
            labelTextStyle: TextStyle(color: Colors.white, fontSize: 11),
          )
        : const NepalMapStyle();

    return Column(
      children: [
        SwitchListTile(
          title: const Text('Dark palette'),
          value: _dark,
          onChanged: (v) => setState(() => _dark = v),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: NepalMap(
              controller: _controller,
              style: style,
              showLabels: true,
            ),
          ),
        ),
      ],
    );
  }
}
