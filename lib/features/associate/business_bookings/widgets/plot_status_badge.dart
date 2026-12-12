import 'package:material_ui/material_ui.dart';

class PlotStatusBadge extends StatelessWidget {
  const PlotStatusBadge({
    super.key,
    required this.status,
    this.compact = false,
  });

  final String status;
  final bool compact;

  static Color getStatusColor(String rawStatus) {
    final s = rawStatus.trim().toLowerCase();
    if (s == 'available') {
      return const Color(0xFF2F7D52); // Green
    } else if (s == 'booked') {
      return const Color(0xFF6B0F1A); // Deep Maroon
    } else if (s == 'on hold' || s == 'hold' || s == 'pending') {
      return const Color(0xFFB7832F); // Amber Orange
    } else if (s == 'registered' || s == 'confirmed' || s == 'completed') {
      return const Color(0xFF3F5E78); // Blue Teal
    } else if (s == 'cancelled' || s == 'rejected') {
      return const Color(0xFFB4232C); // Crimson Red
    }
    return const Color(0xFF7D6E6A); // Slate Grey
  }

  static IconData getStatusIcon(String rawStatus) {
    final s = rawStatus.trim().toLowerCase();
    if (s == 'available') {
      return Icons.check_circle_outline_rounded;
    } else if (s == 'booked') {
      return Icons.home_rounded;
    } else if (s == 'on hold' || s == 'hold' || s == 'pending') {
      return Icons.pause_circle_outline_rounded;
    } else if (s == 'registered' || s == 'confirmed' || s == 'completed') {
      return Icons.verified_rounded;
    } else if (s == 'cancelled' || s == 'rejected') {
      return Icons.cancel_outlined;
    }
    return Icons.info_outline_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final color = getStatusColor(status);
    final icon = getStatusIcon(status);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4), width: 1.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 12 : 14, color: color),
          const SizedBox(width: 4),
          Text(
            status,
            style: TextStyle(
              color: color,
              fontSize: compact ? 10.5 : 11.5,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
