import 'package:campus_assistant/core/domain/campus_data.dart';

// Verified AlmaU location mapped to the main building in the demo catalog.
const almauBuildingId = 'main';
const almauAddress = 'г. Алматы, ул. Розыбакиева, 227';
const almauPosition = (43.206195, 76.893111);
const almauZoom = 15.5;

String? verifiedCampusAddress(CampusDataOrigin origin, String? buildingId) =>
    hasDemoMapPositions(origin) && buildingId == almauBuildingId
    ? almauAddress
    : null;

bool hasDemoMapPositions(CampusDataOrigin origin) => switch (origin) {
  CampusDataOrigin.bundledDemo ||
  CampusDataOrigin.demoApi ||
  CampusDataOrigin.cachedDemoApi => true,
  _ => false,
};
