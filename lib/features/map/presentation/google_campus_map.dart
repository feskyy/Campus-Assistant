import 'package:campus_assistant/core/domain/campus_data.dart';
import 'package:campus_assistant/features/map/data/map_platform.dart';
import 'package:campus_assistant/features/map/domain/demo_map_positions.dart';
import 'package:campus_assistant/l10n/ui_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

final _campusCamera = CameraPosition(
  target: LatLng(almauPosition.$1, almauPosition.$2),
  zoom: almauZoom,
);

class GoogleCampusMap extends ConsumerStatefulWidget {
  const GoogleCampusMap({
    super.key,
    required this.data,
    required this.onBuildingDetails,
  });

  final CampusData data;
  final ValueChanged<String> onBuildingDetails;

  @override
  ConsumerState<GoogleCampusMap> createState() => _GoogleCampusMapState();
}

class _GoogleCampusMapState extends ConsumerState<GoogleCampusMap> {
  GoogleMapController? _controller;
  LatLng? _location;
  bool _locating = false;
  LocationFailure? _failure;

  Future<void> _moveCamera(CameraPosition position) async {
    try {
      await _controller?.animateCamera(
        CameraUpdate.newCameraPosition(position),
      );
    } catch (_) {
      // The platform view can be disposed while the camera command is pending.
    }
  }

  Future<void> _locate() async {
    setState(() {
      _locating = true;
      _failure = null;
    });
    final result = await ref.read(currentCampusLocationProvider)();
    if (!mounted) return;
    final position = result.position;
    final location = position == null
        ? null
        : LatLng(position.latitude, position.longitude);
    setState(() {
      _locating = false;
      _failure = result.failure;
      if (location != null) _location = location;
    });
    if (location != null) {
      await _moveCamera(CameraPosition(target: location, zoom: 16));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = strings(context);
    final availability = ref.watch(googleMapsAvailableProvider);
    final demo = hasDemoMapPositions(widget.data.origin);
    final mappedBuildings = widget.data.buildings
        .where((building) => demo && building.id == almauBuildingId)
        .toList();
    final location = _location;
    return Scaffold(
      appBar: AppBar(title: const Text('Google Maps')),
      body: SafeArea(
        child: availability.isLoading
            ? const Center(child: CircularProgressIndicator())
            : availability.asData?.value != true || mappedBuildings.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(l.mapGoogleUnavailable),
                ),
              )
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Text(l.mapAlmauLocation),
                  ),
                  Expanded(
                    child: GoogleMap(
                      initialCameraPosition: _campusCamera,
                      onMapCreated: (controller) => _controller = controller,
                      zoomControlsEnabled: false,
                      markers: {
                        for (final building in mappedBuildings)
                          Marker(
                            markerId: MarkerId(building.id),
                            position: LatLng(
                              almauPosition.$1,
                              almauPosition.$2,
                            ),
                            infoWindow: InfoWindow(
                              title: 'AlmaU',
                              snippet: l.mapAlmauLocation,
                            ),
                            consumeTapEvents: true,
                            onTap: () => widget.onBuildingDetails(building.id),
                          ),
                        if (location != null)
                          Marker(
                            markerId: const MarkerId('current-location'),
                            position: location,
                            infoWindow: InfoWindow(title: l.mapLocateMe),
                            icon: BitmapDescriptor.defaultMarkerWithHue(
                              BitmapDescriptor.hueAzure,
                            ),
                          ),
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        IconButton(
                          tooltip: l.mapCenterCampus,
                          onPressed: () => _moveCamera(_campusCamera),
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
                  ),
                  if (_failure case final failure?)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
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
