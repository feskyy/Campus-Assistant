import 'dart:async';

import 'package:campus_assistant/core/di/external_links.dart';
import 'package:campus_assistant/core/domain/campus_data.dart';
import 'package:campus_assistant/core/theme/campus_tokens.dart';
import 'package:campus_assistant/features/map/data/map_platform.dart';
import 'package:campus_assistant/features/map/domain/demo_map_positions.dart';
import 'package:campus_assistant/l10n/ui_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

final _campusCenter = LatLng(almauPosition.$1, almauPosition.$2);

class OsmCampusMap extends ConsumerStatefulWidget {
  const OsmCampusMap({
    super.key,
    required this.data,
    required this.onBuildingDetails,
    required this.onOfflinePlan,
    this.onGoogleMap,
    this.tileProvider,
  });

  final CampusData data;
  final ValueChanged<String> onBuildingDetails;
  final VoidCallback onOfflinePlan;
  final VoidCallback? onGoogleMap;
  final TileProvider? tileProvider;

  @override
  ConsumerState<OsmCampusMap> createState() => _OsmCampusMapState();
}

class _OsmCampusMapState extends ConsumerState<OsmCampusMap> {
  final _controller = MapController();
  late final _tiles = TileLayer(
    urlTemplate: const String.fromEnvironment(
      'CAMPUS_TILE_URL',
      defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    ),
    userAgentPackageName: 'io.github.feskyy.campus_assistant',
    panBuffer: 0,
    tileProvider: widget.tileProvider,
    errorTileCallback: _showTileError,
    evictErrorTileStrategy: EvictErrorTileStrategy.notVisible,
  );
  LatLng? _location;
  LocationFailure? _locationFailure;
  bool _locating = false;
  bool _tileFailed = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _locate() async {
    setState(() {
      _locating = true;
      _locationFailure = null;
    });
    final result = await ref.read(currentCampusLocationProvider)();
    if (!mounted) return;
    final position = result.position;
    final location = position == null
        ? null
        : LatLng(position.latitude, position.longitude);
    setState(() {
      _locating = false;
      _locationFailure = result.failure;
      if (location != null) _location = location;
    });
    if (location != null) _controller.move(location, 16);
  }

  void _showTileError(TileImage tile, Object error, StackTrace? stack) {
    if (_tileFailed) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_tileFailed) setState(() => _tileFailed = true);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  Widget build(BuildContext context) {
    final l = strings(context);
    final t = CampusTokens.of(context);
    final hasPositions = hasDemoMapPositions(widget.data.origin);
    final buildings = widget.data.buildings
        .where((building) => hasPositions && building.id == almauBuildingId)
        .toList();
    final location = _location;

    return Scaffold(
      appBar: AppBar(
        title: const Text('OpenStreetMap'),
        actions: [
          if (widget.onGoogleMap != null)
            IconButton(
              onPressed: widget.onGoogleMap,
              tooltip: l.mapOpenGoogle,
              icon: const Icon(Icons.public),
            ),
          IconButton(
            onPressed: widget.onOfflinePlan,
            tooltip: l.mapCampus,
            icon: const Icon(Icons.layers_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: buildings.isEmpty
            ? Center(
                child: TextButton(
                  onPressed: widget.onOfflinePlan,
                  child: Text(l.mapCampus),
                ),
              )
            : Column(
                children: [
                  Padding(
                    padding: EdgeInsets.all(t.space8),
                    child: Text(l.mapAlmauLocation),
                  ),
                  Expanded(
                    child: FlutterMap(
                      mapController: _controller,
                      options: MapOptions(
                        initialCenter: _campusCenter,
                        initialZoom: almauZoom,
                        minZoom: 2,
                        maxZoom: 19,
                        interactionOptions: const InteractionOptions(
                          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                        ),
                      ),
                      children: [
                        _tiles,
                        MarkerLayer(
                          markers: [
                            for (final building in buildings)
                              Marker(
                                point: LatLng(
                                  almauPosition.$1,
                                  almauPosition.$2,
                                ),
                                width: 48,
                                height: 48,
                                child: IconButton(
                                  onPressed: () =>
                                      widget.onBuildingDetails(building.id),
                                  tooltip: 'AlmaU',
                                  icon: const Icon(Icons.location_on),
                                  color: t.accent,
                                ),
                              ),
                            if (location != null)
                              Marker(
                                point: location,
                                child: Tooltip(
                                  message: l.mapLocateMe,
                                  child: Icon(
                                    Icons.my_location,
                                    color: t.accent,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => unawaited(
                      ref
                          .read(externalLinksProvider)
                          .open(
                            Uri.https('www.openstreetmap.org', '/copyright'),
                          ),
                    ),
                    child: const Text('© OpenStreetMap contributors'),
                  ),
                  if (_tileFailed)
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: t.space8),
                      child: TextButton(
                        onPressed: widget.onOfflinePlan,
                        child: Text(
                          l.mapTilesFailed,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  Wrap(
                    alignment: WrapAlignment.center,
                    children: [
                      IconButton(
                        onPressed: () =>
                            _controller.move(_campusCenter, almauZoom),
                        tooltip: l.mapCenterCampus,
                        icon: const Icon(Icons.center_focus_strong),
                      ),
                      TextButton.icon(
                        onPressed: _locating ? null : _locate,
                        icon: _locating
                            ? const SizedBox.square(
                                dimension: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.my_location),
                        label: Text(l.mapLocateMe),
                      ),
                    ],
                  ),
                  if (_locationFailure case final failure?)
                    Padding(
                      padding: EdgeInsets.all(t.space8),
                      child: Text(
                        failure == LocationFailure.denied
                            ? l.mapLocationDenied
                            : l.mapLocationUnavailable,
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
