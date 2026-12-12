import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../admin_plot_models/booking_model.dart';
import '../../admin_plot_services/booking_service.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';
import 'booking_screen.dart' show BkUi, PlotFinder;

/// Booking List  –  GET /api/bookings  (+ details GET /api/bookings/:id)
class BookingListScreen extends StatefulWidget {
  const BookingListScreen({super.key});

  @override
  State<BookingListScreen> createState() => _BookingListScreenState();
}

class _BookingListScreenState extends State<BookingListScreen> {
  final _search = TextEditingController();
  PlotFilter _f = const PlotFilter();
  List<BookingApiRecord> _all = [];
  bool _loading = true;
  String _status = 'All';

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
      final list = await BookingService.getBookings();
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
    final statuses = [
      'All',
      ...{for (final b in _all) b.status}
    ];
    final list = _all.where((b) {
      if (_status != 'All' && b.status != _status) return false;
      if (!_f.matches(
          customerId: b.customerId,
          associateId: b.associateId,
          date: bkStr(b.raw, ['bookingDate', 'createdAt']),
          bookingNo: b.bookingNumber,
          site: b.siteName,
          sector: b.sectorName,
          block: b.blockName,
          plotNumber: b.plotNumber)) {
        return false;
      }
      if (q.isEmpty) return true;
      return [b.bookingNumber, b.customerName, b.customerId, b.plotNumber, b.siteName, b.associateName, b.customerMobile]
          .any((x) => x.toLowerCase().contains(q));
    }).toList();
    final active = _all.where((b) => !b.isCancelled).toList();
    final collected = active.fold<double>(0, (a, b) => a + b.paidAmount);
    final balance = active.fold<double>(0, (a, b) => a + b.balanceAmount);

    return Scaffold(
      backgroundColor: BkUi.cream,
      drawer: const AdminDrawer(),
      appBar: const AdminPremiumAppBar(title: 'Booking List', icon: Icons.format_list_bulleted_rounded),
      bottomNavigationBar: const AdminBottomNavBar(currentIndex: 1),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: BkUi.maroon,
        foregroundColor: Colors.white,
        onPressed: () => context.go('/admin/plot/booking'),
        icon: const Icon(Icons.add_rounded, color: BkUi.goldLight),
        label: const Text('New Booking', style: TextStyle(fontWeight: FontWeight.w900)),
      ),
      body: RefreshIndicator(
        color: BkUi.maroon,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 90),
          children: [
            BkUi.hero(Icons.receipt_long_rounded, 'Plot Bookings', 'All bookings with payment status'),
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
            Row(children: [
              _stat('Bookings', '${active.length}', BkUi.maroon, Icons.book_online_rounded),
              const SizedBox(width: 8),
              _stat('Collected', BkUi.rs(collected), BkUi.green, Icons.savings_rounded),
              const SizedBox(width: 8),
              _stat('Balance', BkUi.rs(balance), BkUi.red, Icons.pending_actions_rounded),
            ]),
            const SizedBox(height: 12),
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: BkUi.deco('Search booking no, customer, plot...', Icons.search_rounded).copyWith(fillColor: Colors.white),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 36,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (final s in statuses)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(s == 'All' ? 'All (${_all.length})' : s),
                      selected: _status == s,
                      onSelected: (_) => setState(() => _status = s),
                      selectedColor: BkUi.maroon,
                      backgroundColor: Colors.white,
                      showCheckmark: false,
                      side: BorderSide(color: _status == s ? BkUi.maroon : BkUi.line),
                      labelStyle: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: _status == s ? Colors.white : BkUi.ink),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 6),
            if (_loading && _all.isEmpty)
              const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: BkUi.maroon)))
            else if (list.isEmpty)
              BkUi.empty(Icons.inbox_rounded, _all.isEmpty ? 'No booking yet' : 'No booking matches your search')
            else
              for (final b in list) _card(b),
          ],
        ),
      ),
    );
  }

  Widget _stat(String k, String v, Color c, IconData icon) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(10),
      decoration: BkUi.card(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 18, color: c),
        const SizedBox(height: 4),
        FittedBox(child: Text(v, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: c))),
        Text(k, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: BkUi.slate)),
      ]),
    ),
  );

  Widget _card(BookingApiRecord b) {
    final pct = b.totalAmount > 0 ? (b.paidAmount / b.totalAmount).clamp(0.0, 1.0) : 0.0;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      decoration: BkUi.card(),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _details(b),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(gradient: const LinearGradient(colors: [BkUi.maroon, BkUi.deep]), borderRadius: BorderRadius.circular(13)),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Text('PLOT', style: TextStyle(fontSize: 7.5, color: BkUi.goldLight, fontWeight: FontWeight.w900)),
                  FittedBox(
                      child: Text(b.plotNumber.isEmpty ? '—' : b.plotNumber,
                          style: const TextStyle(fontSize: 13, color: Colors.white, fontWeight: FontWeight.w900))),
                ]),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(b.customerName.isEmpty ? 'Customer' : b.customerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: BkUi.ink)),
                  const SizedBox(height: 2),
                  Text('${b.bookingNumber}  •  ${b.siteName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: BkUi.slate, fontWeight: FontWeight.w700)),
                ]),
              ),
              BkUi.pill(b.status, BkUi.statusColor(b.status)),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: _mini('Total', BkUi.rs(b.totalAmount), BkUi.ink)),
              Expanded(child: _mini('Paid', BkUi.rs(b.paidAmount), BkUi.green)),
              Expanded(child: _mini('Balance', BkUi.rs(b.balanceAmount), BkUi.red)),
            ]),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: pct,
                minHeight: 6,
                backgroundColor: const Color(0xFFF1F5F9),
                valueColor: const AlwaysStoppedAnimation(BkUi.goldDark),
              ),
            ),
            const SizedBox(height: 6),
            Row(children: [
              const Icon(Icons.event_rounded, size: 13, color: BkUi.slate),
              const SizedBox(width: 4),
              Text(b.bookingDate.isEmpty ? '—' : b.bookingDate,
                  style: const TextStyle(fontSize: 11.5, color: BkUi.slate, fontWeight: FontWeight.w700)),
              const Spacer(),
              if (b.paymentPlan.isNotEmpty)
                Text(b.emiMonths > 0 ? '${b.paymentPlan} • ${b.emiMonths} EMI' : b.paymentPlan,
                    style: const TextStyle(fontSize: 11.5, color: BkUi.goldDark, fontWeight: FontWeight.w800)),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _mini(String k, String v, Color c) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(k, style: const TextStyle(fontSize: 10.5, color: BkUi.slate, fontWeight: FontWeight.w700)),
    FittedBox(child: Text(v, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: c))),
  ]);

  Future<void> _details(BookingApiRecord b) async {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => FutureBuilder<BookingApiRecord>(
        future: b.id.isEmpty ? Future.value(b) : BookingService.getBookingDetails(b.id).catchError((_) => b),
        builder: (ctx, snap) {
          final d = snap.data ?? b;
          return SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.85),
              child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(18, 10, 18, 18), children: [
                Center(child: Container(width: 42, height: 4, decoration: BoxDecoration(color: BkUi.line, borderRadius: BorderRadius.circular(4)))),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                      child:
                      Text('Booking ${d.bookingNumber}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: BkUi.maroon))),
                  if (snap.connectionState == ConnectionState.waiting)
                    const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: BkUi.maroon))
                  else
                    BkUi.pill(d.status, BkUi.statusColor(d.status)),
                ]),
                BkUi.bookingSummary(d),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: BkUi.cream, borderRadius: BorderRadius.circular(16)),
                  child: Column(children: [
                    BkUi.kv('Customer', '${d.customerName}${d.customerId.isEmpty ? '' : ' (${d.customerId})'}'),
                    if (d.customerMobile.isNotEmpty) BkUi.kv('Mobile', d.customerMobile),
                    BkUi.kv('Associate', '${d.associateName}${d.associateId.isEmpty ? '' : ' (${d.associateId})'}'),
                    BkUi.kv('Site', d.siteName),
                    if (d.sectorName.isNotEmpty || d.blockName.isNotEmpty)
                      BkUi.kv('Sector / Block', [d.sectorName, d.blockName].where((x) => x.isNotEmpty).join(' / ')),
                    BkUi.kv('Plot', '${d.plotNumber}${d.plotSize.isEmpty ? '' : '  (${d.plotSize})'}'),
                    BkUi.kv('Booking Date', d.bookingDate),
                    BkUi.kv('Booking Amount', BkUi.rs(d.bookingAmount)),
                    if (d.paymentMode.isNotEmpty) BkUi.kv('Payment Mode', d.paymentMode),
                    if (d.paymentPlan.isNotEmpty) BkUi.kv('Plan', d.emiMonths > 0 ? '${d.paymentPlan} • ${d.emiMonths} months' : d.paymentPlan),
                    if (d.emiAmount > 0) BkUi.kv('EMI', '${BkUi.rs(d.emiAmount)} / month', color: BkUi.goldDark),
                  ]),
                ),
                if (!d.isCancelled) ...[
                  const SizedBox(height: 14),
                  Row(children: [
                    _act(ctx, d, Icons.payments_rounded, 'Pay Amount', BkUi.green, '/admin/plot/pay-amount'),
                    const SizedBox(width: 8),
                    _act(ctx, d, Icons.calendar_view_month_rounded, 'EMI', BkUi.goldDark, '/admin/plot/pay-emi'),
                    const SizedBox(width: 8),
                    _act(ctx, d, Icons.cancel_rounded, 'Cancel', BkUi.red, '/admin/plot/cancel'),
                  ]),
                ],
              ]),
            ),
          );
        },
      ),
    );
  }

  Widget _act(BuildContext ctx, BookingApiRecord d, IconData icon, String label, Color c, String route) => Expanded(
    child: OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        foregroundColor: c,
        side: BorderSide(color: c.withValues(alpha: 0.5)),
        backgroundColor: c.withValues(alpha: 0.05),
        minimumSize: const Size(0, 46),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onPressed: () {
        Navigator.pop(ctx);
        context.go(route, extra: d); // opens that screen with this booking selected
      },
      icon: Icon(icon, size: 17),
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5)),
    ),
  );
}
