import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../../../../admin_associate_models/associate_model.dart';
import '../../../../admin_associate_services/associate_service.dart';
import '../../../../admin_customer_models/customer_model.dart';
import '../../../../admin_customer_services/customer_service.dart';
import '../../../../core/storage/session_storage.dart';
import '../../../../core/theme/app_theme.dart';
import '../../profile/models/associate_profile_model.dart';
import '../../profile/services/associate_profile_service.dart';

/// Associate > My Team > Tree View
/// Shows ONLY: the logged-in associate (root)  ->  his own customers.
/// No other associates are shown here.
class AssociateTreeViewScreen extends StatefulWidget {
  const AssociateTreeViewScreen({super.key});

  @override
  State<AssociateTreeViewScreen> createState() => _AssociateTreeViewScreenState();
}

class _AssociateTreeViewScreenState extends State<AssociateTreeViewScreen> {
  List<CustomerRecord> _myCustomers = [];

  bool _isRootLoading = true;
  bool _isCustomerLoading = true;
  String? _customerError;

  String _associateUserId = '';
  String _associateFullName = '';
  String _associateRank = 'Associate';
  String _filter = '';

  @override
  void initState() {
    super.initState();
    _initData();
  }

  Future<void> _initData({bool force = false}) async {
    final id = ((await SessionStorage.getUserCode()) ?? (await SessionStorage.getUserId()) ?? '').trim();
    _associateUserId = id.toUpperCase();
    await Future.wait([
      _loadRoot(),
      _loadCustomerData(force: force),
    ]);
  }

  /// Root = the logged-in associate only (name, ID, rank).
  Future<void> _loadRoot() async {
    if (!mounted) return;
    setState(() => _isRootLoading = true);

    var name = ((await SessionStorage.getUserName()) ?? '').trim();
    var rank = '';

    try {
      final AssociateProfileModel profile = await AssociateProfileService.fetchProfile();
      final full = '${profile.firstName} ${profile.lastName}'.trim();
      if (full.isNotEmpty) name = full;
      if (profile.loginId.trim().isNotEmpty) _associateUserId = profile.loginId.trim().toUpperCase();
      if (profile.designation.trim().isNotEmpty) rank = profile.designation;
    } catch (_) {}

    if (rank.isEmpty || name.isEmpty) {
      // find own record in the (cached) associate lists – only to read name / rank
      try {
        final lists = await Future.wait([
          AssociateService.fetchDirectAssociates().catchError((_) => <AssociateRecord>[]),
          AssociateService.fetchLevelAssociates().catchError((_) => <AssociateRecord>[]),
        ]);
        for (final list in lists) {
          for (final a in list) {
            if (a.loginId.trim().toUpperCase() == _associateUserId) {
              if (name.isEmpty) name = a.fullName;
              if (rank.isEmpty) rank = a.designation;
            }
          }
        }
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() {
      _associateFullName = name.isNotEmpty ? name : 'Associate';
      _associateRank = rank.isNotEmpty ? formatDesignationDisplay(rank) : 'Associate';
      _isRootLoading = false;
    });
  }

  /// Children = ONLY this associate's customers.
  Future<void> _loadCustomerData({bool force = false}) async {
    if (!mounted) return;
    setState(() {
      _isCustomerLoading = true;
      _customerError = null;
    });

    try {
      final all = await CustomerService.fetchCustomers(forceRefresh: force);
      final me = _associateUserId.toUpperCase();
      final mine = all.where((c) => c.associateId.trim().toUpperCase() == me).toList();
      if (!mounted) return;
      setState(() {
        // Keep ONLY customers whose associate code == my ID.
        // If the server sent no associate codes at all (my-customers API already filtered for me) -> keep the list.
        final hasCodes = all.any((c) => c.associateId.trim().isNotEmpty);
        _myCustomers = hasCodes ? mine : all;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _customerError = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isCustomerLoading = false);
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
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Password copied to clipboard!')),
                            );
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

  // ═══════════════════════ UI ═══════════════════════
  @override
  Widget build(BuildContext context) {
    final q = _filter.toLowerCase();
    final list = _myCustomers
        .where((c) => q.isEmpty ||
            c.fullName.toLowerCase().contains(q) ||
            c.customerId.toLowerCase().contains(q) ||
            c.mobile.contains(q))
        .toList();

    // Parent (AssociateModuleScreen) already scrolls -> use a plain Column here (no ListView).
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          _rootCard(),
          // connector from root to customers
          Center(child: Container(width: 2, height: 22, color: _atGold.withValues(alpha: 0.6))),
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            alignment: Alignment.center,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _atGold.withValues(alpha: 0.5)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.people_alt_rounded, size: 15, color: _atMaroon),
                const SizedBox(width: 6),
                Text(_isCustomerLoading ? 'Loading customers...' : 'My Customers (${_myCustomers.length})',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: _atMaroon)),
              ]),
            ),
          ),
          if (_myCustomers.length > 3)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(
                onChanged: (v) => setState(() => _filter = v),
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _atInk),
                decoration: InputDecoration(
                  hintText: 'Search customer name, ID, mobile...',
                  hintStyle: const TextStyle(color: _atSlate, fontSize: 13.5),
                  prefixIcon: const Icon(Icons.search_rounded, color: _atMaroon),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: _atGold.withValues(alpha: 0.35)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: _atMaroon, width: 1.5),
                  ),
                ),
              ),
            ),
          if (_isCustomerLoading && _myCustomers.isEmpty)
            ...List.generate(3, (_) => _skeletonNode())
          else if (_customerError != null)
            _messageBox(Icons.wifi_off_rounded, _customerError!, const Color(0xFFB4232C), retry: true)
          else if (_myCustomers.isEmpty)
            _messageBox(Icons.person_off_rounded, 'No customers registered under $_associateUserId yet.', _atSlate)
          else if (list.isEmpty)
            _messageBox(Icons.search_off_rounded, 'No customer matches your search.', _atSlate)
          else
            for (var i = 0; i < list.length; i++) _customerNode(list[i], last: i == list.length - 1),
        ],
      ),
    );
  }

  Widget _rootCard() {
    final initials = _associateFullName
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [_atMaroon, _atDeep], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _atGold.withValues(alpha: 0.7), width: 1.2),
        boxShadow: [BoxShadow(color: _atMaroon.withValues(alpha: 0.28), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned(
          right: -60,
          top: -70,
          child: Container(
            width: 170,
            height: 170,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _atGold.withValues(alpha: 0.16), width: 1.2)),
          ),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const SweepGradient(colors: [_atGold, _atGoldLight, _atGold, Color(0xFF9C7A2E), _atGold]),
                boxShadow: [BoxShadow(color: _atGold.withValues(alpha: 0.4), blurRadius: 12)],
              ),
              child: Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: [Color(0xFFFFFCF7), Color(0xFFF6E7C8)]),
                ),
                child: _isRootLoading
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: _atMaroon))
                    : Text(initials.isEmpty ? 'A' : initials,
                        style: const TextStyle(color: _atMaroon, fontSize: 18, fontWeight: FontWeight.w900)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [_atGoldLight, _atGold]),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text('ME • ROOT',
                      style: TextStyle(color: _atDeep, fontSize: 9.5, fontWeight: FontWeight.w900, letterSpacing: 0.6)),
                ),
                const SizedBox(height: 5),
                Text(_associateFullName.isEmpty ? 'Loading...' : _associateFullName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                const SizedBox(height: 2),
                Text('ID: $_associateUserId',
                    style: const TextStyle(color: _atGoldLight, fontSize: 12, fontWeight: FontWeight.w800)),
              ]),
            ),
            Material(
              color: Colors.transparent,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => _initData(force: true),
                child: Ink(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.12),
                    border: Border.all(color: _atGold.withValues(alpha: 0.5)),
                  ),
                  child: const Icon(Icons.refresh_rounded, color: _atGoldLight, size: 19),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            _rootStat(Icons.workspace_premium_rounded, _associateRank, 'Rank'),
            const SizedBox(width: 8),
            _rootStat(Icons.people_alt_rounded, _isCustomerLoading ? '...' : '${_myCustomers.length}', 'Customers'),
          ]),
        ]),
      ]),
    );
  }

  Widget _rootStat(IconData icon, String value, String label) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          ),
          child: Row(children: [
            Icon(icon, size: 16, color: _atGoldLight),
            const SizedBox(width: 7),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w900)),
                Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 10, fontWeight: FontWeight.w600)),
              ]),
            ),
          ]),
        ),
      );

  Widget _customerNode(CustomerRecord c, {bool last = false}) {
    final s = c.status.toLowerCase();
    final inactive = s == 'inactive' || s == 'cancelled';
    final sc = inactive ? const Color(0xFFB4232C) : (s == 'pending' ? const Color(0xFFB7832F) : const Color(0xFF2F7D52));
    final name = c.fullName.trim().isEmpty ? 'Customer' : c.fullName.trim();
    final initials = name.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).take(2).map((p) => p[0].toUpperCase()).join();

    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: 26,
          child: Stack(alignment: Alignment.topCenter, children: [
            Positioned(
              top: 0,
              bottom: last ? null : 0,
              height: last ? 38 : null,
              child: Container(width: 2, color: _atGold.withValues(alpha: 0.5)),
            ),
            Positioned(
              top: 38,
              left: 12,
              right: 0,
              child: Container(height: 2, color: _atGold.withValues(alpha: 0.5)),
            ),
            Positioned(
              top: 32,
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  border: Border.all(color: _atGold, width: 3),
                ),
              ),
            ),
          ]),
        ),
        Expanded(
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _atGold.withValues(alpha: 0.28)),
              boxShadow: [BoxShadow(color: _atMaroon.withValues(alpha: 0.06), blurRadius: 14, offset: const Offset(0, 6))],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => _showCustomerDetailsModal(c),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      Container(
                        width: 42,
                        height: 42,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(colors: [Color(0xFFFFFCF7), Color(0xFFF6E7C8)]),
                          border: Border.all(color: _atGold.withValues(alpha: 0.7), width: 1.5),
                        ),
                        child: Text(initials.isEmpty ? 'C' : initials,
                            style: const TextStyle(color: _atMaroon, fontWeight: FontWeight.w900, fontSize: 14)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: _atInk)),
                          const SizedBox(height: 3),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(color: _atMaroon.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(8)),
                            child: Text(c.customerId.isNotEmpty ? c.customerId : 'N/A',
                                style: const TextStyle(fontSize: 10.5, color: _atMaroon, fontWeight: FontWeight.w900)),
                          ),
                        ]),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: sc.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(20)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Container(width: 6, height: 6, decoration: BoxDecoration(color: sc, shape: BoxShape.circle)),
                          const SizedBox(width: 4),
                          Text(c.status, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: sc)),
                        ]),
                      ),
                    ]),
                    const SizedBox(height: 10),
                    Row(children: [
                      const Icon(Icons.phone_rounded, size: 13, color: _atSlate),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(c.mobile.isNotEmpty ? '+91 ${c.mobile}' : '—',
                            style: const TextStyle(fontSize: 12, color: _atInk, fontWeight: FontWeight.w700)),
                      ),
                      const Icon(Icons.event_rounded, size: 13, color: _atSlate),
                      const SizedBox(width: 4),
                      Text(c.joiningDate.isNotEmpty ? c.joiningDate : '—',
                          style: const TextStyle(fontSize: 11.5, color: _atSlate, fontWeight: FontWeight.w700)),
                      const SizedBox(width: 6),
                      const Icon(Icons.chevron_right_rounded, size: 18, color: _atMaroon),
                    ]),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _skeletonNode() => Padding(
        padding: const EdgeInsets.only(left: 26, bottom: 12),
        child: Container(
          height: 92,
          decoration: BoxDecoration(
            color: const Color(0xFFF7F1EB),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFECE3D8)),
          ),
        ),
      );

  Widget _messageBox(IconData icon, String text, Color color, {bool retry = false}) => Container(
        padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: _atGold.withValues(alpha: 0.3)),
        ),
        child: Column(children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color.withValues(alpha: 0.10)),
            child: Icon(icon, size: 28, color: color),
          ),
          const SizedBox(height: 10),
          Text(text, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, color: _atInk, fontSize: 13)),
          if (retry) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: _atMaroon,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => _initData(force: true),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Retry', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ]),
      );
}

const _atMaroon = Color(0xFF6B0F1A);
const _atDeep = Color(0xFF3A0A10);
const _atGold = Color(0xFFC9A24A);
const _atGoldLight = Color(0xFFF3E3B5);
const _atInk = Color(0xFF2B1D1F);
const _atSlate = Color(0xFF7D6E6A);