import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lisco_scanner/app/router.dart';
import 'package:lisco_scanner/features/scan/providers/scan_provider.dart';
import 'package:lisco_scanner/features/scan/widgets/camera_overlay_widget.dart';
import 'package:lisco_scanner/shared/widgets/primary_button.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:uuid/uuid.dart';

class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key});

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  CameraController? _controller;
  bool _initializing = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _initCamera() async {
    setState(() {
      _initializing = true;
      _error = null;
    });

    final status = await Permission.camera.request();
    if (!status.isGranted) {
      setState(() {
        _initializing = false;
        _error = 'Camera permission is required to scan cards.';
      });
      return;
    }

    try {
      final cameras = await availableCameras();
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        back,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );
      await controller.initialize();

      if (!mounted) return;
      setState(() {
        _controller?.dispose();
        _controller = controller;
        _initializing = false;
      });
    } catch (e) {
      setState(() {
        _initializing = false;
        _error = 'Failed to initialize camera: $e';
      });
    }
  }

  Future<File> _persistCapture(XFile file, {required String tag}) async {
    final dir = await getApplicationDocumentsDirectory();
    final id = const Uuid().v4();
    final target = File('${dir.path}/card_${tag}_$id.jpg');
    return File(file.path).copy(target.path);
  }

  Future<void> _capture() async {
    final camera = _controller;
    if (camera == null || !camera.value.isInitialized) return;

    try {
      final shot = await camera.takePicture();
      final scan = ref.read(scanProvider);
      final next = scan.step;

      final copied = await _persistCapture(
        shot,
        tag: next == ScanStep.back ? 'back' : 'front',
      );

      final scanCtrl = ref.read(scanProvider.notifier);
      if (next == ScanStep.back) {
        scanCtrl.setBack(copied);
      } else {
        scanCtrl.setFront(copied);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Capture failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scan = ref.watch(scanProvider);

    if (_initializing) {
      return const Scaffold(
        body: SafeArea(child: Center(child: CircularProgressIndicator())),
      );
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Scan')),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(_error!, style: Theme.of(context).textTheme.bodyLarge),
                const SizedBox(height: 16),
                PrimaryButton(label: 'Try again', onPressed: _initCamera),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => context.push(AppRoutes.settings),
                  child: const Text('Settings'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (scan.step == ScanStep.backPrompt) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Scan'),
          actions: [
            IconButton(
              onPressed: () => context.push(AppRoutes.settings),
              icon: const Icon(Icons.settings),
            ),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Front captured.', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                if (scan.frontImage != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.file(scan.frontImage!, fit: BoxFit.cover, height: 180),
                  ),
                const SizedBox(height: 16),
                Text(
                  'Scan back side?',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const Spacer(),
                PrimaryButton(
                  label: 'Yes, scan back',
                  onPressed: () => ref.read(scanProvider.notifier).startBackCapture(),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () {
                    ref.read(scanProvider.notifier).skipBack();
                    context.push(AppRoutes.review);
                  },
                  child: const Text('Skip'),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => ref.read(scanProvider.notifier).retakeFront(),
                  child: const Text('Retake front'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (scan.step == ScanStep.done) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.push(AppRoutes.review);
      });
    }

    final camera = _controller;
    return Scaffold(
      appBar: AppBar(
        title: Text(scan.step == ScanStep.back ? 'Scan back' : 'Scan front'),
        actions: [
          IconButton(
            onPressed: () => context.push(AppRoutes.settings),
            icon: const Icon(Icons.settings),
          ),
        ],
      ),
      body: SafeArea(
        child: Stack(
          children: [
            if (camera != null && camera.value.isInitialized)
              Positioned.fill(child: CameraPreview(camera)),
            const Positioned.fill(child: CameraOverlayWidget()),
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: scan.step == ScanStep.back
                          ? () => ref.read(scanProvider.notifier).retakeFront()
                          : null,
                      icon: const Icon(Icons.restart_alt),
                      label: const Text('Restart'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 64,
                    height: 64,
                    child: FloatingActionButton(
                      onPressed: _capture,
                      child: const Icon(Icons.camera_alt),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

