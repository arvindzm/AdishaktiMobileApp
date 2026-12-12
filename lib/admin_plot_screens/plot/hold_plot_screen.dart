import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../admin_plot_models/booking_model.dart';
import '../../admin_plot_services/booking_service.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';
import 'booking_screen.dart' show BkUi, PlotFinder;

/// Hold Plot  –  GET /plot-requests/lookup-plot  ·  POST /plot-requests/admin-hold
class HoldPlotScreen extends StatefulWidget {
  const HoldPlotScreen({super.key});

  @override
  State<HoldPlotScreen> createState() => _HoldPlotScreenState();
}

class _HoldPlotScreenState extends State<HoldPlotScreen> {
  PlotFilter? _q;
  BookingPlot? _plot;
  bool _checking = false;
  final _amount = TextEditingController();
  final _name = TextEditingController();
  final _mobile = TextEditingController();
  final _remark = TextEditingController();
  final _fromCtrl = TextEditingController(text: BkUi.uiDate(DateTime.now()));
  final _toCtrl = TextEditingController(text: BkUi.uiDate(DateTime.now().add(const Duration(days: 7))));
  DateTime _from = DateTime.now();
  DateTime _to = DateTime.now().add(const Duration(days: 7));
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_amount, _name, _mobile, _remark, _fromCtrl, _toCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  /// GET /plot-requests/lookup-plot
  Future<void> _check(PlotFilter f) async {
    setState(() {
      _checking = true;
      _q = f;
      _plot = null;
    });
    try {
      final p = await BookingService.holdLookup(f.query);
      if (!mounted) return;
      setState(() => _plot = p);
      if (p == null) {
        BkUi.toast(context, 'Plot ${f.plotNumber} not found in ${f.site}', error: true);
      } else if (!p.isAvailable) {
        BkUi.toast(context, 'Plot ${p.plotNumber} is ${p.status} – it cannot be held', error: true);
      }
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _submit() async {
    final q = _q;
    String? e;
    if (q == null) e = 'Please select Site and Plot Number first';
    if (_plot != null && !_plot!.isAvailable) e ??= 'Plot ${_plot!.plotNumber} is ${_plot!.status} – it cannot be held';
    if ((double.tryParse(_amount.text.trim()) ?? 0) <= 0) e ??= 'Please enter Hold Amount';
    if (_name.text.trim().isEmpty) e ??= 'Please enter Customer Name';
    if (_mobile.text.replaceAll(RegExp(r'\D'), '').length != 10) e ??= 'Please enter a valid 10-digit Mobile';
    if (_to.isBefore(_from)) e ??= 'Hold To Date must be on or after Hold From Date';
    if (e != null) return BkUi.toast(context, e, error: true);
    setState(() => _saving = true);
    try {
      final m = await BookingService.holdPlot({
        'site': q!.site,
        'sector': q.sector,
        'block': q.block,
        'plotNumber': q.plotNumber,
        'holdAmount': double.tryParse(_amount.text.trim()) ?? 0,
        'holdFromDate': BookingService.apiDate(_from),
        'holdToDate': BookingService.apiDate(_to),
        'customerName': _name.text.trim(),
        'customerMobile': _mobile.text.replaceAll(RegExp(r'\D'), ''),
        'remarks': _remark.text.trim(),
      });
      if (!mounted) return;
      BkUi.toast(context, m);
      context.go('/admin/plot/hold-list');
    } catch (err) {
      if (mounted) BkUi.toast(context, BkUi.err(err), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _plot;
    return Scaffold(
      backgroundColor: BkUi.cream,
      drawer: const AdminDrawer(),
      appBar: const AdminPremiumAppBar(title: 'Hold Plot', icon: Icons.front_hand_rounded),
      bottomNavigationBar: const AdminBottomNavBar(currentIndex: 1),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
        children: [
          BkUi.hero(Icons.front_hand_rounded, 'Hold Plot Management', 'Reserve an available plot for a customer for a few days',
              trailing: IconButton(
                tooltip: 'Hold List',
                onPressed: () => context.go('/admin/plot/hold-list'),
                icon: const Icon(Icons.list_alt_rounded, color: BkUi.gold),
              )),
          PlotFinder(
            title: 'Select Plot to Hold',
            buttonLabel: 'Check Plot',
            icon: Icons.manage_search_rounded,
            busy: _checking,
            onSubmit: _check,
          ),
          if (p != null)
            Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.all(12),
              decoration: BkUi.card(),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Expanded(
                    child: Text('Plot ${p.plotNumber}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: BkUi.ink)),
                  ),
                  BkUi.pill(p.status.isEmpty ? 'Available' : p.status, p.isAvailable ? BkUi.green : BkUi.red),
                ]),
                const SizedBox(height: 6),
                BkUi.kv('Site', [p.siteName, p.sectorName, p.blockName].where((x) => x.isNotEmpty).join(' • ')),
                if (p.sizeLabel.isNotEmpty) BkUi.kv('Size', p.sizeLabel),
                if (p.area > 0) BkUi.kv('Area', '${p.area.toStringAsFixed(0)} Sq/Ft'),
                if (p.totalCost > 0) BkUi.kv('Plot Amount', BkUi.rs(p.totalCost), color: BkUi.maroon, bold: true),
              ]),
            ),
          BkUi.section(
              Icons.schedule_rounded,
              'Hold Duration & Customer Information',
              [
                BkUi.two(
                  BkUi.field(_amount, 'Hold Amount (₹) *', '0.00', Icons.currency_rupee_rounded, number: true),
                  BkUi.field(_name, 'Customer Name *', 'Enter Full Name', Icons.person_outline_rounded),
                ),
                BkUi.two(
                  BkUi.field(_fromCtrl, 'Hold From Date *', 'dd/mm/yyyy', Icons.event, onTap: () async {
                    final d = await BkUi.date(context, _from);
                    if (d != null) setState(() => (_from = d, _fromCtrl.text = BkUi.uiDate(d)));
                  }),
                  BkUi.field(_toCtrl, 'Hold To Date *', 'dd/mm/yyyy', Icons.event, onTap: () async {
                    final d = await BkUi.date(context, _to);
                    if (d != null) setState(() => (_to = d, _toCtrl.text = BkUi.uiDate(d)));
                  }),
                ),
                BkUi.field(_mobile, 'Mobile Number *', '10 Digit Mobile', Icons.phone_iphone_rounded, number: true, max: 10),
                BkUi.field(_remark, 'Internal Remark', 'Enter any notes…', Icons.notes_rounded, lines: 2),
              ],
              color: const Color(0xFF8A5A14)),
          const SizedBox(height: 16),
          BkUi.primaryButton('Confirm Hold Plot', Icons.lock_rounded, _saving, _submit, color: BkUi.green),
        ],
      ),
    );
  }
}
