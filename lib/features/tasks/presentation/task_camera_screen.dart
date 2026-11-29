import 'dart:async';

import 'package:campus_assistant/l10n/ui_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/task_device.dart';

class TaskCameraScreen extends ConsumerStatefulWidget {
  const TaskCameraScreen({super.key});

  @override
  ConsumerState<TaskCameraScreen> createState() => _TaskCameraScreenState();
}

class _TaskCameraScreenState extends ConsumerState<TaskCameraScreen>
    with WidgetsBindingObserver {
  late final _device = ref.read(taskDeviceProvider);
  late final _battery = _device.batteryLevel();
  late final _level = _device.phoneIsLevel();
  TaskCameraSession? _camera;
  TaskCameraError? _error;
  bool _active = true;
  bool _opening = false;
  bool _taking = false;
  int _generation = 0;
  Future<void> _release = Future.value();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_device.supported) unawaited(_open());
  }

  Future<void> _open() async {
    if (_opening || !_active || _camera != null) return;
    _opening = true;
    final generation = _generation;
    try {
      await _release;
      if (!mounted || generation != _generation) return;
      final camera = await _device.openCamera();
      if (mounted && generation == _generation) {
        setState(() {
          _camera = camera;
          _error = null;
        });
      } else {
        await _close(camera);
      }
    } on TaskCameraException catch (error) {
      if (mounted && generation == _generation) {
        setState(() => _error = error.reason);
      }
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => _error = TaskCameraError.unavailable);
      }
    } finally {
      _opening = false;
      if (mounted && _active && generation != _generation) unawaited(_open());
    }
  }

  Future<void> _close(TaskCameraSession camera) async {
    try {
      await camera.close();
    } catch (_) {
      // A camera disconnected by the OS can already be closed.
    }
  }

  void _releaseCamera() {
    _generation++;
    final camera = _camera;
    _camera = null;
    if (camera != null) _release = _close(camera);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_device.supported) return;
    if (state == AppLifecycleState.resumed) {
      setState(() => _active = true);
      unawaited(_open());
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        (state == AppLifecycleState.inactive && _camera != null)) {
      setState(() {
        _active = false;
        _releaseCamera();
      });
    }
  }

  Future<void> _takePhoto() async {
    final camera = _camera;
    if (camera == null || _taking) return;
    setState(() => _taking = true);
    try {
      final bytes = await camera.capture();
      if (mounted && identical(camera, _camera)) Navigator.pop(context, bytes);
    } on TaskCameraException catch (error) {
      if (mounted && identical(camera, _camera)) {
        setState(() => _error = error.reason);
      }
    } catch (_) {
      if (mounted && identical(camera, _camera)) {
        setState(() => _error = TaskCameraError.unavailable);
      }
    } finally {
      if (mounted) setState(() => _taking = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _releaseCamera();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = strings(context);
    final camera = _camera;
    final error = switch (_error) {
      TaskCameraError.unsupported => l.taskDeviceUnsupported,
      TaskCameraError.denied => l.taskCameraDenied,
      TaskCameraError.unavailable => l.taskCameraUnavailable,
      TaskCameraError.tooLarge => l.taskCameraTooLarge,
      null => null,
    };
    return Scaffold(
      appBar: AppBar(title: Text(l.taskPhoto)),
      body: SafeArea(
        child: !_device.supported
            ? Center(child: Text(l.taskDeviceUnsupported))
            : Column(
                children: [
                  Expanded(
                    child: Center(
                      child: camera != null
                          ? camera.preview()
                          : error == null
                          ? const CircularProgressIndicator()
                          : Padding(
                              padding: const EdgeInsets.all(16),
                              child: Text(error, textAlign: TextAlign.center),
                            ),
                    ),
                  ),
                  if (camera != null && error != null) Text(error),
                  if (_active)
                    StreamBuilder<bool>(
                      stream: _level,
                      builder: (context, snapshot) =>
                          Text(switch (snapshot.data) {
                            true => l.taskDeviceLevel,
                            false => l.taskDeviceTilted,
                            null =>
                              snapshot.hasError ||
                                      snapshot.connectionState ==
                                          ConnectionState.done
                                  ? l.taskSensorUnavailable
                                  : l.taskSensorWaiting,
                          }),
                    ),
                  FutureBuilder<int?>(
                    future: _battery,
                    builder: (context, snapshot) =>
                        Text(switch (snapshot.data) {
                          final level? => '${l.taskBattery}: $level%',
                          null => l.taskBatteryUnavailable,
                        }),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: FilledButton.icon(
                      key: const ValueKey('task-take-photo'),
                      onPressed: camera == null || _taking ? null : _takePhoto,
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: Text(l.taskTakePhoto),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
