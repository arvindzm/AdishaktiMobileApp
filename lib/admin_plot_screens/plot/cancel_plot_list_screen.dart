import 'package:material_ui/material_ui.dart';

import '../../admin_plot_models/booking_model.dart';
import '../../admin_plot_services/booking_service.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';
import 'booking_screen.dart' show BkUi, PlotFinder;

/// Cancel Plot List  –  GET /api/bookings  (only cancelled ones)
class CancelPlotListScreen extends StatefulWidget {
  const CancelPlotListScreen({super.key});

  @override
  State<CancelPlotListScreen> createState() => _CancelPlotListScreenState();
}

class _CancelPlotListScreenState extends State<CancelPlotListScreen> {
  final _search = TextEditingController();
  PlotFilter _f = const PlotFilter();
  List<CancellationRecord> _all = [];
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
      final list = await BookingService.cancelledList(); // GET /plots/cancelled
      if (mounted) setState(() => _all = list);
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
        .where((b) => _f.matches(
        customerId: b.customerId,
        associateId: b.associateId,
        date: bkStr(b.raw, ['cancelDate', 'createdAt']),
        bookingNo: b.bookingNo,
        site: b.siteName,
        sector: b.sector,
        block: b.block,
        plotNumber: b.plotNumber))
        .where((b) => q.isEmpty || [b.bookingNo, b.customerName, b.plotNumber, b.siteName, b.customerId].any((x) => x.toLowerCase().contains(q)))
        .toList();
    return Scaffold(
      backgroundColor: BkUi.cream,
      drawer: const AdminDrawer(),
      appBar: const AdminPremiumAppBar(title: 'Cancel Plot List', icon: Icons.event_busy_rounded),
      bottomNavigationBar: const AdminBottomNavBar(currentIndex: 1),
      body: RefreshIndicator(
        color: BkUi.maroon,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
          children: [
            BkUi.hero(Icons.event_busy_rounded, 'Cancelled Bookings', '${_all.length} booking(s) cancelled'),
            PlotFinder(
              title: 'Search & Filter',
              buttonLabel: 'Search',
              filterMode: true,
              initiallyOpen: false,
              showPeople: true,
              showDates: true,
              showBookingNo: true,
              onSubmit: (f) => setState(() => _f = f),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: BkUi.deco('Search booking no, customer, plot...', Icons.search_rounded).copyWith(fillColor: Colors.white),
            ),
            if (_loading && _all.isEmpty)
              const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: BkUi.maroon)))
            else if (list.isEmpty)
              BkUi.empty(Icons.check_circle_outline_rounded, _all.isEmpty ? 'No cancelled booking' : 'Nothing matches your search')
            else
              for (final b in list)
                Container(
                  margin: const EdgeInsets.only(top: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BkUi.card(),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(color: BkUi.red.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                        child: const Icon(Icons.cancel_rounded, color: BkUi.red),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(b.customerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: BkUi.ink)),
                          Text('${b.bookingNo} • ${b.siteName} • Plot ${b.plotNumber}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12, color: BkUi.slate, fontWeight: FontWeight.w700)),
                        ]),
                      ),
                      BkUi.pill('Cancelled', BkUi.red),
                    ]),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: BkUi.cream, borderRadius: BorderRadius.circular(12)),
                      child: Column(children: [
                        BkUi.kv('Booked on', b.bookingDate.isEmpty ? '—' : b.bookingDate),
                        BkUi.kv('Cancelled on', b.cancelDate.isEmpty ? '—' : b.cancelDate),
                        BkUi.kv('Total Paid', BkUi.rs(b.totalPaid)),
                        BkUi.kv('Deduction', BkUi.rs(b.deduction), color: BkUi.red),
                        BkUi.kv('Refund', '${BkUi.rs(b.refundAmount)}${b.refundMode.isEmpty ? '' : '  (${b.refundMode})'}',
                            color: BkUi.green, bold: true),
                        if (b.refundRefNo.isNotEmpty) BkUi.kv('Refund Ref.', b.refundRefNo),
                        if (b.reason.isNotEmpty) BkUi.kv('Reason', b.reason),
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
