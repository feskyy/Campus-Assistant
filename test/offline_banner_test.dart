import 'package:campus_assistant/core/domain/campus_data.dart';
import 'package:campus_assistant/l10n/app_localizations.dart';
import 'package:campus_assistant/shared/widgets/data_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (locale, sources) in [
    (
      'ru',
      [
        (
          'Демо-данные · учебный пример',
          'Локальные демонстрационные данные — не данные университета',
        ),
        (
          'Демо-данные · учебный пример',
          'Демонстрационные данные REST API — не данные университета',
        ),
        ('Данные API', 'Данные API'),
        (
          'Демо-данные · сохранены на устройстве',
          'Сохранённые демонстрационные данные REST API — не данные университета',
        ),
        ('Сохранённые данные API', 'Сохранённые данные API'),
      ],
    ),
    (
      'en',
      [
        (
          'Demo data · sample content',
          'Bundled demo data · not university data',
        ),
        (
          'Demo data · sample content',
          'Demo data from the REST API · not university data',
        ),
        ('API data', 'API data'),
        (
          'Demo data · saved on this device',
          'Cached demo data from the REST API · not university data',
        ),
        ('Cached API data', 'Cached API data'),
      ],
    ),
  ]) {
    testWidgets('source labels and details for all origins in $locale', (
      tester,
    ) async {
      for (final (origin, (label, description))
          in CampusDataOrigin.values.indexed.map(
            (entry) => (entry.$2, sources[entry.$1]),
          )) {
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(locale),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SourceNotice(
                data: CampusData(
                  lessons: [],
                  news: [],
                  events: [],
                  origin: origin,
                  cachedAt: DateTime(2026, 10, 14, 10, 30),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(label), findsOneWidget);
        expect(
          find.textContaining(
            locale == 'ru'
                ? 'Сохранённые данные от 2026-10-14'
                : 'Cached data from 2026-10-14',
          ),
          origin.isCached ? findsOneWidget : findsNothing,
        );
        expect(
          find.textContaining(
            locale == 'ru' ? 'Обновление не удалось' : 'Could not refresh',
          ),
          findsNothing,
        );
        expect(
          find.textContaining(locale == 'ru' ? 'Нет сети' : 'Offline ·'),
          findsNothing,
        );
        await tester.tap(find.byIcon(Icons.more_horiz));
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text(description),
          ),
          findsOneWidget,
        );
        await tester.tap(find.text(locale == 'ru' ? 'Понятно' : 'OK'));
        await tester.pumpAndSettle();
      }
    });
  }

  testWidgets('cached data banner contains saved date', (tester) async {
    final data = CampusData(
      lessons: [],
      news: [],
      events: [],
      origin: CampusDataOrigin.cachedApi,
      refreshFailed: true,
      cachedAt: DateTime(2026, 10, 14, 10, 30),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ru'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SourceNotice(data: data)),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Нет сети · данные от 2026-10-14'),
      findsOneWidget,
    );
    expect(
      find.text('Обновление не удалось. Показан сохранённый кэш.'),
      findsOneWidget,
    );
  });
}
