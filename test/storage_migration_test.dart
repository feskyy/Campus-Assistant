import 'dart:io';

import 'package:campus_assistant/core/data/campus_repository.dart';
import 'package:campus_assistant/core/data/local_store.dart';
import 'package:campus_assistant/core/domain/local_store.dart';
import 'package:hive_ce/hive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'legacy migration keeps distinct unowned favorites in both stores',
    () async {
      final store = MemoryLocalStore();
      await store.write('favorite_news_ids', ['hive-news']);
      await store.write('favorite_event_ids', ['hive-event']);
      SharedPreferences.setMockInitialValues({
        'favorite_news_ids': ['preferences-news'],
        'favorite_event_ids': ['preferences-event'],
      });
      final prefs = await SharedPreferences.getInstance();
      await migrateLegacyStorage(prefs, store);
      await migrateLegacyStorage(prefs, store);

      expect(store.read('favorite_news_ids'), ['hive-news']);
      expect(store.read('favorite_event_ids'), ['hive-event']);
      expect(prefs.getStringList('favorite_news_ids'), ['preferences-news']);
      expect(prefs.getStringList('favorite_event_ids'), ['preferences-event']);
    },
  );
  test(
    'Hive migration preserves data, removes old keys and is idempotent',
    () async {
      final directory = await Directory.systemTemp.createTemp('campus-hive-');
      Hive.init(directory.path);
      final box = await Hive.openBox<Object>('migration-test');
      final store = HiveLocalStore(box);
      const oldCache =
          '{"lessons":[],"news":[],"events":[],"_source":'
          '"Демонстрационные данные REST API — не данные университета",'
          '"_cachedAt":"2026-10-14T10:30:00Z"}';
      SharedPreferences.setMockInitialValues({
        'favorite_news_ids': ['n1'],
        'favorite_event_ids': ['e1'],
        'campus_cache_v1:test': oldCache,
        'theme_mode': 'dark',
      });
      final prefs = await SharedPreferences.getInstance();
      try {
        await migrateLegacyStorage(prefs, store);
        expect(store.read('favorite_news_ids'), ['n1']);
        expect(store.read('favorite_event_ids'), ['e1']);
        expect(store.read('campus_cache_v1:test'), oldCache);
        expect(prefs.getKeys(), {'theme_mode'});
        await store.write('favorite_news_ids', ['n2']);
        await migrateLegacyStorage(prefs, store);
        await box.close();
        final reopened = await Hive.openBox<Object>('migration-test');
        expect(reopened.get('favorite_news_ids'), ['n2']);
        final cached = CampusRepository(
          prefs: prefs,
          baseUrl: 'test',
          store: HiveLocalStore(reopened),
        ).cached()!;
        expect(cached.origin, CampusDataOrigin.cachedDemoApi);
        expect(cached.cachedAt, DateTime.utc(2026, 10, 14, 10, 30));
        await reopened.close();
      } finally {
        await Hive.close();
        await directory.delete(recursive: true);
      }
    },
  );
}
