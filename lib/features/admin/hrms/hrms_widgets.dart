// Shared look for all HR Management screens (same style as the web portal).
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../common/widgets/admin_drawer.dart';
import 'hrms_service.dart';

class Hr {
  static const maroon = Color(0xFF6B0F1A);
  static const deep = Color(0xFF380808);
  static const gold = Color(0xFFD4AF37);
  static const bg = Color(0xFFF6F7FB);
  static const ink = Color(0xFF1E293B);
  static const slate = Color(0xFF64748B);
  static const line = Color(0xFFE2E8F0);
  static const green = Color(0xFF16A34A);
  static const red = Color(0xFFDC2626);
  static const blue = Color(0xFF2563EB);
  static const amber = Color(0xFFD97706);
  static const purple = Color(0xFF7C3AED);
  static const teal = Color(0xFF0E7490);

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
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: line),
    boxShadow: [BoxShadow(color: deep.withValues(alpha: 0.04), blurRadius: 12, offset: const Offset(0, 4))],
  );

  static Widget pill(String text, Color c) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(color: c.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20), border: Border.all(color: c.withValues(alpha: 0.25))),
    child: Text(text, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: c)),
  );

  static Widget statusPill(String s) => pill(s.isEmpty ? '—' : s, status(s));

  static void toast(BuildContext context, String msg, {bool error = false}) {
    // Inside a bottom sheet / dialog a SnackBar is hidden behind it, so show errors in a small dialog there.
    if (error && ModalRoute.of(context) is PopupRoute) {
      showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          icon: const Icon(Icons.error_outline_rounded, color: Color(0xFFDC2626)),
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
    fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: line)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: line)),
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

  @override
  void initState() {
    super.initState();
    if (_who == null) {
      HrmsService.profile().then((v) {
        if (mounted) setState(() => _who = v);
      });
    }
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
            _header(),
            const SizedBox(height: 10),
            _pageChips(context),
            if (widget.demo) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: const Color(0xFFFFF7ED), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFFDBA74))),
                child: const Row(children: [
                  Icon(Icons.info_outline_rounded, color: Hr.amber, size: 18),
                  SizedBox(width: 8),
                  Expanded(child: Text('Demo data: the HRMS server route is not available yet. Changes are kept only until the app restarts.', style: TextStyle(fontSize: 11.5, color: Color(0xFF9A3412), fontWeight: FontWeight.w700))),
                ]),
              ),
            ],
            const SizedBox(height: 12),
            if (widget.loading)
              const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: Hr.maroon)))
            else
              ...widget.children,
          ],
        ),
      ),
    );
  }

  Widget _header() => Container(
    padding: const EdgeInsets.all(14),
    decoration: Hr.card(),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Text('HR Management', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Hr.ink)),
        const SizedBox(width: 8),
        Hr.pill('HRMS', Hr.slate),
      ]),
      const SizedBox(height: 4),
      const Text('RBAC, Employees, Departments, Sites, Attendance, Shifts, Leaves, Holidays, Overtime & Audit Logs',
          style: TextStyle(fontSize: 11.5, color: Hr.slate, fontWeight: FontWeight.w600)),
      if (_who != null) ...[
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 6, children: [Hr.pill(_who!.$1, Hr.blue), Hr.pill(_who!.$2, Hr.teal)]),
      ],
    ]),
  );

  Widget _pageChips(BuildContext context) => SizedBox(
    height: 36,
    child: ListView(
      scrollDirection: Axis.horizontal,
      children: [
        for (final p in Hr.pages)
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ChoiceChip(
              selected: p.$1 == widget.page,
              showCheckmark: false,
              avatar: Icon(p.$3, size: 15, color: p.$1 == widget.page ? Colors.white : Hr.maroon),
              label: Text(p.$1),
              labelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: p.$1 == widget.page ? Colors.white : Hr.ink),
              selectedColor: Hr.maroon,
              backgroundColor: Colors.white,
              side: const BorderSide(color: Hr.line),
              onSelected: (_) {
                if (p.$1 != widget.page) context.go(p.$2);
              },
            ),
          ),
      ],
    ),
  );
}

/// Small stat card (TOTAL EMPLOYEES 2 / 2 Active …)
class HrStat extends StatelessWidget {
  const HrStat(this.label, this.value, this.sub, this.icon, {super.key, this.color = Hr.blue});
  final String label, value, sub;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: Hr.card(),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, letterSpacing: 0.4, fontWeight: FontWeight.w800, color: Hr.slate)),
          const SizedBox(height: 6),
          Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Hr.ink)),
          if (sub.isNotEmpty) Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10.5, color: Hr.slate, fontWeight: FontWeight.w600)),
        ]),
      ),
      Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, size: 18, color: color),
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
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(14),
    decoration: Hr.card(),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        if (icon != null) ...[Icon(icon, size: 18, color: Hr.ink), const SizedBox(width: 6)],
        Expanded(child: Text(title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: Hr.ink))),
        if (action != null)
          InkWell(
            onTap: onAction,
            child: Padding(padding: const EdgeInsets.all(4), child: Text(action!, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Hr.ink))),
          ),
      ]),
      if (subtitle.isNotEmpty) Text(subtitle, style: const TextStyle(fontSize: 11, color: Hr.slate)),
      const SizedBox(height: 10),
      Material(type: MaterialType.transparency, child: child),
    ]),
  );
}

class HrEmpty extends StatelessWidget {
  const HrEmpty(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: Text(text, style: const TextStyle(color: Hr.slate, fontSize: 12, fontWeight: FontWeight.w600)),
  );
}

/// Tabs like "Daily Attendance | Monthly View | Monthly Calendar"
class HrTabs extends StatelessWidget {
  const HrTabs({super.key, required this.tabs, required this.index, required this.onChanged});
  final List<String> tabs;
  final int index;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) => Wrap(spacing: 6, runSpacing: 6, children: [
    for (var i = 0; i < tabs.length; i++)
      InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => onChanged(i),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(color: i == index ? Hr.deep : const Color(0xFFEFF3F8), borderRadius: BorderRadius.circular(20)),
          child: Text(tabs[i], style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: i == index ? Colors.white : Hr.ink)),
        ),
      ),
  ]);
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
    height: 40,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: Hr.line)),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        isExpanded: true,
        value: items.contains(value) ? value : items.first,
        style: const TextStyle(fontSize: 12.5, color: Hr.ink, fontWeight: FontWeight.w700),
        items: [for (final i in items) DropdownMenuItem(value: i, child: Text(i, overflow: TextOverflow.ellipsis))],
        onChanged: (v) => v == null ? null : onChanged(v),
      ),
    ),
  );
}

/// Primary maroon button (+ Add Employee)
class HrButton extends StatelessWidget {
  const HrButton(this.text, this.icon, this.onTap, {super.key, this.color = Hr.deep});
  final String text;
  final IconData icon;
  final VoidCallback? onTap;
  final Color color;
  @override
  Widget build(BuildContext context) => FilledButton.icon(
    style: FilledButton.styleFrom(backgroundColor: color, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
    onPressed: onTap,
    icon: Icon(icon, size: 17),
    label: Text(text, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
  );
}

/// Key–value row used inside cards
Widget hrKv(String k, String v, {Color? color}) => Padding(
  padding: const EdgeInsets.only(bottom: 4),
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
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
  builder: (c) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.of(c).viewInsets.bottom),
    child: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
        child: StatefulBuilder(
          builder: (c2, set) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Hr.line, borderRadius: BorderRadius.circular(4)))),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Hr.ink)),
            const SizedBox(height: 14),
            body(c2, set),
          ]),
        ),
      ),
    ),
  ),
);
