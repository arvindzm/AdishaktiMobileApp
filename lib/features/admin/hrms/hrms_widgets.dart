// Shared look for all HR Management screens (same style as the web portal).
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../common/widgets/admin_drawer.dart';
import 'hrms_service.dart';

class Hr {
  // ── Adi Shakti brand palette (one set of colors for every HR screen) ──
  static const maroon = Color(0xFF6B0F1A);
  static const deep = Color(0xFF3A0A10);
  static const wine = Color(0xFF8B1A2B);
  static const gold = Color(0xFFC9A24A);
  static const goldDark = Color(0xFF9C7A2E);
  static const goldLight = Color(0xFFF3E3B5);
  static const goldSoft = Color(0xFFFBF3E4);
  static const bg = Color(0xFFFAF6F0);
  static const ink = Color(0xFF2B1D1F);
  static const slate = Color(0xFF7D6E6A);
  static const line = Color(0xFFECE3D8);
  static const green = Color(0xFF2F7D52);
  static const red = Color(0xFFB4232C);
  static const blue = Color(0xFF3F5E78);
  static const amber = Color(0xFFB7832F);
  static const purple = Color(0xFF7A4A7E);
  static const teal = Color(0xFF3F5E78);

  /// The 11 HR Management pages (same order as the web sidebar)
  static const pages = <(String, String, IconData)>[
    ('HRMS Dashboard', '/admin/hrms', Icons.space_dashboard_outlined),
    ('Employees', '/admin/hrms/employees', Icons.badge_outlined),
    ('Departments', '/admin/hrms/departments', Icons.apartment_outlined),
    ('Attendance', '/admin/hrms/attendance', Icons.how_to_reg_outlined),
    ('Leaves', '/admin/hrms/leaves', Icons.event_busy_outlined),
    ('Holidays', '/admin/hrms/holidays', Icons.celebration_outlined),
    ('Overtime', '/admin/hrms/overtime', Icons.more_time_outlined),
    ('Salary Structures', '/admin/hrms/salary-structures', Icons.account_balance_wallet_outlined),
    ('Monthly Payroll', '/admin/hrms/payroll', Icons.payments_outlined),
    ('Payslips', '/admin/hrms/payslips', Icons.receipt_long_outlined),
    ('Payroll History', '/admin/hrms/payroll-history', Icons.history_outlined),
  ];

  static Color status(String s) {
    final v = s.toLowerCase();
    if (v.contains('approved') || v == 'active' || v.contains('present') || v == 'paid' || v == 'p') return green;
    if (v.contains('pending') || v.contains('late') || v == 'l' || v.contains('generated') || v.contains('processed')) return amber;
    if (v.contains('half') || v == 'h') return blue;
    if (v.contains('leave')) return purple;
    if (v.contains('reject') || v.contains('cancel') || v.contains('absent') || v.contains('inactive') || v == 'a') return red;
    return slate;
  }

  static BoxDecoration card() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(18),
    border: Border.all(color: line),
    boxShadow: [BoxShadow(color: deep.withValues(alpha: 0.06), blurRadius: 18, offset: const Offset(0, 6))],
  );

  /// Inner list item (employee / leave / attendance row cards)
  static BoxDecoration itemDeco([Color? accent]) => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: accent == null ? line : accent.withValues(alpha: 0.35)),
    boxShadow: [BoxShadow(color: deep.withValues(alpha: 0.05), blurRadius: 12, offset: const Offset(0, 4))],
  );

  /// Round initials avatar with a gold ring
  static Widget avatar(String name, {double size = 40}) {
    final parts = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final ini = parts.isEmpty ? '?' : parts.length == 1 ? parts.first[0] : '${parts.first[0]}${parts.last[0]}';
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2),
      decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [gold, goldDark])),
      child: Container(
        alignment: Alignment.center,
        decoration: const BoxDecoration(shape: BoxShape.circle, gradient: heroGradient),
        child: Text(ini.toUpperCase(), style: TextStyle(fontSize: size * 0.34, fontWeight: FontWeight.w900, color: goldLight, letterSpacing: 0.5)),
      ),
    );
  }

  /// Small icon + text line (time, place, date)
  static Widget meta(IconData icon, String text, {Color color = slate, int lines = 1}) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Padding(padding: const EdgeInsets.only(top: 1), child: Icon(icon, size: 14, color: color)),
    const SizedBox(width: 5),
    Expanded(child: Text(text, maxLines: lines, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: color == slate ? ink : color, fontWeight: FontWeight.w700))),
  ]);

  /// Maroon gradient used for hero headers and primary buttons
  static const heroGradient = LinearGradient(colors: [wine, maroon, deep], begin: Alignment.topLeft, end: Alignment.bottomRight);

  static Widget pill(String text, Color c, {bool dot = false}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(color: c.withValues(alpha: 0.09), borderRadius: BorderRadius.circular(20), border: Border.all(color: c.withValues(alpha: 0.28))),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      if (dot) ...[Container(width: 6, height: 6, decoration: BoxDecoration(color: c, shape: BoxShape.circle)), const SizedBox(width: 5)],
      Text(text, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: c, letterSpacing: 0.2)),
    ]),
  );

  static Widget statusPill(String s) => pill(s.isEmpty ? '—' : s, status(s), dot: true);

  static void toast(BuildContext context, String msg, {bool error = false}) {
    // Inside a bottom sheet / dialog a SnackBar is hidden behind it, so show errors in a small dialog there.
    if (error && ModalRoute.of(context) is PopupRoute) {
      showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          icon: const Icon(Icons.error_outline_rounded, color: Color(0xFFB4232C)),
          content: SelectableText(msg, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
        ),
      );
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(msg),
        backgroundColor: error ? red : deep,
        behavior: SnackBarBehavior.floating,
      ));
  }

  static String err(Object e) => e.toString().replaceFirst('Exception: ', '');

  static String date(DateTime? d) => d == null ? '—' : '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  static String nice(DateTime? d) => d == null ? '—' : '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  static Future<DateTime?> pickDate(BuildContext context, [DateTime? initial]) => showDatePicker(
    context: context,
    initialDate: initial ?? DateTime.now(),
    firstDate: DateTime(2020),
    lastDate: DateTime(2035),
  );

  static InputDecoration deco(String label, [IconData? icon]) => InputDecoration(
    labelText: label,
    isDense: true,
    prefixIcon: icon == null ? null : Icon(icon, size: 18),
    filled: true,
    fillColor: const Color(0xFFFFFCF7),
    prefixIconColor: maroon,
    floatingLabelStyle: const TextStyle(color: maroon, fontWeight: FontWeight.w800),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: line)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: line)),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: gold, width: 1.6)),
  );

  static Future<bool> confirm(BuildContext context, String title, String msg, {String ok = 'Yes'}) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(title),
          content: Text(msg),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
            FilledButton(style: FilledButton.styleFrom(backgroundColor: maroon), onPressed: () => Navigator.pop(c, true), child: Text(ok)),
          ],
        ),
      ) ??
      false;
}

/// Page frame: drawer + app bar + "HR Management" header + page chips.
class HrmsScaffold extends StatefulWidget {
  const HrmsScaffold({super.key, required this.page, required this.children, required this.onRefresh, this.demo = false, this.loading = false, this.fab});
  final String page; // title from Hr.pages
  final List<Widget> children;
  final Future<void> Function() onRefresh;
  final bool demo, loading;
  final Widget? fab;

  @override
  State<HrmsScaffold> createState() => _HrmsScaffoldState();
}

class _HrmsScaffoldState extends State<HrmsScaffold> {
  static (String, String)? _who;
  final _chips = ScrollController();

  @override
  void initState() {
    super.initState();
    if (_who == null) {
      HrmsService.profile().then((v) {
        if (mounted) setState(() => _who = v);
      });
    }
    // keep the current page chip in view
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final i = Hr.pages.indexWhere((p) => p.$1 == widget.page);
      if (i > 1 && _chips.hasClients) _chips.jumpTo((i * 118.0 - 60).clamp(0, _chips.position.maxScrollExtent));
    });
  }

  @override
  void dispose() {
    _chips.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final icon = Hr.pages.firstWhere((p) => p.$1 == widget.page, orElse: () => Hr.pages.first).$3;
    return Scaffold(
      backgroundColor: Hr.bg,
      drawer: const AdminDrawer(),
      appBar: AdminPremiumAppBar(title: widget.page, icon: icon),
      bottomNavigationBar: const AdminBottomNavBar(currentIndex: 0),
      floatingActionButton: widget.fab,
      body: RefreshIndicator(
        color: Hr.maroon,
        onRefresh: widget.onRefresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 90),
          children: [
            _header(icon),
            const SizedBox(height: 12),
            _pageChips(context),
            if (widget.demo) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(color: Hr.goldSoft, borderRadius: BorderRadius.circular(14), border: Border.all(color: Hr.gold.withValues(alpha: 0.45))),
                child: const Row(children: [
                  Icon(Icons.cloud_off_rounded, color: Hr.goldDark, size: 17),
                  SizedBox(width: 8),
                  Expanded(child: Text('Showing sample data: the HRMS server could not be reached. Pull down to refresh.', style: TextStyle(fontSize: 11, color: Hr.goldDark, fontWeight: FontWeight.w800))),
                ]),
              ),
            ],
            const SizedBox(height: 14),
            if (widget.loading)
              const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: Hr.maroon)))
            else
              ...widget.children,
          ],
        ),
      ),
    );
  }

  static const _wd = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
  static const _mo = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  Widget _header(IconData icon) {
    final now = DateTime.now();
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: Hr.heroGradient,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Hr.gold.withValues(alpha: 0.35)),
        boxShadow: [BoxShadow(color: Hr.maroon.withValues(alpha: 0.30), blurRadius: 22, offset: const Offset(0, 10))],
      ),
      child: Stack(children: [
        // soft decorative rings
        Positioned(right: -40, top: -50, child: _ring(150)),
        Positioned(right: 40, bottom: -70, child: _ring(120)),
        Positioned(right: 14, top: 14, child: Icon(icon, size: 64, color: Colors.white.withValues(alpha: 0.06))),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: LinearGradient(colors: [Hr.gold.withValues(alpha: 0.30), Hr.gold.withValues(alpha: 0.10)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  border: Border.all(color: Hr.gold.withValues(alpha: 0.7)),
                ),
                child: Icon(icon, color: Hr.goldLight, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(width: 14, height: 2, color: Hr.gold),
                    const SizedBox(width: 6),
                    const Text('HR MANAGEMENT', style: TextStyle(fontSize: 10, letterSpacing: 1.8, fontWeight: FontWeight.w900, color: Hr.gold)),
                  ]),
                  const SizedBox(height: 3),
                  Text(widget.page, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 0.2)),
                ]),
              ),
            ]),
            const SizedBox(height: 14),
            Container(height: 1, decoration: BoxDecoration(gradient: LinearGradient(colors: [Hr.gold.withValues(alpha: 0.0), Hr.gold.withValues(alpha: 0.6), Hr.gold.withValues(alpha: 0.0)]))),
            const SizedBox(height: 12),
            Row(children: [
              _glass(Icons.calendar_today_rounded, '${_wd[now.weekday - 1]}, ${now.day} ${_mo[now.month - 1]} ${now.year}'),
              const SizedBox(width: 8),
              if (_who != null) Flexible(child: _glass(Icons.verified_user_outlined, '${_who!.$1} • ${_who!.$2}')),
            ]),
          ]),
        ),
      ]),
    );
  }

  Widget _ring(double size) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Hr.gold.withValues(alpha: 0.16), width: 18)),
  );

  Widget _glass(IconData i, String t) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withValues(alpha: 0.16))),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(i, size: 13, color: Hr.goldLight),
      const SizedBox(width: 5),
      Flexible(child: Text(t, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: Colors.white.withValues(alpha: 0.9), fontWeight: FontWeight.w700))),
    ]),
  );

  Widget _pageChips(BuildContext context) => SizedBox(
    height: 40,
    child: ListView(
      controller: _chips,
      scrollDirection: Axis.horizontal,
      children: [
        for (final p in Hr.pages)
          Padding(
            padding: const EdgeInsets.only(right: 7),
            child: Builder(builder: (_) {
              final on = p.$1 == widget.page;
              return InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: on ? null : () => context.go(p.$2),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    gradient: on ? Hr.heroGradient : null,
                    color: on ? null : Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: on ? Hr.gold.withValues(alpha: 0.8) : Hr.line),
                    boxShadow: on ? [BoxShadow(color: Hr.maroon.withValues(alpha: 0.25), blurRadius: 10, offset: const Offset(0, 4))] : null,
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(p.$3, size: 16, color: on ? Hr.goldLight : Hr.maroon),
                    const SizedBox(width: 6),
                    Text(p.$1, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: on ? Colors.white : Hr.ink)),
                  ]),
                ),
              );
            }),
          ),
      ],
    ),
  );
}

/// Stat card (TOTAL EMPLOYEES 2 / 2 Active …)
class HrStat extends StatelessWidget {
  const HrStat(this.label, this.value, this.sub, this.icon, {super.key, this.tone = Hr.maroon});
  final String label, value, sub;
  final IconData icon;
  final Color tone;
  Color get color => tone == Hr.slate ? Hr.maroon : tone;

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: Hr.card(),
    child: Stack(children: [
      Positioned(right: -14, bottom: -16, child: Icon(icon, size: 74, color: color.withValues(alpha: 0.06))),
      Positioned(left: 0, top: 0, bottom: 0, child: Container(width: 4, decoration: BoxDecoration(gradient: LinearGradient(colors: [color, color.withValues(alpha: 0.4)], begin: Alignment.topCenter, end: Alignment.bottomCenter)))),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 13, 12, 13),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                gradient: LinearGradient(colors: [color, Color.lerp(color, Colors.black, 0.25)!], begin: Alignment.topLeft, end: Alignment.bottomRight),
                boxShadow: [BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 3))],
              ),
              child: Icon(icon, size: 16, color: Colors.white),
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(label.toUpperCase(), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9.5, height: 1.2, letterSpacing: 0.7, fontWeight: FontWeight.w900, color: Hr.slate))),
          ]),
          const SizedBox(height: 10),
          Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 24, height: 1.1, fontWeight: FontWeight.w900, color: Hr.deep)),
          if (sub.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5, color: color == Hr.slate ? Hr.slate : color, fontWeight: FontWeight.w800)),
          ],
        ]),
      ),
    ]),
  );
}

/// Grid of stat cards: 2 per row on phone, 4 on wide screens.
class HrStatGrid extends StatelessWidget {
  const HrStatGrid(this.stats, {super.key});
  final List<Widget> stats;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (c, box) {
    final per = box.maxWidth > 900 ? 5 : box.maxWidth > 640 ? 4 : 2;
    final w = (box.maxWidth - (per - 1) * 10) / per;
    return Wrap(spacing: 10, runSpacing: 10, children: [for (final s in stats) SizedBox(width: w, child: s)]);
  });
}

/// White card with a title row and an optional action link.
class HrSection extends StatelessWidget {
  const HrSection({super.key, required this.title, this.icon, this.action, this.onAction, required this.child, this.subtitle = ''});
  final String title, subtitle;
  final IconData? icon;
  final String? action;
  final VoidCallback? onAction;
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    decoration: Hr.card(),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        decoration: const BoxDecoration(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
          gradient: LinearGradient(colors: [Hr.goldSoft, Colors.white], begin: Alignment.topLeft, end: Alignment.bottomRight),
          border: Border(bottom: BorderSide(color: Hr.line)),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: Hr.gold.withValues(alpha: 0.55))),
            child: Icon(icon ?? Icons.auto_awesome_mosaic_outlined, size: 17, color: Hr.maroon),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: Hr.ink)),
              if (subtitle.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(subtitle, style: const TextStyle(fontSize: 10.5, color: Hr.slate, fontWeight: FontWeight.w600)),
              ],
            ]),
          ),
          if (action != null)
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: onAction,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                decoration: BoxDecoration(gradient: Hr.heroGradient, borderRadius: BorderRadius.circular(20)),
                child: Text(action!, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Hr.goldLight)),
              ),
            ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Material(type: MaterialType.transparency, child: child),
      ),
    ]),
  );
}

class HrEmpty extends StatelessWidget {
  const HrEmpty(this.text, {super.key, this.icon = Icons.inbox_outlined});
  final String text;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 18),
    child: Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(shape: BoxShape.circle, color: Hr.goldSoft, border: Border.all(color: Hr.gold.withValues(alpha: 0.45))),
          child: Icon(icon, color: Hr.goldDark, size: 26),
        ),
        const SizedBox(height: 10),
        Text(text, textAlign: TextAlign.center, style: const TextStyle(color: Hr.slate, fontSize: 12.5, fontWeight: FontWeight.w700)),
      ]),
    ),
  );
}

/// Tabs like "Daily Attendance | Monthly View | Monthly Calendar"
class HrTabs extends StatelessWidget {
  const HrTabs({super.key, required this.tabs, required this.index, required this.onChanged});
  final List<String> tabs;
  final int index;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(color: Hr.goldSoft, borderRadius: BorderRadius.circular(16), border: Border.all(color: Hr.line)),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: [
        for (var i = 0; i < tabs.length; i++)
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => onChanged(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                gradient: i == index ? Hr.heroGradient : null,
                borderRadius: BorderRadius.circular(12),
                boxShadow: i == index ? [BoxShadow(color: Hr.maroon.withValues(alpha: 0.25), blurRadius: 8, offset: const Offset(0, 3))] : null,
              ),
              child: Text(tabs[i], style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: i == index ? Colors.white : Hr.slate)),
            ),
          ),
      ]),
    ),
  );
}

/// Compact dropdown filter
class HrDrop extends StatelessWidget {
  const HrDrop({super.key, required this.value, required this.items, required this.onChanged, this.width = 160});
  final String value;
  final List<String> items;
  final ValueChanged<String> onChanged;
  final double width;
  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: 42,
    padding: const EdgeInsets.only(left: 12, right: 6),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Hr.line),
      boxShadow: [BoxShadow(color: Hr.deep.withValues(alpha: 0.03), blurRadius: 6, offset: const Offset(0, 2))],
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        isExpanded: true,
        value: items.contains(value) ? value : items.first,
        borderRadius: BorderRadius.circular(14),
        dropdownColor: Colors.white,
        icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Hr.maroon),
        style: const TextStyle(fontSize: 12.5, color: Hr.ink, fontWeight: FontWeight.w800),
        items: [for (final i in items) DropdownMenuItem(value: i, child: Text(i, overflow: TextOverflow.ellipsis))],
        onChanged: (v) => v == null ? null : onChanged(v),
      ),
    ),
  );
}

/// Primary button (+ Add Employee). Maroon buttons use the brand gradient.
class HrButton extends StatelessWidget {
  const HrButton(this.text, this.icon, this.onTap, {super.key, this.color = Hr.maroon});
  final String text;
  final IconData icon;
  final VoidCallback? onTap;
  final Color color;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: onTap == null ? null : (color == Hr.maroon ? Hr.heroGradient : LinearGradient(colors: [color, Color.lerp(color, Colors.black, 0.2)!])),
      color: onTap == null ? Hr.line : null,
      borderRadius: BorderRadius.circular(14),
      boxShadow: onTap == null ? null : [BoxShadow(color: color.withValues(alpha: 0.28), blurRadius: 10, offset: const Offset(0, 4))],
    ),
    child: FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: Colors.transparent,
        shadowColor: Colors.transparent,
        disabledBackgroundColor: Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      onPressed: onTap,
      icon: Icon(icon, size: 17, color: color == Hr.maroon ? Hr.goldLight : Colors.white),
      label: Text(text, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: Colors.white)),
    ),
  );
}

/// Key–value row used inside cards
Widget hrKv(String k, String v, {Color? color}) => Padding(
  padding: const EdgeInsets.only(bottom: 6),
  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
    SizedBox(width: 110, child: Text(k, style: const TextStyle(fontSize: 11.5, color: Hr.slate, fontWeight: FontWeight.w700))),
    Expanded(child: Text(v.isEmpty ? '—' : v, style: TextStyle(fontSize: 12, color: color ?? Hr.ink, fontWeight: FontWeight.w800))),
  ]),
);

/// Opens a bottom sheet form; returns true when saved.
Future<bool?> hrSheet(BuildContext context, String title, Widget Function(BuildContext, StateSetter) body) => showModalBottomSheet<bool>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.white,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
  builder: (c) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.of(c).viewInsets.bottom),
    child: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
        child: StatefulBuilder(
          builder: (c2, set) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Center(child: Container(width: 44, height: 5, decoration: BoxDecoration(color: Hr.gold.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(4)))),
            const SizedBox(height: 14),
            Row(children: [
              Container(width: 4, height: 22, decoration: BoxDecoration(gradient: const LinearGradient(colors: [Hr.gold, Hr.maroon], begin: Alignment.topCenter, end: Alignment.bottomCenter), borderRadius: BorderRadius.circular(4))),
              const SizedBox(width: 10),
              Expanded(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Hr.ink))),
            ]),
            const SizedBox(height: 16),
            body(c2, set),
          ]),
        ),
      ),
    ),
  ),
);

/// Avatar + name + code (+ small line) header used on every person card.
class HrPersonHead extends StatelessWidget {
  const HrPersonHead(this.name, this.code, {super.key, this.sub = '', this.trailing, this.size = 42});
  final String name, code, sub;
  final Widget? trailing;
  final double size;
  @override
  Widget build(BuildContext context) => Row(children: [
    Hr.avatar(name, size: size),
    const SizedBox(width: 10),
    Expanded(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(name.isEmpty ? '—' : name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Hr.ink)),
        const SizedBox(height: 2),
        Row(children: [
          if (code.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(color: Hr.goldSoft, borderRadius: BorderRadius.circular(6), border: Border.all(color: Hr.gold.withValues(alpha: 0.4))),
              child: Text(code, style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900, color: Hr.goldDark, letterSpacing: 0.3)),
            ),
          if (code.isNotEmpty && sub.isNotEmpty) const SizedBox(width: 6),
          if (sub.isNotEmpty) Expanded(child: Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10.5, color: Hr.slate, fontWeight: FontWeight.w700))),
        ]),
      ]),
    ),
    if (trailing != null) ...[const SizedBox(width: 6), trailing!],
  ]);
}

/// Gross / Deductions / Net strip
class HrMoneyRow extends StatelessWidget {
  const HrMoneyRow(this.gross, this.ded, this.net, {super.key});
  final String gross, ded, net;
  @override
  Widget build(BuildContext context) {
    Widget cell(String k, String v, Color c, {bool hero = false}) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          gradient: hero ? Hr.heroGradient : null,
          color: hero ? null : c.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: hero ? Hr.gold.withValues(alpha: 0.6) : c.withValues(alpha: 0.2)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(k, style: TextStyle(fontSize: 9.5, letterSpacing: 0.6, fontWeight: FontWeight.w900, color: hero ? Hr.gold : c)),
          const SizedBox(height: 2),
          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(v, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: hero ? Colors.white : c))),
        ]),
      ),
    );
    return Row(children: [
      cell('GROSS', gross, Hr.green),
      const SizedBox(width: 6),
      cell('DEDUCTIONS', ded, Hr.red),
      const SizedBox(width: 6),
      cell('NET PAY', net, Hr.maroon, hero: true),
    ]);
  }
}

/// Soft action button used at the bottom of cards (Approve / Reject / View …)
Widget hrAct(String text, IconData icon, Color c, VoidCallback? onTap, {bool solid = false}) => Padding(
  padding: const EdgeInsets.only(left: 6),
  child: InkWell(
    borderRadius: BorderRadius.circular(20),
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: solid ? c : c.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.withValues(alpha: solid ? 1 : 0.3)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 15, color: solid ? Colors.white : c),
        const SizedBox(width: 5),
        Text(text, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: solid ? Colors.white : c)),
      ]),
    ),
  ),
);

// ───────────── Web-portal style table (used on wide screens) ─────────────

/// Shows [table] when there is room (laptop / web), otherwise [cards] (phone).
Widget hrAdaptive({required Widget Function() table, required Widget Function() cards, double breakpoint = 760}) =>
    LayoutBuilder(builder: (c, box) => box.maxWidth >= breakpoint ? table() : cards());

/// Table like the web admin portal: small uppercase header, light row lines.
/// Scrolls sideways when the columns do not fit.
class HrTable extends StatelessWidget {
  const HrTable({super.key, required this.columns, required this.rows, this.flex, this.minColWidth = 105, this.empty = 'No records found.'});
  final List<String> columns;
  final List<List<Widget>> rows;
  final List<int>? flex;
  final double minColWidth;
  final String empty;

  int _f(int i) => (flex != null && i < flex!.length) ? flex![i] : 2;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (c, box) {
    final need = [for (var i = 0; i < columns.length; i++) _f(i)].fold<int>(0, (a, b) => a + b) * minColWidth / 2;
    final w = box.maxWidth.isFinite && box.maxWidth > need ? box.maxWidth : need;
    Widget line(List<Widget> cells, {bool head = false}) => Container(
      padding: EdgeInsets.symmetric(vertical: head ? 10 : 11),
      decoration: BoxDecoration(
        color: head ? Hr.goldSoft : null,
        border: const Border(bottom: BorderSide(color: Hr.line)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        for (var i = 0; i < columns.length; i++)
          Expanded(
            flex: _f(i),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Align(alignment: Alignment.centerLeft, child: i < cells.length ? cells[i] : const SizedBox()),
            ),
          ),
      ]),
    );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        width: w,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          line([
            for (final h in columns)
              Text(h.toUpperCase(), style: const TextStyle(fontSize: 10.5, letterSpacing: 0.6, fontWeight: FontWeight.w900, color: Hr.slate)),
          ], head: true),
          if (rows.isEmpty) HrEmpty(empty),
          for (final r in rows) line(r),
        ]),
      ),
    );
  });
}

/// Plain table cell text.
Widget hrCell(String text, {Color color = Hr.ink, bool bold = false, bool mono = false, int lines = 2}) => Text(
  text.isEmpty ? '—' : text,
  maxLines: lines,
  overflow: TextOverflow.ellipsis,
  style: TextStyle(fontSize: 12.5, color: color, fontWeight: bold ? FontWeight.w900 : FontWeight.w700, fontFamily: mono ? 'monospace' : null),
);

/// "Bharav (EMP-419144)" cell.
Widget hrEmpCell(String name, String code) => Text.rich(
  TextSpan(children: [
    TextSpan(text: name.isEmpty ? '—' : name, style: const TextStyle(fontWeight: FontWeight.w900, color: Hr.ink)),
    if (code.isNotEmpty) TextSpan(text: ' ($code)', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Hr.goldDark, fontFamily: 'monospace')),
  ]),
  maxLines: 2,
  overflow: TextOverflow.ellipsis,
  style: const TextStyle(fontSize: 12.5),
);

/// Small icon action used inside table rows (eye, send, check, cross …).
Widget hrIconAct(IconData icon, Color c, String tip, VoidCallback? onTap) => Tooltip(
  message: tip,
  child: InkWell(
    borderRadius: BorderRadius.circular(8),
    onTap: onTap,
    child: Padding(padding: const EdgeInsets.all(5), child: Icon(icon, size: 18, color: c)),
  ),
);
