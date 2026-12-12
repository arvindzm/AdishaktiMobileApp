import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../admin_plot_models/booking_model.dart';
import '../../admin_plot_services/booking_service.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';
import 'booking_screen.dart' show BkUi, PlotFinder;

/// Plot Registry  –  POST /api/plots/registries
class PlotRegistryScreen extends StatefulWidget {
  const PlotRegistryScreen({super.key});

  @override
  State<PlotRegistryScreen> createState() => _PlotRegistryScreenState();
}

class _PlotRegistryScreenState extends State<PlotRegistryScreen> {
  BookingApiRecord? _b;
  bool _finding = false;
  final _registryNo = TextEditingController();
  final _subRegistrar = TextEditingController();
  final _stamp = TextEditingController();
  final _area = TextEditingController();
  final _rate = TextEditingController();
  final _amount = TextEditingController();
  final _plc = TextEditingController();
  final _remarks = TextEditingController();
  final _deedCtrl = TextEditingController(text: BkUi.uiDate(DateTime.now()));
  DateTime _deed = DateTime.now();
  String _unit = 'Sq.ft';
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_registryNo, _subRegistrar, _stamp, _area, _rate, _amount, _plc, _remarks, _deedCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  /// GET /plot-registries/lookup
  Future<void> _find(PlotFilter f) async {
    setState(() => _finding = true);
    try {
      final b = await BookingService.registryLookup(f.query);
      if (!mounted) return;
      if (b == null) return BkUi.toast(context, 'No booking found for Plot ${f.plotNumber}', error: true);
      _apply(b);
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
    } finally {
      if (mounted) setState(() => _finding = false);
    }
  }

  Future<void> _pick() async {
    final b = await BkUi.pickBooking(context);
    if (b == null) return;
    _apply(b);
  }

  void _apply(BookingApiRecord b) {
    final area = bkNum(b.raw, ['areaSqFt', 'plotArea', 'area']);
    final sizeNum = double.tryParse(b.plotSize.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0;
    setState(() {
      _b = b;
      _area.text = (area > 0 ? area : sizeNum) > 0 ? (area > 0 ? area : sizeNum).toStringAsFixed(0) : '';
      _rate.text = bkNum(b.raw, ['plotRate', 'actualPlotRate']).toStringAsFixed(0);
      _amount.text = b.totalAmount.toStringAsFixed(0);
      _plc.text = bkNum(b.raw, ['totalPlcAmount', 'totalPlcCharge']).toStringAsFixed(0);
    });
  }

  Future<void> _submit() async {
    final b = _b;
    String? e;
    if (b == null) e = 'Please select a booking';
    if (_registryNo.text.trim().isEmpty) e ??= 'Please enter Registry No';
    if (e != null) return BkUi.toast(context, e, error: true);
    setState(() => _saving = true);
    try {
      final m = await BookingService.createRegistry({
        // POST /plot-registries (new API) + deed details
        'plotId': b!.plotId,
        'siteName': b.siteName,
        'sectorName': b.sectorName,
        'blockName': b.blockName,
        'plotNumber': b.plotNumber,
        'customerName': b.customerName,
        'customerCode': b.customerId,
        'bookingId': b.id,
        'bookingNo': b.bookingNumber,
        'areaSqFt': double.tryParse(_area.text) ?? 0,
        'unit': _unit,
        'plotRate': double.tryParse(_rate.text) ?? 0,
        'netAmount': double.tryParse(_amount.text) ?? 0,
        'totalPlcAmount': double.tryParse(_plc.text) ?? 0,
        'registryNo': _registryNo.text.trim(),
        'deedDate': BookingService.apiDate(_deed),
        'subRegistrar': _subRegistrar.text.trim(),
        'stampDuty': double.tryParse(_stamp.text) ?? 0,
        'status': 'Registered',
        'remarks': _remarks.text.trim(),
      });
      if (!mounted) return;
      BkUi.toast(context, m);
      context.go('/admin/plot/registry-list');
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
      appBar: const AdminPremiumAppBar(title: 'Plot Registry', icon: Icons.draw_rounded),
      bottomNavigationBar: const AdminBottomNavBar(currentIndex: 1),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
        children: [
          BkUi.hero(Icons.draw_rounded, 'Plot Registry', 'Record the sale deed of a booked plot',
              trailing: IconButton(
                tooltip: 'Registry List',
                onPressed: () => context.go('/admin/plot/registry-list'),
                icon: const Icon(Icons.description_rounded, color: BkUi.gold),
              )),
          const SizedBox(height: 4),
          PlotFinder(
            title: 'Find Plot for Registry',
            buttonLabel: 'Search',
            busy: _finding,
            onSubmit: _find,
          ),
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child:
            Center(child: Text('— or pick from booking list —', style: TextStyle(fontSize: 12, color: BkUi.slate, fontWeight: FontWeight.w700))),
          ),
          BkUi.selector(
              'Booking *', Icons.receipt_long_rounded, b == null ? null : '${b.bookingNumber}  •  ${b.customerName}', 'Select booked plot', _pick,
              sub: b == null ? null : '${b.siteName}  •  Plot ${b.plotNumber}'),
          if (b != null) BkUi.bookingSummary(b),
          BkUi.section(
              Icons.square_foot_rounded,
              'Plot Details',
              [
                BkUi.two(
                  BkUi.field(_area, 'Area', '0', Icons.square_foot_rounded, number: true),
                  BkUi.drop('Unit', Icons.straighten_rounded, _unit, const ['Sq.ft', 'Sq.m', 'Sq.yd'], (v) => setState(() => _unit = v ?? _unit)),
                ),
                BkUi.two(
                  BkUi.field(_rate, 'Rate (₹)', '0', Icons.sell_outlined, number: true),
                  BkUi.field(_plc, 'PLC (₹)', '0', Icons.star_outline_rounded, number: true),
                ),
                BkUi.field(_amount, 'Amount (₹)', '0', Icons.currency_rupee_rounded, number: true),
              ],
              color: const Color(0xFF8A6420)),
          BkUi.section(Icons.gavel_rounded, 'Registry Details', [
            BkUi.two(
              BkUi.field(_registryNo, 'Registry No *', 'e.g. REG/2026/101', Icons.numbers_rounded),
              BkUi.field(_deedCtrl, 'Deed Date *', 'dd/mm/yyyy', Icons.event, onTap: () async {
                final d = await BkUi.date(context, _deed);
                if (d != null) setState(() => (_deed = d, _deedCtrl.text = BkUi.uiDate(d)));
              }),
            ),
            BkUi.two(
              BkUi.field(_subRegistrar, 'Sub Registrar', 'Office name', Icons.account_balance_outlined),
              BkUi.field(_stamp, 'Stamp Duty (₹)', '0', Icons.local_post_office_outlined, number: true),
            ),
            BkUi.field(_remarks, 'Remarks', 'Optional', Icons.notes_rounded, lines: 2),
          ]),
          const SizedBox(height: 16),
          BkUi.primaryButton('Save Registry', Icons.verified_rounded, _saving, _submit, color: BkUi.green),
        ],
      ),
    );
  }
}
