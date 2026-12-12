import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../admin_customer_models/customer_model.dart';
import '../admin_customer_services/customer_service.dart';
import '../core/theme/app_theme.dart';
import '../features/admin/common/widgets/admin_drawer.dart';
import '../../shared/widgets/offer_carousel_slider.dart';

class CustomerListScreen extends StatefulWidget {
  const CustomerListScreen({super.key});

  @override
  State<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends State<CustomerListScreen> {
  final int _currentNavIndex = 3;

  final _loginIdCtrl = TextEditingController();
  final _customerNameCtrl = TextEditingController();
  final _associateIdCtrl = TextEditingController();
  final _associateNameCtrl = TextEditingController();
  final _quickFilterCtrl = TextEditingController();

  DateTime? _fromDate;
  DateTime? _toDate;

  bool _isLoading = false;
  List<CustomerRecord> _customers = [];

  int _currentPage = 1;
  final int _pageSize = 5;

  @override
  void initState() {
    super.initState();
    _loadCustomersData();
  }

  @override
  void dispose() {
    _loginIdCtrl.dispose();
    _customerNameCtrl.dispose();
    _associateIdCtrl.dispose();
    _associateNameCtrl.dispose();
    _quickFilterCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCustomersData({bool forceRefresh = false}) async {
    if (_fromDate != null && _toDate != null && _toDate!.isBefore(_fromDate!)) {
      _showSnackBar('To Date cannot be earlier than From Date.', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final list = await CustomerService.fetchCustomers(
        customerId: _loginIdCtrl.text.trim(),
        customerName: _customerNameCtrl.text.trim(),
        associateId: _associateIdCtrl.text.trim(),
        associateName: _associateNameCtrl.text.trim(),
        fromDate: _fromDate,
        toDate: _toDate,
        forceRefresh: forceRefresh,
      );
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _customers = list;
        _currentPage = 1;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showSnackBar(e.toString().replaceFirst('Exception: ', ''), isError: true);
    }
  }

  Future<void> _refreshCustomers() => _loadCustomersData(forceRefresh: true);

  void _resetFilters() {
    setState(() {
      _loginIdCtrl.clear();
      _customerNameCtrl.clear();
      _associateIdCtrl.clear();
      _associateNameCtrl.clear();
      _quickFilterCtrl.clear();
      _fromDate = null;
      _toDate = null;
    });
    _loadCustomersData();
  }

  Future<void> _pickDate(bool isFrom) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: AppColors.maroon),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        if (isFrom) {
          _fromDate = picked;
        } else {
          _toDate = picked;
        }
      });
    }
  }

  void _showCustomerDetailsModal(CustomerRecord item) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (modalContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.fullName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.maroon)),
                          Text('Customer ID: ${item.customerId} • Joined: ${item.joiningDate.isNotEmpty ? item.joiningDate : "N/A"}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                        ],
                      ),
                    ),
                    IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(modalContext)),
                  ],
                ),
                const SizedBox(height: 14),
                ListTile(
                  leading: const Icon(Icons.phone_outlined, color: AppColors.maroon),
                  title: Text('+91 ${item.mobile}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(item.email.isNotEmpty ? item.email : 'No email address registered'),
                ),
                ListTile(
                  leading: const Icon(Icons.person_pin_outlined, color: AppColors.maroon),
                  title: Text('Associate: ${item.associateName.isNotEmpty ? item.associateName : "N/A"} (${item.associateId.isNotEmpty ? item.associateId : "N/A"})'),
                  subtitle: Text('Address: ${item.address.isNotEmpty ? item.address : "N/A"}'),
                ),
                ListTile(
                  leading: const Icon(Icons.badge_outlined, color: AppColors.maroon),
                  title: Text('PAN: ${item.panNumber.isNotEmpty ? item.panNumber : "N/A"} • ${item.relation}: ${item.relationName.isNotEmpty ? item.relationName : "N/A"}'),
                  subtitle: Text('Account Status: ${item.status}'),
                ),
                ListTile(
                  leading: const Icon(Icons.vpn_key_outlined, color: AppColors.maroon),
                  title: Text(
                    (item.password != null && item.password!.isNotEmpty) ? item.password! : 'Not Available',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: (item.password != null && item.password!.isNotEmpty) ? const Color(0xFFB7832F) : AppColors.text,
                    ),
                  ),
                  subtitle: const Text('Backend credentials for account access'),
                  trailing: (item.password != null && item.password!.isNotEmpty)
                      ? IconButton(
                          icon: const Icon(Icons.copy_rounded, color: AppColors.maroon),
                          tooltip: 'Copy Password',
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: item.password!));
                            _showSnackBar('Password copied to clipboard!');
                          },
                        )
                      : null,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showSnackBar(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? const Color(0xFFB4232C) : AppColors.maroon,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ═══════════════════════ PREMIUM UI PIECES ═══════════════════════
  bool _filtersOpen = false;

  int get _activeFilterCount {
    var n = 0;
    for (final c in [_loginIdCtrl, _customerNameCtrl, _associateIdCtrl, _associateNameCtrl]) {
      if (c.text.trim().isNotEmpty) n++;
    }
    if (_fromDate != null) n++;
    if (_toDate != null) n++;
    return n;
  }

  Widget _clHero({required int total, required int active, required int inactive}) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 14, 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [_clMaroon, _clDeep], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: _clMaroon.withValues(alpha: 0.28), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned(
          right: -60,
          top: -70,
          child: Container(
            width: 170,
            height: 170,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _clGold.withValues(alpha: 0.16), width: 1.2)),
          ),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [_clGoldLight, _clGold]),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.people_alt_rounded, color: _clDeep, size: 20),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Customer Directory',
                    style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
                SizedBox(height: 2),
                Text('All registered clients',
                    style: TextStyle(color: Color(0xCCFFFFFF), fontSize: 11.5, fontWeight: FontWeight.w500)),
              ]),
            ),
            Material(
              color: Colors.transparent,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: _isLoading ? null : _refreshCustomers,
                child: Ink(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.12),
                    border: Border.all(color: _clGold.withValues(alpha: 0.5)),
                  ),
                  child: _isLoading
                      ? const Padding(
                          padding: EdgeInsets.all(10),
                          child: CircularProgressIndicator(strokeWidth: 2, color: _clGoldLight),
                        )
                      : const Icon(Icons.refresh_rounded, color: _clGoldLight, size: 20),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: _clStat('$total', 'Total', Icons.people_alt_rounded)),
            const SizedBox(width: 8),
            Expanded(child: _clStat('$active', 'Active', Icons.verified_rounded)),
            const SizedBox(width: 8),
            Expanded(child: _clStat('$inactive', 'Inactive', Icons.pause_circle_outline_rounded)),
          ]),
        ]),
      ]),
    );
  }

  Widget _clStat(String value, String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Row(children: [
        Icon(icon, size: 16, color: _clGoldLight),
        const SizedBox(width: 6),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
            ),
            Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 10.5, fontWeight: FontWeight.w600)),
          ]),
        ),
      ]),
    );
  }

  Widget _clSearchBar() {
    return TextField(
      controller: _quickFilterCtrl,
      onChanged: (_) => setState(() => _currentPage = 1),
      style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: _clInk),
      decoration: InputDecoration(
        hintText: 'Search name, ID, phone, associate...',
        hintStyle: const TextStyle(color: _clSlate, fontWeight: FontWeight.w500, fontSize: 13.5),
        prefixIcon: const Icon(Icons.search_rounded, color: _clMaroon),
        suffixIcon: _quickFilterCtrl.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.close_rounded, size: 18, color: _clSlate),
                onPressed: () => setState(() {
                  _quickFilterCtrl.clear();
                  _currentPage = 1;
                }),
              )
            : null,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 15),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: _clGold.withValues(alpha: 0.35)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: _clMaroon, width: 1.5),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  InputDecoration _clField(String hint, IconData icon, {Widget? suffix}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: _clSlate, fontSize: 13),
      prefixIcon: Icon(icon, color: _clMaroon, size: 19),
      suffixIcon: suffix,
      isDense: true,
      filled: true,
      fillColor: const Color(0xFFFAF6F0),
      contentPadding: const EdgeInsets.symmetric(vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: _clGold.withValues(alpha: 0.28)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _clMaroon, width: 1.4),
      ),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    );
  }

  Widget _clDateBox(bool isFrom) {
    final d = isFrom ? _fromDate : _toDate;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _pickDate(isFrom),
      child: InputDecorator(
        decoration: _clField(
          isFrom ? 'From Date' : 'To Date',
          isFrom ? Icons.event_rounded : Icons.event_available_rounded,
          suffix: d != null
              ? IconButton(
                  icon: const Icon(Icons.close_rounded, size: 16, color: _clSlate),
                  onPressed: () => setState(() {
                    if (isFrom) {
                      _fromDate = null;
                    } else {
                      _toDate = null;
                    }
                  }),
                )
              : null,
        ),
        isEmpty: d == null,
        child: d == null
            ? null
            : Text('${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}',
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: _clInk)),
      ),
    );
  }

  Widget _clFilterCard() {
    final count = _activeFilterCount;
    Widget field(TextEditingController c, String hint, IconData icon) => TextField(
          controller: c,
          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
          decoration: _clField(hint, icon),
        );
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _clGold.withValues(alpha: 0.3)),
        boxShadow: [BoxShadow(color: _clMaroon.withValues(alpha: 0.05), blurRadius: 14, offset: const Offset(0, 6))],
      ),
      child: Column(children: [
        InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => setState(() => _filtersOpen = !_filtersOpen),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            child: Row(children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [_clMaroon, _clDeep]),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(Icons.tune_rounded, color: _clGoldLight, size: 18),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text('Advanced Filters', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: _clInk)),
              ),
              if (count > 0)
                Container(
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: _clGold.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(20)),
                  child: Text('$count active',
                      style: const TextStyle(color: _clMaroon, fontSize: 10.5, fontWeight: FontWeight.w900)),
                ),
              AnimatedRotation(
                turns: _filtersOpen ? 0.5 : 0,
                duration: const Duration(milliseconds: 220),
                child: const Icon(Icons.keyboard_arrow_down_rounded, color: _clMaroon),
              ),
            ]),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: !_filtersOpen
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                  child: Column(children: [
                    Container(height: 1, color: const Color(0xFFECE3D8)),
                    const SizedBox(height: 14),
                    Row(children: [
                      Expanded(child: field(_loginIdCtrl, 'Customer ID', Icons.badge_outlined)),
                      const SizedBox(width: 10),
                      Expanded(child: field(_customerNameCtrl, 'Customer Name', Icons.person_outline_rounded)),
                    ]),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(child: field(_associateIdCtrl, 'Associate ID', Icons.person_pin_outlined)),
                      const SizedBox(width: 10),
                      Expanded(child: field(_associateNameCtrl, 'Associate Name', Icons.work_outline_rounded)),
                    ]),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(child: _clDateBox(true)),
                      const SizedBox(width: 10),
                      Expanded(child: _clDateBox(false)),
                    ]),
                    const SizedBox(height: 14),
                    Row(children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _resetFilters,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _clMaroon,
                            minimumSize: const Size.fromHeight(48),
                            side: BorderSide(color: _clMaroon.withValues(alpha: 0.35)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          icon: const Icon(Icons.restart_alt_rounded, size: 18),
                          label: const Text('Reset', style: TextStyle(fontWeight: FontWeight.w800)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: _loadCustomersData,
                            child: Ink(
                              height: 48,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(colors: [_clMaroon, _clDeep]),
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: [BoxShadow(color: _clMaroon.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 4))],
                              ),
                              child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                                Icon(Icons.search_rounded, color: _clGoldLight, size: 19),
                                SizedBox(width: 8),
                                Text('Get Details', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800)),
                              ]),
                            ),
                          ),
                        ),
                      ),
                    ]),
                  ]),
                ),
        ),
      ]),
    );
  }

  Widget _clSkeleton() {
    Widget bar(double w, double h) => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(color: const Color(0xFFECE3D8), borderRadius: BorderRadius.circular(8)),
        );
    return Column(
      children: List.generate(
        3,
        (_) => Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFECE3D8)),
          ),
          child: Row(children: [
            Container(width: 48, height: 48, decoration: const BoxDecoration(color: Color(0xFFECE3D8), shape: BoxShape.circle)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                bar(140, 12),
                const SizedBox(height: 8),
                bar(90, 10),
                const SizedBox(height: 8),
                bar(double.infinity, 10),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _clInfoTile(IconData icon, String label, String value, {Color? valueColor}) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF6F0),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _clGold.withValues(alpha: 0.18)),
      ),
      child: Row(children: [
        Icon(icon, size: 15, color: _clMaroon),
        const SizedBox(width: 7),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(fontSize: 9.5, color: _clSlate, fontWeight: FontWeight.w700)),
            const SizedBox(height: 1),
            Text(value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: valueColor ?? _clInk)),
          ]),
        ),
      ]),
    );
  }

  Widget _clCustomerCard(CustomerRecord item) {
    final s = item.status.toLowerCase();
    final inactive = s == 'inactive' || s == 'cancelled';
    final sc = inactive
        ? const Color(0xFFB4232C)
        : (s == 'pending' ? const Color(0xFFB7832F) : const Color(0xFF2F7D52));
    final name = item.fullName.trim().isEmpty ? 'Customer' : item.fullName.trim();
    final initials = name.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).take(2).map((p) => p[0].toUpperCase()).join();
    final hasPassword = item.password != null && item.password!.trim().isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _clGold.withValues(alpha: 0.28)),
        boxShadow: [BoxShadow(color: _clMaroon.withValues(alpha: 0.06), blurRadius: 16, offset: const Offset(0, 7))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => _showCustomerDetailsModal(item),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: SweepGradient(colors: [_clGold, _clGoldLight, _clGold, Color(0xFF9C7A2E), _clGold]),
                  ),
                  child: Container(
                    width: 46,
                    height: 46,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: [Color(0xFFFFFCF7), Color(0xFFF6E7C8)]),
                    ),
                    child: Text(initials.isEmpty ? 'C' : initials,
                        style: const TextStyle(color: _clMaroon, fontSize: 16, fontWeight: FontWeight.w900)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: _clInk)),
                    const SizedBox(height: 4),
                    Row(children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: item.customerId.isEmpty
                            ? null
                            : () {
                                Clipboard.setData(ClipboardData(text: item.customerId));
                                _showSnackBar('Customer ID copied!');
                              },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(color: _clMaroon.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(8)),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Text(item.customerId.isNotEmpty ? item.customerId : 'N/A',
                                style: const TextStyle(fontSize: 11, color: _clMaroon, fontWeight: FontWeight.w900)),
                            if (item.customerId.isNotEmpty) ...[
                              const SizedBox(width: 4),
                              const Icon(Icons.copy_rounded, size: 11, color: _clMaroon),
                            ],
                          ]),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.phone_rounded, size: 12, color: _clSlate),
                      const SizedBox(width: 3),
                      Flexible(
                        child: Text(item.mobile.isNotEmpty ? '+91 ${item.mobile}' : '—',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11.5, color: _clSlate, fontWeight: FontWeight.w600)),
                      ),
                    ]),
                  ]),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: sc.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(20)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(width: 6, height: 6, decoration: BoxDecoration(color: sc, shape: BoxShape.circle)),
                    const SizedBox(width: 4),
                    Text(item.status, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: sc)),
                  ]),
                ),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: _clInfoTile(Icons.person_pin_outlined, 'Associate',
                      '${item.associateName.isNotEmpty ? item.associateName : "Adi Shakti"} (${item.associateId.isNotEmpty ? item.associateId : "HEAD"})'),
                ),
                const SizedBox(width: 8),
                Expanded(child: _clInfoTile(Icons.event_rounded, 'Joined', item.joiningDate.isNotEmpty ? item.joiningDate : '—')),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                const Icon(Icons.key_rounded, size: 14, color: _clSlate),
                const SizedBox(width: 5),
                if (hasPassword) ...[
                  Text(item.password!,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFFB7832F))),
                  const SizedBox(width: 4),
                  InkWell(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: item.password!));
                      _showSnackBar('Password copied to clipboard!');
                    },
                    child: const Icon(Icons.copy_rounded, size: 14, color: Color(0xFFB7832F)),
                  ),
                ] else
                  const Text('Password hidden', style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: _clSlate)),
                const Spacer(),
                if (item.mobile.isNotEmpty) ...[
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: item.mobile));
                        _showSnackBar('Mobile number copied!');
                      },
                      child: Ink(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF2F7D52).withValues(alpha: 0.10),
                        ),
                        child: const Icon(Icons.call_rounded, size: 16, color: Color(0xFF2F7D52)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Container(
                  padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [_clMaroon, _clDeep]),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('Details', style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800)),
                    SizedBox(width: 2),
                    Icon(Icons.chevron_right_rounded, color: _clGoldLight, size: 16),
                  ]),
                ),
              ]),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _clPager({required int totalEntries, required int totalPages, required int startIndex, required int endIndex}) {
    if (totalPages <= 1) {
      return Padding(
        padding: const EdgeInsets.only(top: 2, bottom: 6),
        child: Text('Showing $totalEntries customer${totalEntries == 1 ? '' : 's'}',
            textAlign: TextAlign.center, style: const TextStyle(fontSize: 11.5, color: _clSlate, fontWeight: FontWeight.w600)),
      );
    }
    Widget btn(IconData icon, VoidCallback? onTap) => Material(
          color: Colors.transparent,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Ink(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: onTap == null ? const Color(0xFFECE3D8) : Colors.white,
                border: Border.all(color: _clGold.withValues(alpha: 0.35)),
              ),
              child: Icon(icon, color: onTap == null ? _clSlate : _clMaroon, size: 20),
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 6),
      child: Row(children: [
        btn(Icons.chevron_left_rounded, _currentPage > 1 ? () => setState(() => _currentPage--) : null),
        Expanded(
          child: Column(children: [
            Text('Page $_currentPage of $totalPages',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: _clInk)),
            Text('${startIndex + 1}–$endIndex of $totalEntries',
                style: const TextStyle(fontSize: 11, color: _clSlate, fontWeight: FontWeight.w600)),
          ]),
        ),
        btn(Icons.chevron_right_rounded, _currentPage < totalPages ? () => setState(() => _currentPage++) : null),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _quickFilterCtrl.text.toLowerCase();
    final filtered = _customers.where((c) =>
      c.fullName.toLowerCase().contains(query) ||
      c.customerId.toLowerCase().contains(query) ||
      c.mobile.contains(query) ||
      c.associateId.toLowerCase().contains(query) ||
      c.associateName.toLowerCase().contains(query)
    ).toList();

    final totalItems = filtered.length;
    final totalPages = (totalItems / _pageSize).ceil();
    final startIndex = (_currentPage - 1) * _pageSize;
    final endIndex = (startIndex + _pageSize < totalItems) ? startIndex + _pageSize : totalItems;
    final paginatedItems = totalItems > 0 ? filtered.sublist(startIndex, endIndex) : <CustomerRecord>[];

    return Scaffold(
      drawer: const AdminDrawer(),
      appBar: const AdminPremiumAppBar(title: 'Clients', icon: Icons.people_alt_rounded),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refreshCustomers,
          color: AppColors.maroon,
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              // Auto-Sliding Offers Banner
              const OfferCarouselSlider(category: 'booking'),
              const SizedBox(height: 16),

              // Premium summary + search + filters
              _clHero(
                total: _customers.length,
                active: _customers.where((c) {
                  final s = c.status.toLowerCase();
                  return s != 'inactive' && s != 'cancelled';
                }).length,
                inactive: _customers.where((c) {
                  final s = c.status.toLowerCase();
                  return s == 'inactive' || s == 'cancelled';
                }).length,
              ),
              const SizedBox(height: 14),
              _clSearchBar(),
              const SizedBox(height: 12),
              _clFilterCard(),
              const SizedBox(height: 16),

              if (_isLoading && _customers.isEmpty)
                _clSkeleton()
              else if (paginatedItems.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: _clGold.withValues(alpha: 0.3)),
                  ),
                  child: Column(children: [
                    Container(
                      width: 66,
                      height: 66,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: [_clGold.withValues(alpha: 0.28), _clGold.withValues(alpha: 0.08)]),
                      ),
                      child: const Icon(Icons.person_search_rounded, size: 30, color: _clMaroon),
                    ),
                    const SizedBox(height: 12),
                    const Text('No customers found',
                        style: TextStyle(color: _clInk, fontWeight: FontWeight.w900, fontSize: 15)),
                    const SizedBox(height: 4),
                    const Text('Try another search or reset the filters.',
                        textAlign: TextAlign.center, style: TextStyle(color: _clSlate, fontSize: 12.5)),
                    const SizedBox(height: 14),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      OutlinedButton.icon(
                        onPressed: _resetFilters,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _clMaroon,
                          side: BorderSide(color: _clMaroon.withValues(alpha: 0.35)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.restart_alt_rounded, size: 18),
                        label: const Text('Reset', style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                      const SizedBox(width: 10),
                      FilledButton.icon(
                        onPressed: _refreshCustomers,
                        style: FilledButton.styleFrom(
                          backgroundColor: _clMaroon,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Refresh', style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ]),
                  ]),
                )
              else ...[
                ...paginatedItems.map(_clCustomerCard),
                _clPager(
                  totalEntries: totalItems,
                  totalPages: totalPages,
                  startIndex: startIndex,
                  endIndex: endIndex,
                ),
              ],
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildCustomBottomNavBar(context),
    );
  }

  Widget _buildCustomBottomNavBar(BuildContext context) {
    return AdminBottomNavBar(currentIndex: _currentNavIndex);
  }
}

const _clMaroon = Color(0xFF6B0F1A);
const _clDeep = Color(0xFF3A0A10);
const _clGold = Color(0xFFC9A24A);
const _clGoldLight = Color(0xFFF3E3B5);
const _clInk = Color(0xFF2B1D1F);
const _clSlate = Color(0xFF7D6E6A);
