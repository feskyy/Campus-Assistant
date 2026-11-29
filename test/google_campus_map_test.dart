import 'package:campus_assistant/features/map/data/map_platform.dart';
import 'package:campus_assistant/features/map/presentation/google_campus_map.dart';
import 'package:campus_assistant/core/domain/campus_data.dart';
import 'package:campus_assistant/core/data/static_data.dart';
import 'package:campus_assistant/l10n/app_localizations_ru.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const geolocation = MethodChannel('flutter.baseflow.com/geolocator');

  testWidgets(
    'missing Android key leaves Google Maps platform view unmounted',
    (tester) async {
      const maps = MethodChannel('campus/maps');
      var checked = false;
      messenger.setMockMethodCallHandler(maps, (call) async {
        checked = true;
        expect(call.method, 'hasApiKey');
        return false;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(maps, null));
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: GoogleCampusMap(
              data: CampusData(
                buildings: StaticData.buildings,
                lessons: [],
                news: [],
                events: [],
                origin: CampusDataOrigin.bundledDemo,
              ),
              onBuildingDetails: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(GoogleMap), findsNothing);
      expect(checked, isTrue);
      expect(
        find.text(AppLocalizationsRu().mapGoogleUnavailable),
        findsOneWidget,
      );
    },
  );

  test(
    'denied permission requests access without reading coordinates',
    () async {
      final calls = <String>[];
      messenger.setMockMethodCallHandler(geolocation, (call) async {
        calls.add(call.method);
        return switch (call.method) {
          'isLocationServiceEnabled' => true,
          'checkPermission' => LocationPermission.denied.index,
          'requestPermission' => LocationPermission.deniedForever.index,
          _ => throw StateError('Unexpected call: ${call.method}'),
        };
      });
      addTearDown(() => messenger.setMockMethodCallHandler(geolocation, null));
      final result = await locateCampusUser();
      expect(result.failure, LocationFailure.denied);
      expect(result.position, isNull);
      expect(calls, [
        'isLocationServiceEnabled',
        'checkPermission',
        'requestPermission',
      ]);
    },
  );

  test('disabled location services return an unavailable result', () async {
    messenger.setMockMethodCallHandler(geolocation, (call) async {
      expect(call.method, 'isLocationServiceEnabled');
      return false;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(geolocation, null));
    final result = await locateCampusUser();
    expect(result.failure, LocationFailure.unavailable);
    expect(result.position, isNull);
  });

  test('granted permission returns the coordinates from the plugin', () async {
    messenger.setMockMethodCallHandler(geolocation, (call) async {
      return switch (call.method) {
        'isLocationServiceEnabled' => true,
        'checkPermission' => LocationPermission.whileInUse.index,
        'getCurrentPosition' => {'latitude': 51.12, 'longitude': 71.43},
        _ => throw StateError('Unexpected call: ${call.method}'),
      };
    });
    addTearDown(() => messenger.setMockMethodCallHandler(geolocation, null));
    final result = await locateCampusUser();
    expect(result.failure, isNull);
    expect(result.position?.latitude, 51.12);
    expect(result.position?.longitude, 71.43);
  });
}
