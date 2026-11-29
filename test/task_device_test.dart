import 'dart:async';
import 'dart:convert';

import 'package:campus_assistant/core/di/task_providers.dart';
import 'package:campus_assistant/core/domain/local_store.dart';
import 'package:campus_assistant/core/theme/app_theme.dart';
import 'package:campus_assistant/features/tasks/data/local_task_repository.dart';
import 'package:campus_assistant/features/tasks/data/task_device.dart';
import 'package:campus_assistant/features/tasks/domain/personal_task.dart';
import 'package:campus_assistant/features/tasks/presentation/task_camera_screen.dart';
import 'package:campus_assistant/features/tasks/presentation/tasks_section.dart';
import 'package:campus_assistant/l10n/app_localizations.dart';
import 'package:campus_assistant/l10n/app_localizations_en.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const png =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aB7sAAAAASUVORK5CYII=';

class FakeDevice extends TaskDevice {
  FakeDevice({this.supported = true, this.failure}) {
    levels = StreamController<bool>.broadcast(
      sync: true,
      onCancel: () => sensorStopped++,
    );
  }

  @override
  final bool supported;
  final TaskCameraError? failure;
  int sensorStopped = 0;
  final session = FakeTaskCamera();
  late final StreamController<bool> levels;

  @override
  Future<int?> batteryLevel() async => 72;

  @override
  Stream<bool> phoneIsLevel() => levels.stream;

  @override
  Future<TaskCameraSession> openCamera() async {
    if (failure case final reason?) throw TaskCameraException(reason);
    return session;
  }
}

class FakeTaskCamera implements TaskCameraSession {
  int closed = 0;

  @override
  Future<Uint8List> capture() async => base64Decode(png);

  @override
  Future<void> close() async => closed++;

  @override
  Widget preview() => const Text('Camera preview');
}

Widget host(Widget child) => MaterialApp(
  theme: AppTheme.light,
  locale: const Locale('en'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: child,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final l = AppLocalizationsEn();

  test('Android battery uses the real Dart MethodChannel contract', () async {
    const channel = MethodChannel('campus/device');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'batteryLevel');
      return 72;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    expect(await TaskDevice().batteryLevel(), 72);

    messenger.setMockMethodCallHandler(channel, (_) async => 101);
    expect(await TaskDevice().batteryLevel(), isNull);
  });

  test('task snapshots without photo continue to decode', () {
    final task = PersonalTask.fromJson({
      'id': 'before',
      'title': 'Old task',
      'notes': '',
      'completed': false,
    });
    expect(task.photoBase64, isNull);
    expect(task.toJson(), isNot(contains('photoBase64')));
    expect(
      () => PersonalTask.fromJson({...task.toJson(), 'photoBase64': '!'}),
      throwsFormatException,
    );
  });

  testWidgets('camera attaches photo and save remains scoped to task owner', (
    tester,
  ) async {
    final store = MemoryLocalStore();
    final a = LocalTaskRepository(store: store, owner: 'user:a');
    final b = LocalTaskRepository(store: store, owner: 'user:b');
    final device = FakeDevice();
    addTearDown(device.levels.close);
    final container = ProviderContainer(
      overrides: [
        taskDeviceProvider.overrideWithValue(device),
        tasksOwnerProvider.overrideWithValue('user:a'),
        taskRepositoryProvider.overrideWithValue(a),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: host(
          Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => editPersonalTask(context),
                child: const Text('Edit'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('task-title-input')),
      'Photo task',
    );
    await tester.tap(find.byKey(const ValueKey('task-open-camera')));
    await tester.pumpAndSettle();
    expect(find.text('Camera preview'), findsOneWidget);
    expect(find.text('${l.taskBattery}: 72%'), findsOneWidget);
    expect(device.levels.hasListener, isTrue);
    device.levels.add(true);
    await tester.pump();
    expect(find.text(l.taskDeviceLevel), findsOneWidget);
    device.levels.add(false);
    await tester.pump();
    expect(find.text(l.taskDeviceTilted), findsOneWidget);
    device.levels.addError(StateError('no accelerometer'));
    await tester.pump();
    expect(find.text(l.taskSensorUnavailable), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('task-take-photo')));
    await tester.pumpAndSettle();
    expect(device.session.closed, 1);
    expect(device.sensorStopped, 1);
    expect(find.byKey(const ValueKey('task-photo-preview')), findsOneWidget);
    final save = find.byKey(const ValueKey('task-save-button'));
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(a.read().single.photoBase64, png);
    expect(b.read(), isEmpty);
  });

  for (final failure in [
    TaskCameraError.denied,
    TaskCameraError.unavailable,
    TaskCameraError.unsupported,
  ]) {
    testWidgets('camera reports $failure without enabling capture', (
      tester,
    ) async {
      final device = FakeDevice(
        supported: failure != TaskCameraError.unsupported,
        failure: failure,
      );
      addTearDown(device.levels.close);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [taskDeviceProvider.overrideWithValue(device)],
          child: host(const TaskCameraScreen()),
        ),
      );
      await tester.pumpAndSettle();
      final message = switch (failure) {
        TaskCameraError.denied => l.taskCameraDenied,
        TaskCameraError.unavailable => l.taskCameraUnavailable,
        _ => l.taskDeviceUnsupported,
      };
      expect(find.text(message), findsOneWidget);
      final capture = find.byKey(const ValueKey('task-take-photo'));
      if (device.supported) {
        expect(tester.widget<FilledButton>(capture).onPressed, isNull);
      } else {
        expect(capture, findsNothing);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
