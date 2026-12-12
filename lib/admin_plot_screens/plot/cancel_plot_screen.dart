import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../admin_plot_models/booking_model.dart';
import '../../admin_plot_services/booking_service.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';
import 'booking_screen.dart' show BkUi, PlotFinder;

/// Cancel Plot  –  POST /api/bookings/:id/cancel  {reason}
class CancelPlotScreen extends StatefulWidget {
  const CancelPlotScreen({super.key});

  @override
  State<CancelPlotScreen> createState() => _CancelPlotScreenState();
}

class _CancelPlotScreenState extends State<CancelPlotScreen> {
  BookingApiRecord? _b;
  bool _finding = false;
  final _reason = TextEditingController();
  final _deduction = TextEditingController();
  final _refund = TextEditingController();
  final _refundRef = TextEditingController();
  final _dateCtrl = TextEditingController(text: BkUi.uiDate(DateTime.now()));
  DateTime _date = DateTime.now();
  String _refundMode = 'Bank Transfer';
  bool _saving = false;

  static const _refundModes = ['Bank Transfer', 'Cash', 'Cheque', 'UPI', 'Demand Draft'];

  /// Website default: deduction = min(paid, 25,000), refund = paid − deduction
  void _setDefaults(BookingApiRecord b) {
    final ded = b.paidAmount < 25000 ? b.paidAmount : 25000.0;
    _deduction.text = ded.toStringAsFixed(0);
    _refund.text = (b.paidAmount - ded).clamp(0, double.infinity).toStringAsFixed(0);
  }

  void _recalc() {
    final b = _b;
    if (b == null) return;
    final ded = double.tryParse(_deduction.text) ?? 0;
    _refund.text = (b.paidAmount - ded).clamp(0, double.infinity).toStringAsFixed(0);
    setState(() {});
  }

  static const _quickReasons = ['Customer request', 'Payment not received', 'Financial problem', 'Plot change requested', 'Duplicate booking'];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_b == null) {
      try {
        final extra = GoRouterState.of(context).extra;
        if (extra is BookingApiRecord) {
          _b = extra;
          _setDefaults(extra);
        }
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    for (final c in [_reason, _deduction, _refund, _refundRef, _dateCtrl]) {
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
      _setDefaults(b);
      setState(() => _b = b);
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
    } finally {
      if (mounted) setState(() => _finding = false);
    }
  }

  Future<void> _pick() async {
    final b = await BkUi.pickBooking(context);
    if (b != null) {
      _setDefaults(b);
      setState(() => _b = b);
    }
  }

  Future<void> _confirm() async {
    final b = _b;
    if (b == null) return BkUi.toast(context, 'Please select a booking', error: true);
    if (_reason.text.trim().length < 5) return BkUi.toast(context, 'Please write the reason for cancellation', error: true);
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(shape: BoxShape.circle, color: BkUi.red.withValues(alpha: 0.1)),
            child: const Icon(Icons.warning_amber_rounded, color: BkUi.red, size: 30),
          ),
          const SizedBox(height: 12),
          const Text('Cancel this booking?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: BkUi.ink)),
          const SizedBox(height: 6),
          Text('${b.bookingNumber}\nPlot ${b.plotNumber} • ${b.customerName}\nThis cannot be undone.',
              textAlign: TextAlign.center, style: const TextStyle(color: BkUi.slate, fontWeight: FontWeight.w600, height: 1.4)),
        ]),
        actions: [
          Row(children: [
            Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(d, false), child: const Text('No'))),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: BkUi.red),
                onPressed: () => Navigator.pop(d, true),
                child: const Text('Yes, Cancel', style: TextStyle(fontWeight: FontWeight.w900)),
              ),
            ),
          ]),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _saving = true);
    try {
      final m = await BookingService.cancelPlot(
        b,
        deduction: double.tryParse(_deduction.text) ?? 0,
        refundAmount: double.tryParse(_refund.text) ?? 0,
        refundMode: _refundMode,
        refundRefNo: _refundRef.text.trim(),
        reason: _reason.text.trim(),
        cancelDate: BookingService.apiDate(_date),
      );
      if (!mounted) return;
      BkUi.toast(context, m);
      context.go('/admin/plot/cancel-list');
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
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
      appBar: const AdminPremiumAppBar(title: 'Cancel Plot', icon: Icons.cancel_rounded),
      bottomNavigationBar: const AdminBottomNavBar(currentIndex: 1),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
        children: [
          BkUi.hero(Icons.cancel_rounded, 'Cancel Plot Booking', 'The plot becomes available again after cancellation'),
          const SizedBox(height: 4),
          PlotFinder(
            title: 'Find Active Plot Booking',
            buttonLabel: 'Get Details',
            icon: Icons.manage_search_rounded,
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
          if (b != null)
            BkUi.section(
                Icons.currency_exchange_rounded,
                'Refund Details',
                [
                  BkUi.two(
                    BkUi.field(_dateCtrl, 'Cancellation Date *', 'dd/mm/yyyy', Icons.event, onTap: () async {
                      final d = await BkUi.date(context, _date);
                      if (d != null) setState(() => (_date = d, _dateCtrl.text = BkUi.uiDate(d)));
                    }),
                    BkUi.drop('Refund Mode', Icons.account_balance_outlined, _refundMode, _refundModes,
                            (v) => setState(() => _refundMode = v ?? _refundMode)),
                  ),
                  BkUi.two(
                    BkUi.field(_deduction, 'Deduction (₹)', '25000', Icons.remove_circle_outline_rounded, number: true, onChanged: (_) => _recalc()),
                    BkUi.field(_refund, 'Refund Amount (₹)', '0', Icons.currency_rupee_rounded, number: true, onChanged: (_) => setState(() {})),
                  ),
                  BkUi.field(_refundRef, 'Refund Ref. No', 'UTR / Cheque no. (optional)', Icons.tag_rounded),
                  const SizedBox(height: 10),
                  BkUi.kv('Total Paid', BkUi.rs(b.paidAmount)),
                  BkUi.kv('Deduction', '− ${BkUi.rs(double.tryParse(_deduction.text) ?? 0)}', color: BkUi.red),
                  BkUi.kv('Refund to Customer', BkUi.rs(double.tryParse(_refund.text) ?? 0), color: BkUi.green, bold: true),
                ],
                color: const Color(0xFF8A5A14)),
          BkUi.section(
              Icons.edit_note_rounded,
              'Reason for Cancellation',
              [
                const SizedBox(height: 8),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final r in _quickReasons)
                    ActionChip(
                      label: Text(r),
                      onPressed: () => setState(() => _reason.text = r),
                      backgroundColor: _reason.text == r ? BkUi.red.withValues(alpha: 0.1) : Colors.white,
                      side: BorderSide(color: _reason.text == r ? BkUi.red : BkUi.line),
                      labelStyle: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: _reason.text == r ? BkUi.red : BkUi.ink),
                    ),
                ]),
                BkUi.field(_reason, 'Reason *', 'Write the reason...', Icons.notes_rounded, lines: 3, onChanged: (_) => setState(() {})),
              ],
              color: BkUi.red),
          const SizedBox(height: 16),
          BkUi.primaryButton('Cancel Booking', Icons.cancel_rounded, _saving, _confirm, color: BkUi.red),
        ],
      ),
    );
  }
}
