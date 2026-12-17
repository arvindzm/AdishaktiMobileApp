import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../admin_accounts_services/accounts_service.dart';
import '../../admin_plot_screens/plot/booking_screen.dart' show BkUi;
import '../../admin_reports_models/reports_model.dart';
import '../../admin_reports_services/reports_service.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

/// 1. Payout Report
class PayoutReportScreen extends StatelessWidget {
  const PayoutReportScreen({super.key});

  @override
  Widget build(BuildContext context) => ReportShell(definition: ReportRegistry.payout);
}

// ═════════════════════════════════════════════════════════════════════
//  REPORT SHELL  –  shared by all 10 admin reports
//  ReportHeader · ReportsSidebar · FilterPanel · saved views · MetricStrip
//  ReportToolbar · ColumnChooser · ReportTable · ExportMenu · ReportState
// ═════════════════════════════════════════════════════════════════════
enum _St { initial, loading, ready, error, noAccess }

class ReportShell extends StatefulWidget {
  const ReportShell({super.key, required this.definition});
  final ReportDefinition definition;

  @override
  State<ReportShell> createState() => _ReportShellState();
}

class _ReportShellState extends State<ReportShell> {
  static const _maroon = BkUi.maroon;
  static const _rowH = 52.0;

  ReportDefinition get d => widget.definition;

  final Map<String, String> _f = {};
  final Map<String, TextEditingController> _ctrl = {};
  final Map<String, List<String>> _opts = {};
  final _search = TextEditingController();
  Set<String> _hidden = {};
  _St _st = _St.initial;
  String _error = '';
  ReportResult? _res;
  String? _view;
  String? _sortKey;
  bool _asc = true;
  int _page = 0;
  int _pageSize = 10;
  int _tab = 0;
  bool _filtersOpen = true;

  @override
  void initState() {
    super.initState();
    for (final x in d.filters) {
      if (x.type == RFType.text) _ctrl[x.key] = TextEditingController();
    }
    _hidden = {
      for (final c in d.columns)
        if (!c.visible) c.key
    };
    _restore();
    for (final x in d.filters) {
      if (x.type == RFType.select) {
        ReportsService.options(x.source).then((o) {
          if (mounted) setState(() => _opts[x.key] = o);
        }).catchError((_) {});
      }
    }
  }

  @override
  void dispose() {
    for (final c in _ctrl.values) {
      c.dispose();
    }
    _search.dispose();
    super.dispose();
  }

  // ───────────── persistence (latest filters + columns per report) ─────────────
  String get _kf => 'rpt_${d.id}_filters';
  String get _kc => 'rpt_${d.id}_hidden_cols';

  Future<void> _restore() async {
    var hadFilters = false;
    try {
      final p = await SharedPreferences.getInstance();
      final f = p.getString(_kf);
      if (f != null) {
        final m = Map<String, dynamic>.from(jsonDecode(f) as Map);
        m.forEach((k, v) => _f[k] = '$v');
        for (final e in _ctrl.entries) {
          e.value.text = _f[e.key] ?? '';
        }
        hadFilters = _f.values.any((v) => v.isNotEmpty);
      }
      final c = p.getStringList(_kc);
      if (c != null) _hidden = c.toSet();
    } catch (_) {}
    if (!mounted) return;
    setState(() {});
    if (d.autoRun || d.filters.isEmpty || hadFilters) _run();
  }

  Future<void> _save() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_kf, jsonEncode(_f));
      await p.setStringList(_kc, _hidden.toList());
    } catch (_) {}
  }

  // ───────────── actions ─────────────
  void _syncText() {
    for (final e in _ctrl.entries) {
      _f[e.key] = e.value.text.trim();
    }
  }

  Future<void> _run() async {
    _syncText();
    FocusScope.of(context).unfocus();
    setState(() {
      _st = _St.loading;
      _page = 0;
    });
    _save();
    try {
      final r = await ReportsService.run(d, Map.of(_f));
      if (!mounted) return;
      setState(() {
        _res = r;
        _st = _St.ready;
        _filtersOpen = r.rows.isEmpty;
      });
    } on ReportNoAccess catch (e) {
      if (mounted) {
        setState(() {
          _st = _St.noAccess;
          _error = e.message;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _st = _St.error;
          _error = BkUi.err(e);
        });
      }
    }
  }

  void _reset() {
    setState(() {
      _f.clear();
      for (final c in _ctrl.values) {
        c.clear();
      }
      _view = null;
      _search.clear();
      _sortKey = null;
    });
    _save();
    if (d.autoRun || d.filters.isEmpty) {
      _run();
    } else {
      setState(() => _st = _St.initial);
    }
  }

  void _applyView(RView v) {
    setState(() {
      _view = v.name;
      _f.addAll(v.values());
      for (final e in _ctrl.entries) {
        e.value.text = _f[e.key] ?? '';
      }
    });
    _run();
  }

  // ───────────── derived rows ─────────────
  List<RColumn> get _cols => _tab == 1 && d.breakdown != null ? d.breakdown!.columns : d.columns;

  List<ReportRow> get _baseRows {
    final rows = _res?.rows ?? const <ReportRow>[];
    if (_tab == 1 && d.breakdown != null) {
      final server = _res?.breakdown ?? const [];
      return (server.isNotEmpty ? server : d.breakdown!.build(rows)).map(ReportRow.new).toList();
    }
    return rows;
  }

  List<ReportRow> get _rows {
    var rows = _baseRows;
    final q = _search.text.trim().toLowerCase();
    if (q.isNotEmpty) {
      rows = rows.where((r) => _cols.any((c) => _fmt(r, c).toLowerCase().contains(q))).toList();
    }
    if (_sortKey != null) {
      final c = _cols.where((c) => c.key == _sortKey).firstOrNull;
      if (c != null) {
        rows = [...rows]..sort((a, b) {
          final x = a.sortValue(c), y = b.sortValue(c);
          final r = (x as Comparable).compareTo(y);
          return _asc ? r : -r;
        });
      }
    }
    return rows;
  }

  String _fmt(ReportRow r, RColumn c) {
    switch (c.type) {
      case RCType.money:
        return rMoney(r.n(c.keys));
      case RCType.number:
        final v = r.n(c.keys);
        return v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
      case RCType.percent:
        final v = r.n(c.keys);
        return '${v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1)}%';
      case RCType.date:
        final dt = r.date(c.keys);
        return dt == null ? r.s(c.keys) : BkUi.uiDate(dt);
      default:
        return r.s(c.keys);
    }
  }

  String _total(List<ReportRow> rows, RColumn c) {
    final v = rows.fold<double>(0, (a, r) => a + r.n(c.keys));
    return c.type == RCType.money ? rMoney(v) : (v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2));
  }

  // ───────────── export ─────────────
  String _table(String sep, List<ReportRow> rows) {
    final cols = _cols.where((c) => !_hidden.contains(c.key)).toList();
    String cell(String v) => sep == ',' && (v.contains(',') || v.contains('"')) ? '"${v.replaceAll('"', '""')}"' : v.replaceAll('\t', ' ');
    final b = StringBuffer()..writeln(cols.map((c) => cell(c.group.isEmpty ? c.label : '${c.group} ${c.label}')).join(sep));
    for (final r in rows) {
      b.writeln(cols.map((c) => cell(c.type == RCType.money ? r.n(c.keys).toStringAsFixed(2) : _fmt(r, c))).join(sep));
    }
    if (cols.any((c) => c.total)) {
      b.writeln(cols.map((c) => c.total ? _total(rows, c).replaceAll('₹', '').replaceAll(',', '') : (c == cols.first ? 'TOTAL' : '')).join(sep));
    }
    return b.toString();
  }

  Future<void> _export(String fmt) async {
    final rows = _rows;
    if (rows.isEmpty) return BkUi.toast(context, 'Nothing to export – run the report first', error: true);
    if (fmt == 'Print') return _printPreview(rows);
    final text = _table(fmt == 'CSV' ? ',' : '\t', rows);
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    final msg = switch (fmt) {
      'CSV' => 'CSV copied (${rows.length} rows) – paste into a .csv file or Google Sheets',
      'Excel' => 'Excel data copied (${rows.length} rows) – open Excel and press Ctrl+V',
      _ => '${rows.length} rows copied to clipboard',
    };
    BkUi.toast(context, msg);
  }

  void _printPreview(List<ReportRow> rows) {
    final cols = _cols.where((c) => !_hidden.contains(c.key)).toList();
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.all(12),
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
            decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [BkUi.maroon, BkUi.deep]), borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
            child: Row(children: [
              const Icon(Icons.print_rounded, color: BkUi.gold),
              const SizedBox(width: 8),
              const Expanded(child: Text('Print Preview', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16))),
              IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close_rounded, color: Colors.white)),
            ]),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('ADI SHAKTI COLONISER & HOMEBUILDERS PVT. LTD.',
                    style: TextStyle(fontWeight: FontWeight.w900, color: BkUi.maroon, fontSize: 13)),
                Text(d.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                Text('Generated ${BkUi.uiDate(DateTime.now())} • ${rows.length} records',
                    style: const TextStyle(color: BkUi.slate, fontSize: 11.5, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowHeight: 34,
                    dataRowMinHeight: 30,
                    dataRowMaxHeight: 40,
                    columnSpacing: 14,
                    border: TableBorder.all(color: BkUi.line),
                    headingRowColor: WidgetStateProperty.all(const Color(0xFFF6EFE8)),
                    columns: [
                      for (final c in cols)
                        DataColumn(
                            label: Text(c.group.isEmpty ? c.label : '${c.group} ${c.label}',
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900)))
                    ],
                    rows: [
                      for (final r in rows) DataRow(cells: [for (final c in cols) DataCell(Text(_fmt(r, c), style: const TextStyle(fontSize: 11)))]),
                    ],
                  ),
                ),
              ]),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Text(
              'Direct printer / PDF needs the "printing" package (pubspec). For now: copy to Excel and print, or take a screenshot.',
              style: TextStyle(fontSize: 11, color: Color(0xFF7A5418), fontWeight: FontWeight.w600),
            ),
          ),
        ]),
      ),
    );
  }

  // ───────────── header actions ─────────────
  Future<void> _action(RAction a) async {
    if (a.id == 'go-pay') return context.go('/admin/accounts/pay-payout');
    if (a.id == 'run-closing') {
      final now = DateTime.now();
      final m = int.tryParse(_f['month'] ?? '') ?? now.month;
      final y = int.tryParse(_f['year'] ?? '') ?? now.year;
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Run Payout Closing?', style: TextStyle(fontWeight: FontWeight.w900, color: BkUi.maroon)),
          content: Text('Closing will be generated for ${ReportRegistry.monthName(m)} $y.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(
                style: FilledButton.styleFrom(backgroundColor: BkUi.maroon),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Run Closing')),
          ],
        ),
      );
      if (ok != true) return;
      try {
        final msg = await AccountsService.runPayoutClosing(m, y);
        if (!mounted) return;
        BkUi.toast(context, msg);
        _run();
      } catch (e) {
        if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
      }
    }
  }

  // ═════════════════════════ BUILD ═════════════════════════
  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    final pages = (rows.length / _pageSize).ceil().clamp(1, 9999);
    if (_page >= pages) _page = pages - 1;
    final pageRows = rows.skip(_page * _pageSize).take(_pageSize).toList();
    return Scaffold(
      backgroundColor: BkUi.cream,
      drawer: const AdminDrawer(),
      appBar: AdminPremiumAppBar(title: d.title, icon: d.icon),
      bottomNavigationBar: const AdminBottomNavBar(currentIndex: 0),
      body: RefreshIndicator(
        color: _maroon,
        onRefresh: () async => _st == _St.initial ? null : _run(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 30),
          children: [
            _header(),
            if (_res?.demo == true && _st == _St.ready) _demoBanner(),
            if (d.views.isNotEmpty) _savedViews(),
            if (d.filters.isNotEmpty) _filterPanel(),
            if (_st == _St.ready && (d.kpis.isNotEmpty || (_res?.kpis.isNotEmpty ?? false))) _metrics(),
            if (_st == _St.ready && d.breakdown != null) _tabs(),
            if (_st == _St.ready) _toolbar(rows.length),
            const SizedBox(height: 10),
            switch (_st) {
              _St.initial => _state(Icons.tune_rounded, 'Select filters to run the report',
                  'Choose the filters above (or a saved view) and tap Run Report.', 'Run Report', _run),
              _St.loading => _skeleton(),
              _St.error => _state(Icons.cloud_off_rounded, 'Could not load report', _error, 'Retry', _run),
              _St.noAccess => _state(Icons.lock_outline_rounded, 'No access', _error, null, null),
              _St.ready => rows.isEmpty
                  ? _state(Icons.search_off_rounded, 'No records found',
                  _search.text.isNotEmpty ? 'Nothing matches "${_search.text}".' : 'No data for the selected filters.', 'Clear filters', _reset)
                  : _table2(pageRows, rows),
            },
            if (_st == _St.ready && rows.isNotEmpty) _pager(rows.length, pages),
          ],
        ),
      ),
    );
  }

  // ── ReportHeader ──
  Widget _header() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [BkUi.maroon, BkUi.deep], begin: Alignment.topLeft, end: Alignment.bottomRight),
      borderRadius: BorderRadius.circular(20),
      boxShadow: [BoxShadow(color: BkUi.maroon.withValues(alpha: 0.25), blurRadius: 14, offset: const Offset(0, 6))],
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
          child: Icon(d.icon, color: BkUi.gold, size: 24),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(d.category.toUpperCase(),
                style: const TextStyle(color: BkUi.goldLight, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1)),
            const SizedBox(height: 2),
            Text(d.title, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
            const SizedBox(height: 3),
            Text(d.description, style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 12, fontWeight: FontWeight.w500)),
          ]),
        ),
      ]),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: [
        _hBtn('All Reports', Icons.dashboard_customize_rounded, _reportsSidebar),
        _exportMenu(),
        for (final a in d.actions) _hBtn(a.label, a.icon, () => _action(a), filled: true),
      ]),
    ]),
  );

  Widget _hBtn(String label, IconData icon, VoidCallback onTap, {bool filled = false}) => Material(
    color: filled ? BkUi.gold : Colors.white.withValues(alpha: 0.12),
    borderRadius: BorderRadius.circular(12),
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 16, color: filled ? BkUi.deep : BkUi.gold),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(color: filled ? BkUi.deep : Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
        ]),
      ),
    ),
  );

  // ── ExportMenu ──
  Widget _exportMenu() => PopupMenuButton<String>(
    onSelected: _export,
    color: Colors.white,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    itemBuilder: (_) => [
      for (final e in d.exports)
        PopupMenuItem(
          value: e,
          child: Row(children: [
            Icon(
                switch (e) {
                  'CSV' => Icons.description_outlined,
                  'Excel' => Icons.table_chart_outlined,
                  'Print' => Icons.print_outlined,
                  _ => Icons.copy_rounded,
                },
                size: 18,
                color: BkUi.maroon),
            const SizedBox(width: 10),
            Text(e == 'Excel' ? 'Export to Excel' : (e == 'CSV' ? 'Export CSV' : e), style: const TextStyle(fontWeight: FontWeight.w700)),
          ]),
        ),
    ],
    child: IgnorePointer(child: _hBtn('Export', Icons.download_rounded, () {})),
  );

  // ── ReportsSidebar (all reports, grouped) ──
  void _reportsSidebar() {
    final cats = <String, List<ReportDefinition>>{};
    for (final r in ReportRegistry.all) {
      cats.putIfAbsent(r.category, () => []).add(r);
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.92,
        builder: (_, sc) => ListView(controller: sc, padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: BkUi.line, borderRadius: BorderRadius.circular(4)))),
          const SizedBox(height: 12),
          const Text('Reports', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: BkUi.maroon)),
          const Text('Choose a report to open', style: TextStyle(color: BkUi.slate, fontWeight: FontWeight.w600)),
          for (final e in cats.entries) ...[
            const SizedBox(height: 14),
            Text(e.key.toUpperCase(), style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: BkUi.goldDark, letterSpacing: 1)),
            const SizedBox(height: 6),
            for (final r in e.value)
              Container(
                margin: const EdgeInsets.only(bottom: 6),
                decoration: BoxDecoration(
                  color: r.id == d.id ? BkUi.maroon.withValues(alpha: 0.07) : const Color(0xFFFAF7F5),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: r.id == d.id ? BkUi.maroon.withValues(alpha: 0.4) : BkUi.line),
                ),
                child: ListTile(
                  dense: true,
                  leading: Icon(r.icon, color: BkUi.maroon),
                  title: Text(r.title, style: const TextStyle(fontWeight: FontWeight.w800, color: BkUi.ink)),
                  subtitle: Text(r.description, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5)),
                  trailing:
                  r.id == d.id ? const Icon(Icons.check_circle_rounded, color: BkUi.green, size: 20) : const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.pop(ctx);
                    if (r.id != d.id) context.go(r.route);
                  },
                ),
              ),
          ],
        ]),
      ),
    );
  }

  Widget _demoBanner() => Container(
    margin: const EdgeInsets.only(top: 10),
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
        color: const Color(0xFFFBF3E4), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFF3E3B5))),
    child: const Row(children: [
      Icon(Icons.info_outline_rounded, color: Color(0xFFB7832F), size: 20),
      SizedBox(width: 8),
      Expanded(
        child: Text('Demo data – this report\'s backend API is not ready yet. Real data will show automatically once the API is live.',
            style: TextStyle(fontSize: 11.8, color: Color(0xFF8A6420), fontWeight: FontWeight.w700)),
      ),
    ]),
  );

  // ── Saved views ──
  Widget _savedViews() => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: SizedBox(
      height: 34,
      child: ListView(scrollDirection: Axis.horizontal, children: [
        const Center(
          child: Padding(
            padding: EdgeInsets.only(right: 8),
            child: Row(children: [
              Icon(Icons.bookmarks_outlined, size: 16, color: BkUi.slate),
              SizedBox(width: 4),
              Text('Views', style: TextStyle(fontSize: 12, color: BkUi.slate, fontWeight: FontWeight.w800)),
            ]),
          ),
        ),
        for (final v in d.views)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(v.name),
              selected: _view == v.name,
              onSelected: (_) => _applyView(v),
              showCheckmark: false,
              selectedColor: BkUi.maroon,
              backgroundColor: Colors.white,
              side: BorderSide(color: _view == v.name ? BkUi.maroon : BkUi.line),
              labelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _view == v.name ? Colors.white : BkUi.ink),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
          ),
      ]),
    ),
  );

  // ── FilterPanel ──
  Widget _filterPanel() {
    _syncText();
    final active = _f.values.where((v) => v.trim().isNotEmpty).length;
    final fields = [for (final x in d.filters) _field(x)];
    return Container(
      margin: const EdgeInsets.only(top: 12),
      decoration: BkUi.card(),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        InkWell(
          onTap: () => setState(() => _filtersOpen = !_filtersOpen),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              const Icon(Icons.filter_alt_rounded, color: BkUi.maroon, size: 20),
              const SizedBox(width: 8),
              const Text('Filters', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: BkUi.ink)),
              if (active > 0) ...[const SizedBox(width: 8), BkUi.pill('$active active', BkUi.maroon)],
              const Spacer(),
              Icon(_filtersOpen ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: BkUi.slate),
            ]),
          ),
        ),
        if (_filtersOpen)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (var i = 0; i < fields.length; i += 2) i + 1 < fields.length ? BkUi.two(fields[i], fields[i + 1]) : fields[i],
              const SizedBox(height: 14),
              Row(children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: BkUi.slate,
                        side: const BorderSide(color: BkUi.line),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: _reset,
                      icon: const Icon(Icons.restart_alt_rounded),
                      label: const Text('Reset', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                    flex: 2, child: BkUi.primaryButton('Run Report', Icons.play_arrow_rounded, _st == _St.loading, _st == _St.loading ? null : _run)),
              ]),
            ]),
          ),
      ]),
    );
  }

  Widget _field(RFilter x) {
    switch (x.type) {
      case RFType.text:
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          BkUi.label(x.label),
          TextField(
            controller: _ctrl[x.key],
            textCapitalization: TextCapitalization.characters,
            onSubmitted: (_) => _run(),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: BkUi.ink),
            decoration: BkUi.deco('Enter ${x.label}', x.icon),
          ),
        ]);
      case RFType.date:
        final v = DateTime.tryParse(_f[x.key] ?? '');
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          BkUi.label(x.label),
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () async {
              final p = await BkUi.date(context, v ?? DateTime.now());
              if (p != null) {
                setState(() {
                  _f[x.key] = rDate(p);
                  _view = null;
                });
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
              decoration:
              BoxDecoration(color: const Color(0xFFFAF6F0), borderRadius: BorderRadius.circular(14), border: Border.all(color: BkUi.line)),
              child: Row(children: [
                Icon(x.icon, size: 19, color: BkUi.goldDark),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(v == null ? 'dd/mm/yyyy' : BkUi.uiDate(v),
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: v == null ? const Color(0xFFB8ABA5) : BkUi.ink)),
                ),
                if (v != null)
                  InkWell(onTap: () => setState(() => _f.remove(x.key)), child: const Icon(Icons.close_rounded, size: 18, color: BkUi.slate)),
              ]),
            ),
          ),
        ]);
      case RFType.month:
        final names = ReportRegistry.monthNames;
        final m = int.tryParse(_f[x.key] ?? '');
        return BkUi.drop(x.label, x.icon, m == null ? 'All Months' : names[m - 1], ['All Months', ...names], (v) {
          setState(() => _f[x.key] = v == null || v == 'All Months' ? '' : '${names.indexOf(v) + 1}');
        });
      case RFType.year:
        final years = [for (var y = DateTime.now().year + 1; y >= 2022; y--) '$y'];
        final cur = _f[x.key] ?? '';
        return BkUi.drop(x.label, x.icon, cur.isEmpty ? 'All Years' : cur, ['All Years', ...years], (v) {
          setState(() => _f[x.key] = v == null || v == 'All Years' ? '' : v);
        });
      case RFType.select:
        final opts = _opts[x.key] ?? const <String>[];
        final cur = _f[x.key] ?? '';
        final all = 'All';
        final items = [all, ...opts, if (cur.isNotEmpty && !opts.contains(cur)) cur];
        return BkUi.drop(x.label, x.icon, cur.isEmpty ? all : cur, items, (v) => setState(() => _f[x.key] = v == null || v == all ? '' : v));
    }
  }

  // ── MetricStrip ──
  static const _kpiStyle = [
    (Icons.receipt_long_rounded, Color(0xFF6B0F1A)),
    (Icons.trending_up_rounded, Color(0xFF3F5E78)),
    (Icons.remove_circle_outline_rounded, Color(0xFFB7832F)),
    (Icons.payments_rounded, Color(0xFF2F7D52)),
  ];

  Widget _metrics() {
    final rows = _res?.rows ?? const <ReportRow>[];
    // Backend KPIs (exact numbers from server) when available, else local KPIs
    final server = _res?.kpis ?? const [];
    final items = server.isNotEmpty
        ? [
      for (var i = 0; i < server.length; i++)
        RKpi(server[i].label, _kpiStyle[i % _kpiStyle.length].$1, _kpiStyle[i % _kpiStyle.length].$2, (_, __) => server[i].text),
    ]
        : d.kpis;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SizedBox(
        height: 92,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (_, i) {
            final k = items[i];
            return Container(
              width: 150,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border(left: BorderSide(color: k.color, width: 4)),
                boxShadow: const [BoxShadow(color: Color(0x0F000000), blurRadius: 10, offset: Offset(0, 4))],
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Row(children: [
                  Icon(k.icon, size: 16, color: k.color),
                  const SizedBox(width: 5),
                  Expanded(
                      child: Text(k.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11, color: BkUi.slate, fontWeight: FontWeight.w800))),
                ]),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(k.value(rows, _f), style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: k.color)),
                ),
              ]),
            );
          },
        ),
      ),
    );
  }

  Widget _tabs() {
    final b = d.breakdown!;
    final n0 = _res?.rows.length ?? 0;
    final n1 = (_res?.breakdown.isNotEmpty ?? false) ? _res!.breakdown.length : b.build(_res?.rows ?? const []).length;
    Widget t(int i, String label, int n) => Expanded(
      child: GestureDetector(
        onTap: () => setState(() {
          _tab = i;
          _page = 0;
          _sortKey = null;
        }),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: _tab == i ? BkUi.maroon : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: _tab == i ? Colors.white : BkUi.ink)),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
              decoration: BoxDecoration(color: _tab == i ? BkUi.gold : BkUi.line, borderRadius: BorderRadius.circular(10)),
              child: Text('$n', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: _tab == i ? BkUi.deep : BkUi.slate)),
            ),
          ]),
        ),
      ),
    );
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: BkUi.line)),
      child: Row(children: [t(0, 'All Bookings', n0), t(1, b.title, n1)]),
    );
  }

  // ── ReportToolbar ──
  Widget _toolbar(int count) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Row(children: [
      Expanded(
        child: SizedBox(
          height: 46,
          child: TextField(
            controller: _search,
            onChanged: (_) => setState(() => _page = 0),
            decoration: BkUi.deco('Search in table…', Icons.search_rounded).copyWith(
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                icon: const Icon(Icons.close_rounded, size: 18),
                onPressed: () => setState(() => _search.clear()),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(width: 8),
      _squareBtn(Icons.view_column_rounded, 'Columns', _columnChooser),
    ]),
  );

  Widget _squareBtn(IconData icon, String tip, VoidCallback onTap) => Tooltip(
    message: tip,
    child: Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: BkUi.line)),
          child: Row(children: [
            Icon(icon, size: 19, color: BkUi.maroon),
            const SizedBox(width: 5),
            Text(tip, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: BkUi.maroon)),
          ]),
        ),
      ),
    ),
  );

  // ── ColumnChooser ──
  void _columnChooser() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.8),
            child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 14, 16, 16), children: [
              Row(children: [
                const Expanded(child: Text('Columns', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: BkUi.maroon))),
                TextButton(
                  onPressed: () {
                    set(() => _hidden = {
                      for (final c in d.columns)
                        if (!c.visible) c.key
                    });
                    setState(() {});
                    _save();
                  },
                  child: const Text('Default'),
                ),
              ]),
              const Text('Identity column always stays pinned on the left.', style: TextStyle(fontSize: 12, color: BkUi.slate)),
              const SizedBox(height: 6),
              for (final c in _cols)
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  activeColor: BkUi.maroon,
                  value: c.pinned || !_hidden.contains(c.key),
                  onChanged: c.pinned
                      ? null
                      : (v) {
                    set(() => v == true ? _hidden.remove(c.key) : _hidden.add(c.key));
                    setState(() {});
                    _save();
                  },
                  title: Text(c.group.isEmpty ? c.label : '${c.group} • ${c.label}', style: const TextStyle(fontWeight: FontWeight.w700)),
                  secondary: c.pinned ? const Icon(Icons.push_pin_rounded, size: 18, color: BkUi.goldDark) : null,
                ),
            ]),
          ),
        ),
      ),
    );
  }

  // ── ReportTable (pinned identity column + scrollable rest) ──
  Widget _table2(List<ReportRow> pageRows, List<ReportRow> allRows) {
    final cols = _cols;
    final pin = cols.firstWhere((c) => c.pinned, orElse: () => cols.first);
    final rest = cols.where((c) => c != pin && !_hidden.contains(c.key)).toList();
    final hasTotals = cols.any((c) => c.total);
    final hasGroups = rest.any((c) => c.group.isNotEmpty);
    final start = _page * _pageSize;

    Widget headCell(RColumn c, double w, {bool pinned = false}) {
      final sorted = _sortKey == c.key;
      return InkWell(
        onTap: () => setState(() {
          if (_sortKey == c.key) {
            if (_asc) {
              _asc = false;
            } else {
              _sortKey = null;
            }
          } else {
            _sortKey = c.key;
            _asc = true;
          }
        }),
        child: Container(
          width: w,
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: _isNum(c) ? Alignment.centerRight : Alignment.centerLeft,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Flexible(
              child: Text((pinned ? (c.group.isEmpty ? '' : '') : '') + c.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w900)),
            ),
            const SizedBox(width: 2),
            Icon(sorted ? (_asc ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded) : Icons.unfold_more_rounded,
                size: 13, color: sorted ? BkUi.gold : Colors.white54),
          ]),
        ),
      );
    }

    Widget cell(ReportRow r, RColumn c, double w, int i) {
      final v = _fmt(r, c);
      Widget child;
      if (c.type == RCType.status && v.isNotEmpty) {
        final col = _statusColor(v);
        child = Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(color: col.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
          child: Text(v, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: col)),
        );
      } else {
        child = Text(v.isEmpty ? '—' : v,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: _isNum(c) ? TextAlign.right : TextAlign.left,
            style: TextStyle(
                fontSize: 12,
                fontWeight: c.type == RCType.money ? FontWeight.w800 : FontWeight.w600,
                color: c.type == RCType.money && r.n(c.keys) < 0 ? BkUi.red : BkUi.ink));
      }
      return Container(
        width: w,
        height: _rowH,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: _isNum(c) ? Alignment.centerRight : Alignment.centerLeft,
        child: child,
      );
    }

    Color rowBg(int i) => i.isEven ? Colors.white : const Color(0xFFFBF8F6);

    // pinned column
    final pinCol = Column(children: [
      if (hasGroups) Container(width: pin.width, height: 26, color: BkUi.deep),
      Container(color: BkUi.maroon, child: headCell(pin, pin.width, pinned: true)),
      for (var i = 0; i < pageRows.length; i++)
        InkWell(
          onTap: () => _details(pageRows[i]),
          child: Container(
            color: rowBg(i),
            child: Row(children: [
              Container(
                width: 26,
                height: _rowH,
                alignment: Alignment.center,
                child: Text('${start + i + 1}', style: const TextStyle(fontSize: 10, color: BkUi.slate, fontWeight: FontWeight.w800)),
              ),
              DefaultTextStyle.merge(
                style: const TextStyle(color: BkUi.maroon),
                child: SizedBox(
                  width: pin.width - 26,
                  height: _rowH,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(_fmt(pageRows[i], pin).isEmpty ? '—' : _fmt(pageRows[i], pin),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: BkUi.maroon)),
                  ),
                ),
              ),
            ]),
          ),
        ),
      if (hasTotals)
        Container(
          width: pin.width,
          height: _rowH,
          color: const Color(0xFFF6EFE8),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.centerLeft,
          child: Text('TOTAL (${allRows.length})', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: BkUi.maroon)),
        ),
    ]);

    // group header row
    List<Widget> groupRow() {
      final out = <Widget>[];
      var i = 0;
      while (i < rest.length) {
        final g = rest[i].group;
        var w = 0.0;
        while (i < rest.length && rest[i].group == g) {
          w += rest[i].width;
          i++;
        }
        out.add(Container(
          width: w,
          height: 26,
          alignment: Alignment.center,
          decoration: const BoxDecoration(color: BkUi.deep, border: Border(left: BorderSide(color: Colors.white24))),
          child: Text(g.toUpperCase(), style: const TextStyle(fontSize: 10.5, color: BkUi.gold, fontWeight: FontWeight.w900, letterSpacing: 0.8)),
        ));
      }
      return out;
    }

    final scroll = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (hasGroups) Row(children: groupRow()),
        Container(color: BkUi.maroon, child: Row(children: [for (final c in rest) headCell(c, c.width)])),
        for (var i = 0; i < pageRows.length; i++)
          InkWell(
            onTap: () => _details(pageRows[i]),
            child: Container(color: rowBg(i), child: Row(children: [for (final c in rest) cell(pageRows[i], c, c.width, i)])),
          ),
        if (hasTotals)
          Container(
            color: const Color(0xFFF6EFE8),
            child: Row(children: [
              for (final c in rest)
                Container(
                  width: c.width,
                  height: _rowH,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  alignment: Alignment.centerRight,
                  child: c.total
                      ? FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(_total(allRows, c), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: BkUi.maroon)),
                  )
                      : null,
                ),
            ]),
          ),
      ]),
    );

    return Container(
      decoration: BkUi.card(),
      clipBehavior: Clip.antiAlias,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          decoration: const BoxDecoration(boxShadow: [BoxShadow(color: Color(0x1A000000), blurRadius: 6, offset: Offset(2, 0))]),
          child: pinCol,
        ),
        Expanded(child: scroll),
      ]),
    );
  }

  bool _isNum(RColumn c) => c.type == RCType.money || c.type == RCType.number || c.type == RCType.percent;

  Color _statusColor(String s) {
    final l = s.toLowerCase();
    if (l.contains('bounce') || l.contains('cancel') || l.contains('reject') || l.contains('overdue') || l.contains('fail')) return BkUi.red;
    if (l.contains('pending') || l.contains('due') || l.contains('payable') || l.contains('progress') || l.contains('hold')) return BkUi.goldDark;
    if (l.contains('paid') || l.contains('verif') || l.contains('complet') || l.contains('achiev') || l.contains('book') || l.contains('active')) {
      return BkUi.green;
    }
    return BkUi.blue;
  }

  // ── row details (View Details) ──
  void _details(ReportRow r) {
    final cols = _cols;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.85),
          child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(18, 12, 18, 20), children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: BkUi.line, borderRadius: BorderRadius.circular(4)))),
            const SizedBox(height: 12),
            Row(children: [
              Icon(d.icon, color: BkUi.maroon),
              const SizedBox(width: 8),
              Expanded(child: Text(_fmt(r, cols.first), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: BkUi.ink))),
              IconButton(
                tooltip: 'Copy',
                onPressed: () {
                  Clipboard.setData(
                      ClipboardData(text: [for (final c in cols) '${c.group.isEmpty ? '' : '${c.group} '}${c.label}: ${_fmt(r, c)}'].join('\n')));
                  BkUi.toast(context, 'Details copied');
                },
                icon: const Icon(Icons.copy_rounded, color: BkUi.slate, size: 20),
              ),
            ]),
            const SizedBox(height: 8),
            for (final c in cols)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: BkUi.line))),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                      child: Text(c.group.isEmpty ? c.label : '${c.group} • ${c.label}',
                          style: const TextStyle(color: BkUi.slate, fontWeight: FontWeight.w700, fontSize: 13))),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(_fmt(r, c).isEmpty ? '—' : _fmt(r, c),
                        textAlign: TextAlign.right,
                        style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 13.5,
                            color: c.type == RCType.status ? _statusColor(_fmt(r, c)) : (c.type == RCType.money ? BkUi.maroon : BkUi.ink))),
                  ),
                ]),
              ),
            ..._transactions(r),
          ]),
        ),
      ),
    );
  }

  /// "Commission Transactions" inside a payout row (website: Booking · Plot · Gross · TDS · Admin · Net)
  List<Widget> _transactions(ReportRow r) {
    final t = r.raw['transactions'] ?? r.raw['commissionTransactions'] ?? r.raw['details'];
    if (t is! List || t.isEmpty) return const [];
    final rows = t.whereType<Map>().map((e) => ReportRow(Map<String, dynamic>.from(e))).toList();
    const h = TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Colors.white);
    const c = TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: BkUi.ink);
    String m(ReportRow x, List<String> k) => rMoney(x.n(k));
    return [
      const SizedBox(height: 16),
      Text('Commission Transactions (${rows.length})', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: BkUi.maroon)),
      const SizedBox(height: 8),
      ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowHeight: 36,
            dataRowMinHeight: 34,
            dataRowMaxHeight: 44,
            columnSpacing: 16,
            headingRowColor: WidgetStateProperty.all(BkUi.maroon),
            columns: const [
              DataColumn(label: Text('Booking', style: h)),
              DataColumn(label: Text('Plot', style: h)),
              DataColumn(label: Text('Gross', style: h), numeric: true),
              DataColumn(label: Text('TDS', style: h), numeric: true),
              DataColumn(label: Text('Admin', style: h), numeric: true),
              DataColumn(label: Text('Net', style: h), numeric: true),
            ],
            rows: [
              for (final x in rows)
                DataRow(cells: [
                  DataCell(Text(x.s(['bookingNo', 'bookingNumber', 'booking']), style: c)),
                  DataCell(Text(x.s(['plot', 'plotNumber', 'plotNo', 'plotInfo']), style: c)),
                  DataCell(Text(m(x, ['gross', 'grossAmount', 'grossCommission', 'commission']), style: c)),
                  DataCell(Text(m(x, ['tds', 'tdsAmount']), style: c)),
                  DataCell(Text(m(x, ['admin', 'adminCharge', 'adminCharges']), style: c)),
                  DataCell(Text(m(x, ['net', 'netAmount', 'netPayable']), style: c.copyWith(color: BkUi.green, fontWeight: FontWeight.w900))),
                ]),
            ],
          ),
        ),
      ),
    ];
  }

  // ── pagination ──
  Widget _pager(int total, int pages) {
    final from = _page * _pageSize + 1;
    final to = ((_page + 1) * _pageSize).clamp(0, total);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(children: [
        Text('$from–$to of $total', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: BkUi.slate)),
        const SizedBox(width: 8),
        PopupMenuButton<int>(
          initialValue: _pageSize,
          onSelected: (v) => setState(() {
            _pageSize = v;
            _page = 0;
          }),
          itemBuilder: (_) => [
            for (final n in [10, 25, 50, 100]) PopupMenuItem(value: n, child: Text('$n / page'))
          ],
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: BkUi.line)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text('$_pageSize / page', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
              const Icon(Icons.arrow_drop_down_rounded, size: 18),
            ]),
          ),
        ),
        const Spacer(),
        _pageBtn(Icons.chevron_left_rounded, _page > 0 ? () => setState(() => _page--) : null),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text('${_page + 1} / $pages', style: const TextStyle(fontWeight: FontWeight.w900, color: BkUi.maroon)),
        ),
        _pageBtn(Icons.chevron_right_rounded, _page < pages - 1 ? () => setState(() => _page++) : null),
      ]),
    );
  }

  Widget _pageBtn(IconData icon, VoidCallback? onTap) => Material(
    color: onTap == null ? const Color(0xFFF6F0E8) : BkUi.maroon,
    borderRadius: BorderRadius.circular(10),
    child: InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: SizedBox(width: 34, height: 34, child: Icon(icon, color: onTap == null ? BkUi.slate : Colors.white)),
    ),
  );

  // ── ReportState ──
  Widget _state(IconData icon, String title, String text, String? btn, VoidCallback? onTap) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
    decoration: BkUi.card(),
    child: Column(children: [
      Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(color: BkUi.maroon.withValues(alpha: 0.07), shape: BoxShape.circle),
        child: Icon(icon, size: 32, color: BkUi.maroon),
      ),
      const SizedBox(height: 12),
      Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: BkUi.ink)),
      const SizedBox(height: 4),
      Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: BkUi.slate, fontWeight: FontWeight.w600)),
      if (btn != null && onTap != null) ...[
        const SizedBox(height: 16),
        SizedBox(
          height: 44,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: BkUi.maroon, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: onTap,
            icon: Icon(btn == 'Retry' ? Icons.refresh_rounded : (btn == 'Run Report' ? Icons.play_arrow_rounded : Icons.filter_alt_off_rounded)),
            label: Text(btn, style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
        ),
      ],
    ]),
  );

  Widget _skeleton() => Container(
    decoration: BkUi.card(),
    clipBehavior: Clip.antiAlias,
    child: Column(children: [
      Container(height: 44, color: BkUi.maroon.withValues(alpha: 0.85)),
      for (var i = 0; i < 6; i++)
        Container(
          height: _rowH,
          color: i.isEven ? Colors.white : const Color(0xFFFBF8F6),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(children: [
            for (final w in [90.0, 70.0, 60.0])
              Container(
                width: w,
                height: 11,
                margin: const EdgeInsets.only(right: 18),
                decoration: BoxDecoration(color: const Color(0xFFEDE4E0), borderRadius: BorderRadius.circular(6)),
              ),
          ]),
        ),
    ]),
  );
}
