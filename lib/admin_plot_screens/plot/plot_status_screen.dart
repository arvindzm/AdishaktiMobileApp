import 'package:material_ui/material_ui.dart';

import '../../admin_plot_models/booking_model.dart';
import '../../admin_plot_services/booking_service.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';
import 'booking_screen.dart' show BkUi, PlotFinder;

/// Plot Status  –  GET /api/plots  (Available / Booked / Hold / Registered)
class PlotStatusScreen extends StatefulWidget {
  const PlotStatusScreen({super.key});

  @override
  State<PlotStatusScreen> createState() => _PlotStatusScreenState();
}

class _PlotStatusScreenState extends State<PlotStatusScreen> {
  List<BookingPlot> _all = [];
  bool _loading = true;
  String _status = 'All';
  final _search = TextEditingController();
  PlotFilter _f = const PlotFilter();

  static Color _color(String s) {
    final l = s.toLowerCase();
    if (l.isEmpty || l == 'available') return BkUi.green;
    if (l.contains('book')) return BkUi.blue;
    if (l.contains('hold')) return BkUi.goldDark;
    if (l.contains('regist')) return const Color(0xFF7A4A7E);
    return BkUi.slate;
  }

  static String _label(String s) => s.isEmpty ? 'Available' : s;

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
      final l = await BookingService.fetchAllPlots();
      if (mounted) setState(() => _all = l..sort((a, b) => a.plotNumber.compareTo(b.plotNumber)));
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// One row of the inventory list (S.No, site, sector/block, plot no, area, rate, total, PLC, booking)
  Widget _plotRow(int no, BookingPlot p) {
    final c = _color(p.status);
    final booking = [
      bkStr(p.raw, ['bookingNo', 'bookingNumber']),
      bkStr(p.raw, ['customerName'])
    ].where((x) => x.isNotEmpty).join(' • ');
    final sb = [p.sectorName, p.blockName].where((x) => x.isNotEmpty).join(' / ');
    Widget cell(String k, String v, {Color? color}) => Expanded(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(k, style: const TextStyle(fontSize: 10.5, color: BkUi.slate, fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(v,
            maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: color ?? BkUi.ink, fontWeight: FontWeight.w900)),
      ]),
    );
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BkUi.card().copyWith(border: Border(left: BorderSide(color: c, width: 4))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: BkUi.maroon.withValues(alpha: 0.08), shape: BoxShape.circle),
            child: Text('$no', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: BkUi.maroon)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Plot ${p.plotNumber}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: BkUi.ink)),
              Text([p.siteName, if (sb.isNotEmpty) sb].join('  •  '),
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: BkUi.slate, fontWeight: FontWeight.w700)),
            ]),
          ),
          BkUi.pill(_label(p.status), c),
        ]),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: BkUi.cream, borderRadius: BorderRadius.circular(12)),
          child: Column(children: [
            Row(children: [
              cell('Area', p.area > 0 ? '${p.area.toStringAsFixed(0)} Sq/Ft' : '—'),
              cell('Rate', p.rate > 0 ? BkUi.rs(p.rate) : '—'),
              cell('Total Amt', BkUi.rs(p.totalCost), color: BkUi.maroon),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              cell('Size', p.sizeLabel.isEmpty ? '—' : p.sizeLabel),
              cell('PLC', p.plcNames.isEmpty ? '—' : p.plcNames),
              cell('Booking', booking.isEmpty ? '—' : booking, color: booking.isEmpty ? BkUi.slate : BkUi.blue),
            ]),
          ]),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bySite =
    _all.where((p) => _f.matches(site: p.siteName, sector: p.sectorName, block: p.blockName, plotNumber: p.plotNumber, plc: p.plcNames)).toList();
    int count(String s) => bySite.where((p) => _label(p.status) == s).length;
    final list = bySite.where((p) => _status == 'All' || _label(p.status) == _status).toList();
    final statuses = ['Available', 'Booked', 'Hold', 'Registered'];

    return Scaffold(
      backgroundColor: BkUi.cream,
      drawer: const AdminDrawer(),
      appBar: const AdminPremiumAppBar(title: 'Plot Status', icon: Icons.grid_view_rounded),
      bottomNavigationBar: const AdminBottomNavBar(currentIndex: 1),
      body: RefreshIndicator(
        color: BkUi.maroon,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
          children: [
            BkUi.hero(Icons.grid_view_rounded, 'Plot Status', '${bySite.length} plot(s) • live from Plot Master'),
            PlotFinder(
              title: 'Search & Filter',
              buttonLabel: 'Search',
              filterMode: true,
              initiallyOpen: false,
              showPlc: true,
              onSubmit: (f) => setState(() => _f = f),
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 8,
              childAspectRatio: 0.95,
              children: [
                for (final s in statuses)
                  InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => setState(() => _status = _status == s ? 'All' : s),
                    child: Container(
                      decoration: BkUi.card().copyWith(
                        border: Border.all(color: _status == s ? _color(s) : BkUi.gold.withValues(alpha: 0.22), width: _status == s ? 1.6 : 1),
                      ),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text('${count(s)}', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: _color(s))),
                        const SizedBox(height: 2),
                        Text(s, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: BkUi.slate)),
                      ]),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (_loading && _all.isEmpty)
              const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: BkUi.maroon)))
            else if (list.isEmpty)
              BkUi.empty(Icons.grid_off_rounded, 'No plot found')
            else
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFFC9A04F), Color(0xFFB08A3E)]),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(children: [
                    const Icon(Icons.view_list_rounded, color: Colors.white, size: 19),
                    const SizedBox(width: 8),
                    const Expanded(
                        child: Text('Plot Inventory List', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900))),
                    Text('${list.length} plot(s)', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                  ]),
                ),
                for (var i = 0; i < list.length; i++) _plotRow(i + 1, list[i]),
              ]),
          ],
        ),
      ),
    );
  }
}