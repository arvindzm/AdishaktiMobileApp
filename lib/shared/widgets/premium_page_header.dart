import 'package:material_ui/material_ui.dart';

/// Maroon + gold hero header used at the top of list / form / report pages.
class PremiumPageHeader extends StatelessWidget {
  const PremiumPageHeader({super.key, required this.title, this.subtitle = '', this.icon = Icons.auto_awesome_mosaic_outlined, this.tag = 'ADI SHAKTI'});
  final String title, subtitle, tag;
  final IconData icon;

  static const _gold = Color(0xFFC9A24A);
  static const _goldLight = Color(0xFFF3E3B5);

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [Color(0xFF8B1A2B), Color(0xFF6B0F1A), Color(0xFF3A0A10)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: _gold.withValues(alpha: 0.35)),
      boxShadow: [BoxShadow(color: const Color(0xFF6B0F1A).withValues(alpha: 0.28), blurRadius: 20, offset: const Offset(0, 9))],
    ),
    child: Stack(children: [
      Positioned(right: -36, top: -44, child: _ring(130)),
      Positioned(right: 50, bottom: -60, child: _ring(100)),
      Positioned(right: 12, bottom: 8, child: Icon(icon, size: 58, color: Colors.white.withValues(alpha: 0.06))),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              gradient: LinearGradient(colors: [_gold.withValues(alpha: 0.30), _gold.withValues(alpha: 0.08)], begin: Alignment.topLeft, end: Alignment.bottomRight),
              border: Border.all(color: _gold.withValues(alpha: 0.7)),
            ),
            child: Icon(icon, color: _goldLight, size: 23),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(width: 14, height: 2, color: _gold),
                const SizedBox(width: 6),
                Text(tag, style: const TextStyle(fontSize: 9.5, letterSpacing: 1.8, fontWeight: FontWeight.w900, color: _gold)),
              ]),
              const SizedBox(height: 3),
              Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Colors.white, height: 1.15)),
              if (subtitle.isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(subtitle, style: TextStyle(fontSize: 11.5, height: 1.35, color: Colors.white.withValues(alpha: 0.75), fontWeight: FontWeight.w600)),
              ],
            ]),
          ),
        ]),
      ),
    ]),
  );

  Widget _ring(double s) => Container(
    width: s,
    height: s,
    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _gold.withValues(alpha: 0.15), width: 16)),
  );
}
