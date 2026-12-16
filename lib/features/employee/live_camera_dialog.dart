import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

// ═══════════════════════════════════════════════════════════════════
//  LIVE CAMERA – shared by the whole app
//  • Web / desktop  → live camera preview inside the app (this dialog)
//  • Android / iOS  → phone's own camera app (ImagePicker camera)
// ═══════════════════════════════════════════════════════════════════

/// Where the user wants the photo to come from.
enum PhotoSource { camera, gallery }

bool get _isPhone =>
    !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

/// Live camera preview with a "Capture Live Photo" button.
/// [front] = start with the front (selfie) camera; the user can switch if the device has more cameras.
/// Returns the JPEG bytes, or null if the user closes it.
/// [hd] = higher resolution (good for documents); default is medium (small upload size).
Future<Uint8List?> showLiveCameraDialog(BuildContext context, {bool front = true, String title = 'Live Camera', bool hd = false}) {
  return showDialog<Uint8List>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _LiveCameraDialog(front: front, title: title, hd: hd),
  );
}

/// Opens the LIVE camera and returns the captured photo bytes (null = cancelled).
Future<Uint8List?> takeLivePhoto(
  BuildContext context, {
  bool front = true,
  String title = 'Live Camera',
  bool hd = false,
  double maxWidth = 1280,
  int imageQuality = 80,
}) async {
  if (_isPhone) {
    final x = await ImagePicker().pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: front ? CameraDevice.front : CameraDevice.rear,
      maxWidth: maxWidth,
      imageQuality: imageQuality,
    );
    return x == null ? null : await x.readAsBytes();
  }
  return showLiveCameraDialog(context, front: front, title: title, hd: hd);
}

/// Same as [takeLivePhoto] but returns an [XFile] (for screens that work with XFile / File).
Future<XFile?> takeLivePhotoXFile(
  BuildContext context, {
  bool front = true,
  String title = 'Live Camera',
  bool hd = false,
  double maxWidth = 1280,
  int imageQuality = 80,
}) async {
  if (_isPhone) {
    return ImagePicker().pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: front ? CameraDevice.front : CameraDevice.rear,
      maxWidth: maxWidth,
      imageQuality: imageQuality,
    );
  }
  final bytes = await showLiveCameraDialog(context, front: front, title: title, hd: hd);
  if (bytes == null) return null;
  final name = 'live_photo_${DateTime.now().millisecondsSinceEpoch}.jpg';
  return XFile.fromData(bytes, name: name, mimeType: 'image/jpeg', length: bytes.length);
}

/// Small bottom sheet: "Take Live Photo" / "Choose from Gallery".
Future<PhotoSource?> askPhotoSource(
  BuildContext context, {
  String title = 'Add Photo',
  String galleryLabel = 'Choose from Gallery',
}) {
  const maroon = Color(0xFF8B1A2B);
  return showModalBottomSheet<PhotoSource>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 14, 8, 12),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: maroon)),
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.photo_camera_rounded, color: maroon),
            title: const Text('Take Live Photo', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('Open camera and capture now'),
            onTap: () => Navigator.pop(ctx, PhotoSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_rounded, color: maroon),
            title: Text(galleryLabel, style: const TextStyle(fontWeight: FontWeight.w800)),
            onTap: () => Navigator.pop(ctx, PhotoSource.gallery),
          ),
        ]),
      ),
    ),
  );
}

class _LiveCameraDialog extends StatefulWidget {
  const _LiveCameraDialog({required this.front, required this.title, required this.hd});
  final bool front;
  final String title;
  final bool hd;

  @override
  State<_LiveCameraDialog> createState() => _LiveCameraDialogState();
}

class _LiveCameraDialogState extends State<_LiveCameraDialog> {
  static const _maroon = Color(0xFF8B1A2B);
  CameraController? _ctrl;
  List<CameraDescription> _cams = const [];
  int _index = 0;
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
      _cams = cams;
      final want = widget.front ? CameraLensDirection.front : CameraLensDirection.back;
      final i = cams.indexWhere((c) => c.lensDirection == want);
      await _open(i < 0 ? 0 : i);
    } on CameraException catch (e) {
      _showCameraError(e);
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not start the camera: $e');
    }
  }

  Future<void> _open(int index) async {
    final old = _ctrl;
    if (mounted) {
      setState(() {
        _ctrl = null;
        _error = '';
      });
    }
    await old?.dispose();
    try {
      final ctrl = CameraController(_cams[index], widget.hd ? ResolutionPreset.high : ResolutionPreset.medium, enableAudio: false);
      await ctrl.initialize();
      if (!mounted) {
        await ctrl.dispose();
        return;
      }
      setState(() {
        _index = index;
        _ctrl = ctrl;
      });
    } on CameraException catch (e) {
      _showCameraError(e);
    }
  }

  void _showCameraError(CameraException e) {
    if (!mounted) return;
    final code = e.code.toLowerCase();
    final denied = code.contains('denied') || code.contains('permission');
    setState(() => _error = denied
        ? 'Camera permission was denied. Please allow camera access in your browser (lock icon in the address bar) and try again.'
        : 'Could not start the camera (${e.description ?? e.code}).');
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
    final ready = c != null && c.value.isInitialized;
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
              Expanded(child: Text(widget.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: _maroon))),
              if (_cams.length > 1)
                IconButton(
                  tooltip: 'Switch camera',
                  onPressed: (_capturing || c == null) ? null : () => _open((_index + 1) % _cams.length),
                  icon: const Icon(Icons.cameraswitch_rounded, color: _maroon),
                ),
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded)),
            ]),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                color: const Color(0xFF34506A),
                height: 320,
                alignment: Alignment.center,
                child: _error.isNotEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(_error, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                      )
                    : !ready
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
                  backgroundColor: const Color(0xFF7A4A7E),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: (ready && !_capturing) ? _capture : null,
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
