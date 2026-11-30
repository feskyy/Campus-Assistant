import 'package:campus_assistant/core/data/static_data.dart';
import 'package:campus_assistant/core/domain/campus_data.dart';
import 'package:campus_assistant/features/map/data/map_platform.dart';
import 'package:campus_assistant/features/map/presentation/osm_campus_map.dart';
import 'package:campus_assistant/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _OfflineTiles extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      const NetworkImage('https://offline.invalid/tile.png');
}

void main() {
  testWidgets(
    'offline tiles keep attribution, markers and the plan available',
    (tester) async {
      var openedPlan = false;
      String? building;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentCampusLocationProvider.overrideWithValue(
              () async => (position: null, failure: LocationFailure.denied),
            ),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: OsmCampusMap(
              data: CampusData(
                origin: CampusDataOrigin.bundledDemo,
                lessons: [],
                news: [],
                events: [],
                buildings: StaticData.buildings,
              ),
              tileProvider: _OfflineTiles(),
              onBuildingDetails: (id) => building = id,
              onOfflinePlan: () => openedPlan = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
      final center = tester
          .widget<FlutterMap>(find.byType(FlutterMap))
          .mapController!;
      final initial = center.camera.center;
      expect(initial.latitude, 43.206195);
      expect(initial.longitude, 76.893111);
      expect(
        tester.widget<MarkerLayer>(find.byType(MarkerLayer)).markers,
        hasLength(1),
      );
      await tester.drag(find.byType(FlutterMap), const Offset(45, 0));
      await tester.pumpAndSettle();
      expect(center.camera.center, isNot(initial));
      final l = AppLocalizations.of(tester.element(find.byType(OsmCampusMap)))!;
      await tester.tap(find.byTooltip(l.mapCenterCampus));
      await tester.pumpAndSettle();
      expect(center.camera.center, initial);

      await tester.tap(find.byTooltip('AlmaU'));
      expect(building, 'main');
      await tester.tap(find.text(l.mapLocateMe));
      await tester.pumpAndSettle();
      expect(find.text(l.mapLocationDenied), findsOneWidget);

      final error = find.widgetWithText(TextButton, l.mapTilesFailed);
      expect(error, findsOneWidget);
      await tester.tap(error);
      expect(openedPlan, isTrue);
      expect(tester.takeException(), isNull);
    },
  );
}
