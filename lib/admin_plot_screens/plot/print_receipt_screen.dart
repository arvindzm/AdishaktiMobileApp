import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../admin_customer_models/customer_model.dart';
import '../../admin_customer_services/customer_service.dart';
import '../../admin_plot_models/booking_model.dart';
import '../../admin_plot_services/booking_service.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';
import 'booking_screen.dart' show BkUi, PlotFinder;

/// Print Receipt  –  GET /plot-payments (+ GET /bookings for plot details)
class PrintReceiptScreen extends StatefulWidget {
  const PrintReceiptScreen({super.key});

  @override
  State<PrintReceiptScreen> createState() => _PrintReceiptScreenState();
}

class _Rcpt {
  final BookingApiRecord b;
  final Map<String, dynamic> p;
  _Rcpt(this.b, this.p);
  String get receiptNo => bkStr(p, ['receiptNo']);
  double get amount => bkNum(p, ['amount', 'amountPaid', 'payAmount']);
  String get date => bkDate(bkStr(p, ['paymentDate', 'receiptDate', 'createdAt']));
  String get rawDate => bkStr(p, ['paymentDate', 'receiptDate', 'createdAt']);
  String get mode => bkStr(p, ['paymentMode']);
  String get ref => bkStr(p, ['transactionRef', 'transactionReference', 'transactionNo']);
  String get note => bkStr(p, ['remarks']);

  /// Booking Amount / Plot Amount / Installment / EMI
  String get type {
    final n = '${note.toLowerCase()} ${receiptNo.toLowerCase()} ${bkStr(p, ['type', 'paymentType']).toLowerCase()}';
    if (n.contains('emi') || n.contains('install')) return 'Installment / EMI';
    if (n.contains('booking')) return 'Booking Amount';
    return 'Plot Amount';
  }

  /// filled after load: sum of this booking's earlier receipts
  double previousPaid = 0;
}

class _PrintReceiptScreenState extends State<PrintReceiptScreen> {
  final _search = TextEditingController();
  PlotFilter _f = const PlotFilter();
  List<_Rcpt> _all = [];
  Map<String, CustomerRecord> _customers = {};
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
      // GET /plot-payments  = every receipt (Pay Plot Amount + Pay EMI + booking)
      final r = await Future.wait<Object>([
        BookingService.payments(),
        BookingService.getBookings().catchError((_) => <BookingApiRecord>[]),
      ]);
      final pays = r[0] as List<Map<String, dynamic>>;
      final bookings = r[1] as List<BookingApiRecord>;
      final list = <_Rcpt>[];
      for (final m in pays) {
        if (bkStr(m, ['status']).toLowerCase().contains('cancel')) continue;
        final bid = bkStr(m, ['bookingId', 'booking._id', 'booking.id']);
        final bn = bkStr(m, ['bookingNo', 'bookingNumber']);
        final match = bookings.where((b) => (bid.isNotEmpty && b.id == bid) || (bn.isNotEmpty && b.bookingNumber == bn));
        final type = bkStr(m, ['paymentType']);
        final inst = bkNum(m, ['installmentNo']).round();
        list.add(_Rcpt(
          match.isNotEmpty
              ? match.first
              : BookingApiRecord.fromApi({
            ...m,
            'siteName': bkStr(m, ['site', 'siteName']),
            'sectorName': bkStr(m, ['sector', 'sectorName']),
            'blockName': bkStr(m, ['block', 'blockName']),
          }),
          {
            ...m,
            'remarks': bkStr(m, ['remarks']).isNotEmpty ? m['remarks'] : (inst > 0 ? 'EMI #$inst' : (type.isEmpty ? 'Plot Amount Payment' : type)),
            if (m['isEmi'] == true || inst > 0) 'type': 'EMI',
          },
        ));
      }
      // Previous Paid = this booking's receipts before this one
      final byBooking = <String, List<_Rcpt>>{};
      for (final r in list) {
        byBooking.putIfAbsent(r.b.bookingNumber.isEmpty ? r.b.id : r.b.bookingNumber, () => []).add(r);
      }
      for (final g in byBooking.values) {
        g.sort((a, b) {
          final c = a.rawDate.compareTo(b.rawDate);
          return c != 0 ? c : a.receiptNo.compareTo(b.receiptNo);
        });
        var run = 0.0;
        for (final r in g) {
          r.previousPaid = run;
          run += r.amount;
        }
      }
      list.sort((a, b) => b.rawDate.compareTo(a.rawDate));
      if (mounted) setState(() => _all = list);
      // customer mobile / address for the receipt
      try {
        final cs = await CustomerService.fetchCustomers();
        if (mounted) {
          setState(() => _customers = {
            for (final c in cs) ...{
              if (c.customerId.isNotEmpty) c.customerId.toLowerCase(): c,
              if (c.customerCode.isNotEmpty) c.customerCode.toLowerCase(): c,
              if (c.id.isNotEmpty) c.id.toLowerCase(): c,
            }
          });
        }
      } catch (e) {
        debugPrint('[RECEIPT] customers: $e');
      }
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _open(_Rcpt r) {
    final c = _customers[r.b.customerId.toLowerCase()];
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => _ReceiptPage(
        r: r,
        mobile: r.b.customerMobile.isNotEmpty ? r.b.customerMobile : (c?.mobile ?? ''),
        address: bkStr(r.b.raw, ['customerAddress', 'address']).isNotEmpty ? bkStr(r.b.raw, ['customerAddress', 'address']) : (c?.address ?? ''),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final q = _search.text.trim().toLowerCase();
    final list = _all
        .where((r) => _f.matches(
        customerId: r.b.customerId,
        associateId: r.b.associateId,
        date: r.rawDate,
        bookingNo: r.b.bookingNumber,
        site: r.b.siteName,
        sector: r.b.sectorName,
        block: r.b.blockName,
        plotNumber: r.b.plotNumber))
        .where((r) =>
    q.isEmpty ||
        [r.receiptNo, r.b.bookingNumber, r.b.customerName, r.b.customerId, r.b.plotNumber, r.b.siteName].any((x) => x.toLowerCase().contains(q)))
        .toList();
    final total = list.fold<double>(0, (a, r) => a + r.amount);
    return Scaffold(
      backgroundColor: BkUi.cream,
      drawer: const AdminDrawer(),
      appBar: const AdminPremiumAppBar(title: 'Print Receipt', icon: Icons.receipt_rounded),
      bottomNavigationBar: const AdminBottomNavBar(currentIndex: 1),
      body: RefreshIndicator(
        color: BkUi.maroon,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
          children: [
            BkUi.hero(Icons.receipt_rounded, 'Receipt Hub', '${list.length} receipt(s) • ${BkUi.rs(total)} received'),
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
              decoration: BkUi.deco('Search receipt, booking, customer, plot...', Icons.search_rounded).copyWith(fillColor: Colors.white),
            ),
            if (_loading && _all.isEmpty)
              const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: BkUi.maroon)))
            else if (list.isEmpty)
              BkUi.empty(Icons.receipt_long_outlined, _all.isEmpty ? 'No payment receipt yet' : 'Nothing matches your search')
            else
              for (final r in list)
                Container(
                  margin: const EdgeInsets.only(top: 10),
                  decoration: BkUi.card(),
                  child: Material(
                    type: MaterialType.transparency,
                    child: ListTile(
                      contentPadding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
                      onTap: () => _open(r),
                      leading: Container(
                        width: 44,
                        height: 44,
                        decoration:
                        BoxDecoration(gradient: const LinearGradient(colors: [BkUi.maroon, BkUi.deep]), borderRadius: BorderRadius.circular(13)),
                        child: const Icon(Icons.receipt_long_rounded, color: BkUi.goldLight),
                      ),
                      title: Text(r.b.customerName,
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900, color: BkUi.ink)),
                      subtitle: Text('${r.receiptNo.isEmpty ? r.b.bookingNumber : r.receiptNo}\n${r.date} • Plot ${r.b.plotNumber} • ${r.mode}',
                          style: const TextStyle(fontSize: 11.5, color: BkUi.slate, fontWeight: FontWeight.w700, height: 1.35)),
                      isThreeLine: true,
                      trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text(BkUi.rs(r.amount), style: const TextStyle(fontWeight: FontWeight.w900, color: BkUi.green, fontSize: 14)),
                        const SizedBox(height: 4),
                        const Icon(Icons.print_rounded, size: 18, color: BkUi.maroon),
                      ]),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════ OFFICIAL PAYMENT RECEIPT (same as website PDF) ═══════════════════════

/// Company details printed on the receipt – change here.
class ReceiptCompany {
  static const name = 'AucTech RealEstate Pvt. Ltd.';
  static const address = '[COMPANY REGISTERED OFFICE ADDRESS — UPDATE IN TEMPLATE SETTINGS]';
  static String get initials {
    final w = name.split(RegExp(r'\s+')).where((x) => x.isNotEmpty).toList();
    return w.length >= 2 ? '${w[0][0]}${w[1][0]}'.toUpperCase() : name.substring(0, 2).toUpperCase();
  }
}

/// Rupees Nine Thousand Two Hundred Fifty Only  (Indian system: Lakh / Crore)
String amountInWords(double amount) {
  const ones = [
    '',
    'One',
    'Two',
    'Three',
    'Four',
    'Five',
    'Six',
    'Seven',
    'Eight',
    'Nine',
    'Ten',
    'Eleven',
    'Twelve',
    'Thirteen',
    'Fourteen',
    'Fifteen',
    'Sixteen',
    'Seventeen',
    'Eighteen',
    'Nineteen'
  ];
  const tens = ['', '', 'Twenty', 'Thirty', 'Forty', 'Fifty', 'Sixty', 'Seventy', 'Eighty', 'Ninety'];
  String two(int n) => n < 20 ? ones[n] : '${tens[n ~/ 10]}${n % 10 > 0 ? ' ${ones[n % 10]}' : ''}';
  String three(int n) => n >= 100 ? '${ones[n ~/ 100]} Hundred${n % 100 > 0 ? ' ${two(n % 100)}' : ''}' : two(n);
  var n = amount.floor();
  final paise = ((amount - n) * 100).round();
  if (n == 0 && paise == 0) return 'Rupees Zero Only';
  final parts = <String>[];
  if (n >= 10000000) {
    parts.add('${three(n ~/ 10000000)} Crore');
    n %= 10000000;
  }
  if (n >= 100000) {
    parts.add('${two(n ~/ 100000)} Lakh');
    n %= 100000;
  }
  if (n >= 1000) {
    parts.add('${two(n ~/ 1000)} Thousand');
    n %= 1000;
  }
  if (n > 0) parts.add(three(n));
  var w = 'Rupees ${parts.join(' ')}';
  if (paise > 0) w += ' and ${two(paise)} Paise';
  return '$w Only';
}

class _ReceiptPage extends StatelessWidget {
  const _ReceiptPage({required this.r, required this.mobile, required this.address});
  final _Rcpt r;
  final String mobile;
  final String address;

  static const _maroon = Color(0xFF7A1C2B);
  static const _gold = Color(0xFFC9A227);
  static const _label = Color(0xFF3B4556);
  static const _value = Color(0xFF111827);

  static String _rs(double v) => 'Rs. ${BkUi.rs(v).replaceAll('₹', '').trim()}';
  static String _or(String v) => v.trim().isEmpty ? '—' : v.trim();

  String get _bank {
    final v = bkStr(r.p, ['bankName', 'debitToBank']);
    return _or(v);
  }

  String get _plotSize {
    final dim = bkStr(r.b.raw, ['dimension', 'plotDimension', 'plotSizeLabel']);
    final size = r.b.plotSize;
    if (dim.isNotEmpty && size.isNotEmpty && dim != size) return '$dim = $size';
    return _or(dim.isNotEmpty ? dim : size);
  }

  List<(String, String, String, String)> get _info => [
    ('Receipt No:', _or(r.receiptNo), 'Receipt Date:', _or(r.date)),
    ('Payment Mode:', _or(r.mode), 'Payment Type:', r.type),
    ('Transaction ID:', _or(r.ref), 'Bank Name:', _bank),
  ];

  List<(String, String, String, String)> get _customer => [
    ('Customer Name:', _or(r.b.customerName), 'Customer ID:', _or(r.b.customerId)),
    ('Mobile No:', _or(mobile), 'Address:', _or(address)),
    ('Site / Project:', _or(r.b.siteName), 'Plot Number:', _or(r.b.plotNumber)),
    ('Sector / Block:', '${_or(r.b.sectorName)} / ${_or(r.b.blockName)}', 'Plot Size / Area:', _plotSize),
    (
    'Booking No:',
    _or(r.b.bookingNumber),
    'Associate:',
    r.b.associateName.isEmpty ? _or(r.b.associateId) : '${r.b.associateName}${r.b.associateId.isEmpty ? '' : ' (${r.b.associateId})'}'
    ),
  ];

  List<(String, String, String, String)> get _breakdown {
    final totalPaid = r.previousPaid + r.amount;
    final out = (r.b.totalAmount - totalPaid).clamp(0, double.infinity).toDouble();
    return [
      ('Total Plot Amt:', _rs(r.b.totalAmount), 'Booking Amount:', _rs(r.b.bookingAmount)),
      ('Previous Paid:', _rs(r.previousPaid), 'Current Paid:', _rs(r.amount)),
      ('Total Paid:', _rs(totalPaid), 'Outstanding Bal.:', _rs(out)),
      ('Remarks:', _or(r.note), 'Received By:', _or(bkStr(r.p, ['receivedBy']).isEmpty ? ReceiptCompany.name : bkStr(r.p, ['receivedBy']))),
    ];
  }

  String get _plainText {
    final b = StringBuffer()
      ..writeln(ReceiptCompany.name)
      ..writeln('OFFICIAL PAYMENT RECEIPT')
      ..writeln();
    for (final (title, rows) in [('RECEIPT INFORMATION', _info), ('CUSTOMER & PLOT INFORMATION', _customer), ('PAYMENT BREAKDOWN', _breakdown)]) {
      b.writeln(title);
      for (final (l1, v1, l2, v2) in rows) {
        b.writeln('$l1 $v1   |   $l2 $v2');
      }
      b.writeln();
    }
    b.writeln('Amount Received (In Words): ${amountInWords(r.amount)}');
    return b.toString();
  }

  Widget _section(String title, List<(String, String, String, String)> rows) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Container(
      color: _maroon,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Text(title, style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w800, letterSpacing: 0.2)),
    ),
    const SizedBox(height: 4),
    for (final (l1, v1, l2, v2) in rows)
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 2.6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: _kv(l1, v1)),
          const SizedBox(width: 12),
          Expanded(child: _kv(l2, v2)),
        ]),
      ),
    const SizedBox(height: 10),
  ]);

  Widget _kv(String l, String v) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
    SizedBox(width: 96, child: Text(l, style: const TextStyle(fontSize: 8.2, fontWeight: FontWeight.w800, color: _label))),
    Expanded(child: Text(v, style: const TextStyle(fontSize: 8.2, color: _value, height: 1.25))),
  ]);

  /// The A4 sheet (595 x 842 = PDF points)
  Widget _sheet() => Container(
    width: 595,
    constraints: const BoxConstraints(minHeight: 842),
    color: Colors.white,
    padding: const EdgeInsets.fromLTRB(40, 40, 40, 40),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: _maroon, borderRadius: BorderRadius.circular(3)),
          child: Text(ReceiptCompany.initials,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11, fontFamily: 'serif')),
        ),
        Expanded(
          child: Column(children: [
            const Text(ReceiptCompany.name, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: _maroon, fontFamily: 'serif')),
            const SizedBox(height: 2),
            Text(ReceiptCompany.address, textAlign: TextAlign.center, style: TextStyle(fontSize: 7.2, color: Colors.grey.shade700)),
          ]),
        ),
        const SizedBox(width: 36),
      ]),
      const SizedBox(height: 8),
      Container(height: 1.6, color: _gold),
      const SizedBox(height: 10),
      const Center(
          child: Text('OFFICIAL PAYMENT RECEIPT',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: Colors.black, letterSpacing: 0.3))),
      const SizedBox(height: 14),
      _section('RECEIPT INFORMATION', _info),
      _section('CUSTOMER & PLOT INFORMATION', _customer),
      _section('PAYMENT BREAKDOWN', _breakdown),
      const SizedBox(height: 4),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(color: const Color(0xFFF7F9FC), border: Border.all(color: _gold, width: 1.2)),
        child: Text('Amount Received (In Words): ${amountInWords(r.amount)}',
            style: const TextStyle(fontSize: 8.4, fontWeight: FontWeight.w800, color: _value)),
      ),
      const SizedBox(height: 34),
      Row(children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(width: 138, height: 1, color: Colors.blueGrey.shade300),
          const SizedBox(height: 4),
          const Text('Customer Signature', style: TextStyle(fontSize: 7.8, fontWeight: FontWeight.w800, color: _value)),
        ]),
        const Spacer(),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Container(width: 138, height: 1, color: Colors.blueGrey.shade300),
          const SizedBox(height: 4),
          const Text('Authorized Signatory & Stamp', style: TextStyle(fontSize: 7.8, fontWeight: FontWeight.w800, color: _value)),
        ]),
      ]),
    ]),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE9E4DC),
      appBar: AppBar(
        backgroundColor: BkUi.maroon,
        foregroundColor: Colors.white,
        title: Text(r.receiptNo.isEmpty ? 'Payment Receipt' : r.receiptNo, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        actions: [
          IconButton(
            tooltip: 'Copy receipt text',
            icon: const Icon(Icons.copy_rounded, color: BkUi.goldLight),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: _plainText));
              if (context.mounted) BkUi.toast(context, 'Receipt copied');
            },
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, c) => InteractiveViewer(
          minScale: 1,
          maxScale: 4,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Center(
              child: SizedBox(
                width: (c.maxWidth - 24).clamp(0, 900).toDouble(),
                child: FittedBox(
                  fit: BoxFit.fitWidth,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 18, offset: const Offset(0, 6))]),
                    child: _sheet(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
