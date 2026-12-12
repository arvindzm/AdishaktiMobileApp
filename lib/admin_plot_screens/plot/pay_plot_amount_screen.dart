import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../admin_plot_models/booking_model.dart';
import '../../admin_plot_services/booking_service.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';
import 'booking_screen.dart' show BkUi, PlotFinder;

/// Pay Plot Amount  –  POST /api/bookings/:id/payments
class PayPlotAmountScreen extends StatefulWidget {
  const PayPlotAmountScreen({super.key});

  @override
  State<PayPlotAmountScreen> createState() => _PayPlotAmountScreenState();
}

class _PayPlotAmountScreenState extends State<PayPlotAmountScreen> {
  BookingApiRecord? _b;
  bool _finding = false;
  final _amount = TextEditingController();
  final _ref = TextEditingController();
  final _remarks = TextEditingController();
  final _dateCtrl = TextEditingController(text: BkUi.uiDate(DateTime.now()));
  DateTime _date = DateTime.now();
  String _mode = 'Cash';
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Opened from Booking List with a booking already chosen
    if (_b == null) {
      try {
        final extra = GoRouterState.of(context).extra;
        if (extra is BookingApiRecord) _b = extra;
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    for (final c in [_amount, _ref, _remarks, _dateCtrl]) {
      c.dispose();
    }
    super.dispose();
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
      setState(() => _b = b);
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
    } finally {
      if (mounted) setState(() => _finding = false);
    }
  }

  Future<void> _pick() async {
    final b = await BkUi.pickBooking(context);
    if (b != null) setState(() => _b = b);
  }

  Future<void> _refresh() async {
    final b = _b;
    if (b == null || b.id.isEmpty) return;
    try {
      final d = await BookingService.getBookingDetails(b.id);
      if (mounted) setState(() => _b = d);
    } catch (_) {}
  }

  Future<void> _submit() async {
    final b = _b;
    final amt = double.tryParse(_amount.text.trim()) ?? 0;
    String? e;
    if (b == null) e = 'Please select a booking';
    if (amt <= 0) e ??= 'Please enter amount';
    if (b != null && b.balanceAmount > 0 && amt > b.balanceAmount) e ??= 'Amount is more than balance (${BkUi.rs(b.balanceAmount)})';
    if (_mode != 'Cash' && _ref.text.trim().isEmpty) e ??= 'Please enter Transaction / Cheque reference';
    if (e != null) return BkUi.toast(context, e, error: true);

    setState(() => _saving = true);
    try {
      final (m, receiptNo) = await BookingService.payAmount(
        bookingId: b!.id,
        booking: b,
        amount: amt,
        paymentDate: BookingService.apiDate(_date),
        paymentMode: _mode,
        transactionReference: _ref.text.trim(),
        remarks: _remarks.text.trim(),
      );
      if (!mounted) return;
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
        date: BkUi.uiDate(_date),
        mode: _mode,
        reference: _ref.text.trim(),
        note: 'Plot Amount Payment',
        total: b.totalAmount,
        paid: b.paidAmount + amt,
      );
      if (!mounted) return;
      _amount.clear();
      _ref.clear();
      _remarks.clear();
      await _refresh();
    } catch (err) {
      if (mounted) BkUi.toast(context, BkUi.err(err), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = _b;
    return Scaffold(
      backgroundColor: BkUi.cream,
      drawer: const AdminDrawer(),
      appBar: const AdminPremiumAppBar(title: 'Pay Plot Amount', icon: Icons.payments_rounded),
      bottomNavigationBar: const AdminBottomNavBar(currentIndex: 1),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
        children: [
          BkUi.hero(Icons.payments_rounded, 'Pay Plot Amount', 'Record a payment against a booking'),
          const SizedBox(height: 4),
          PlotFinder(
            title: 'Find Plot for Allotment',
            buttonLabel: 'Fetch Plot Details',
            icon: Icons.description_rounded,
            busy: _finding,
            onSubmit: _find,
          ),
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child:
            Center(child: Text('— or pick from booking list —', style: TextStyle(fontSize: 12, color: BkUi.slate, fontWeight: FontWeight.w700))),
          ),
          BkUi.selector(
              'Booking *', Icons.receipt_long_rounded, b == null ? null : '${b.bookingNumber}  •  ${b.customerName}', 'Select booking', _pick,
              sub: b == null ? null : '${b.siteName}  •  Plot ${b.plotNumber}'),
          if (b != null) BkUi.bookingSummary(b),
          BkUi.section(Icons.account_balance_wallet_rounded, 'Payment Details', [
            BkUi.two(
              BkUi.field(_amount, 'Amount (₹) *', 'e.g. 50000', Icons.currency_rupee_rounded, number: true),
              BkUi.field(_dateCtrl, 'Payment Date *', 'dd/mm/yyyy', Icons.event, onTap: () async {
                final d = await BkUi.date(context, _date);
                if (d != null) setState(() => (_date = d, _dateCtrl.text = BkUi.uiDate(d)));
              }),
            ),
            if (b != null && b.balanceAmount > 0)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Wrap(spacing: 6, children: [
                  ActionChip(
                    label: Text('Full balance ${BkUi.rs(b.balanceAmount)}'),
                    onPressed: () => setState(() => _amount.text = b.balanceAmount.toStringAsFixed(0)),
                    backgroundColor: const Color(0xFFFDFAF5),
                    side: BorderSide(color: BkUi.gold.withValues(alpha: 0.6)),
                    labelStyle: const TextStyle(fontWeight: FontWeight.w800, color: BkUi.goldDark, fontSize: 12),
                  ),
                ]),
              ),
            BkUi.drop('Payment Mode *', Icons.account_balance_outlined, _mode, BkUi.paymentModes, (v) => setState(() => _mode = v ?? _mode)),
            BkUi.field(_ref, 'Transaction / Cheque Ref.${_mode == 'Cash' ? '' : ' *'}', 'UTR / Cheque no.', Icons.tag_rounded),
            BkUi.field(_remarks, 'Remarks', 'Optional note', Icons.notes_rounded, lines: 2),
          ]),
          const SizedBox(height: 16),
          BkUi.primaryButton('Submit Payment', Icons.check_circle_rounded, _saving, _submit, color: BkUi.green),
        ],
      ),
    );
  }
}
