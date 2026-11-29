import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../domain/personal_task.dart';

enum TaskCameraError { unsupported, unavailable, denied, tooLarge }

class TaskCameraException implements Exception {
  const TaskCameraException(this.reason);
  final TaskCameraError reason;
}

abstract interface class TaskCameraSession {
  Widget preview();
  Future<Uint8List> capture();
  Future<void> close();
}

final taskDeviceProvider = Provider<TaskDevice>((ref) => TaskDevice());

class TaskDevice {
  bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<int?> batteryLevel() async {
    if (!supported) return null;
    try {
      final level = await const MethodChannel('campus/device')
          .invokeMethod<int>('batteryLevel')
          .timeout(const Duration(seconds: 3));
      return level != null && level >= 0 && level <= 100 ? level : null;
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    } on TimeoutException {
      return null;
    }
  }

  Stream<bool> phoneIsLevel() {
    if (!supported) return const Stream.empty();
    return accelerometerEventStream(samplingPeriod: SensorInterval.uiInterval)
        .timeout(const Duration(seconds: 3))
        .map((event) {
          final tilt = math.atan2(
            math.sqrt(event.x * event.x + event.y * event.y),
            event.z.abs(),
          );
          return event.z.abs() > 1 && tilt <= math.pi / 18;
        })
        .distinct();
  }

  Future<TaskCameraSession> openCamera() async {
    if (!supported) {
      throw const TaskCameraException(TaskCameraError.unsupported);
    }
    CameraController? controller;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw const TaskCameraException(TaskCameraError.unavailable);
      }
      final camera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      controller = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();
      return _PluginTaskCamera(controller);
    } on CameraException catch (error) {
      await controller?.dispose();
      throw TaskCameraException(
        error.code.startsWith('CameraAccess')
            ? TaskCameraError.denied
            : TaskCameraError.unavailable,
      );
    } catch (_) {
      await controller?.dispose();
      rethrow;
    }
  }
}

class _PluginTaskCamera implements TaskCameraSession {
  _PluginTaskCamera(this.controller);
  final CameraController controller;

  @override
  Widget preview() => CameraPreview(controller);

  @override
  Future<Uint8List> capture() async {
    final photo = await controller.takePicture();
    try {
      if (await photo.length() > maxTaskPhotoBytes) {
        throw const TaskCameraException(TaskCameraError.tooLarge);
      }
      return await photo.readAsBytes();
    } finally {
      try {
        await File(photo.path).delete();
      } on FileSystemException {
        // The camera writes to the platform's temporary cache.
      }
    }
  }

  @override
  Future<void> close() => controller.dispose();
}
