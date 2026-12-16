import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../employee/live_camera_dialog.dart';

class KycDocumentUploadCard extends StatelessWidget {
  const KycDocumentUploadCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.status,
    required this.icon,
    this.selectedFile,
    this.networkUrl,
    required this.onFileSelected,
  });

  final String title;
  final String subtitle;
  final String status;
  final IconData icon;
  final File? selectedFile;
  final String? networkUrl;
  final ValueChanged<File?> onFileSelected;

  Color _getStatusColor() {
    final cleanStatus = status.trim().toLowerCase();
    if (cleanStatus.contains('approved') || cleanStatus.contains('verified')) {
      return const Color(0xFF2F7D52);
    } else if (cleanStatus.contains('pending') || cleanStatus.contains('review')) {
      return const Color(0xFFB7832F);
    } else if (cleanStatus.contains('declined') || cleanStatus.contains('rejected')) {
      return const Color(0xFFB4232C);
    }
    return const Color(0xFF7D6E6A);
  }

  IconData _getStatusIcon() {
    final cleanStatus = status.trim().toLowerCase();
    if (cleanStatus.contains('approved') || cleanStatus.contains('verified')) {
      return Icons.check_circle_rounded;
    } else if (cleanStatus.contains('pending') || cleanStatus.contains('review')) {
      return Icons.access_time_filled_rounded;
    } else if (cleanStatus.contains('declined') || cleanStatus.contains('rejected')) {
      return Icons.cancel_rounded;
    }
    return Icons.cloud_upload_outlined;
  }

  Future<void> _pickImage(BuildContext context) async {
    final picker = ImagePicker();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (modalContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Select Image Source',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.maroon),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined, color: AppColors.maroon),
                title: const Text('Choose from Gallery'),
                onTap: () => Navigator.pop(modalContext, ImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined, color: AppColors.maroon),
                title: const Text('Take Live Photo with Camera'),
                onTap: () => Navigator.pop(modalContext, ImageSource.camera),
              ),
            ],
          ),
        ),
      ),
    );

    if (source != null) {
      try {
        if (!context.mounted) return;
        final XFile? picked = source == ImageSource.camera
            ? await takeLivePhotoXFile(context, front: false, hd: true, title: 'Capture $title', maxWidth: 1600, imageQuality: 85)
            : await picker.pickImage(
                source: source,
                maxWidth: 1600,
                maxHeight: 1600,
                imageQuality: 85,
              );
        if (picked != null) {
          onFileSelected(File(picked.path));
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to pick image: ${e.toString()}')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _getStatusColor();
    final statusIcon = _getStatusIcon();
    final hasFile = selectedFile != null;
    final hasUrl = networkUrl != null && networkUrl!.isNotEmpty;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: hasFile ? AppColors.maroon.withValues(alpha: 0.5) : AppColors.maroon.withValues(alpha: 0.12),
          width: hasFile ? 1.5 : 1.0,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: statusColor.withValues(alpha: 0.12),
                  child: Icon(icon, color: statusColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, size: 14, color: statusColor),
                      const SizedBox(width: 4),
                      Text(
                        status,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Image Preview Area
            if (hasFile || hasUrl) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  height: 120,
                  width: double.infinity,
                  color: const Color(0xFFF6F0E8),
                  child: hasFile
                      ? Image.file(
                          selectedFile!,
                          fit: BoxFit.cover,
                        )
                      : Image.network(
                          networkUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Center(
                            child: Icon(Icons.image_not_supported_outlined, color: AppColors.muted),
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Action Buttons Row
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.maroon, width: 1.2),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    onPressed: () => _pickImage(context),
                    icon: Icon(
                      hasFile || hasUrl ? Icons.refresh_rounded : Icons.upload_file_rounded,
                      size: 18,
                      color: AppColors.maroon,
                    ),
                    label: Text(
                      hasFile || hasUrl ? 'Change Document' : 'Upload Document',
                      style: const TextStyle(
                        color: AppColors.maroon,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
                if (hasFile) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFB4232C)),
                    tooltip: 'Remove selected image',
                    onPressed: () => onFileSelected(null),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
