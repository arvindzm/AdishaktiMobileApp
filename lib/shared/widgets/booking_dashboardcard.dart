import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme/app_theme.dart';

/// Data model representing a recent property booking.
class RecentBookingItem {
  final String id;
  final String initials;
  final String name;
  final String phone;
  final String type;
  final String amount;
  final String status; // 'Confirmed', 'Pending', 'Processing', 'Cancelled'
  String? imagePath;
  final Color avatarBg;
  final Color avatarTextColor;
  final String? projectInfo; // e.g., 'Green Valley - Plot No. 102'
  final String? location;    // e.g., 'Noida'
  final String? date;        // e.g., '24 Oct 2024'

  RecentBookingItem({
    required this.id,
    required this.initials,
    required this.name,
    required this.phone,
    required this.type,
    required this.amount,
    required this.status,
    this.imagePath,
    required this.avatarBg,
    required this.avatarTextColor,
    this.projectInfo,
    this.location,
    this.date,
  });
}

/// A premium, modern widget representing the Recent Bookings section.
class RecentBookingsSection extends StatefulWidget {
  const RecentBookingsSection({
    super.key,
    required this.bookings,
    required this.onPhotoUpdated,
    this.onViewAllTap,
  });

  final List<RecentBookingItem> bookings;
  final Function(RecentBookingItem updatedItem) onPhotoUpdated;
  final VoidCallback? onViewAllTap;

  @override
  State<RecentBookingsSection> createState() => _RecentBookingsSectionState();
}

class _RecentBookingsSectionState extends State<RecentBookingsSection> {
  final ImagePicker _imagePicker = ImagePicker();

  Future<void> _handleImageSelection(
    BuildContext context,
    RecentBookingItem item,
    ImageSource source,
  ) async {
    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );

      if (pickedFile == null) return;

      if (!context.mounted) return;
      _showImagePreviewModal(context, item, pickedFile.path);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not pick image: ${e.toString()}'),
          backgroundColor: const Color(0xFFB4232C),
        ),
      );
    }
  }

  void _showImageSourceOptions(BuildContext context, RecentBookingItem item) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (modalContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.add_a_photo_rounded, color: AppColors.maroon, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Property Photo - ${item.name}',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: AppColors.text,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Navigator.pop(modalContext),
                    ),
                  ],
                ),
                const Text(
                  'Select source to upload property photo for this booking',
                  style: TextStyle(fontSize: 12, color: AppColors.muted),
                ),
                const SizedBox(height: 16),
                const Divider(),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFF6F0E8),
                    child: Icon(Icons.photo_library_outlined, color: AppColors.maroon),
                  ),
                  title: const Text('Choose from Gallery', style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text('Select photo from device storage'),
                  onTap: () {
                    Navigator.pop(modalContext);
                    _handleImageSelection(context, item, ImageSource.gallery);
                  },
                ),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFF6F0E8),
                    child: Icon(Icons.camera_alt_outlined, color: AppColors.maroon),
                  ),
                  title: const Text('Take a Photo', style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text('Use camera to capture property'),
                  onTap: () {
                    Navigator.pop(modalContext);
                    _handleImageSelection(context, item, ImageSource.camera);
                  },
                ),
                if (item.imagePath != null && item.imagePath!.isNotEmpty) ...[
                  const Divider(),
                  ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFFBEFEF),
                      child: Icon(Icons.delete_outline_rounded, color: Color(0xFFB4232C)),
                    ),
                    title: const Text('Remove Current Photo', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFB4232C))),
                    subtitle: const Text('Reset to default property placeholder'),
                    onTap: () {
                      Navigator.pop(modalContext);
                      setState(() {
                        item.imagePath = null;
                      });
                      widget.onPhotoUpdated(item);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Property photo removed.'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  void _showImagePreviewModal(
    BuildContext context,
    RecentBookingItem item,
    String imagePath,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (modalContext) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(modalContext).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Preview Property Photo',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.text,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(modalContext),
                    ),
                  ],
                ),
                Text(
                  'Confirm photo for ${item.name} (${item.type})',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    height: 200,
                    width: double.infinity,
                    color: Colors.grey.shade100,
                    child: kIsWeb || imagePath.startsWith('http') || imagePath.startsWith('assets/')
                        ? Image.network(
                            imagePath,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Center(
                              child: Icon(Icons.broken_image_rounded, size: 48, color: Colors.grey),
                            ),
                          )
                        : Image.file(
                            File(imagePath),
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Center(
                              child: Icon(Icons.broken_image_rounded, size: 48, color: Colors.grey),
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 46),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          Navigator.pop(modalContext);
                          _showImageSourceOptions(context, item);
                        },
                        child: const Text('Change Photo'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.maroon,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 46),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          Navigator.pop(modalContext);
                          setState(() {
                            item.imagePath = imagePath;
                          });
                          widget.onPhotoUpdated(item);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Property photo updated for ${item.name}!'),
                              backgroundColor: AppColors.maroon,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        icon: const Icon(Icons.check_circle_rounded, size: 18),
                        label: const Text('Save Photo', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showCustomerContactDialog(BuildContext context, RecentBookingItem item) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const CircleAvatar(
                backgroundColor: AppColors.cream,
                child: Icon(Icons.phone_outlined, color: AppColors.maroon),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Call ${item.name}',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Mobile: +91 ${item.phone}',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.text),
              ),
              const SizedBox(height: 6),
              Text(
                'Booking: ${item.type} • Status: ${item.status}',
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: item.phone));
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Mobile number copied to clipboard!'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
              child: const Text('Copy Number'),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.maroon,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                Navigator.pop(dialogContext);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Dialing +91 ${item.phone}...'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              icon: const Icon(Icons.call, size: 16),
              label: const Text('Call Client'),
            ),
          ],
        );
      },
    );
  }

  void _showCustomerMessageDialog(BuildContext context, RecentBookingItem item) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const CircleAvatar(
                backgroundColor: AppColors.cream,
                child: Icon(Icons.chat_bubble_outline_rounded, color: AppColors.maroon),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Message ${item.name}',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Send SMS / WhatsApp message to +91 ${item.phone}',
                style: const TextStyle(fontSize: 13, color: AppColors.text),
              ),
              const SizedBox(height: 8),
              Text(
                'Booking: ${item.type} • Amount: ${item.amount}',
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.maroon,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                Navigator.pop(dialogContext);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Opening message composer for +91 ${item.phone}...'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              icon: const Icon(Icons.send_rounded, size: 16),
              label: const Text('Send Message'),
            ),
          ],
        );
      },
    );
  }

  void _showBookingDetailsModal(BuildContext context, RecentBookingItem item) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (modalContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: item.avatarBg,
                      child: Text(
                        item.initials,
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                          color: item.avatarTextColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.text),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'Mobile: +91 ${item.phone}',
                            style: const TextStyle(fontSize: 12, color: AppColors.muted),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Navigator.pop(modalContext),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    height: 160,
                    width: double.infinity,
                    color: AppColors.cream,
                    child: item.imagePath != null && item.imagePath!.isNotEmpty
                        ? (kIsWeb || item.imagePath!.startsWith('http') || item.imagePath!.startsWith('assets/')
                            ? Image.network(item.imagePath!, fit: BoxFit.cover)
                            : Image.file(File(item.imagePath!), fit: BoxFit.cover))
                        : const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.home_work_rounded, size: 44, color: AppColors.maroon),
                              SizedBox(height: 6),
                              Text('No Property Photo Uploaded', style: TextStyle(fontSize: 12, color: AppColors.muted)),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Booking Category', style: TextStyle(fontSize: 11, color: AppColors.muted)),
                        Text(item.type, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text('Booking Amount', style: TextStyle(fontSize: 11, color: AppColors.muted)),
                        Text(
                          item.amount,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.maroon),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 44),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          Navigator.pop(modalContext);
                          _showImageSourceOptions(context, item);
                        },
                        icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                        label: Text(
                          item.imagePath != null ? 'Change Photo' : 'Upload Photo',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.maroon,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 44),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          Navigator.pop(modalContext);
                          _showCustomerContactDialog(context, item);
                        },
                        icon: const Icon(Icons.phone, size: 18),
                        label: const Text('Contact Client', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFCE8E6),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.calendar_month_rounded,
                      size: 20,
                      color: AppColors.maroon,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Booking',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF2B1D1F),
                            letterSpacing: -0.2,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Latest property bookings and client activity',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF7D6E6A),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: widget.onViewAllTap ?? () => context.go('/admin/plot/booking-list'),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFCE8E6),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'View All',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.maroon,
                        ),
                      ),
                      SizedBox(width: 4),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 14,
                        color: AppColors.maroon,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Booking Cards List
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: widget.bookings.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final item = widget.bookings[index];
            return RecentBookingCard(
              item: item,
              onTap: () => _showBookingDetailsModal(context, item),
              onUploadPhotoTap: () => _showImageSourceOptions(context, item),
              onPhoneTap: () => _showCustomerContactDialog(context, item),
              onMessageTap: () => _showCustomerMessageDialog(context, item),
            );
          },
        ),
      ],
    );
  }
}

/// A modern, individual booking card widget.
class RecentBookingCard extends StatelessWidget {
  const RecentBookingCard({
    super.key,
    required this.item,
    required this.onTap,
    required this.onUploadPhotoTap,
    required this.onPhoneTap,
    this.onMessageTap,
  });

  final RecentBookingItem item;
  final VoidCallback onTap;
  final VoidCallback onUploadPhotoTap;
  final VoidCallback onPhoneTap;
  final VoidCallback? onMessageTap;

  Widget _buildStatusBadge(String status) {
    Color bg;
    Color fg;
    IconData icon;

    switch (status.toLowerCase()) {
      case 'confirmed':
        bg = const Color(0xFFE6F2EA);
        fg = const Color(0xFF2F7D52);
        icon = Icons.check_circle_rounded;
        break;
      case 'pending':
        bg = const Color(0xFFFBF3E4);
        fg = const Color(0xFFB7832F);
        icon = Icons.access_time_filled_rounded;
        break;
      case 'processing':
        bg = const Color(0xFFE6ECF2);
        fg = const Color(0xFF3F5E78);
        icon = Icons.settings_suggest_rounded;
        break;
      case 'cancelled':
        bg = const Color(0xFFFBEFEF);
        fg = const Color(0xFFB4232C);
        icon = Icons.cancel_rounded;
        break;
      default:
        bg = const Color(0xFFF6F0E8);
        fg = const Color(0xFF5E4E4A);
        icon = Icons.info_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 4),
          Text(
            status,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = item.imagePath != null && item.imagePath!.isNotEmpty;

    return Card(
      elevation: 1.5,
      shadowColor: Colors.black.withValues(alpha: 0.05),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFFECE3D8), width: 1),
      ),
      color: Colors.white,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 1. Property Image Box with Floating "Property" Badge
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox(
                      width: 80,
                      height: 80,
                      child: hasImage
                          ? (kIsWeb ||
                                  item.imagePath!.startsWith('http') ||
                                  item.imagePath!.startsWith('assets/')
                              ? Image.network(
                                  item.imagePath!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => _buildFallbackPropertyIcon(),
                                )
                              : Image.file(
                                  File(item.imagePath!),
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => _buildFallbackPropertyIcon(),
                                ))
                          : _buildFallbackPropertyIcon(),
                    ),
                  ),
                  Positioned(
                    left: 5,
                    bottom: 5,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF3A0A10).withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.home_rounded, size: 9, color: Colors.white),
                          SizedBox(width: 3),
                          Text(
                            'Property',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 8.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 12),

              // 2. Middle Details Column
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Initials + Client Name
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 11,
                          backgroundColor: item.avatarBg,
                          child: Text(
                            item.initials,
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 9.5,
                              color: item.avatarTextColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            item.name,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF2B1D1F),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),

                    // Booking Type
                    Text(
                      item.type,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF7D6E6A),
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),

                    // Project & Plot Info Sub-text
                    if (item.projectInfo != null && item.projectInfo!.isNotEmpty) ...[
                      const SizedBox(height: 1.5),
                      Text(
                        item.projectInfo!,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFFB8ABA5),
                          fontWeight: FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 4),

                    // Location & Date Chips Row
                    Wrap(
                      spacing: 8,
                      runSpacing: 2,
                      children: [
                        if (item.location != null && item.location!.isNotEmpty)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.location_on_rounded,
                                size: 11,
                                color: AppColors.maroon,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                item.location!,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  color: Color(0xFF5E4E4A),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        if (item.date != null && item.date!.isNotEmpty)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.calendar_today_rounded,
                                size: 10,
                                color: AppColors.maroon,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                item.date!,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  color: Color(0xFF5E4E4A),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // 3. Right Column: Status + Amount + Action Icons
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildStatusBadge(item.status),
                  const SizedBox(height: 6),
                  Text(
                    item.amount,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF2B1D1F),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Quick Call Button
                      InkWell(
                        onTap: onPhoneTap,
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.all(5.5),
                          decoration: const BoxDecoration(
                            color: Color(0xFFFCE8E6),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.phone_outlined,
                            size: 13.5,
                            color: AppColors.maroon,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),

                      // Message Button
                      InkWell(
                        onTap: onMessageTap ?? onPhoneTap,
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.all(5.5),
                          decoration: const BoxDecoration(
                            color: Color(0xFFFCE8E6),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 13.5,
                            color: AppColors.maroon,
                          ),
                        ),
                      ),
                      const SizedBox(width: 2),

                      // Three-dot Menu
                      PopupMenuButton<String>(
                        padding: EdgeInsets.zero,
                        icon: const Icon(
                          Icons.more_vert_rounded,
                          size: 17,
                          color: Color(0xFF7D6E6A),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        onSelected: (value) {
                          if (value == 'upload') {
                            onUploadPhotoTap();
                          } else if (value == 'call') {
                            onPhoneTap();
                          } else if (value == 'details') {
                            onTap();
                          }
                        },
                        itemBuilder: (context) => [
                          PopupMenuItem(
                            value: 'upload',
                            child: Row(
                              children: [
                                const Icon(Icons.add_a_photo_outlined, size: 16, color: AppColors.maroon),
                                const SizedBox(width: 8),
                                Text(hasImage ? 'Change Photo' : 'Upload Photo'),
                              ],
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'call',
                            child: Row(
                              children: [
                                Icon(Icons.phone_outlined, size: 16, color: AppColors.maroon),
                                SizedBox(width: 8),
                                Text('Call Client'),
                              ],
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'details',
                            child: Row(
                              children: [
                                Icon(Icons.info_outline_rounded, size: 16, color: AppColors.maroon),
                                SizedBox(width: 8),
                                Text('View Details'),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 16,
                        color: Color(0xFFD9CEC6),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFallbackPropertyIcon() {
    return Container(
      color: AppColors.cream,
      alignment: Alignment.center,
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.home_work_rounded,
            size: 28,
            color: AppColors.maroon,
          ),
          SizedBox(height: 2),
          Text(
            'Property',
            style: TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.bold,
              color: AppColors.maroon,
            ),
          ),
        ],
      ),
    );
  }
}
