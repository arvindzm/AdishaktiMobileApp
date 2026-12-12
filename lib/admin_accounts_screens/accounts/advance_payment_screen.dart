import 'package:material_ui/material_ui.dart';

import '../../admin_accounts_models/accounts_model.dart';
import '../../admin_accounts_services/accounts_service.dart';
import '../../admin_plot_screens/plot/booking_screen.dart' show BkUi;
import 'approve_payment_screen.dart' show AcUi;

/// Advance Payment Processing – member lookup (GET /associates, /level-associates) + POST /associates/admin/advances
class AdvancePaymentScreen extends StatefulWidget {
  const AdvancePaymentScreen({super.key});

  @override
  State<AdvancePaymentScreen> createState() => _AdvancePaymentScreenState();
}

class _AdvancePaymentScreenState extends State<AdvancePaymentScreen> {
  final _id = TextEditingController();
  final _amount = TextEditingController();
  final _bankName = TextEditingController();
  final _txn = TextEditingController();
  final _branch = TextEditingController();
  final _desc = TextEditingController();
  AcRow? _m;
  bool _finding = false;
  bool _saving = false;
  String? _mode;
  String? _debit;
  DateTime _payDate = DateTime.now();
  DateTime _txnDate = DateTime.now();
  List<AcRow> _banks = [];

  @override
  void initState() {
    super.initState();
    AccountsService.banks().then((b) {
      if (mounted) setState(() => _banks = b);
    }).catchError((_) {});
  }

  @override
  void dispose() {
    for (final c in [_id, _amount, _bankName, _txn, _branch, _desc]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _find() async {
    if (_id.text.trim().isEmpty) return BkUi.toast(context, 'Please enter Member Login ID', error: true);
    setState(() => _finding = true);
    try {
      final m = await AccountsService.findMember(_id.text, refresh: _m == null);
      if (!mounted) return;
      setState(() => _m = m);
      if (m == null) BkUi.toast(context, 'No associate found with ID ${_id.text.trim()}', error: true);
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
    } finally {
      if (mounted) setState(() => _finding = false);
    }
  }

  String _v(List<String> keys) {
    final m = _m;
    if (m == null) return '';
    final kyc = m.raw['kycDocuments'];
    final bank = m.raw['bankDetails'];
    final v = m.s(keys);
    if (v.isNotEmpty) return v;
    for (final sub in [kyc, bank]) {
      if (sub is Map) {
        final x = AcRow(Map<String, dynamic>.from(sub)).s(keys);
        if (x.isNotEmpty) return x;
      }
    }
    return '';
  }

  String get _photo {
    final p = _v(['profilePic', 'profilePhoto', 'photo']);
    if (p.isEmpty || p.startsWith('http') || p.startsWith('data:')) return p;
    return 'http://192.168.1.15:5000${p.startsWith('/') ? '' : '/'}$p';
  }

  static String _bankLabel(AcRow b) {
    final n = b.s(['bankName', 'name']);
    final a = b.s(['accountNumber', 'accountNo']);
    return a.isEmpty ? n : '$n ($a)';
  }

  Future<void> _submit() async {
    final m = _m;
    final amt = double.tryParse(_amount.text.trim()) ?? 0;
    String? e;
    if (m == null) e = 'Please find the member first';
    if (amt <= 0) e ??= 'Please enter Amount';
    if (_mode == null) e ??= 'Please select Payment Mode';
    if (e != null) return BkUi.toast(context, e, error: true);
    setState(() => _saving = true);
    try {
      final msg = await AccountsService.createAdvance({
        'associateCode': _v(['associateCode', 'loginId', 'associateId']),
        'amount': amt,
        'paymentMode': _mode,
        'paymentDate': AccountsService.apiDate(_payDate),
        'debitBank': _debit ?? '',
        'bankName': _bankName.text.trim().isEmpty ? (_debit ?? '').split(' (').first : _bankName.text.trim(),
        'transactionRef': _txn.text.trim(),
        'transactionDate': AccountsService.apiDate(_txnDate),
        'bankBranch': _branch.text.trim(),
        'description': _desc.text.trim(),
        'remarks': _desc.text.trim(),
      });
      if (!mounted) return;
      BkUi.toast(context, msg);
      setState(() {
        _amount.clear();
        _txn.clear();
        _desc.clear();
      });
    } catch (err) {
      if (mounted) BkUi.toast(context, BkUi.err(err), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _info(String k, String v) => Expanded(
    child: Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(12), border: Border.all(color: BkUi.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(k, style: const TextStyle(fontSize: 10.5, color: BkUi.slate, fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(v.isEmpty ? '—' : v,
            maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: BkUi.ink)),
      ]),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final name = _v(['name', 'fullName', 'associateName']);
    return AcUi.page(
      context,
      title: 'Advance Payment',
      icon: Icons.account_balance_wallet_rounded,
      children: [
        BkUi.hero(Icons.account_balance_wallet_rounded, 'Advance Payment Processing', 'Give an advance to an associate against commission'),
        AcUi.filterCard('Member Lookup', Icons.person_search_rounded, [
          AcUi.text(_id, 'Member Login ID *', 'Enter ID (e.g. DIR-533864)', Icons.badge_outlined, upper: true, onSubmit: _find),
          const SizedBox(height: 12),
          BkUi.primaryButton('Find Member', Icons.search_rounded, _finding, _finding ? null : _find),
          if (_m != null) ...[
            const SizedBox(height: 14),
            Row(children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: BkUi.gold, width: 2), color: BkUi.cream),
                clipBehavior: Clip.antiAlias,
                child: _photo.isEmpty
                    ? const Icon(Icons.person_rounded, color: BkUi.maroon, size: 32)
                    : Image.network(_photo,
                    fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.person_rounded, color: BkUi.maroon, size: 32)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name.isEmpty ? '—' : name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: BkUi.ink)),
                  Text(_v(['associateCode', 'loginId']), style: const TextStyle(color: BkUi.maroon, fontWeight: FontWeight.w800)),
                ]),
              ),
              BkUi.pill('Verified Member', BkUi.green, icon: Icons.verified_rounded),
            ]),
          ],
        ]),
        if (_m != null)
          BkUi.section(
              Icons.info_outline_rounded,
              'Quick Information Summary',
              [
                const SizedBox(height: 4),
                const Text('Contact Details', style: TextStyle(fontWeight: FontWeight.w900, color: BkUi.maroon)),
                Row(children: [
                  _info('Email Address', _v(['email', 'emailId'])),
                  const SizedBox(width: 8),
                  _info('Mobile Number', _v(['mobile', 'mobileNo', 'phone']))
                ]),
                Row(children: [
                  _info('Residential Address', _v(['address', 'residentialAddress']))
                ]),
                const SizedBox(height: 10),
                const Text('Banking Information', style: TextStyle(fontWeight: FontWeight.w900, color: BkUi.maroon)),
                Row(children: [
                  _info('Account Number', _v(['accountNumber', 'accountNo'])),
                  const SizedBox(width: 8),
                  _info('Bank Name', _v(['bankName']))
                ]),
                Row(children: [
                  _info('IFSC Code', _v(['ifscCode', 'ifsc']))
                ]),
                const SizedBox(height: 10),
                const Text('KYC Documents', style: TextStyle(fontWeight: FontWeight.w900, color: BkUi.maroon)),
                Row(children: [
                  _info('Aadhar Number', _v(['aadharNumber', 'aadhaarNumber', 'aadharNo', 'aadhar'])),
                  const SizedBox(width: 8),
                  _info('PAN Number', _v(['panNumber', 'panNo', 'pan']))
                ]),
              ],
              color: const Color(0xFF8A5A14)),
        BkUi.section(Icons.payments_rounded, 'Payment Details Entry', [
          BkUi.two(
            AcUi.text(_amount, 'Amount (₹) *', '0.00', Icons.currency_rupee_rounded, number: true),
            BkUi.drop('Payment Mode *', Icons.account_balance_rounded, _mode, BkUi.paymentModes, (v) => setState(() => _mode = v)),
          ),
          BkUi.two(
            AcUi.date(context, 'Payment Date *', _payDate, (d) => setState(() => _payDate = d ?? _payDate), clearable: false),
            BkUi.drop('Debit To Bank', Icons.account_balance_wallet_rounded, _debit, [for (final b in _banks) _bankLabel(b)],
                    (v) => setState(() => _debit = v)),
          ),
          const SizedBox(height: 6),
          const Text('Bank Transaction Info', style: TextStyle(fontWeight: FontWeight.w900, color: BkUi.maroon)),
          BkUi.two(AcUi.text(_bankName, 'Bank Name', 'Enter Bank Name', Icons.account_balance_outlined),
              AcUi.text(_txn, 'Transaction / Cheque No', 'Enter Number', Icons.tag_rounded)),
          BkUi.two(AcUi.date(context, 'Transaction Date', _txnDate, (d) => setState(() => _txnDate = d ?? _txnDate), clearable: false),
              AcUi.text(_branch, 'Bank Branch', 'Enter Branch', Icons.location_city_rounded)),
          AcUi.text(_desc, 'Description / Narration', 'Enter payment description…', Icons.notes_rounded, lines: 2),
        ]),
        const SizedBox(height: 16),
        BkUi.primaryButton('Submit Advance Payment', Icons.check_circle_rounded, _saving, _saving ? null : _submit, color: BkUi.green),
      ],
    );
  }
}
