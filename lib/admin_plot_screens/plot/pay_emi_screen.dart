import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../admin_plot_models/booking_model.dart';
import '../../admin_plot_services/booking_service.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';
import 'booking_screen.dart' show BkUi, PlotFinder;

/// Pay EMI  –  GET /api/bookings/:id/emi-schedule  +  POST /api/bookings/:id/emi-payments
class PayEmiScreen extends StatefulWidget {
  const PayEmiScreen({super.key});

  @override
  State<PayEmiScreen> createState() => _PayEmiScreenState();
}

class _PayEmiScreenState extends State<PayEmiScreen> {
  BookingApiRecord? _b;
  bool _finding = false;
  List<EmiInstallment> _emis = [];
  bool _loading = false;
  bool _checkedExtra = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_checkedExtra) return;
    _checkedExtra = true;
    try {
      final extra = GoRouterState.of(context).extra;
      if (extra is BookingApiRecord) {
        _b = extra;
        WidgetsBinding.instance.addPostFrameCallback((_) => _load());
      }
    } catch (_) {}
  }

  /// Site / Sector / Block / Plot No  ->  booking of that plot
  Future<void> _find(PlotFilter f) async {
    setState(() => _finding = true);
    try {
      var found = await BookingService.paymentLookup(f.query);
      if (found == null) {
        // not in lookup → search active bookings by plot number
        final l = await BookingService.searchActiveBookings(f.plotNumber).catchError((_) => <BookingApiRecord>[]);
        final m = l.where(
                (x) => x.plotNumber.toLowerCase() == f.plotNumber.toLowerCase() && (f.site.isEmpty || x.siteName.toLowerCase() == f.site.toLowerCase()));
        found = m.isEmpty ? null : m.first;
      }
      if (!mounted) return;
      if (found == null) {
        BkUi.toast(context, 'No active booking found for Plot ${f.plotNumber}', error: true);
        return;
      }
      final b = found;
      setState(() => (_b = b, _emis = []));
      _load();
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
    } finally {
      if (mounted) setState(() => _finding = false);
    }
  }

  Future<void> _pick() async {
    final b = await BkUi.pickBooking(context);
    if (b == null) return;
    setState(() => (_b = b, _emis = []));
    _load();
  }

  Future<void> _load() async {
    final b = _b;
    if (b == null) return;
    setState(() => _loading = true);
    try {
      final r = await Future.wait([
        BookingService.emiSchedule(PlotQuery(site: b.siteName, sector: b.sectorName, block: b.blockName, plotNumber: b.plotNumber))
            .catchError((_) => <EmiInstallment>[]),
        BookingService.getBookingDetails(b.id).then<BookingApiRecord?>((v) => v).catchError((_) => null),
      ]);
      if (!mounted) return;
      setState(() {
        final d = r[1] as BookingApiRecord?;
        if (d != null && d.id.isNotEmpty) _b = d;
        // Server schedule if present, otherwise built from No of EMI (same as website)
        _emis = _b!.emiPlan(r[0] as List<EmiInstallment>);
      });
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pay(EmiInstallment emi) async {
    final b = _b!;
    final amount = TextEditingController(text: (emi.amount - emi.paidAmount).clamp(0, double.infinity).toStringAsFixed(0));
    final ref = TextEditingController();
    final remarks = TextEditingController();
    final dateCtrl = TextEditingController(text: BkUi.uiDate(DateTime.now()));
    var date = DateTime.now();
    var mode = 'Cash';
    var busy = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 10, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Center(child: Container(width: 42, height: 4, decoration: BoxDecoration(color: BkUi.line, borderRadius: BorderRadius.circular(4)))),
                const SizedBox(height: 12),
                Text('Pay EMI #${emi.installmentNo}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: BkUi.maroon)),
                Text('${b.bookingNumber} • Due ${emi.dueDate}', style: const TextStyle(color: BkUi.slate, fontWeight: FontWeight.w700)),
                BkUi.two(
                  BkUi.field(amount, 'Amount (₹) *', 'Amount', Icons.currency_rupee_rounded, number: true),
                  BkUi.field(dateCtrl, 'Payment Date *', 'dd/mm/yyyy', Icons.event, onTap: () async {
                    final d = await BkUi.date(ctx, date);
                    if (d != null) setS(() => (date = d, dateCtrl.text = BkUi.uiDate(d)));
                  }),
                ),
                BkUi.drop('Payment Mode *', Icons.account_balance_outlined, mode, BkUi.paymentModes, (v) => setS(() => mode = v ?? mode)),
                BkUi.field(ref, 'Transaction / Cheque Ref.', 'UTR / Cheque no.', Icons.tag_rounded),
                BkUi.field(remarks, 'Remarks', 'Optional', Icons.notes_rounded),
                const SizedBox(height: 16),
                BkUi.primaryButton('Pay ${BkUi.rs(double.tryParse(amount.text) ?? 0)}', Icons.check_circle_rounded, busy, () async {
                  final amt = double.tryParse(amount.text.trim()) ?? 0;
                  if (amt <= 0) return BkUi.toast(ctx, 'Please enter amount', error: true);
                  if (mode != 'Cash' && ref.text.trim().isEmpty) return BkUi.toast(ctx, 'Please enter Transaction / Cheque reference', error: true);
                  setS(() => busy = true);
                  try {
                    final (m, receiptNo) = await BookingService.payEmi(
                      b,
                      installmentNo: emi.installmentNo,
                      amount: amt,
                      paymentDate: BookingService.apiDate(date),
                      paymentMode: mode,
                      transactionNo: ref.text.trim(),
                      remarks: remarks.text.trim(),
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (mounted) {
                      BkUi.toast(context, m);
                      await BkUi.showReceipt(
                        context,
                        receiptNo: receiptNo,
                        bookingNo: b.bookingNumber,
                        customerName: b.customerName,
                        customerId: b.customerId,
                        siteName: b.siteName,
                        plotNumber: b.plotNumber,
                        amount: amt,
                        date: BkUi.uiDate(date),
                        mode: mode,
                        reference: ref.text.trim(),
                        note: 'EMI Installment #${emi.installmentNo}',
                      );
                    }
                    await _load();
                    return;
                  } catch (e) {
                    setS(() => busy = false);
                    if (ctx.mounted) BkUi.toast(ctx, BkUi.err(e), error: true);
                  }
                }, color: BkUi.green),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final b = _b;
    final paid = _emis.where((e) => e.isPaid).length;
    return Scaffold(
      backgroundColor: BkUi.cream,
      drawer: const AdminDrawer(),
      appBar: const AdminPremiumAppBar(title: 'Pay EMI', icon: Icons.price_check_rounded),
      bottomNavigationBar: const AdminBottomNavBar(currentIndex: 1),
      body: RefreshIndicator(
        color: BkUi.maroon,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
          children: [
            BkUi.hero(Icons.calendar_view_month_rounded, 'EMI Schedule', 'Select a booking to see and pay its EMIs'),
            const SizedBox(height: 4),
            PlotFinder(
              title: 'Find Plot for EMI',
              buttonLabel: 'Get Details',
              icon: Icons.search_rounded,
              busy: _finding,
              onSubmit: _find,
            ),
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Center(
                  child: Text('— or pick from booking list —', style: TextStyle(fontSize: 12, color: BkUi.slate, fontWeight: FontWeight.w700))),
            ),
            BkUi.selector(
                'Booking *', Icons.receipt_long_rounded, b == null ? null : '${b.bookingNumber}  •  ${b.customerName}', 'Select booking', _pick,
                sub: b == null ? null : '${b.siteName}  •  Plot ${b.plotNumber}'),
            if (b != null) BkUi.bookingSummary(b),
            if (b == null)
              BkUi.empty(Icons.touch_app_outlined, 'Select a booking to load its EMI schedule')
            else if (_loading)
              const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: BkUi.maroon)))
            else if (_emis.isEmpty)
                BkUi.empty(Icons.event_busy_rounded, 'No EMI schedule for this booking\n(may be a Full Payment booking)')
              else ...[
                  const SizedBox(height: 14),
                  Row(children: [
                    Text('Installments', style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: BkUi.ink)),
                    const Spacer(),
                    BkUi.pill('$paid / ${_emis.length} paid', BkUi.green, icon: Icons.check_circle_rounded),
                  ]),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: _emis.isEmpty ? 0 : paid / _emis.length,
                      minHeight: 7,
                      backgroundColor: const Color(0xFFF1F5F9),
                      valueColor: const AlwaysStoppedAnimation(BkUi.green),
                    ),
                  ),
                  for (final e in _emis) _emiTile(e),
                ],
          ],
        ),
      ),
    );
  }

  Widget _emiTile(EmiInstallment e) {
    final c = e.isPaid ? BkUi.green : (e.isOverdue ? BkUi.red : BkUi.goldDark);
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BkUi.card(),
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: c.withValues(alpha: 0.12), shape: BoxShape.circle),
          child: Text('${e.installmentNo}', style: TextStyle(fontWeight: FontWeight.w900, color: c, fontSize: 15)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(BkUi.rs(e.amount), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: BkUi.ink)),
            Text(e.isPaid && e.paidDate.isNotEmpty ? 'Paid on ${e.paidDate}' : 'Due ${e.dueDate}',
                style: const TextStyle(fontSize: 12, color: BkUi.slate, fontWeight: FontWeight.w700)),
          ]),
        ),
        if (e.isPaid)
          BkUi.pill('Paid', BkUi.green, icon: Icons.check_rounded)
        else
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: e.isOverdue ? BkUi.red : BkUi.maroon,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 14),
            ),
            onPressed: () => _pay(e),
            child: Text(e.isOverdue ? 'Pay (Overdue)' : 'Pay', style: const TextStyle(fontWeight: FontWeight.w900)),
          ),
      ]),
    );
  }
}
