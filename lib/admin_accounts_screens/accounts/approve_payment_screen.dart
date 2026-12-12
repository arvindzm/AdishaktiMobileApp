import 'package:material_ui/material_ui.dart';

import '../../admin_accounts_models/accounts_model.dart';
import '../../admin_accounts_services/accounts_service.dart';
import '../../admin_plot_screens/plot/booking_screen.dart' show BkUi;
import '../../features/admin/common/widgets/admin_drawer.dart';

// ═══════════════════════ ACCOUNTS UI KIT (shared by all Accounts screens) ═══════════════════════
class AcUi {
  static const navy = Color(0xFF2B1B2E);

  /// Page scaffold with drawer, premium app bar and bottom bar
  static Widget page(BuildContext context,
      {required String title, required IconData icon, required List<Widget> children, Future<void> Function()? onRefresh, Widget? fab}) =>
      Scaffold(
        backgroundColor: BkUi.cream,
        drawer: const AdminDrawer(),
        appBar: AdminPremiumAppBar(title: title, icon: icon),
        bottomNavigationBar: const AdminBottomNavBar(currentIndex: 0),
        floatingActionButton: fab,
        body: RefreshIndicator(
          color: BkUi.maroon,
          onRefresh: onRefresh ?? () async {},
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
            children: children,
          ),
        ),
      );

  /// Dark filter card (website "Search & Filter" / "Find …")
  static Widget filterCard(String title, IconData icon, List<Widget> children, {Widget? trailing}) => Container(
    margin: const EdgeInsets.only(top: 14),
    decoration: BkUi.card(),
    clipBehavior: Clip.antiAlias,
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: const BoxDecoration(gradient: LinearGradient(colors: [BkUi.maroon, BkUi.deep])),
        child: Row(children: [
          Icon(icon, size: 19, color: BkUi.gold),
          const SizedBox(width: 8),
          Expanded(
              child: Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900))),
          if (trailing != null) trailing,
        ]),
      ),
      Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 14), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children)),
    ]),
  );

  /// Gold list header (website "Bookings Overview" style)
  static Widget goldHeader(String title, IconData icon, {String? badge}) => Container(
    margin: const EdgeInsets.only(top: 16, bottom: 2),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [Color(0xFFC9A04F), Color(0xFFA67C2E)]),
      borderRadius: BorderRadius.circular(16),
      boxShadow: [BoxShadow(color: const Color(0xFFA67C2E).withValues(alpha: 0.25), blurRadius: 10, offset: const Offset(0, 4))],
    ),
    child: Row(children: [
      Icon(icon, color: Colors.white, size: 19),
      const SizedBox(width: 8),
      Expanded(child: Text(title, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900))),
      if (badge != null)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(20)),
          child: Text(badge, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w900)),
        ),
    ]),
  );

  /// Text box with label
  static Widget text(TextEditingController c, String label, String hint, IconData icon,
      {bool number = false, bool upper = false, int lines = 1, int? max, ValueChanged<String>? onChanged, VoidCallback? onSubmit}) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        BkUi.label(label),
        TextField(
          controller: c,
          maxLines: lines,
          maxLength: max,
          onChanged: onChanged,
          onSubmitted: onSubmit == null ? null : (_) => onSubmit(),
          textCapitalization: upper ? TextCapitalization.characters : TextCapitalization.sentences,
          keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : null,
          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: BkUi.ink),
          decoration: BkUi.deco(hint, icon),
        ),
      ]);

  /// Date box (tap -> calendar). [value] null shows dd/mm/yyyy
  static Widget date(BuildContext context, String label, DateTime? value, ValueChanged<DateTime?> onPick, {bool clearable = true}) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        BkUi.label(label),
        InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () async {
            final d = await BkUi.date(context, value ?? DateTime.now());
            if (d != null) onPick(d);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
            decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(14), border: Border.all(color: BkUi.line)),
            child: Row(children: [
              Expanded(
                child: Text(value == null ? 'dd/mm/yyyy' : BkUi.uiDate(value),
                    style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: value == null ? FontWeight.w500 : FontWeight.w700,
                        color: value == null ? const Color(0xFF94A3B8) : BkUi.ink)),
              ),
              if (value != null && clearable)
                InkWell(onTap: () => onPick(null), child: const Icon(Icons.close_rounded, size: 18, color: BkUi.slate))
              else
                const Icon(Icons.calendar_month_rounded, size: 20, color: BkUi.goldDark),
            ]),
          ),
        ),
      ]);

  static Color statusColor(String s) {
    final l = s.toLowerCase();
    if (l.contains('paid') || l.contains('verif') || l.contains('approv') || l.contains('success') || l.contains('complet') || l.contains('active')) {
      return BkUi.green;
    }
    if (l.contains('reject') || l.contains('cancel') || l.contains('fail') || l.contains('void')) return BkUi.red;
    if (l.contains('pending') || l.contains('payable') || l.contains('process')) return BkUi.goldDark;
    return BkUi.blue;
  }

  /// Small label / value cell for record cards
  static Widget cell(String k, String v, {Color? color, bool end = false}) => Expanded(
    child: Column(crossAxisAlignment: end ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
      Text(k, style: const TextStyle(fontSize: 10.5, color: BkUi.slate, fontWeight: FontWeight.w700)),
      const SizedBox(height: 2),
      Text(v.isEmpty ? '—' : v,
          maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.8, color: color ?? BkUi.ink, fontWeight: FontWeight.w900)),
    ]),
  );

  /// Record card: number badge, title, subtitle, status/amount, grid of cells, action buttons
  static Widget record({
    required int no,
    required String title,
    String subtitle = '',
    String? status,
    String? amount,
    Color? amountColor,
    List<List<Widget>> rows = const [],
    List<Widget> actions = const [],
    VoidCallback? onTap,
  }) =>
      Container(
        margin: const EdgeInsets.only(top: 10),
        decoration: BkUi.card().copyWith(border: Border(left: BorderSide(color: status == null ? BkUi.gold : statusColor(status), width: 4))),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
                      Text(title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: BkUi.ink)),
                      if (subtitle.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(subtitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11.8, color: BkUi.slate, fontWeight: FontWeight.w700)),
                        ),
                    ]),
                  ),
                  const SizedBox(width: 6),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    if (amount != null) Text(amount, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: amountColor ?? BkUi.green)),
                    if (status != null && status.isNotEmpty) ...[const SizedBox(height: 4), BkUi.pill(status, statusColor(status))],
                  ]),
                ]),
                if (rows.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: BkUi.cream, borderRadius: BorderRadius.circular(12)),
                    child: Column(children: [
                      for (var i = 0; i < rows.length; i++) ...[
                        if (i > 0) const SizedBox(height: 8),
                        Row(crossAxisAlignment: CrossAxisAlignment.start, children: rows[i])
                      ],
                    ]),
                  ),
                ],
                if (actions.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(alignment: WrapAlignment.end, spacing: 6, runSpacing: 6, children: actions),
                ],
              ]),
            ),
          ),
        ),
      );

  static Widget action(String label, IconData icon, Color color, VoidCallback onTap) => OutlinedButton.icon(
    style: OutlinedButton.styleFrom(
      foregroundColor: color,
      side: BorderSide(color: color.withValues(alpha: 0.45)),
      backgroundColor: color.withValues(alpha: 0.06),
      visualDensity: VisualDensity.compact,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    onPressed: onTap,
    icon: Icon(icon, size: 16),
    label: Text(label, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
  );

  /// Totals strip at the end of a list
  static Widget totals(List<(String, String, Color)> items) => Container(
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [BkUi.maroon, BkUi.deep]),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(children: [
      for (final (k, v, c) in items)
        Expanded(
          child: Column(children: [
            Text(k, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10.5, color: BkUi.goldLight, fontWeight: FontWeight.w800)),
            const SizedBox(height: 3),
            FittedBox(child: Text(v, style: TextStyle(fontSize: 14.5, color: c, fontWeight: FontWeight.w900))),
          ]),
        ),
    ]),
  );

  /// Stat tiles row
  static Widget stats(List<(String, String, IconData, Color)> items) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Row(children: [
      for (var i = 0; i < items.length; i++) ...[
        if (i > 0) const SizedBox(width: 8),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BkUi.card(),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(items[i].$3, size: 18, color: items[i].$4),
              const SizedBox(height: 6),
              FittedBox(child: Text(items[i].$2, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: items[i].$4))),
              Text(items[i].$1,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10.5, color: BkUi.slate, fontWeight: FontWeight.w700)),
            ]),
          ),
        ),
      ],
    ]),
  );

  static Widget loading() => const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: BkUi.maroon)));

  /// Search box inside a list section
  static Widget search(TextEditingController c, String hint, VoidCallback onChanged) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: TextField(
      controller: c,
      onChanged: (_) => onChanged(),
      decoration: BkUi.deco(hint, Icons.search_rounded).copyWith(fillColor: Colors.white),
    ),
  );

  static bool has(AcRow r, String q, List<String> keys) {
    if (q.trim().isEmpty) return true;
    final l = q.trim().toLowerCase();
    return keys.any((k) => r.s([k]).toLowerCase().contains(l));
  }

  /// Payment mode / status / remark dialog -> map or null
  static Future<Map<String, String>?> formDialog(BuildContext context,
      {required String title, required Color color, bool askMode = false, bool askRef = false, String confirm = 'Save'}) async {
    final ref = TextEditingController();
    final remark = TextEditingController();
    String mode = BkUi.paymentModes.first;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: Text(title, style: TextStyle(fontWeight: FontWeight.w900, color: color)),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (askMode) BkUi.drop('Payment Mode', Icons.account_balance_rounded, mode, BkUi.paymentModes, (v) => set(() => mode = v ?? mode)),
              if (askRef) text(ref, 'Transaction Ref', 'UTR / Cheque No', Icons.tag_rounded),
              text(remark, 'Remarks', 'Optional note', Icons.notes_rounded, lines: 2),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(style: FilledButton.styleFrom(backgroundColor: color), onPressed: () => Navigator.pop(ctx, true), child: Text(confirm)),
          ],
        ),
      ),
    );
    final r = {'mode': mode, 'ref': ref.text.trim(), 'remarks': remark.text.trim()};
    ref.dispose();
    remark.dispose();
    return ok == true ? r : null;
  }
}

// ═══════════════════════ 1. PAYMENT VERIFICATION & APPROVAL ═══════════════════════
class ApprovePaymentScreen extends StatefulWidget {
  const ApprovePaymentScreen({super.key});

  @override
  State<ApprovePaymentScreen> createState() => _ApprovePaymentScreenState();
}

class _ApprovePaymentScreenState extends State<ApprovePaymentScreen> {
  int _tab = 0; // 0 customer plot payments, 1 associate payout requests
  String _status = 'Pending Approval';
  final _login = TextEditingController();
  final _booking = TextEditingController();
  final _assoc = TextEditingController();
  final _search = TextEditingController();
  List<AcRow> _payments = [];
  List<AcRow> _requests = [];
  bool _loading = true;

  static const _statuses = ['Pending Approval', 'Verified', 'Rejected', 'All'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [_login, _booking, _assoc, _search]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      if (_tab == 0) {
        final l = await AccountsService.plotPayments();
        if (mounted) setState(() => _payments = l);
      } else {
        final l = await AccountsService.payoutRequests();
        if (mounted) setState(() => _requests = l);
      }
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _statusOk(String s) {
    final l = s.toLowerCase();
    switch (_status) {
      case 'Pending Approval':
        return l.isEmpty || l.contains('pending') || l.contains('success') || l.contains('submitted') || l.contains('requested');
      case 'Verified':
        return l.contains('verif') || l.contains('approv') || l.contains('paid');
      case 'Rejected':
        return l.contains('reject') || l.contains('cancel');
      default:
        return true;
    }
  }

  List<AcRow> get _list {
    final src = _tab == 0 ? _payments : _requests;
    return src.where((r) {
      final st = _tab == 0 ? r.s(['verificationStatus', 'status']) : r.status;
      if (!_statusOk(st)) return false;
      if (!AcUi.has(r, _login.text, ['customerCode', 'customerId', 'loginId'])) return false;
      if (!AcUi.has(r, _booking.text, ['bookingNo', 'bookingNumber'])) return false;
      if (!AcUi.has(r, _assoc.text, ['associateCode', 'associateId', 'loginId'])) return false;
      return AcUi.has(r, _search.text, ['customerName', 'associateName', 'receiptNo', 'plotNumber', 'transactionRef', 'name']);
    }).toList();
  }

  Future<void> _verify(AcRow r, bool ok) async {
    final f = await AcUi.formDialog(context,
        title: ok ? 'Approve Payment?' : 'Reject Payment?', color: ok ? BkUi.green : BkUi.red, confirm: ok ? 'Approve' : 'Reject');
    if (f == null) return;
    try {
      final m = await AccountsService.verifyPlotPayment(r.id,
          status: ok ? 'Verified' : 'Rejected', remarks: f['remarks']!.isEmpty ? (ok ? 'Verified by admin' : 'Rejected by admin') : f['remarks']!);
      if (!mounted) return;
      BkUi.toast(context, m);
      _load();
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
    }
  }

  Future<void> _payout(AcRow r, String status) async {
    final pay = status == 'Paid';
    final f = await AcUi.formDialog(context,
        title: '$status Request?', color: status == 'Rejected' ? BkUi.red : BkUi.green, askMode: pay, askRef: pay, confirm: status);
    if (f == null) return;
    try {
      final m = await AccountsService.updatePayoutRequest(r.id,
          status: status, paymentMode: pay ? f['mode']! : '', transactionRef: f['ref']!, remarks: f['remarks']!);
      if (!mounted) return;
      BkUi.toast(context, m);
      _load();
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
    }
  }

  Widget _tabBtn(int i, String label, IconData icon) {
    final on = _tab == i;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          if (on) return;
          setState(() => _tab = i);
          _load();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            gradient: on ? const LinearGradient(colors: [BkUi.maroon, BkUi.deep]) : null,
            color: on ? null : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: on ? BkUi.maroon : BkUi.line),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 17, color: on ? BkUi.gold : BkUi.maroon),
            const SizedBox(width: 6),
            Flexible(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: on ? Colors.white : BkUi.ink)),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = _list;
    final total = AccountsService.sum(list, ['amount', 'requestedAmount', 'payableAmount']);
    return AcUi.page(
      context,
      title: 'Approve Payment',
      icon: Icons.verified_rounded,
      onRefresh: _load,
      children: [
        BkUi.hero(Icons.verified_user_rounded, 'Payment Verification & Approval', 'Verify customer plot payments and associate payout requests'),
        const SizedBox(height: 12),
        Row(children: [
          _tabBtn(0, 'Customer Plot Payments', Icons.receipt_long_rounded),
          const SizedBox(width: 8),
          _tabBtn(1, 'Associate Payout Requests', Icons.groups_rounded),
        ]),
        AcUi.filterCard(_tab == 0 ? 'Find Pending Payments' : 'Find Payout Requests', Icons.search_rounded, [
          BkUi.drop('Status', Icons.flag_outlined, _status, _statuses, (v) => setState(() => _status = v ?? _status)),
          if (_tab == 0)
            BkUi.two(AcUi.text(_login, 'Customer Login ID', 'Enter Login ID', Icons.person_search_rounded, upper: true),
                AcUi.text(_booking, 'Booking No.', 'Enter Booking No', Icons.receipt_long_outlined, upper: true)),
          AcUi.text(_assoc, 'Associate ID', 'Enter Associate ID', Icons.badge_outlined, upper: true),
          const SizedBox(height: 14),
          BkUi.primaryButton('Get Details', Icons.sync_rounded, _loading, _loading ? null : _load),
        ]),
        AcUi.goldHeader(_tab == 0 ? 'Pending Transactions for Approval' : 'Associate Payout Requests', Icons.fact_check_rounded,
            badge: '${list.length} Records'),
        AcUi.search(_search, 'Search name, receipt, plot, reference…', () => setState(() {})),
        if (_loading)
          AcUi.loading()
        else if (list.isEmpty)
          BkUi.empty(Icons.inbox_outlined, 'No record found')
        else ...[
            for (var i = 0; i < list.length; i++) _tab == 0 ? _paymentCard(i + 1, list[i]) : _requestCard(i + 1, list[i]),
            AcUi.totals([('Records', '${list.length}', Colors.white), ('Total Amount', BkUi.rs(total), BkUi.goldLight)]),
          ],
      ],
    );
  }

  Widget _paymentCard(int no, AcRow r) {
    final st = r.s(['verificationStatus', 'status']);
    final pending = _statusOk(st) && _status != 'Verified' && !st.toLowerCase().contains('verif') && !st.toLowerCase().contains('reject');
    return AcUi.record(
      no: no,
      title: r.s(['customerName']),
      subtitle: 'ID: ${r.s(['customerCode', 'customerId'])}',
      status: st.isEmpty ? 'Pending' : st,
      amount: BkUi.rs(r.n(['amount'])),
      rows: [
        [
          AcUi.cell('Associate', '${r.s(['associateName'])}\n${r.s(['associateCode'])}'),
          AcUi.cell('Plot', 'Plot ${r.s(['plotNumber'])}\n${r.s(['site', 'siteName'])}')
        ],
        [
          AcUi.cell('Payment Mode', '${r.s(['paymentMode'])}${r.s(['bankName']).isEmpty ? '' : '\n${r.s(['bankName'])}'}'),
          AcUi.cell('Transaction', '${r.s(['receiptNo', 'transactionRef'])}\n${r.d(['paymentDate', 'createdAt'])}'),
        ],
        [
          AcUi.cell('Type', r.s(['paymentType'])),
          AcUi.cell('Booking No', r.s(['bookingNo', 'bookingNumber']))
        ],
      ],
      actions: pending
          ? [
        AcUi.action('Reject', Icons.highlight_off_rounded, BkUi.red, () => _verify(r, false)),
        AcUi.action('Approve', Icons.check_circle_outline_rounded, BkUi.green, () => _verify(r, true)),
      ]
          : const [],
    );
  }

  Widget _requestCard(int no, AcRow r) {
    final st = r.status;
    final l = st.toLowerCase();
    final done = l.contains('paid') || l.contains('reject');
    return AcUi.record(
      no: no,
      title: r.s(['associateName', 'name', 'fullName']),
      subtitle: 'ID: ${r.s(['associateCode', 'associateId', 'loginId'])}',
      status: st.isEmpty ? 'Pending' : st,
      amount: BkUi.rs(r.n(['amount', 'requestedAmount', 'payableAmount'])),
      rows: [
        [
          AcUi.cell('Requested On', r.d(['requestDate', 'createdAt'])),
          AcUi.cell('Mode', r.s(['paymentMode']))
        ],
        [
          AcUi.cell('Bank', r.s(['bankName', 'debitBank'])),
          AcUi.cell('Reference', r.s(['transactionRef']))
        ],
        if (r.remarks.isNotEmpty) [AcUi.cell('Remarks', r.remarks)],
      ],
      actions: done
          ? const []
          : [
        AcUi.action('Reject', Icons.highlight_off_rounded, BkUi.red, () => _payout(r, 'Rejected')),
        if (!l.contains('approv')) AcUi.action('Approve', Icons.check_circle_outline_rounded, BkUi.blue, () => _payout(r, 'Approved')),
        AcUi.action('Pay', Icons.payments_rounded, BkUi.green, () => _payout(r, 'Paid')),
      ],
    );
  }
}
