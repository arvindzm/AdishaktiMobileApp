import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../admin_associate_models/associate_model.dart';
import '../../admin_associate_services/associate_service.dart';
import '../../admin_customer_models/customer_model.dart';
import '../../admin_customer_services/customer_service.dart';
import '../../admin_masters_models/masters_model.dart';
import '../../admin_masters_services/masters_service.dart';
import '../../admin_plot_models/booking_model.dart';
import '../../admin_plot_services/booking_service.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

// ════════════════════════════════════════════════════════════════════
//  SHARED PREMIUM UI KIT for all Booking screens
//  (Booking, Booking List, Pay Plot Amount, Pay EMI, Cancel Plot, Cancel List)
// ════════════════════════════════════════════════════════════════════
class BkUi {
  static const maroon = Color(0xFF6B0F1A);
  static const deep = Color(0xFF3A0A10);
  static const gold = Color(0xFFC9A24A);
  static const goldDark = Color(0xFF9C7A2E);
  static const goldLight = Color(0xFFF3E3B5);
  static const cream = Color(0xFFFAF6F0);
  static const ink = Color(0xFF2B1D1F);
  static const slate = Color(0xFF7D6E6A);
  static const line = Color(0xFFECE3D8);
  static const green = Color(0xFF2F7D52);
  static const red = Color(0xFFB4232C);
  static const blue = Color(0xFF3F5E78);

  static const paymentModes = ['Cash', 'DD', 'Card Swap', 'RTGS', 'Cheque', 'NEFT', 'UPI', 'IMPS'];

  /// ₹ 12,34,567
  static String rs(double v) {
    final neg = v < 0;
    final s = v.abs().round().toString();
    String out;
    if (s.length <= 3) {
      out = s;
    } else {
      final last3 = s.substring(s.length - 3);
      var rest = s.substring(0, s.length - 3);
      final parts = <String>[];
      while (rest.length > 2) {
        parts.insert(0, rest.substring(rest.length - 2));
        rest = rest.substring(0, rest.length - 2);
      }
      if (rest.isNotEmpty) parts.insert(0, rest);
      out = '${parts.join(',')},$last3';
    }
    return '${neg ? '-' : ''}₹ $out';
  }

  static String uiDate(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  static String err(Object e) => e.toString().replaceFirst('Exception: ', '');

  static void toast(BuildContext context, String msg, {bool error = false}) {
    // Inside a bottom sheet / dialog a SnackBar is hidden behind it, so show errors in a small dialog there.
    if (error && ModalRoute.of(context) is PopupRoute) {
      showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          icon: const Icon(Icons.error_outline_rounded, color: Color(0xFFB4232C)),
          content: SelectableText(msg, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
        ),
      );
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: error ? red : const Color(0xFF2F7D52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
  }

  static Color statusColor(String s) {
    final l = s.toLowerCase();
    if (l.contains('cancel')) return red;
    if (l.contains('regist') || l.contains('complete') || l.contains('paid')) return green;
    if (l.contains('hold') || l.contains('pending') || l.contains('due')) return goldDark;
    return blue;
  }

  static BoxDecoration card() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: gold.withValues(alpha: 0.22)),
    boxShadow: [BoxShadow(color: deep.withValues(alpha: 0.05), blurRadius: 14, offset: const Offset(0, 4))],
  );

  static Widget hero(IconData icon, String title, String subtitle, {Widget? trailing}) => Container(
    padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [deep, maroon, Color(0xFF8B1A2B)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: gold.withValues(alpha: 0.45)),
      boxShadow: [BoxShadow(color: deep.withValues(alpha: 0.25), blurRadius: 16, offset: const Offset(0, 6))],
    ),
    child: Row(children: [
      Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(colors: [Color(0xFFF7EBC8), gold, goldDark]),
          border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 1.5),
        ),
        child: Icon(icon, color: deep, size: 22),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(color: Colors.white, fontSize: 17.5, fontWeight: FontWeight.w900)),
          const SizedBox(height: 3),
          Text(subtitle, style: TextStyle(color: Colors.white.withValues(alpha: 0.78), fontSize: 11.5, fontWeight: FontWeight.w600, height: 1.3)),
        ]),
      ),
      if (trailing != null) trailing,
    ]),
  );

  static Widget section(IconData icon, String title, List<Widget> children, {Color? color}) => Container(
    margin: const EdgeInsets.only(top: 14),
    decoration: card(),
    clipBehavior: Clip.antiAlias,
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [Color(0xFF8B1A2B), maroon, deep], begin: Alignment.topLeft, end: Alignment.bottomRight),
        ),
        child: Row(children: [
          Icon(icon, size: 18, color: gold),
          const SizedBox(width: 8),
          Expanded(
              child: Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w900))),
        ]),
      ),
      Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 14), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children)),
    ]),
  );

  static InputDecoration deco(String hint, IconData? icon, {Widget? suffix}) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: Color(0xFFB8ABA5), fontSize: 13.5, fontWeight: FontWeight.w500),
    prefixIcon: icon == null ? null : Icon(icon, color: maroon, size: 20),
    suffixIcon: suffix,
    filled: true,
    fillColor: const Color(0xFFFAF6F0),
    isDense: true,
    counterText: '',
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: line)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: line)),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: maroon, width: 1.4)),
  );

  static Widget label(String text) => Padding(
    padding: const EdgeInsets.only(top: 10, bottom: 6),
    child: Text(text, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF2B1D1F))),
  );

  static Widget field(TextEditingController c, String lbl, String hint, IconData icon,
      {bool number = false, int? max, int lines = 1, ValueChanged<String>? onChanged, VoidCallback? onTap}) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        label(lbl),
        TextField(
          controller: c,
          readOnly: onTap != null,
          onTap: onTap,
          maxLength: max,
          maxLines: lines,
          onChanged: onChanged,
          keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : null,
          inputFormatters: number ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))] : null,
          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: ink),
          decoration:
          onTap != null ? deco(hint, null, suffix: const Icon(Icons.calendar_month_rounded, color: goldDark, size: 20)) : deco(hint, icon),
        ),
      ]);

  /// Tappable "select" box (opens a picker)
  static Widget selector(String lbl, IconData icon, String? value, String hint, VoidCallback onTap, {String? sub}) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        label(lbl),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: value == null ? const Color(0xFFFAF6F0) : const Color(0xFFFBEFEF),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: value == null ? line : maroon.withValues(alpha: 0.35)),
            ),
            child: Row(children: [
              Icon(icon, color: maroon, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(value ?? hint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: value == null ? FontWeight.w500 : FontWeight.w800,
                        color: value == null ? const Color(0xFFB8ABA5) : ink,
                      )),
                  if (sub != null && sub.isNotEmpty)
                    Text(sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11.5, color: slate, fontWeight: FontWeight.w600)),
                ]),
              ),
              const Icon(Icons.unfold_more_rounded, color: slate, size: 20),
            ]),
          ),
        ),
      ]);

  static Widget drop(String lbl, IconData icon, String? value, List<String> items, ValueChanged<String?> onChanged) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        label(lbl),
        DropdownButtonFormField<String>(
          key: ValueKey('$lbl-$value-${items.length}'),
          initialValue: items.contains(value) ? value : null,
          isExpanded: true,
          borderRadius: BorderRadius.circular(14),
          dropdownColor: Colors.white,
          hint:
          Text(lbl.contains('Payment Mode') ? 'Select Payment Mode' : 'Select', style: const TextStyle(color: Color(0xFFB8ABA5), fontSize: 13.5)),
          decoration: deco(lbl.contains('Payment Mode') ? 'Select Payment Mode' : 'Select', icon),
          items: [
            for (final i in items)
              DropdownMenuItem(
                  value: i,
                  child: Text(i, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: ink))),
          ],
          onChanged: onChanged,
        ),
      ]);

  static Widget two(Widget a, Widget b) =>
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: a), const SizedBox(width: 10), Expanded(child: b)]);

  static Widget pill(String text, Color color, {IconData? icon}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      if (icon != null) ...[Icon(icon, size: 11, color: color), const SizedBox(width: 3)],
      Text(text, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: color)),
    ]),
  );

  static Widget primaryButton(String text, IconData icon, bool busy, VoidCallback? onTap, {Color? color}) => SizedBox(
    height: 52,
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
            colors: onTap == null
                ? const [Color(0xFFB9A7A9), Color(0xFF9C8B8D)]
                : (color == null ? const [maroon, deep] : [color, Color.lerp(color, Colors.black, 0.3)!])),
        borderRadius: BorderRadius.circular(16),
        boxShadow:
        onTap == null ? null : [BoxShadow(color: (color ?? maroon).withValues(alpha: 0.35), blurRadius: 14, offset: const Offset(0, 6))],
      ),
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        onPressed: busy ? null : onTap,
        icon: busy
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : Icon(icon, size: 20, color: goldLight),
        label: Text(busy ? 'Please wait...' : text, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5, color: Colors.white)),
      ),
    ),
  );

  static Widget empty(IconData icon, String text) => Container(
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.all(30),
    decoration: card(),
    child: Column(children: [
      Icon(icon, size: 46, color: slate.withValues(alpha: 0.5)),
      const SizedBox(height: 8),
      Text(text, textAlign: TextAlign.center, style: const TextStyle(color: slate, fontWeight: FontWeight.w800)),
    ]),
  );

  static Widget kv(String k, String v, {Color? color, bool bold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(children: [
      Text(k, style: const TextStyle(color: slate, fontWeight: FontWeight.w700, fontSize: 12.5)),
      const SizedBox(width: 10),
      Expanded(
        child: Text(v,
            textAlign: TextAlign.right,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: color ?? ink, fontWeight: bold ? FontWeight.w900 : FontWeight.w800, fontSize: bold ? 15 : 13)),
      ),
    ]),
  );

  /// Summary of one booking (used on Pay / EMI / Cancel screens)
  static Widget bookingSummary(BookingApiRecord b) => Container(
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.all(14),
    decoration: card(),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [maroon, deep]), borderRadius: BorderRadius.circular(12)),
          child: const Icon(Icons.home_work_rounded, color: goldLight, size: 21),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${b.plotNumber.isEmpty ? 'Plot' : 'Plot ${b.plotNumber}'} • ${b.siteName}',
                maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5, color: ink)),
            Text('${b.bookingNumber} • ${b.customerName}',
                maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: slate, fontWeight: FontWeight.w700)),
          ]),
        ),
        pill(b.status, statusColor(b.status)),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        _amountBox('Total', b.totalAmount, ink),
        const SizedBox(width: 8),
        _amountBox('Paid', b.paidAmount, green),
        const SizedBox(width: 8),
        _amountBox('Balance', b.balanceAmount, red),
      ]),
    ]),
  );

  static Widget _amountBox(String k, double v, Color c) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(12)),
      child: Column(children: [
        Text(k, style: const TextStyle(fontSize: 10.5, color: slate, fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        FittedBox(child: Text(rs(v), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: c))),
      ]),
    ),
  );

  /// Generic searchable bottom-sheet picker
  static Future<T?> pick<T>(
      BuildContext context, {
        required String title,
        required Future<List<T>> Function() load,
        required String Function(T) titleOf,
        required String Function(T) subOf,
        String Function(T)? trailingOf,
        IconData icon = Icons.person_rounded,
      }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => _PickerSheet<T>(title: title, load: load, titleOf: titleOf, subOf: subOf, trailingOf: trailingOf, icon: icon),
    );
  }

  /// Pick one booking from GET /bookings
  static Future<BookingApiRecord?> pickBooking(BuildContext context, {bool activeOnly = true}) => pick<BookingApiRecord>(
    context,
    title: 'Select Booking',
    icon: Icons.receipt_long_rounded,
    load: () async {
      final all = await BookingService.getBookings();
      return activeOnly ? all.where((b) => !b.isCancelled).toList() : all;
    },
    titleOf: (b) => '${b.bookingNumber}  •  ${b.customerName}',
    subOf: (b) => '${b.siteName}${b.plotNumber.isEmpty ? '' : '  •  Plot ${b.plotNumber}'}',
    trailingOf: (b) => rs(b.balanceAmount),
  );

  /// Payment receipt (shown after a payment, and in Print Receipt)
  static Future<void> showReceipt(
      BuildContext context, {
        required String receiptNo,
        required String bookingNo,
        required String customerName,
        required String customerId,
        required String siteName,
        required String plotNumber,
        required double amount,
        required String date,
        required String mode,
        String reference = '',
        String note = '',
        double? total,
        double? paid,
      }) {
    Widget row(String k, String v, {bool bold = false}) => v.trim().isEmpty
        ? const SizedBox.shrink()
        : Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 108, child: Text(k, style: const TextStyle(color: slate, fontWeight: FontWeight.w700, fontSize: 12.5))),
        Expanded(child: Text(v, style: TextStyle(color: ink, fontWeight: bold ? FontWeight.w900 : FontWeight.w800, fontSize: bold ? 15 : 13))),
      ]),
    );
    return showDialog<void>(
      context: context,
      builder: (d) => Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.all(18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [deep, maroon]),
                borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
              ),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: ClipOval(child: Image.asset('assets/images/logo.png', width: 40, height: 40, fit: BoxFit.contain)),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Ādi Shakti', style: TextStyle(color: goldLight, fontSize: 17, fontWeight: FontWeight.w900)),
                    Text('Coloniser & Homebuilders Pvt. Ltd.', style: TextStyle(color: Colors.white70, fontSize: 10.5, fontWeight: FontWeight.w600)),
                  ]),
                ),
                const Text('RECEIPT', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  pill(receiptNo.isEmpty ? 'Receipt' : receiptNo, maroon, icon: Icons.receipt_long_rounded),
                  const Spacer(),
                  Text(date, style: const TextStyle(color: slate, fontWeight: FontWeight.w800)),
                ]),
                const Divider(height: 22),
                row('Booking No', bookingNo),
                row('Customer', '$customerName${customerId.isEmpty ? '' : ' ($customerId)'}'),
                row('Site / Plot', '$siteName  •  Plot $plotNumber'),
                row('Payment Mode', mode),
                row('Reference', reference),
                row('Particulars', note),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      color: const Color(0xFFEEF6F0),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: green.withValues(alpha: 0.3))),
                  child: Row(children: [
                    const Text('Amount Received', style: TextStyle(fontWeight: FontWeight.w800, color: ink)),
                    const Spacer(),
                    Text(rs(amount), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 19, color: green)),
                  ]),
                ),
                if (total != null && paid != null) ...[
                  const SizedBox(height: 8),
                  kv('Total Amount', rs(total)),
                  kv('Total Paid', rs(paid), color: green),
                  kv('Balance', rs((total - paid).clamp(0, double.infinity).toDouble()), color: red),
                ],
                const SizedBox(height: 6),
                const Text('This is a computer generated receipt.', textAlign: TextAlign.center, style: TextStyle(fontSize: 10.5, color: slate)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
              child: Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(
                          text: 'Ādi Shakti – Receipt $receiptNo\nBooking: $bookingNo\nCustomer: $customerName\nPlot: $plotNumber, $siteName\n'
                              'Amount: ${rs(amount)} ($mode) on $date${reference.isEmpty ? '' : '\nRef: $reference'}'));
                      toast(d, 'Receipt copied – paste in WhatsApp / SMS');
                    },
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: const Text('Copy', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: maroon),
                    onPressed: () => Navigator.pop(d),
                    child: const Text('Done', style: TextStyle(fontWeight: FontWeight.w900)),
                  ),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  static Future<DateTime?> date(BuildContext context, DateTime initial) => showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: DateTime(2015),
    lastDate: DateTime(DateTime.now().year + 2),
    builder: (ctx, child) => Theme(data: Theme.of(ctx).copyWith(colorScheme: const ColorScheme.light(primary: maroon)), child: child!),
  );
}

class _PickerSheet<T> extends StatefulWidget {
  const _PickerSheet({required this.title, required this.load, required this.titleOf, required this.subOf, this.trailingOf, required this.icon});
  final String title;
  final Future<List<T>> Function() load;
  final String Function(T) titleOf;
  final String Function(T) subOf;
  final String Function(T)? trailingOf;
  final IconData icon;

  @override
  State<_PickerSheet<T>> createState() => _PickerSheetState<T>();
}

class _PickerSheetState<T> extends State<_PickerSheet<T>> {
  final _q = TextEditingController();
  List<T> _all = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.load().then((v) {
      if (mounted) setState(() => (_all = v, _loading = false));
    }).catchError((Object e) {
      if (mounted) setState(() => (_error = BkUi.err(e), _loading = false));
    });
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _q.text.trim().toLowerCase();
    final list = q.isEmpty ? _all : _all.where((e) => '${widget.titleOf(e)} ${widget.subOf(e)}'.toLowerCase().contains(q)).toList();
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.75,
          child: Column(children: [
            const SizedBox(height: 10),
            Container(width: 42, height: 4, decoration: BoxDecoration(color: BkUi.line, borderRadius: BorderRadius.circular(4))),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
              child: Row(children: [
                Icon(widget.icon, color: BkUi.maroon),
                const SizedBox(width: 8),
                Expanded(child: Text(widget.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: BkUi.ink))),
                if (!_loading) Text('${list.length}', style: const TextStyle(fontWeight: FontWeight.w900, color: BkUi.goldDark)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _q,
                onChanged: (_) => setState(() {}),
                decoration: BkUi.deco('Search...', Icons.search_rounded),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: BkUi.maroon))
                  : _error != null
                  ? Center(
                  child: Padding(
                      padding: const EdgeInsets.all(24),
                      child:
                      Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: BkUi.red, fontWeight: FontWeight.w700))))
                  : list.isEmpty
                  ? const Center(child: Text('Nothing found', style: TextStyle(color: BkUi.slate, fontWeight: FontWeight.w800)))
                  : ListView.separated(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(height: 6),
                itemBuilder: (_, i) {
                  final e = list[i];
                  return Material(
                    color: const Color(0xFFFAF6F0),
                    borderRadius: BorderRadius.circular(14),
                    child: ListTile(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      onTap: () => Navigator.pop(context, e),
                      leading: CircleAvatar(
                        backgroundColor: BkUi.maroon,
                        child: Icon(widget.icon, color: BkUi.goldLight, size: 19),
                      ),
                      title: Text(widget.titleOf(e),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: BkUi.ink)),
                      subtitle: Text(widget.subOf(e),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: BkUi.slate, fontWeight: FontWeight.w600)),
                      trailing: widget.trailingOf == null
                          ? const Icon(Icons.chevron_right_rounded, color: BkUi.slate)
                          : Text(widget.trailingOf!(e),
                          style: const TextStyle(fontWeight: FontWeight.w900, color: BkUi.maroon, fontSize: 12.5)),
                    ),
                  );
                },
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  PLOT BOOKING (create)  –  POST /api/bookings
// ════════════════════════════════════════════════════════════════════

// ═══════════════════════ FIND PLOT / SEARCH & FILTER (same as website) ═══════════════════════

/// Site → Sector → Block dropdowns (from Masters) + Plot Number, with optional
/// Customer ID / Associate ID / From–To date / Booking No / PLC fields.
///
///  * finder mode  (`filterMode: false`) – "Find Plot for …" card, site + plot no required
///  * filter mode  (`filterMode: true`)  – "Search & Filter" card, every field optional
class PlotFinder extends StatefulWidget {
  const PlotFinder({
    super.key,
    required this.title,
    required this.buttonLabel,
    required this.onSubmit,
    this.icon = Icons.search_rounded,
    this.filterMode = false,
    this.showPeople = false,
    this.showDates = false,
    this.showBookingNo = false,
    this.showPlc = false,
    this.requireSector = false,
    this.requireBlock = false,
    this.busy = false,
    this.initiallyOpen = true,
  });

  final String title;
  final String buttonLabel;
  final IconData icon;
  final ValueChanged<PlotFilter> onSubmit;
  final bool filterMode;
  final bool showPeople;
  final bool showDates;
  final bool showBookingNo;
  final bool showPlc;
  final bool requireSector;
  final bool requireBlock;
  final bool busy;
  final bool initiallyOpen;

  // masters are loaded once and shared by every plot screen
  static List<ProjectMaster>? _projects;
  static List<SectorMaster> _sectors = [];
  static List<BlockMaster> _blocks = [];
  static List<PlcMaster> _plcs = [];
  static Future<void>? _loading;

  static Future<void> loadMasters({bool force = false}) {
    if (force) _loading = null;
    return _loading ??= () async {
      final p = await MastersService.fetchProjects();
      _projects = p;
      try {
        _sectors = await MastersService.fetchAllSectors(p);
        _blocks = await MastersService.fetchAllBlocks(p, _sectors);
      } catch (e) {
        debugPrint('[PLOT FINDER] sectors/blocks: $e');
      }
      try {
        _plcs = await MastersService.fetchPlcs();
      } catch (_) {}
    }()
        .catchError((Object e) {
      _loading = null;
      throw e;
    });
  }

  @override
  State<PlotFinder> createState() => _PlotFinderState();
}

class _PlotFinderState extends State<PlotFinder> {
  String? _site;
  String? _sector;
  String? _block;
  String? _plc;
  DateTime? _from;
  DateTime? _to;
  final _plot = TextEditingController();
  final _cust = TextEditingController();
  final _assoc = TextEditingController();
  final _bookingNo = TextEditingController();
  final _fromCtrl = TextEditingController();
  final _toCtrl = TextEditingController();
  bool _loading = true;
  String _error = '';
  late bool _open = widget.initiallyOpen;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool force = false}) async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      await PlotFinder.loadMasters(force: force);
    } catch (e) {
      _error = BkUi.err(e);
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    for (final c in [_plot, _cust, _assoc, _bookingNo, _fromCtrl, _toCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> _uniq(Iterable<String> l) {
    final seen = <String>{};
    return [
      for (final x in l)
        if (x.trim().isNotEmpty && seen.add(x.trim().toLowerCase())) x.trim()
    ]..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  }

  bool _eq(String a, String? b) => b != null && a.trim().toLowerCase() == b.trim().toLowerCase();

  List<String> get _siteNames => _uniq((PlotFinder._projects ?? const []).map((p) => p.name));
  List<String> get _sectorNames => _uniq(PlotFinder._sectors.where((s) => _site == null || _eq(s.projectName, _site)).map((s) => s.name));
  List<String> get _blockNames => _uniq(PlotFinder._blocks
      .where((b) => (_site == null || _eq(b.projectName, _site)) && (_sector == null || _eq(b.sectorName, _sector)))
      .map((b) => b.name));

  void _reset() => setState(() {
    _site = _sector = _block = _plc = null;
    _from = _to = null;
    for (final c in [_plot, _cust, _assoc, _bookingNo, _fromCtrl, _toCtrl]) {
      c.clear();
    }
  });

  void _submit() {
    if (!widget.filterMode) {
      String? e;
      if (_site == null) e = 'Please select Site';
      if (widget.requireSector && _sector == null) e ??= 'Please select Sector';
      if (widget.requireBlock && _block == null) e ??= 'Please select Block';
      if (_plot.text.trim().isEmpty) e ??= 'Please enter Plot Number';
      if (e != null) return BkUi.toast(context, e, error: true);
    }
    FocusScope.of(context).unfocus();
    widget.onSubmit(PlotFilter(
      customerId: _cust.text.trim(),
      associateId: _assoc.text.trim(),
      fromDate: _from,
      toDate: _to,
      bookingNo: _bookingNo.text.trim(),
      site: _site ?? '',
      sector: _sector ?? '',
      block: _block ?? '',
      plotNumber: _plot.text.trim(),
      plc: _plc ?? '',
    ));
  }

  Widget _text(TextEditingController c, String lbl, String hint, IconData icon, {bool upper = false}) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        BkUi.label(lbl),
        TextField(
          controller: c,
          textCapitalization: upper ? TextCapitalization.characters : TextCapitalization.none,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _submit(),
          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: BkUi.ink),
          decoration: BkUi.deco(hint, icon),
        ),
      ]);

  Widget _dateField(TextEditingController c, String lbl, bool from) => BkUi.field(c, lbl, 'dd/mm/yyyy', Icons.event, onTap: () async {
    final d = await BkUi.date(context, (from ? _from : _to) ?? DateTime.now());
    if (d == null) return;
    setState(() {
      if (from) {
        _from = d;
      } else {
        _to = d;
      }
      c.text = BkUi.uiDate(d);
    });
  });

  @override
  Widget build(BuildContext context) {
    final req = widget.filterMode ? '' : ' *';
    final body = <Widget>[
      if (_loading)
        const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Row(children: [
            SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: BkUi.maroon)),
            SizedBox(width: 8),
            Text('Loading sites…', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: BkUi.slate)),
          ]),
        )
      else if (_error.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(children: [
            const Icon(Icons.error_outline_rounded, size: 16, color: BkUi.red),
            const SizedBox(width: 6),
            Expanded(child: Text(_error, maxLines: 2, style: const TextStyle(fontSize: 11.5, color: BkUi.red, fontWeight: FontWeight.w700))),
            TextButton(
                onPressed: () => _load(force: true), child: const Text('Retry', style: TextStyle(color: BkUi.maroon, fontWeight: FontWeight.w900))),
          ]),
        ),
      if (widget.showPeople)
        BkUi.two(_text(_cust, 'Customer ID', 'Search by Customer ID', Icons.person_search_rounded, upper: true),
            _text(_assoc, 'Associate ID', 'Search by Associate ID', Icons.badge_outlined, upper: true)),
      if (widget.showDates) BkUi.two(_dateField(_fromCtrl, 'From Date', true), _dateField(_toCtrl, 'To Date', false)),
      if (widget.showBookingNo) _text(_bookingNo, 'Booking No', 'Booking No', Icons.receipt_long_outlined, upper: true),
      BkUi.two(
        BkUi.drop(
            'Select Site$req',
            Icons.domain_rounded,
            _site,
            _siteNames,
                (v) => setState(() {
              _site = v;
              _sector = null;
              _block = null;
            })),
        BkUi.drop(
            'Select Sector${widget.requireSector ? req : ''}',
            Icons.map_outlined,
            _sector,
            _sectorNames,
                (v) => setState(() {
              _sector = v;
              _block = null;
            })),
      ),
      BkUi.two(
        BkUi.drop('Select Block${widget.requireBlock ? req : ''}', Icons.grid_view_rounded, _block, _blockNames, (v) => setState(() => _block = v)),
        _text(_plot, 'Plot Number$req', 'Enter Plot No', Icons.pin_drop_outlined, upper: true),
      ),
      if (widget.showPlc)
        BkUi.drop('PLC', Icons.star_outline_rounded, _plc, _uniq(PlotFinder._plcs.map((p) => p.name)), (v) => setState(() => _plc = v)),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(child: BkUi.primaryButton(widget.buttonLabel, widget.icon, widget.busy, widget.busy ? null : _submit)),
        if (widget.filterMode) ...[
          const SizedBox(width: 8),
          SizedBox(
            height: 52,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: BkUi.maroon,
                side: BorderSide(color: BkUi.maroon.withValues(alpha: 0.4)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () {
                _reset();
                widget.onSubmit(const PlotFilter());
              },
              icon: const Icon(Icons.restart_alt_rounded, size: 18),
              label: const Text('Reset', style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ),
        ],
      ]),
    ];

    return Container(
      margin: const EdgeInsets.only(top: 14),
      decoration: BkUi.card(),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        InkWell(
          onTap: widget.filterMode ? () => setState(() => _open = !_open) : null,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: const BoxDecoration(gradient: LinearGradient(colors: [BkUi.maroon, BkUi.deep])),
            child: Row(children: [
              Icon(widget.filterMode ? Icons.filter_alt_rounded : widget.icon, size: 19, color: BkUi.gold),
              const SizedBox(width: 8),
              Expanded(
                child: Text(widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900)),
              ),
              if (widget.filterMode) Icon(_open ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded, color: BkUi.goldLight),
            ]),
          ),
        ),
        if (_open)
          Padding(padding: const EdgeInsets.fromLTRB(14, 4, 14, 14), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: body)),
      ]),
    );
  }
}

class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  CustomerRecord? _customer;
  String _associateIdText = '';
  String _associateNameText = '';

  // masters
  List<ProjectMaster> _projects = [];
  List<SectorMaster> _sectors = [];
  List<BlockMaster> _blocks = [];
  List<PlcMaster> _plcs = [];
  List<BankMaster> _banks = [];
  String? _projectId;
  String? _sectorId;
  String? _blockId;
  BookingPlot? _plot;
  final Set<String> _plcSel = {};

  // Plot Master cache – used to auto-fill a typed plot number
  List<BookingPlot> _allPlots = [];
  List<PlotSizeMaster> _sizes = [];
  bool _plotsLoading = false;
  bool _sitesLoading = true;
  String _sitesError = '';

  // pricing
  final _rateCtrl = TextEditingController();
  final _plotNoCtrl = TextEditingController(); // plot number can be typed OR picked
  final _areaCtrl = TextEditingController(); // used when plot is typed by hand
  final _dimCtrl = TextEditingController();
  final _devCtrl = TextEditingController(text: '0');
  final _discountCtrl = TextEditingController(text: '0');

  // payment
  final _payCtrl = TextEditingController();
  final _bookingDateCtrl = TextEditingController(text: BkUi.uiDate(DateTime.now()));
  final _payDateCtrl = TextEditingController(text: BkUi.uiDate(DateTime.now()));
  final _refCtrl = TextEditingController();
  final _remarksCtrl = TextEditingController();
  DateTime _bookingDate = DateTime.now();
  DateTime _payDate = DateTime.now();
  String _paymentMode = ''; // same as website: user must select
  String _plan = 'Full Payment Plan';
  int _emiMonths = 12;
  String? _bankId;
  bool _sms = true;
  bool _saving = false;

  static const _emiOptions = [3, 6, 12, 18, 24, 36, 48, 60];

  @override
  void initState() {
    super.initState();
    _loadMasters();
    _loadPlots();
  }

  Future<void> _loadPlots() async {
    setState(() => _plotsLoading = true);
    try {
      final r = await Future.wait<Object>([
        BookingService.fetchPlots(),
        MastersService.fetchPlotSizes().catchError((_) => <PlotSizeMaster>[]),
      ]);
      if (!mounted) return;
      setState(() {
        _allPlots = r[0] as List<BookingPlot>;
        _sizes = r[1] as List<PlotSizeMaster>;
        if (!_sitesLoading) _sitesFromPlots();
      });
      // re-check what is already typed
      if (_plotNoCtrl.text.trim().isNotEmpty && (_plot == null || _plot!.id.isEmpty)) _typedPlot(_plotNoCtrl.text);
    } catch (e) {
      debugPrint('[BOOKING] plot master load failed: $e');
    } finally {
      if (mounted) setState(() => _plotsLoading = false);
    }
  }

  /// Plots of the selected site (and sector / block when the plot carries them)
  List<BookingPlot> get _sitePlots {
    if (_projectId == null) return const [];
    final site = _siteName.toLowerCase();
    final sec = _sectorName.toLowerCase();
    final blk = _blockName.toLowerCase();
    return _allPlots.where((p) {
      if (!(p.projectId == _projectId || p.siteName.toLowerCase() == site)) return false;
      if (sec.isNotEmpty && p.sectorName.isNotEmpty && p.sectorName.toLowerCase() != sec) return false;
      if (blk.isNotEmpty && p.blockName.isNotEmpty && p.blockName.toLowerCase() != blk) return false;
      return true;
    }).toList();
  }

  /// Dimension from the plot, else from Plot Size Master (matching area)
  String _dimensionOf(BookingPlot p) {
    if (p.sizeLabel.trim().isNotEmpty) return p.sizeLabel;
    for (final z in _sizes) {
      if (p.area > 0 && (z.areaSqFt - p.area).abs() < 0.5) {
        return '${z.widthFt.toStringAsFixed(0)} x ${z.heightFt.toStringAsFixed(0)}';
      }
    }
    return '';
  }

  /// Fill size, dimension, rate and PLCs from a Plot Master record
  void _applyPlot(BookingPlot p, {bool setText = true}) {
    _plot = p;
    if (setText) _plotNoCtrl.text = p.plotNumber;
    final rate = p.rate > 0 ? p.rate : (p.area > 0 && p.totalCost > 0 ? (p.totalCost - p.plcAmount) / p.area : 0);
    _rateCtrl.text = rate > 0 ? rate.toStringAsFixed(0) : '';
    _areaCtrl.text = p.area > 0 ? p.area.toStringAsFixed(0) : '';
    _dimCtrl.text = _dimensionOf(p);
    _plcSel
      ..clear()
      ..addAll(_plcs.where((x) => p.plcNames.toLowerCase().split(',').map((e) => e.trim()).contains(x.name.toLowerCase())).map((x) => x.id));
  }

  /// Unique, non-empty site names (duplicate names break the dropdown)
  static List<ProjectMaster> _uniqueSites(List<ProjectMaster> l) {
    final seen = <String>{};
    return [
      for (final p in l)
        if (p.name.trim().isNotEmpty && seen.add(p.name.trim().toLowerCase())) p
    ];
  }

  /// If Site master gave nothing, build the site list from Plot Master
  void _sitesFromPlots() {
    if (_projects.isNotEmpty || _allPlots.isEmpty) return;
    final seen = <String>{};
    final l = <ProjectMaster>[
      for (final p in _allPlots)
        if (p.siteName.trim().isNotEmpty && seen.add(p.siteName.trim().toLowerCase()))
          ProjectMaster(id: p.projectId.isNotEmpty ? p.projectId : p.siteName.trim(), name: p.siteName.trim(), address: '')
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    if (l.isNotEmpty) {
      _projects = l;
      _sitesError = '';
    }
  }

  Future<void> _loadMasters() async {
    setState(() {
      _sitesLoading = true;
      _sitesError = '';
    });
    try {
      List<ProjectMaster> projects;
      try {
        projects = _uniqueSites(await MastersService.fetchProjects());
      } catch (e) {
        debugPrint('[BOOKING] sites load failed: $e');
        projects = [];
        _sitesError = BkUi.err(e);
      }
      if (!mounted) return;
      setState(() {
        _projects = projects;
        _sitesLoading = false;
        _sitesFromPlots();
        if (_projects.isEmpty && _sitesError.isEmpty) _sitesError = 'No site found in Site Master';
      });
      final r = await Future.wait<Object>([
        MastersService.fetchAllSectors(projects).catchError((_) => <SectorMaster>[]),
        MastersService.fetchPlcs().catchError((_) => <PlcMaster>[]),
        MastersService.fetchBanks().catchError((_) => <BankMaster>[]),
      ]);
      final sectors = r[0] as List<SectorMaster>;
      final blocks = await MastersService.fetchAllBlocks(projects, sectors).catchError((_) => <BlockMaster>[]);
      if (!mounted) return;
      setState(() {
        _sectors = sectors;
        _blocks = blocks;
        _plcs = r[1] as List<PlcMaster>;
        _banks = r[2] as List<BankMaster>;
      });
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
    } finally {
      if (mounted) setState(() => _sitesLoading = false);
    }
  }

  @override
  void dispose() {
    for (final c in [
      _rateCtrl,
      _plotNoCtrl,
      _areaCtrl,
      _dimCtrl,
      _devCtrl,
      _discountCtrl,
      _payCtrl,
      _bookingDateCtrl,
      _payDateCtrl,
      _refCtrl,
      _remarksCtrl
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  double _n(TextEditingController c) => double.tryParse(c.text.trim()) ?? 0;

  // ── calculations (same as website: Basic + Dev + PLC − Discount) ──
  bool get _manualPlot => _plot != null && _plot!.id.isEmpty;
  double get _area => _manualPlot ? _n(_areaCtrl) : (_plot?.area ?? 0);
  double get _rate => _n(_rateCtrl);
  double get _basic => _area > 0 ? _area * _rate : (_plot?.totalCost ?? 0);
  double get _plcPercent => _plcs.where((p) => _plcSel.contains(p.id)).fold(0.0, (a, p) => a + p.chargePercent);
  double get _plcAmount => _basic * _plcPercent / 100;
  double get _net => (_basic + _n(_devCtrl) + _plcAmount - _n(_discountCtrl)).clamp(0, double.infinity).toDouble();
  double get _balance => (_net - _n(_payCtrl)).clamp(0, double.infinity).toDouble();
  double get _emi => _plan != 'Full Payment Plan' && _emiMonths > 0 ? _balance / _emiMonths : 0;

  String _nameOf<T>(List<T> list, String? id, String Function(T) idOf, String Function(T) nameOf) {
    for (final x in list) {
      if (idOf(x) == id) return nameOf(x);
    }
    return '';
  }

  String get _siteName => _nameOf<ProjectMaster>(_projects, _projectId, (x) => x.id, (x) => x.name);
  String get _sectorName => _nameOf<SectorMaster>(_sectors, _sectorId, (x) => x.id, (x) => x.name);
  String get _blockName => _nameOf<BlockMaster>(_blocks, _blockId, (x) => x.id, (x) => x.name);

  List<SectorMaster> get _siteSectors =>
      _sectors.where((x) => x.projectId == _projectId || (x.projectName.isNotEmpty && x.projectName == _siteName)).toList();
  List<BlockMaster> get _sectorBlocks =>
      _blocks.where((x) => x.sectorId == _sectorId || (x.sectorName.isNotEmpty && x.sectorName == _sectorName)).toList();

  Future<void> _pickCustomer() async {
    final c = await BkUi.pick<CustomerRecord>(
      context,
      title: 'Select Customer',
      load: () => CustomerService.fetchCustomers(),
      titleOf: (c) => c.fullName,
      subOf: (c) => '${c.customerId}  •  ${c.mobile}',
    );
    if (c == null) return;
    setState(() {
      _customer = c;
      if (c.associateId.isNotEmpty) {
        _associateIdText = c.associateId;
        _associateNameText = c.associateName;
      }
    });
  }

  Future<void> _pickAssociate() async {
    final a = await BkUi.pick<AssociateRecord>(
      context,
      title: 'Select Associate',
      icon: Icons.badge_rounded,
      load: () async {
        final r = await Future.wait([AssociateService.fetchLevelAssociates(), AssociateService.fetchDirectAssociates()]);
        final seen = <String>{};
        return [
          for (final a in [...r[0], ...r[1]])
            if (seen.add(a.loginId)) a
        ];
      },
      titleOf: (a) => a.fullName,
      subOf: (a) => '${a.loginId}  •  ${a.designation}',
    );
    if (a == null) return;
    setState(() {
      _associateIdText = a.loginId;
      _associateNameText = a.fullName;
    });
  }

  Future<void> _pickPlot() async {
    if (_projectId == null) return BkUi.toast(context, 'Please select Site first', error: true);
    final site = _siteName.toLowerCase();
    final sec = _sectorName.toLowerCase();
    final blk = _blockName.toLowerCase();
    final p = await BkUi.pick<BookingPlot>(
      context,
      title: 'Select Available Plot',
      icon: Icons.home_work_rounded,
      load: () async {
        final all = await BookingService.fetchPlots();
        _allPlots = all;
        return all.where((p) {
          if (!p.isAvailable) return false;
          if (!(p.projectId == _projectId || p.siteName.toLowerCase() == site)) return false;
          // filter by sector / block only when the plot carries them
          if (sec.isNotEmpty && p.sectorName.isNotEmpty && p.sectorName.toLowerCase() != sec) return false;
          if (blk.isNotEmpty && p.blockName.isNotEmpty && p.blockName.toLowerCase() != blk) return false;
          return true;
        }).toList()
          ..sort((a, b) => a.plotNumber.compareTo(b.plotNumber));
      },
      titleOf: (p) => 'Plot ${p.plotNumber}',
      subOf: (p) => [p.sizeLabel, p.sectorName, p.blockName].where((x) => x.isNotEmpty).join('  •  '),
      trailingOf: (p) => BkUi.rs(p.totalCost),
    );
    if (p == null) return;
    setState(() => _applyPlot(p));
  }

  /// Plot number typed by hand → auto-fill from Plot Master when it matches
  void _typedPlot(String v) {
    final t = v.trim();
    setState(() {
      if (t.isEmpty) {
        _plot = null;
        return;
      }
      final match = _sitePlots.where((p) => p.plotNumber.trim().toLowerCase() == t.toLowerCase());
      if (match.isNotEmpty) {
        if (_plot?.id != match.first.id) _applyPlot(match.first, setText: false);
        return;
      }
      if (_plot == null || _plot!.id.isNotEmpty || _plot!.plotNumber != t) {
        if (_plot != null && _plot!.id.isNotEmpty) {
          // was a master plot, now edited → clear the auto-filled values
          _rateCtrl.clear();
          _areaCtrl.clear();
          _dimCtrl.clear();
          _plcSel.clear();
        }
        _plot = BookingPlot(
          id: '',
          projectId: _projectId ?? '',
          siteName: _siteName,
          sectorName: _sectorName,
          blockName: _blockName,
          plotNumber: t,
          sizeLabel: _dimCtrl.text.trim(),
          area: 0,
          rate: 0,
          plcAmount: 0,
          totalCost: 0,
          plcNames: '',
          status: 'Available',
        );
      }
    });
  }

  /// Up to 8 plots of the site whose number contains the typed text
  List<BookingPlot> get _suggestions {
    final t = _plotNoCtrl.text.trim().toLowerCase();
    if (t.isEmpty || (_plot != null && _plot!.id.isNotEmpty)) return const [];
    final l = _sitePlots.where((p) => p.plotNumber.toLowerCase().contains(t)).toList()
      ..sort((a, b) => (b.isAvailable ? 1 : 0).compareTo(a.isAvailable ? 1 : 0));
    return l.take(8).toList();
  }

  Future<void> _submit() async {
    String? e;
    if (_customer == null) e = 'Please select a Customer';
    if (_associateIdText.isEmpty) e ??= 'Please select an Associate';
    if (_projectId == null) e ??= 'Please select Site';
    if (_plot == null || _plotNoCtrl.text.trim().isEmpty) e ??= 'Please enter / select Plot Number';
    if (_manualPlot && _area <= 0) e ??= 'Please enter Plot Size (sq.ft)';
    if (_rate <= 0 && _area > 0) e ??= 'Please enter Plot Rate';
    if (_n(_payCtrl) <= 0) e ??= 'Please enter Pay Amount';
    if (_paymentMode.isEmpty) e ??= 'Please select Payment Mode';
    if (_n(_payCtrl) > _net) e ??= 'Pay amount cannot be more than Net Plot Amount';
    if (_plan != 'Full Payment Plan' && _emiMonths <= 0) e ??= 'Please select No of EMI';
    if (e != null) return BkUi.toast(context, e, error: true);

    if (_plot!.id.isNotEmpty && !_plot!.isAvailable) {
      return BkUi.toast(context, 'Plot ${_plot!.plotNumber} is ${_plot!.status} – not available', error: true);
    }
    final c = _customer!;
    var p = _plot!;
    // The backend needs the real plotId → a typed plot number must exist in Plot Master
    if (p.id.isEmpty) {
      setState(() => _saving = true);
      try {
        final all = await BookingService.fetchPlots();
        final want = _plotNoCtrl.text.trim().toLowerCase();
        final site = _siteName.toLowerCase();
        final match = all.where((x) => x.plotNumber.toLowerCase() == want && (x.projectId == _projectId || x.siteName.toLowerCase() == site));
        if (match.isEmpty) {
          if (mounted) BkUi.toast(context, 'Plot "${_plotNoCtrl.text.trim()}" not found in Plot Master for $_siteName', error: true);
          return;
        }
        if (!match.first.isAvailable) {
          if (mounted) BkUi.toast(context, 'Plot ${match.first.plotNumber} is ${match.first.status} – not available', error: true);
          return;
        }
        p = match.first;
      } catch (err) {
        if (mounted) BkUi.toast(context, BkUi.err(err), error: true);
        return;
      } finally {
        if (mounted) setState(() => _saving = false);
      }
    }
    final selPlcs = _plcs.where((x) => _plcSel.contains(x.id)).toList();
    final bank = _banks.where((b) => b.id == _bankId).toList();
    final emiOn = _plan != 'Full Payment Plan';
    // POST /bookings  (new Plot Booking API)
    final area = _manualPlot ? _area : p.area;
    final basic = (area * _rate).roundToDouble();
    final data = <String, dynamic>{
      'customerCode': c.customerId.isNotEmpty ? c.customerId : c.id,
      'customerName': c.fullName,
      'associateCode': _associateIdText,
      'associateName': _associateNameText,
      'siteName': _siteName,
      'sectorName': _sectorName.isNotEmpty ? _sectorName : p.sectorName,
      'blockName': _blockName.isNotEmpty ? _blockName : p.blockName,
      'plotNumber': p.plotNumber,
      'plotId': p.id,
      'plotSize': _manualPlot
          ? '${_dimCtrl.text.trim()} = ${_area.toStringAsFixed(0)} Sq/Ft'
          : bkStr(p.raw, ['plotSize']).isNotEmpty
          ? bkStr(p.raw, ['plotSize'])
          : p.sizeLabel,
      'areaSqFt': area,
      'plotRate': _rate,
      'basicAmount': basic,
      'developmentCharge': _n(_devCtrl),
      'discount': _n(_discountCtrl),
      'applicablePlcs': [for (final x in selPlcs) x.name],
      'totalPlcAmount': _plcAmount.roundToDouble(),
      'netAmount': _net.roundToDouble(),
      'bookingAmount': _n(_payCtrl),
      'totalPaid': _n(_payCtrl),
      'bookingDate': BookingService.apiDate(_bookingDate),
      'paymentDate': BookingService.apiDate(_payDate),
      'paymentMode': _paymentMode,
      'paymentPlan': emiOn ? 'EMI' : _plan,
      'noOfEmi': emiOn ? _emiMonths : 0,
      'bankId': bank.isEmpty ? '' : bank.first.id,
      'bankName': bank.isEmpty ? '' : bank.first.bankName,
      'transactionRef': _refCtrl.text.trim(),
      'remarks': _remarksCtrl.text.trim(),
    };

    setState(() => _saving = true);
    try {
      final (msg, created) = await BookingService.createBooking(data);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (d) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(shape: BoxShape.circle, color: BkUi.green.withValues(alpha: 0.12)),
              child: const Icon(Icons.verified_rounded, color: BkUi.green, size: 34),
            ),
            const SizedBox(height: 12),
            const Text('Plot Booked!', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: BkUi.ink)),
            const SizedBox(height: 6),
            Text(msg, textAlign: TextAlign.center, style: const TextStyle(color: BkUi.slate, fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            if (created != null && created.bookingNumber.isNotEmpty) BkUi.pill('Booking No: ${created.bookingNumber}', BkUi.maroon),
            const SizedBox(height: 6),
            Text('Plot ${p.plotNumber} • ${c.fullName}', style: const TextStyle(fontWeight: FontWeight.w800, color: BkUi.ink)),
          ]),
          actions: [
            FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: BkUi.maroon,
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              onPressed: () => Navigator.pop(d),
              child: const Text('View Booking List', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      );
      if (mounted) context.go('/admin/plot/booking-list');
    } catch (err) {
      if (mounted) BkUi.toast(context, BkUi.err(err), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _readOnly(String label, String value, IconData icon) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    BkUi.label(label),
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(color: const Color(0xFFF6F0E8), borderRadius: BorderRadius.circular(14), border: Border.all(color: BkUi.line)),
      child: Row(children: [
        Icon(icon, size: 18, color: BkUi.slate),
        const SizedBox(width: 8),
        Expanded(
          child: Text(value.isEmpty ? '—' : value,
              maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, color: BkUi.ink, fontSize: 14)),
        ),
      ]),
    ),
  ]);

  @override
  Widget build(BuildContext context) {
    final p = _plot;
    final sectors = _siteSectors;
    final blocks = _sectorBlocks;
    return Scaffold(
      backgroundColor: BkUi.cream,
      drawer: const AdminDrawer(),
      appBar: const AdminPremiumAppBar(title: 'Plot Booking', icon: Icons.book_online_rounded),
      bottomNavigationBar: const AdminBottomNavBar(currentIndex: 1),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
        children: [
          BkUi.hero(Icons.book_online_rounded, 'Plot Booking', 'Live DB sync • Customer, plot, PLC & payment',
              trailing: IconButton(
                tooltip: 'Booking List',
                onPressed: () => context.go('/admin/plot/booking-list'),
                icon: const Icon(Icons.format_list_bulleted_rounded, color: BkUi.gold),
              )),

          // 1. Customer & Associate
          BkUi.section(Icons.people_alt_rounded, 'Customer & Associate Information', [
            BkUi.selector('Customer *', Icons.person_search_rounded, _customer?.fullName, 'Select customer', _pickCustomer,
                sub: _customer == null ? null : 'ID: ${_customer!.customerId}  •  ${_customer!.mobile}'),
            BkUi.selector(
                'Associate *', Icons.badge_outlined, _associateNameText.isEmpty ? null : _associateNameText, 'Select associate', _pickAssociate,
                sub: _associateIdText.isEmpty ? null : 'ID: $_associateIdText'),
          ]),

          // 2. Site & Plot Selection
          BkUi.section(
              Icons.location_city_rounded,
              'Site & Plot Selection',
              [
                BkUi.drop('Select Site *', Icons.domain_rounded, _projectId == null ? null : _siteName, [for (final x in _projects) x.name], (v) {
                  if (v == null) return;
                  setState(() {
                    _projectId = _projects.firstWhere((x) => x.name == v).id;
                    _sectorId = null;
                    _blockId = null;
                    _plot = null;
                    _plotNoCtrl.clear();
                    _rateCtrl.clear();
                    _areaCtrl.clear();
                    _dimCtrl.clear();
                    _plcSel.clear();
                  });
                }),
                if (_sitesLoading)
                  const Padding(
                    padding: EdgeInsets.only(top: 6, left: 4),
                    child: Row(children: [
                      SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2, color: BkUi.maroon)),
                      SizedBox(width: 8),
                      Text('Loading sites…', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: BkUi.slate)),
                    ]),
                  )
                else if (_projects.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6, left: 4),
                    child: Row(children: [
                      const Icon(Icons.error_outline_rounded, size: 15, color: BkUi.red),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(_sitesError.isEmpty ? 'Sites not loaded' : _sitesError,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: BkUi.red)),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          _loadMasters();
                          _loadPlots();
                        },
                        icon: const Icon(Icons.refresh_rounded, size: 16, color: BkUi.maroon),
                        label: const Text('Retry', style: TextStyle(color: BkUi.maroon, fontWeight: FontWeight.w900)),
                      ),
                    ]),
                  ),
                BkUi.two(
                  BkUi.drop('Select Sector', Icons.map_outlined, _sectorId == null ? null : _sectorName, [for (final x in sectors) x.name], (v) {
                    setState(() {
                      _sectorId = sectors.firstWhere((x) => x.name == v).id;
                      _blockId = null;
                      _plot = null;
                      _plotNoCtrl.clear();
                    });
                  }),
                  BkUi.drop('Select Block', Icons.grid_view_rounded, _blockId == null ? null : _blockName, [for (final x in blocks) x.name], (v) {
                    setState(() {
                      _blockId = blocks.firstWhere((x) => x.name == v).id;
                      _plot = null;
                      _plotNoCtrl.clear();
                    });
                  }),
                ),
                BkUi.label('Plot Number *'),
                TextField(
                  controller: _plotNoCtrl,
                  onChanged: _typedPlot,
                  textCapitalization: TextCapitalization.characters,
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: BkUi.ink),
                  decoration: BkUi.deco('Enter plot no. or pick from list', Icons.pin_drop_outlined,
                      suffix: TextButton.icon(
                        onPressed: _pickPlot,
                        icon: const Icon(Icons.format_list_bulleted_rounded, size: 18, color: BkUi.maroon),
                        label: const Text('List', style: TextStyle(color: BkUi.maroon, fontWeight: FontWeight.w900)),
                      )),
                ),
                if (p != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6, left: 4),
                    child: Row(children: [
                      Icon(
                        _manualPlot ? Icons.info_outline_rounded : (p.isAvailable ? Icons.check_circle_rounded : Icons.block_rounded),
                        size: 14,
                        color: _manualPlot ? BkUi.goldDark : (p.isAvailable ? BkUi.green : BkUi.red),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          _manualPlot
                              ? (_plotsLoading
                              ? 'Checking Plot Master…'
                              : 'Not found in Plot Master for this site – pick from List or enter size & rate')
                              : (p.isAvailable
                              ? 'Auto-filled from Plot Master • Available'
                              : 'Plot ${p.plotNumber} is ${p.status} – not available for booking'),
                          style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: _manualPlot ? BkUi.goldDark : (p.isAvailable ? BkUi.green : BkUi.red)),
                        ),
                      ),
                    ]),
                  ),
                if (_suggestions.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Wrap(spacing: 6, runSpacing: 6, children: [
                      for (final s in _suggestions)
                        ActionChip(
                          onPressed: () => setState(() => _applyPlot(s)),
                          avatar: Icon(Icons.home_rounded, size: 16, color: s.isAvailable ? BkUi.green : BkUi.slate),
                          label: Text('${s.plotNumber}${s.isAvailable ? '' : ' • ${s.status}'}',
                              style: TextStyle(fontWeight: FontWeight.w800, color: s.isAvailable ? BkUi.ink : BkUi.slate)),
                          backgroundColor: Colors.white,
                          side: BorderSide(color: (s.isAvailable ? BkUi.green : BkUi.slate).withValues(alpha: 0.4)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                    ]),
                  ),
                if (p != null && !_manualPlot) ...[
                  BkUi.two(
                    _readOnly('Actual Plot Amount', BkUi.rs(p.totalCost), Icons.currency_rupee_rounded),
                    _readOnly('Actual Plot Rate', p.rate > 0 ? '${BkUi.rs(p.rate)} / sq.ft' : '', Icons.sell_outlined),
                  ),
                  BkUi.two(
                    _readOnly('Plot Size', p.area > 0 ? '${p.area.toStringAsFixed(0)} sq.ft' : '', Icons.square_foot_rounded),
                    _readOnly('Dimension', _dimensionOf(p), Icons.aspect_ratio_rounded),
                  ),
                ],
                if (_manualPlot)
                  BkUi.two(
                    BkUi.field(_areaCtrl, 'Plot Size (sq.ft) *', 'e.g. 1200', Icons.square_foot_rounded,
                        number: true, onChanged: (_) => setState(() {})),
                    BkUi.field(_dimCtrl, 'Dimension', 'e.g. 30 x 40', Icons.aspect_ratio_rounded),
                  ),
              ],
              color: const Color(0xFF8A6420)),

          // 3. Pricing & Charges
          BkUi.section(
              Icons.calculate_rounded,
              'Pricing & Charges',
              [
                BkUi.field(_rateCtrl, 'Plot Rate (₹ / sq.ft) *', 'Enter Plot Rate', Icons.sell_rounded,
                    number: true, onChanged: (_) => setState(() {})),
                BkUi.two(
                  BkUi.field(_devCtrl, 'Development Charge *', '0', Icons.construction_rounded, number: true, onChanged: (_) => setState(() {})),
                  BkUi.field(_discountCtrl, 'Discount (₹)', '0', Icons.discount_outlined, number: true, onChanged: (_) => setState(() {})),
                ),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                      child: _amountTile('NET PLOT AMOUNT', BkUi.rs(_net),
                          'Basic ${BkUi.rs(_basic)} + Dev ${BkUi.rs(_n(_devCtrl))}${_plcAmount > 0 ? ' + PLC ${BkUi.rs(_plcAmount)}' : ''} − Disc ${BkUi.rs(_n(_discountCtrl))}')),
                  const SizedBox(width: 8),
                  Expanded(child: _amountTile('BOOKING AMOUNT', BkUi.rs(_n(_payCtrl)), 'Updates live with Pay Amount')),
                ]),
              ],
              color: const Color(0xFF2F7D52)),

          // 4. PLC Master
          BkUi.section(
              Icons.star_rounded,
              'PLC Master',
              [
                const SizedBox(height: 6),
                if (_plcs.isEmpty)
                  const Padding(
                      padding: EdgeInsets.all(12), child: Text('No PLC found', style: TextStyle(color: BkUi.slate, fontWeight: FontWeight.w700)))
                else
                  for (final x in _plcs)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Material(
                        color: _plcSel.contains(x.id) ? const Color(0xFFFBF3E4) : const Color(0xFFFAF6F0),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: _plcSel.contains(x.id) ? const Color(0xFF7A4A7E) : BkUi.line),
                        ),
                        child: CheckboxListTile(
                          dense: true,
                          value: _plcSel.contains(x.id),
                          activeColor: const Color(0xFF7A4A7E),
                          controlAffinity: ListTileControlAffinity.leading,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          title: Text(x.name.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: BkUi.ink)),
                          secondary: Text('${x.chargePercent.toStringAsFixed(2)} %',
                              style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF7A4A7E))),
                          onChanged: (v) => setState(() => v == true ? _plcSel.add(x.id) : _plcSel.remove(x.id)),
                        ),
                      ),
                    ),
                if (_plcAmount > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child:
                    BkUi.kv('PLC (${_plcPercent.toStringAsFixed(2)}% of basic)', BkUi.rs(_plcAmount), color: const Color(0xFF7A4A7E), bold: true),
                  ),
              ],
              color: const Color(0xFF7A4A7E)),

          // 5. Payment Details
          BkUi.section(
              Icons.payments_rounded,
              'Payment Details',
              [
                BkUi.two(
                  BkUi.field(_bookingDateCtrl, 'Booking Date *', 'dd/mm/yyyy', Icons.event, onTap: () async {
                    final d = await BkUi.date(context, _bookingDate);
                    if (d != null) setState(() => (_bookingDate = d, _bookingDateCtrl.text = BkUi.uiDate(d)));
                  }),
                  BkUi.field(_payCtrl, 'Pay Amount (₹) *', 'Enter Pay Amount', Icons.currency_rupee_rounded,
                      number: true, onChanged: (_) => setState(() {})),
                ),
                BkUi.two(
                  BkUi.field(_payDateCtrl, 'Payment Date *', 'dd/mm/yyyy', Icons.event, onTap: () async {
                    final d = await BkUi.date(context, _payDate);
                    if (d != null) setState(() => (_payDate = d, _payDateCtrl.text = BkUi.uiDate(d)));
                  }),
                  BkUi.drop('Payment Mode *', Icons.account_balance_wallet_outlined, _paymentMode, BkUi.paymentModes,
                          (v) => setState(() => _paymentMode = v ?? _paymentMode)),
                ),
                if (_paymentMode.isNotEmpty && _paymentMode != 'Cash')
                  BkUi.field(_refCtrl, 'Transaction / Cheque Ref.', 'UTR / Cheque no.', Icons.tag_rounded),
                BkUi.drop('Payment Plan *', Icons.event_repeat_rounded, _plan, const ['Full Payment Plan', 'EMI Plan', 'Construction Linked Plan'],
                        (v) => setState(() => _plan = v ?? _plan)),
                if (_plan != 'Full Payment Plan')
                  BkUi.drop('No of EMI *', Icons.calendar_view_month_rounded, '$_emiMonths', [for (final m in _emiOptions) '$m'],
                          (v) => setState(() => _emiMonths = int.tryParse(v ?? '') ?? _emiMonths)),
                BkUi.drop(
                    'Debit To (Bank)',
                    Icons.account_balance_rounded,
                    _bankId == null
                        ? null
                        : _nameOf<BankMaster>(
                        _banks, _bankId, (b) => b.id, (b) => '${b.bankName}${b.accountNumber.isEmpty ? '' : ' • ${b.accountNumber}'}'),
                    [for (final b in _banks) '${b.bankName}${b.accountNumber.isEmpty ? '' : ' • ${b.accountNumber}'}'], (v) {
                  setState(
                          () => _bankId = _banks.firstWhere((b) => '${b.bankName}${b.accountNumber.isEmpty ? '' : ' • ${b.accountNumber}'}' == v).id);
                }),
                BkUi.field(_remarksCtrl, 'Remarks', 'Any note (optional)', Icons.notes_rounded, lines: 2),
                const SizedBox(height: 6),
                Material(
                  type: MaterialType.transparency,
                  child: CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    value: _sms,
                    activeColor: BkUi.maroon,
                    controlAffinity: ListTileControlAffinity.leading,
                    title:
                    const Text('Send SMS confirmation to Customer', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: BkUi.ink)),
                    onChanged: (v) => setState(() => _sms = v ?? true),
                  ),
                ),
              ],
              color: const Color(0xFF8B1A2B)),
          const SizedBox(height: 14),

          // Summary
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [BkUi.deep, BkUi.maroon], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: BkUi.gold.withValues(alpha: 0.5)),
            ),
            child: Column(children: [
              _sumRow('Basic Amount', BkUi.rs(_basic)),
              _sumRow('Development', '+ ${BkUi.rs(_n(_devCtrl))}'),
              if (_plcAmount > 0) _sumRow('PLC', '+ ${BkUi.rs(_plcAmount)}'),
              _sumRow('Discount', '− ${BkUi.rs(_n(_discountCtrl))}'),
              _sumRow('Net Plot Amount', BkUi.rs(_net), big: true),
              Divider(color: Colors.white.withValues(alpha: 0.15), height: 18),
              _sumRow('Pay Amount', BkUi.rs(_n(_payCtrl))),
              _sumRow('Balance', BkUi.rs(_balance)),
              if (_plan != 'Full Payment Plan') _sumRow('EMI ($_emiMonths months)', '${BkUi.rs(_emi)} / month', gold: true),
            ]),
          ),
          const SizedBox(height: 16),
          BkUi.primaryButton('Book Plot Now', Icons.save_rounded, _saving, _submit),
        ],
      ),
    );
  }

  Widget _amountTile(String k, String v, String sub) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFEEF6F0),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: BkUi.green.withValues(alpha: 0.25)),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(k, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: BkUi.slate, letterSpacing: 0.5)),
      const SizedBox(height: 4),
      FittedBox(child: Text(v, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: BkUi.green))),
      const SizedBox(height: 2),
      Text(sub, maxLines: 2, style: const TextStyle(fontSize: 9.5, color: BkUi.slate, fontWeight: FontWeight.w600)),
    ]),
  );

  Widget _sumRow(String k, String v, {bool big = false, bool gold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(children: [
      Text(k, style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontWeight: FontWeight.w700, fontSize: 13)),
      const Spacer(),
      Text(v, style: TextStyle(color: gold || big ? BkUi.goldLight : Colors.white, fontWeight: FontWeight.w900, fontSize: big ? 18 : 14)),
    ]),
  );
}
