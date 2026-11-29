import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import 'google_maps_loader_stub.dart'
    if (dart.library.js_interop) 'google_maps_loader_web.dart';

final googleMapsAvailableProvider = FutureProvider.autoDispose<bool>((
  ref,
) async {
  try {
    if (kIsWeb) {
      const key = String.fromEnvironment('GOOGLE_MAPS_API_KEY');
      return key.trim().isNotEmpty && await loadBrowserGoogleMaps(key.trim());
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return await const MethodChannel('campus/maps')
              .invokeMethod<bool>('hasApiKey') ??
          false;
    }
  } catch (_) {
    return false;
  }
  return false;
});

enum LocationFailure { denied, unavailable }

typedef LocationResult = ({Position? position, LocationFailure? failure});

final currentCampusLocationProvider =
    Provider<Future<LocationResult> Function()>((ref) => locateCampusUser);

Future<LocationResult> locateCampusUser() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return (position: null, failure: LocationFailure.unavailable);
    }
    // In a browser getCurrentPosition triggers the site's permission prompt.
    if (!kIsWeb) {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return (position: null, failure: LocationFailure.denied);
      }
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        timeLimit: Duration(seconds: 15),
      ),
    );
    return (position: position, failure: null);
  } on PermissionDeniedException {
    return (position: null, failure: LocationFailure.denied);
  } catch (_) {
    return (position: null, failure: LocationFailure.unavailable);
  }
}
