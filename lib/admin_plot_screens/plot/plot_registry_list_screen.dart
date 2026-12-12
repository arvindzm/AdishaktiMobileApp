import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../admin_plot_models/booking_model.dart';
import '../../admin_plot_services/booking_service.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';
import 'booking_screen.dart' show BkUi, PlotFinder;

/// Plot Registry List  –  GET /api/plots/registries
class PlotRegistryListScreen extends StatefulWidget {
  const PlotRegistryListScreen({super.key});

  @override
  State<PlotRegistryListScreen> createState() => _PlotRegistryListScreenState();
}

class _PlotRegistryListScreenState extends State<PlotRegistryListScreen> {
  final _search = TextEditingController();
  PlotFilter _f = const PlotFilter();
  List<PlotRegistryRecord> _all = [];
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
      final l = await BookingService.registries();
      if (mounted) setState(() => _all = l);
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _search.text.trim().toLowerCase();
    final list = _all
        .where((r) => _f.matches(site: r.siteName, sector: r.sector, block: r.block, plotNumber: r.plotNumber))
        .where((r) => q.isEmpty || [r.registryNo, r.plotNumber, r.siteName, r.customerName, r.bookingNo].any((x) => x.toLowerCase().contains(q)))
        .toList();
    return Scaffold(
      backgroundColor: BkUi.cream,
      drawer: const AdminDrawer(),
      appBar: const AdminPremiumAppBar(title: 'Registry List', icon: Icons.description_rounded),
      bottomNavigationBar: const AdminBottomNavBar(currentIndex: 1),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: BkUi.maroon,
        foregroundColor: Colors.white,
        onPressed: () => context.go('/admin/plot/registry'),
        icon: const Icon(Icons.add_rounded, color: BkUi.goldLight),
        label: const Text('New Registry', style: TextStyle(fontWeight: FontWeight.w900)),
      ),
      body: RefreshIndicator(
        color: BkUi.maroon,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 90),
          children: [
            BkUi.hero(Icons.description_rounded, 'Plot Registry Directory', '${_all.length} plot(s) registered'),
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
              decoration: BkUi.deco('Search registry no, plot, customer...', Icons.search_rounded).copyWith(fillColor: Colors.white),
            ),
            if (_loading && _all.isEmpty)
              const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: BkUi.maroon)))
            else if (list.isEmpty)
              BkUi.empty(Icons.description_outlined, _all.isEmpty ? 'No registry yet' : 'Nothing matches your search')
            else
              for (final r in list)
                Container(
                  margin: const EdgeInsets.only(top: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BkUi.card(),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(color: BkUi.green.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
                        child: const Icon(Icons.verified_rounded, color: BkUi.green),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(r.customerName.isEmpty ? 'Plot ${r.plotNumber}' : r.customerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: BkUi.ink)),
                          Text('${r.siteName} • Plot ${r.plotNumber}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12, color: BkUi.slate, fontWeight: FontWeight.w700)),
                        ]),
                      ),
                      BkUi.pill(r.status, BkUi.green),
                    ]),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: BkUi.cream, borderRadius: BorderRadius.circular(12)),
                      child: Column(children: [
                        BkUi.kv('Registry No', r.registryNo.isEmpty ? '—' : r.registryNo, bold: true, color: BkUi.maroon),
                        BkUi.kv('Deed Date', r.deedDate.isEmpty ? '—' : r.deedDate),
                        if (r.bookingNo.isNotEmpty) BkUi.kv('Booking No', r.bookingNo),
                        if (r.area > 0) BkUi.kv('Area', '${r.area.toStringAsFixed(0)} ${r.unit}'),
                        BkUi.kv('Amount', BkUi.rs(r.amount)),
                        if (r.stampDuty > 0) BkUi.kv('Stamp Duty', BkUi.rs(r.stampDuty)),
                        if (r.subRegistrar.isNotEmpty) BkUi.kv('Sub Registrar', r.subRegistrar),
                      ]),
                    ),
                  ]),
                ),
          ],
        ),
      ),
    );
  }
}
