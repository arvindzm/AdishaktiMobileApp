import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';

/// Live front-camera preview with a "Capture Live Photo" button.
/// Used on Web / desktop, where the system camera app is not available.
/// Returns the JPEG bytes, or null if the user closes it.
Future<Uint8List?> showLiveCameraDialog(BuildContext context) {
  return showDialog<Uint8List>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _LiveCameraDialog(),
  );
}

class _LiveCameraDialog extends StatefulWidget {
  const _LiveCameraDialog();

  @override
  State<_LiveCameraDialog> createState() => _LiveCameraDialogState();
}

class _LiveCameraDialogState extends State<_LiveCameraDialog> {
  static const _maroon = Color(0xFF7A1F2B);
  CameraController? _ctrl;
  String _error = '';
  bool _capturing = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      final cams = await availableCameras();
      if (cams.isEmpty) {
        setState(() => _error = 'No camera was found on this device.');
        return;
      }
      final cam = cams.firstWhere((c) => c.lensDirection == CameraLensDirection.front, orElse: () => cams.first);
      final ctrl = CameraController(cam, ResolutionPreset.medium, enableAudio: false);
      await ctrl.initialize();
      if (!mounted) {
        await ctrl.dispose();
        return;
      }
      setState(() => _ctrl = ctrl);
    } on CameraException catch (e) {
      final denied = e.code.toLowerCase().contains('denied') || e.code.toLowerCase().contains('permission');
      setState(() => _error = denied
          ? 'Camera permission was denied. Please allow camera access in your browser (lock icon in the address bar) and try again.'
          : 'Could not start the camera (${e.description ?? e.code}).');
    } catch (e) {
      setState(() => _error = 'Could not start the camera: $e');
    }
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    super.dispose();
  }

  Future<void> _capture() async {
    final c = _ctrl;
    if (c == null || _capturing) return;
    setState(() => _capturing = true);
    try {
      final shot = await c.takePicture();
      final bytes = await shot.readAsBytes();
      if (mounted) Navigator.pop(context, bytes);
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not capture the photo: $e');
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _ctrl;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              const Icon(Icons.photo_camera_front_rounded, color: _maroon),
              const SizedBox(width: 8),
              const Expanded(child: Text('Front Camera', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: _maroon))),
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded)),
            ]),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                color: const Color(0xFF1E3A8A),
                height: 320,
                alignment: Alignment.center,
                child: _error.isNotEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(_error, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                      )
                    : (c == null || !c.value.isInitialized)
                        ? const Column(mainAxisSize: MainAxisSize.min, children: [
                            CircularProgressIndicator(color: Colors.white),
                            SizedBox(height: 12),
                            Text('Starting camera…', style: TextStyle(color: Colors.white)),
                          ])
                        : AspectRatio(aspectRatio: c.value.aspectRatio, child: CameraPreview(c)),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFDB2777),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: (c != null && c.value.isInitialized && !_capturing) ? _capture : null,
                icon: _capturing
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.camera_alt_rounded),
                label: const Text('Capture Live Photo', style: TextStyle(fontWeight: FontWeight.w900)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
