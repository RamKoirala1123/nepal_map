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
      const SearchAndHeatmapDemo(),
      const CustomColorsDemo(),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('nepal_map examples')),
      body: pages[_tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.store), label: 'Coverage'),
          NavigationDestination(icon: Icon(Icons.touch_app), label: 'Select'),
          NavigationDestination(icon: Icon(Icons.search), label: 'Search'),
          NavigationDestination(icon: Icon(Icons.palette), label: 'Colors'),
        ],
      ),
    );
  }
}

class BusinessLocationsDemo extends StatefulWidget {
  const BusinessLocationsDemo({super.key});
  @override
  State<BusinessLocationsDemo> createState() => _BusinessLocationsDemoState();
}

class _BusinessLocationsDemoState extends State<BusinessLocationsDemo> {
  late final NepalMapController _controller;

  final _branches = const [
    ('district_24', 'Kathmandu HQ'),
    ('district_22', 'Lalitpur Branch'),
    ('district_34', 'Chitwan Hub'),
    ('district_52', 'Rupandehi Office'),
  ];

  @override
  void initState() {
    super.initState();
    _controller = NepalMapController(
      level: MapLevel.district,
      selectionMode: SelectionMode.multiple,
    )..highlightCoverage(
        _branches.map((b) => b.$1),
        color: const Color(0xFF34D399),
      )
      ..setMarkers([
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
            'Highlight districts where you operate — banks, delivery, ISPs, NGOs.',
            textAlign: TextAlign.center,
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: NepalMap(
              controller: _controller,
              enableSelection: false,
              onMarkerTap: (m) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('${m.label}')),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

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
    final meta = _controller.metadata(id);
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
            if (meta != null) ...[
              const SizedBox(height: 8),
              Text('Population: ${meta.population.toStringAsFixed(0)}'),
              Text('Area: ${meta.areaKm2.toStringAsFixed(0)} km²'),
              Text('Province: ${meta.provinceId}'),
            ],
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
            ),
          ),
        ),
      ],
    );
  }
}

class SearchAndHeatmapDemo extends StatefulWidget {
  const SearchAndHeatmapDemo({super.key});
  @override
  State<SearchAndHeatmapDemo> createState() => _SearchAndHeatmapDemoState();
}

class _SearchAndHeatmapDemoState extends State<SearchAndHeatmapDemo> {
  late final NepalMapController _controller;
  final _search = TextEditingController();
  bool _heatmap = true;

  @override
  void initState() {
    super.initState();
    _controller = NepalMapController(level: MapLevel.district);
    _applyHeatmap();
  }

  void _applyHeatmap() {
    _controller.applyHeatmap({
      for (final m in kNepalDistrictMetadata)
        m.id: m.population.toDouble(),
    }, low: const Color(0xFFEFF6FF), high: const Color(0xFF1E40AF));
  }

  @override
  void dispose() {
    _search.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: SearchBar(
            controller: _search,
            hintText: 'Search district (e.g. Kathmandu, Jhapa)',
            onSubmitted: (q) {
              final results = _controller.searchDistricts(q, limit: 1);
              if (results.isEmpty) return;
              _controller.focusOn(results.first.id);
            },
            trailing: [
              IconButton(
                icon: const Icon(Icons.search),
                onPressed: () {
                  final results =
                      _controller.searchDistricts(_search.text, limit: 1);
                  if (results.isNotEmpty) {
                    _controller.focusOn(results.first.id);
                  }
                },
              ),
            ],
          ),
        ),
        SwitchListTile(
          title: const Text('Population heatmap'),
          value: _heatmap,
          onChanged: (v) => setState(() {
            _heatmap = v;
            if (v) {
              _applyHeatmap();
            } else {
              _controller.clearAllRegionColors();
            }
          }),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: NepalMap(controller: _controller, enableSelection: false),
          ),
        ),
      ],
    );
  }
}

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
