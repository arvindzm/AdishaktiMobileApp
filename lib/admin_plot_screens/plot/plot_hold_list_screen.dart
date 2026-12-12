import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../admin_plot_models/booking_model.dart';
import '../../admin_plot_services/booking_service.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';
import 'booking_screen.dart' show BkUi, PlotFinder;

/// Plot Hold List  –  GET /api/plots/hold
class PlotHoldListScreen extends StatefulWidget {
  const PlotHoldListScreen({super.key});

  @override
  State<PlotHoldListScreen> createState() => _PlotHoldListScreenState();
}

class _PlotHoldListScreenState extends State<PlotHoldListScreen> {
  final _search = TextEditingController();
  PlotFilter _f = const PlotFilter();
  List<PlotHoldRecord> _all = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final l = await BookingService.holds();
      if (mounted) setState(() => _all = l);
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// PUT /plot-requests/:id/(approve|reject|release|convert-to-booking)
  Widget _act(PlotHoldRecord h, String action, String label, IconData icon, Color color) => OutlinedButton.icon(
    style: OutlinedButton.styleFrom(
      foregroundColor: color,
      side: BorderSide(color: color.withValues(alpha: 0.45)),
      backgroundColor: color.withValues(alpha: 0.06),
      visualDensity: VisualDensity.compact,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    onPressed: () async {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('$label?', style: TextStyle(fontWeight: FontWeight.w900, color: color)),
          content: Text('Plot ${h.plotNumber} • ${h.customerName}'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No')),
            FilledButton(style: FilledButton.styleFrom(backgroundColor: color), onPressed: () => Navigator.pop(ctx, true), child: Text(label)),
          ],
        ),
      );
      if (ok != true || !mounted) return;
      try {
        final m = await BookingService.holdAction(h.id, action);
        if (!mounted) return;
        BkUi.toast(context, m);
        if (action == 'convert-to-booking') {
          context.go('/admin/plot/booking');
        } else {
          _load();
        }
      } catch (e) {
        if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
      }
    },
    icon: Icon(icon, size: 16),
    label: Text(label, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
  );

  @override
  Widget build(BuildContext context) {
    final q = _search.text.trim().toLowerCase();
    final list = _all
        .where((h) => _f.matches(site: h.siteName, sector: h.sector, block: h.block, plotNumber: h.plotNumber))
        .where((h) => q.isEmpty || [h.plotNumber, h.siteName, h.customerName, h.mobile].any((x) => x.toLowerCase().contains(q)))
        .toList();
    final token = _all.fold<double>(0, (a, h) => a + h.tokenAmount);
    return Scaffold(
      backgroundColor: BkUi.cream,
      drawer: const AdminDrawer(),
      appBar: const AdminPremiumAppBar(title: 'Plot Hold List', icon: Icons.list_alt_rounded),
      bottomNavigationBar: const AdminBottomNavBar(currentIndex: 1),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: BkUi.maroon,
        foregroundColor: Colors.white,
        onPressed: () => context.go('/admin/plot/hold'),
        icon: const Icon(Icons.add_rounded, color: BkUi.goldLight),
        label: const Text('Hold Plot', style: TextStyle(fontWeight: FontWeight.w900)),
      ),
      body: RefreshIndicator(
        color: BkUi.maroon,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 90),
          children: [
            BkUi.hero(Icons.front_hand_rounded, 'Hold & Approval Requests', '${_all.length} request(s) • Token ${BkUi.rs(token)}'),
            PlotFinder(
              title: 'Search & Filter',
              buttonLabel: 'Search',
              filterMode: true,
              initiallyOpen: false,
              onSubmit: (f) => setState(() => _f = f),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: BkUi.deco('Search plot, site, customer, mobile...', Icons.search_rounded).copyWith(fillColor: Colors.white),
            ),
            if (_loading && _all.isEmpty)
              const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: BkUi.maroon)))
            else if (list.isEmpty)
              BkUi.empty(Icons.front_hand_outlined, _all.isEmpty ? 'No plot on hold' : 'Nothing matches your search')
            else
              for (final h in list)
                Container(
                  margin: const EdgeInsets.only(top: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BkUi.card(),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(color: BkUi.goldDark.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(13)),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          const Text('PLOT', style: TextStyle(fontSize: 7.5, color: BkUi.goldDark, fontWeight: FontWeight.w900)),
                          FittedBox(child: Text(h.plotNumber, style: const TextStyle(fontSize: 13, color: BkUi.ink, fontWeight: FontWeight.w900))),
                        ]),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(h.customerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: BkUi.ink)),
                          Text('${h.siteName}  •  ${h.mobile}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12, color: BkUi.slate, fontWeight: FontWeight.w700)),
                        ]),
                      ),
                      BkUi.pill(h.isExpired ? 'Expired' : h.status,
                          h.isExpired ? BkUi.red : (h.status.toLowerCase().contains('pending') ? BkUi.blue : BkUi.goldDark)),
                    ]),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: BkUi.cream, borderRadius: BorderRadius.circular(12)),
                      child: Column(children: [
                        BkUi.kv('Hold Period', '${h.holdDate}  →  ${h.expiryDate.isEmpty ? '—' : h.expiryDate}'),
                        BkUi.kv('Token Amount', BkUi.rs(h.tokenAmount), color: BkUi.green),
                        if (h.remark.isNotEmpty) BkUi.kv('Remark', h.remark),
                      ]),
                    ),
                    const SizedBox(height: 8),
                    Wrap(alignment: WrapAlignment.end, spacing: 6, runSpacing: 6, children: [
                      if (h.status.toLowerCase().contains('pending')) ...[
                        _act(h, 'approve', 'Approve', Icons.check_circle_outline_rounded, BkUi.green),
                        _act(h, 'reject', 'Reject', Icons.highlight_off_rounded, BkUi.red),
                      ],
                      if (!h.status.toLowerCase().contains('releas') &&
                          !h.status.toLowerCase().contains('reject') &&
                          !h.status.toLowerCase().contains('convert'))
                        _act(h, 'release', 'Release', Icons.lock_open_rounded, BkUi.goldDark),
                      if (!h.status.toLowerCase().contains('releas') &&
                          !h.status.toLowerCase().contains('reject') &&
                          !h.status.toLowerCase().contains('convert'))
                        _act(h, 'convert-to-booking', 'Convert to Booking', Icons.book_online_rounded, BkUi.maroon),
                    ]),
                  ]),
                ),
          ],
        ),
      ),
    );
  }
}
