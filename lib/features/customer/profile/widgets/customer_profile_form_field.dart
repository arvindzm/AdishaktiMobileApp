import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';

/// Customer portal ke screens ka common look (maroon hero, strip tiles, pills,
/// section cards, bottom sheets). Profile + Reports dono screens yahi use karte hain.
class CustUi {
  CustUi._();

  static const maroon = AppColors.maroon;
  static const deep = AppColors.deepMaroon;
  static const gold = AppColors.gold;
  static const goldLight = AppColors.goldLight;
  static const goldDark = AppColors.goldDark;
  static const ink = AppColors.text;
  static const slate = AppColors.muted;
  static const line = Color(0xFFECE3D8);
  static const cream = Color(0xFFFFFCF7);
  static const green = Color(0xFF2F7D52);
  static const red = Color(0xFFB4232C);
  static const amber = Color(0xFFB7832F);
  static const purple = Color(0xFF7A4A7E);
  static const blue = Color(0xFF3F5E78);

  static BoxDecoration deco({Color? color, double radius = 20}) => BoxDecoration(
        color: color ?? Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: line),
        boxShadow: [BoxShadow(color: maroon.withValues(alpha: 0.06), blurRadius: 14, offset: const Offset(0, 5))],
      );

  /// Maroon gradient hero card.
  static Widget hero({required String tag, required Widget child}) => Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [Color(0xFF8B1A2B), Color(0xFF5A0E17), Color(0xFF4A0B13)], begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            const BoxShadow(color: Color(0xFFE8D4D4), offset: Offset(0, 6)),
            BoxShadow(color: deep.withValues(alpha: 0.25), blurRadius: 16, offset: const Offset(0, 8)),
          ],
        ),
        child: Stack(children: [
          Positioned(right: -40, top: -50, child: _ring(140)),
          Positioned(right: 60, bottom: -70, child: _ring(110)),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: gold)),
                child: Text(tag, style: const TextStyle(color: Color(0xFFF3D58A), fontSize: 10.5, fontWeight: FontWeight.w900, letterSpacing: 1)),
              ),
              const SizedBox(height: 10),
              child,
            ]),
          ),
        ]),
      );

  static Widget _ring(double s) => Container(
        width: s,
        height: s,
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: gold.withValues(alpha: 0.12), width: 16)),
      );

  /// Hero ke andar chhota glass chip (icon + text).
  static Widget heroChip(IconData icon, String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: goldLight),
          const SizedBox(width: 5),
          Flexible(
            child: Text(text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700)),
          ),
        ]),
      );

  /// Left colour strip wala card (stat tiles, list cards).
  static Widget stripCard(Color c, Widget child, {EdgeInsets padding = const EdgeInsets.all(12), VoidCallback? onTap, Color? bg}) {
    return Container(
      decoration: deco(color: bg),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Container(width: 4, color: c),
                Expanded(child: Padding(padding: padding, child: child)),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  /// Stat tile: icon, bada value, chhota label.
  static Widget statTile(IconData icon, String value, String label, Color c, {VoidCallback? onTap, bool selected = false}) => stripCard(
        c,
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, size: 17, color: c),
            const Spacer(),
            if (selected) Icon(Icons.check_circle_rounded, size: 15, color: c),
          ]),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: c)),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: slate, letterSpacing: 0.4)),
          ),
        ]),
        padding: const EdgeInsets.fromLTRB(10, 10, 8, 9),
        onTap: onTap,
        bg: selected ? c.withValues(alpha: 0.07) : null,
      );

  /// Tiles ko responsive grid me lagata hai.
  static Widget tileGrid(List<Widget> tiles, {int wideCols = 4, int narrowCols = 2}) => LayoutBuilder(builder: (ctx, cons) {
        final cols = cons.maxWidth > 700 ? wideCols : narrowCols;
        const gap = 8.0;
        final w = (cons.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(spacing: gap, runSpacing: gap, children: [for (final t in tiles) SizedBox(width: w, child: t)]);
      });

  static Widget iconBox(IconData i, {double size = 38}) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [maroon, deep], begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(11)),
        child: Icon(i, color: goldLight, size: size * 0.48),
      );

  /// Section card: heading (icon box + title + subtitle) + content.
  static Widget section({required IconData icon, required String title, String subtitle = '', Widget? trailing, required Widget child}) =>
      Container(
        decoration: deco(),
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            iconBox(icon),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: ink)),
                if (subtitle.isNotEmpty) Text(subtitle, style: const TextStyle(fontSize: 12, color: slate, height: 1.3)),
              ]),
            ),
            if (trailing != null) trailing,
          ]),
          const SizedBox(height: 14),
          Container(height: 1, color: line),
          const SizedBox(height: 14),
          child,
        ]),
      );

  /// Filter pill (selected = maroon).
  static Widget pill(String t, bool on, VoidCallback f, {Color? dot, int? count}) => Padding(
        padding: const EdgeInsets.only(right: 7),
        child: Material(
          color: on ? maroon : Colors.white,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: f,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration:
                  BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: on ? maroon : const Color(0xFFE5D9CB), width: 1.5)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (dot != null) ...[
                  Container(width: 8, height: 8, decoration: BoxDecoration(color: on ? Colors.white : dot, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                ],
                Text(t, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: on ? Colors.white : ink)),
                if (count != null) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                        color: on ? Colors.white.withValues(alpha: 0.2) : const Color(0xFFF4ECE2), borderRadius: BorderRadius.circular(10)),
                    child: Text('$count', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: on ? Colors.white : slate)),
                  ),
                ],
              ]),
            ),
          ),
        ),
      );

  static Widget statusPill(String s, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20), border: Border.all(color: c.withValues(alpha: 0.4))),
        child: Text(s.isEmpty ? '-' : s, style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w900)),
      );

  /// Gradient maroon primary button.
  static Widget primaryButton({required String label, required IconData icon, required VoidCallback? onTap, bool busy = false}) => Opacity(
        opacity: onTap == null && !busy ? 0.6 : 1,
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF8B1A2B), maroon, deep]),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: maroon.withValues(alpha: 0.3), blurRadius: 14, offset: const Offset(0, 6))],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: busy ? null : onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 12),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  if (busy)
                    const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  else
                    Icon(icon, color: goldLight, size: 19),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900)),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );

  static Widget outlineButton({required String label, required IconData icon, required VoidCallback? onTap}) => OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: maroon,
          side: BorderSide(color: maroon.withValues(alpha: 0.35), width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        ),
        onPressed: onTap,
        icon: Icon(icon, size: 18),
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
      );

  /// Search box + filter button (badge me active filters ki ginti).
  static Widget searchBar({
    required TextEditingController controller,
    required String hint,
    required ValueChanged<String> onChanged,
    required VoidCallback onFilter,
    int activeFilters = 0,
  }) =>
      Row(children: [
        Expanded(
          child: Container(
            decoration: deco(radius: 16),
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(color: slate, fontSize: 13),
                prefixIcon: const Icon(Icons.search_rounded, color: maroon),
                suffixIcon: controller.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18, color: slate),
                        onPressed: () {
                          controller.clear();
                          onChanged('');
                        },
                      ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Stack(clipBehavior: Clip.none, children: [
          Material(
            color: maroon,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onFilter,
              child: const SizedBox(width: 50, height: 50, child: Icon(Icons.tune_rounded, color: goldLight)),
            ),
          ),
          if (activeFilters > 0)
            Positioned(
              right: -4,
              top: -4,
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(color: gold, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
                child: Text('$activeFilters', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: deep)),
              ),
            ),
        ]),
      ]);

  static InputDecoration input(String label, IconData icon) => InputDecoration(
        labelText: label,
        isDense: true,
        filled: true,
        fillColor: cream,
        prefixIcon: Icon(icon, color: maroon, size: 19),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: line)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: line)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: maroon, width: 1.6)),
      );

  /// Bottom sheet ka title row.
  static Widget sheetTitle(IconData icon, String title, {String subtitle = ''}) => Row(children: [
        iconBox(icon, size: 40),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: maroon)),
            if (subtitle.isNotEmpty) Text(subtitle, style: const TextStyle(fontSize: 12, color: slate)),
          ]),
        ),
      ]);

  /// Label / value ka chhota box (detail sheets me grid).
  static Widget infoBox(String label, String value, {Color? color, IconData? icon}) => Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(color: const Color(0xFFFBF7F1), borderRadius: BorderRadius.circular(14), border: Border.all(color: line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            if (icon != null) ...[Icon(icon, size: 13, color: slate), const SizedBox(width: 4)],
            Expanded(
              child: Text(label.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 9.5, color: slate, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
            ),
          ]),
          const SizedBox(height: 4),
          Text(value.trim().isEmpty ? '-' : value,
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: color ?? ink), maxLines: 2, overflow: TextOverflow.ellipsis),
        ]),
      );

  /// 2-column grid of widgets.
  static Widget twoCol(List<Widget> items, {double gap = 8}) => LayoutBuilder(builder: (ctx, cons) {
        final w = (cons.maxWidth - gap) / 2;
        return Wrap(spacing: gap, runSpacing: gap, children: [for (final i in items) SizedBox(width: w, child: i)]);
      });

  static Widget emptyState({required IconData icon, required String title, required String message, VoidCallback? onRetry}) => Container(
        decoration: deco(),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 30),
        child: Column(children: [
          Container(
            width: 74,
            height: 74,
            decoration: BoxDecoration(color: const Color(0xFFF7EDE6), shape: BoxShape.circle, border: Border.all(color: line)),
            child: Icon(icon, size: 34, color: maroon.withValues(alpha: 0.6)),
          ),
          const SizedBox(height: 12),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: maroon)),
          const SizedBox(height: 6),
          Text(message, textAlign: TextAlign.center, style: const TextStyle(color: slate, fontSize: 12.5, height: 1.4)),
          if (onRetry != null) ...[
            const SizedBox(height: 14),
            outlineButton(label: 'Try Again', icon: Icons.refresh_rounded, onTap: onRetry),
          ],
        ]),
      );

  static Widget loader() => const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator(color: maroon)),
      );

  /// "₹ 1,20,000" -> 120000
  static double amount(String s) => double.tryParse(s.replaceAll(RegExp(r'[^0-9.\-]'), '')) ?? 0;

  /// 120000 -> "₹ 1,20,000" (Indian grouping)
  static String inr(num v) {
    final neg = v < 0;
    final s = v.abs().round().toString();
    String out;
    if (s.length <= 3) {
      out = s;
    } else {
      final last3 = s.substring(s.length - 3);
      var rest = s.substring(0, s.length - 3);
      final parts = <String>[];
      while (rest.length > 2) {
        parts.insert(0, rest.substring(rest.length - 2));
        rest = rest.substring(0, rest.length - 2);
      }
      if (rest.isNotEmpty) parts.insert(0, rest);
      out = '${parts.join(',')},$last3';
    }
    return '${neg ? '-' : ''}₹ $out';
  }

  static Future<T?> sheet<T>(BuildContext context, Widget Function(BuildContext ctx) builder) => showModalBottomSheet<T>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
        builder: (ctx) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.88),
            child: Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
              child: builder(ctx),
            ),
          ),
        ),
      );
}

class CustomerProfileFormField extends StatelessWidget {
  const CustomerProfileFormField({
    super.key,
    required this.label,
    this.hint,
    this.controller,
    this.initialValue,
    this.prefixIcon,
    this.suffixIcon,
    this.validator,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.enabled = true,
    this.readOnly = false,
    this.maxLines = 1,
    this.onChanged,
  });

  final String label;
  final String? hint;
  final TextEditingController? controller;
  final String? initialValue;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final String? Function(String?)? validator;
  final bool obscureText;
  final TextInputType keyboardType;
  final bool enabled;
  final bool readOnly;
  final int maxLines;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2),
          child: Text(
            label,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.text),
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          initialValue: initialValue,
          obscureText: obscureText,
          keyboardType: keyboardType,
          enabled: enabled,
          readOnly: readOnly,
          maxLines: maxLines,
          validator: validator,
          onChanged: onChanged,
          style: TextStyle(
            color: enabled ? AppColors.text : AppColors.muted,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
          decoration: InputDecoration(
            hintText: hint ?? 'Enter $label',
            hintStyle: const TextStyle(color: AppColors.muted, fontSize: 13, fontWeight: FontWeight.w500),
            prefixIcon: prefixIcon != null
                ? Container(
                    margin: const EdgeInsets.fromLTRB(8, 8, 8, 8),
                    width: 34,
                    decoration: BoxDecoration(color: const Color(0xFFF7EDE6), borderRadius: BorderRadius.circular(10)),
                    child: Icon(prefixIcon, color: AppColors.maroon, size: 18),
                  )
                : null,
            prefixIconConstraints: const BoxConstraints(minWidth: 50, minHeight: 50),
            suffixIcon: suffixIcon,
            filled: true,
            fillColor: enabled ? CustUi.cream : const Color(0xFFF4EFE8),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: CustUi.line),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: CustUi.line, width: 1.2),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.maroon, width: 1.8),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFB4232C), width: 1.2),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
            ),
          ),
        ),
      ],
    );
  }
}
