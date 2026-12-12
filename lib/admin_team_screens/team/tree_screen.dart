import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../../admin_customer_models/customer_model.dart';
import '../../../admin_customer_services/customer_service.dart';
import '../../../admin_team_models/team_model.dart';
import '../../../admin_team_services/team_service.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/theme/app_theme.dart';
import '../../../admin_associate_models/associate_model.dart';
import '../../../features/admin/common/widgets/admin_drawer.dart';

class _TreeData {
  final String rootName;
  final String rootCode;
  final bool isCompanyRoot;
  final int directCount;
  final int totalCustomers;
  final double totalBusiness;
  final List<TeamAssociateModel> associates;

  _TreeData({
    required this.rootName,
    required this.rootCode,
    required this.isCompanyRoot,
    required this.directCount,
    required this.totalCustomers,
    required this.totalBusiness,
    required this.associates,
  });
}

class TreeScreen extends StatefulWidget {
  const TreeScreen({super.key, this.associateId = 'ROOT'});

  final String associateId;

  @override
  State<TreeScreen> createState() => _TreeScreenState();
}

class _TreeScreenState extends State<TreeScreen> {
  late final TextEditingController _searchCtrl;
  final TextEditingController _filterCtrl = TextEditingController();
  final int _currentNavIndex = 2;

  bool _isLoading = true;
  String? _errorMessage;
  String _filter = '';

  // Customers of the opened associate (Open Tree)
  List<CustomerRecord> _customers = [];
  bool _custLoading = false;
  String? _custError;

  List<TeamAssociateModel> _associates = [];
  List<TeamCustomerModel> _allCustomers = [];
  Map<String, List<TeamCustomerModel>> _customerMap = {};

  List<String> get _quickJump => ['ROOT', ..._associates.take(3).map((a) => a.loginId)];

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController(text: widget.associateId);
    _loadTreeData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _filterCtrl.dispose();
    super.dispose();
  }

  /// Loads ONLY the customers whose associate code == this associate's code.
  Future<void> _loadCustomers(String code, {bool force = false}) async {
    final me = code.trim().toUpperCase();
    setState(() {
      _custLoading = true;
      _custError = null;
    });
    try {
      final all = await CustomerService.fetchCustomers(forceRefresh: force);
      if (!mounted) return;
      setState(() {
        _customers = all.where((c) => c.associateId.trim().toUpperCase() == me).toList();
        _custLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _custLoading = false;
        _custError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _openTree(String code) {
    if (code.trim().isEmpty) return;
    _searchCtrl.text = code.trim();
    _loadTreeData();
  }

  Future<void> _loadTreeData() async {
    final queryId = _searchCtrl.text.trim();
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait([
        TeamService.fetchTeamAssociates(associateId: queryId),
        TeamService.fetchAllCustomers(),
      ]);

      if (!mounted) return;

      final assocList = results[0] as List<TeamAssociateModel>;
      final customerList = results[1] as List<TeamCustomerModel>;

      // Build mapping from associateCode/ID/Name to customer list
      final Map<String, List<TeamCustomerModel>> map = {};
      for (final c in customerList) {
        final codeKey = c.associateCode.trim().toUpperCase();
        if (codeKey.isNotEmpty) {
          map.putIfAbsent(codeKey, () => []).add(c);
        }
        final nameKey = c.associateName.trim().toUpperCase();
        if (nameKey.isNotEmpty && nameKey != codeKey) {
          map.putIfAbsent(nameKey, () => []).add(c);
        }
      }

      setState(() {
        _isLoading = false;
        _associates = assocList;
        _allCustomers = customerList;
        _customerMap = map;
      });

      final isCompRoot = queryId.isEmpty || queryId.toUpperCase() == 'ROOT';
      if (!isCompRoot) {
        _loadCustomers(queryId);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  List<TeamCustomerModel> _getCustomersForAssociate(TeamAssociateModel assoc) {
    final codeKey = assoc.loginId.trim().toUpperCase();
    final idKey = assoc.id.trim().toUpperCase();
    final nameKey = assoc.fullName.trim().toUpperCase();

    if (_customerMap.containsKey(codeKey) && _customerMap[codeKey]!.isNotEmpty) {
      return _customerMap[codeKey]!;
    }
    if (_customerMap.containsKey(idKey) && _customerMap[idKey]!.isNotEmpty) {
      return _customerMap[idKey]!;
    }
    if (_customerMap.containsKey(nameKey) && _customerMap[nameKey]!.isNotEmpty) {
      return _customerMap[nameKey]!;
    }
    return [];
  }

  double _parsePercent(String desig) {
    final match = RegExp(r'(\d+(?:\.\d+)?)%').firstMatch(desig);
    if (match != null) {
      return double.tryParse(match.group(1)!) ?? 0.0;
    }
    return 0.0;
  }

  // ═══════════════════════ PREMIUM TREE UI ═══════════════════════
  static String _trInr(double v) {
    final s = v.round().abs().toString();
    if (s.length <= 3) return '₹$s';
    final last3 = s.substring(s.length - 3);
    var rest = s.substring(0, s.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    return '₹${parts.join(',')},$last3';
  }

  // ───────────── Search + Quick Jump ─────────────
  Widget _searchCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _trGold.withValues(alpha: 0.3)),
        boxShadow: [BoxShadow(color: _trMaroon.withValues(alpha: 0.06), blurRadius: 16, offset: const Offset(0, 7))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: TextField(
              controller: _searchCtrl,
              textInputAction: TextInputAction.search,
              textCapitalization: TextCapitalization.characters,
              onSubmitted: _openTree,
              style: const TextStyle(fontWeight: FontWeight.w800, color: _trInk, letterSpacing: 0.4),
              decoration: InputDecoration(
                hintText: 'Associate ID e.g. DIR-533864',
                hintStyle: const TextStyle(color: _trSlate, fontWeight: FontWeight.w500, fontSize: 13),
                prefixIcon: const Icon(Icons.search_rounded, color: _trMaroon),
                isDense: true,
                filled: true,
                fillColor: const Color(0xFFFBF8F4),
                contentPadding: const EdgeInsets.symmetric(vertical: 15),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: _trGold.withValues(alpha: 0.3)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _trMaroon, width: 1.5),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _openTree(_searchCtrl.text),
              child: Ink(
                height: 50,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [_trMaroon, _trDeep]),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [BoxShadow(color: _trMaroon.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 4))],
                ),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.account_tree_rounded, color: _trGoldLight, size: 18),
                  SizedBox(width: 6),
                  Text('Search', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5)),
                ]),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        const Text('QUICK JUMP',
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: _trSlate, letterSpacing: 1)),
        const SizedBox(height: 8),
        SizedBox(
          height: 34,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _quickJump.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final c = _quickJump[i];
              final current = c.toUpperCase() == _searchCtrl.text.trim().toUpperCase();
              return GestureDetector(
                onTap: current ? null : () => _openTree(c),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: current ? const LinearGradient(colors: [_trMaroon, _trDeep]) : null,
                    color: current ? null : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: current ? _trMaroon : _trGold.withValues(alpha: 0.35)),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(c == 'ROOT' ? Icons.apartment_rounded : Icons.person_rounded,
                        size: 14, color: current ? _trGoldLight : _trMaroon),
                    const SizedBox(width: 5),
                    Text(c == 'ROOT' ? 'Adi Shakti (ROOT)' : c,
                        style: TextStyle(
                            fontSize: 11.5, fontWeight: FontWeight.w800, color: current ? Colors.white : _trInk)),
                  ]),
                ),
              );
            },
          ),
        ),
      ]),
    );
  }

  // ───────────── Root Card ─────────────
  Widget _rootCard(_TreeData d) {
    Widget stat(IconData icon, String value, String label) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
            ),
            child: Row(children: [
              Icon(icon, size: 16, color: _trGoldLight),
              const SizedBox(width: 6),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(value, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900)),
                  ),
                  Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 10, fontWeight: FontWeight.w600)),
                ]),
              ),
            ]),
          ),
        );

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [_trMaroon, _trDeep], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: _trMaroon.withValues(alpha: 0.28), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned(
          right: -60,
          top: -70,
          child: Container(
            width: 170,
            height: 170,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _trGold.withValues(alpha: 0.16), width: 1.2)),
          ),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const SweepGradient(colors: [_trGold, _trGoldLight, _trGold, Color(0xFF8B6914), _trGold]),
                boxShadow: [BoxShadow(color: _trGold.withValues(alpha: 0.4), blurRadius: 12)],
              ),
              child: Container(
                width: 50,
                height: 50,
                decoration: const BoxDecoration(shape: BoxShape.circle, color: _trDeep),
                child: Icon(d.isCompanyRoot ? Icons.workspace_premium_rounded : Icons.account_tree_rounded,
                    color: _trGoldLight, size: 26),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [_trGoldLight, _trGold]),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(d.isCompanyRoot ? 'COMPANY ROOT' : d.rootCode,
                      style: const TextStyle(color: _trDeep, fontSize: 9.5, fontWeight: FontWeight.w900, letterSpacing: 0.6)),
                ),
                const SizedBox(height: 5),
                Text(d.rootName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
              ]),
            ),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            stat(Icons.groups_rounded, '${d.directCount}', 'Directs'),
            const SizedBox(width: 8),
            stat(Icons.people_alt_rounded, '${d.totalCustomers}', 'Customers'),
            const SizedBox(width: 8),
            stat(Icons.currency_rupee_rounded, _trInr(d.totalBusiness), 'Business'),
          ]),
        ]),
      ]),
    );
  }

  // ───────────── Directory ─────────────
  Widget _directoryCard(_TreeData d) {
    final q = _filter.toLowerCase();
    final list = d.associates
        .where((a) => q.isEmpty || a.fullName.toLowerCase().contains(q) || a.loginId.toLowerCase().contains(q) || a.mobile.contains(q))
        .toList();

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Container(
          width: 4,
          height: 22,
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_trGold, _trMaroon], begin: Alignment.topCenter, end: Alignment.bottomCenter),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Text('Team Members', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: _trInk)),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
          decoration: BoxDecoration(color: _trGold.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(20)),
          child: Text('${d.associates.length}',
              style: const TextStyle(color: _trMaroon, fontSize: 12, fontWeight: FontWeight.w900)),
        ),
      ]),
      const SizedBox(height: 12),
      TextField(
        controller: _filterCtrl,
        onChanged: (v) => setState(() => _filter = v),
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _trInk),
        decoration: InputDecoration(
          hintText: 'Filter by name, ID, mobile...',
          hintStyle: const TextStyle(color: _trSlate, fontWeight: FontWeight.w500, fontSize: 13.5),
          prefixIcon: const Icon(Icons.filter_list_rounded, color: _trMaroon),
          suffixIcon: _filter.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18, color: _trSlate),
                  onPressed: () => setState(() {
                    _filter = '';
                    _filterCtrl.clear();
                  }),
                )
              : null,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: _trGold.withValues(alpha: 0.35)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: _trMaroon, width: 1.5),
          ),
        ),
      ),
      const SizedBox(height: 14),
      if (list.isEmpty)
        Container(
          padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _trGold.withValues(alpha: 0.3)),
          ),
          child: Column(children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [_trGold.withValues(alpha: 0.28), _trGold.withValues(alpha: 0.08)]),
              ),
              child: const Icon(Icons.person_search_rounded, size: 30, color: _trMaroon),
            ),
            const SizedBox(height: 12),
            Text(d.associates.isEmpty ? 'No team members yet' : 'No associates found',
                style: const TextStyle(color: _trInk, fontWeight: FontWeight.w900, fontSize: 15)),
          ]),
        )
      else
        for (var i = 0; i < list.length; i++) _associateTile(list[i], last: i == list.length - 1),
    ]);
  }

  Widget _associateTile(TeamAssociateModel a, {bool last = false}) {
    final lead = a.designation.toLowerCase().contains('president') ||
        a.designation.toLowerCase().contains('vice') ||
        a.designation.toLowerCase().contains('general');
    final badge = lead ? const Color(0xFFB0213A) : const Color(0xFF15803D);
    final typeStr = lead ? 'Leadership' : 'Direct Associate';
    final nameStr = a.fullName.trim().isEmpty ? 'Associate' : a.fullName.trim();
    final initialsStr = nameStr.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).take(2).map((p) => p[0].toUpperCase()).join();
    final levelNameStr = formatDesignationDisplay(a.designation);
    final percentVal = _parsePercent(a.designation);
    final customersCount = _getCustomersForAssociate(a).isNotEmpty
        ? _getCustomersForAssociate(a).length
        : a.totalCustomers;
    final businessVal = double.tryParse(a.totalBusiness.replaceAll(RegExp(r'[^\d.]'), '')) ?? 0.0;

    Widget mini(IconData icon, String value, String label) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFFBF8F4),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _trGold.withValues(alpha: 0.2)),
            ),
            child: Column(children: [
              Icon(icon, size: 15, color: _trMaroon),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: _trInk)),
              ),
              Text(label, style: const TextStyle(fontSize: 9.5, color: _trSlate, fontWeight: FontWeight.w700)),
            ]),
          ),
        );

    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // tree connector
        SizedBox(
          width: 22,
          child: Column(children: [
            Expanded(child: Container(width: 2, color: _trGold.withValues(alpha: 0.45))),
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                border: Border.all(color: _trGold, width: 3),
              ),
            ),
            Expanded(child: Container(width: 2, color: last ? Colors.transparent : _trGold.withValues(alpha: 0.45))),
          ]),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _trGold.withValues(alpha: 0.28)),
              boxShadow: [BoxShadow(color: _trMaroon.withValues(alpha: 0.06), blurRadius: 14, offset: const Offset(0, 6))],
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: SweepGradient(colors: [_trGold, _trGoldLight, _trGold, Color(0xFF8B6914), _trGold]),
                  ),
                  child: Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: [_trMaroon, _trDeep]),
                    ),
                    child: Text(initialsStr.isEmpty ? 'A' : initialsStr,
                        style: const TextStyle(color: _trGoldLight, fontWeight: FontWeight.w900, fontSize: 15)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(nameStr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: _trInk)),
                    const SizedBox(height: 4),
                    Wrap(spacing: 6, runSpacing: 4, children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: a.loginId));
                          ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('${a.loginId} copied'), behavior: SnackBarBehavior.floating));
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(color: _trMaroon.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(8)),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Text(a.loginId, style: const TextStyle(fontSize: 10.5, color: _trMaroon, fontWeight: FontWeight.w900)),
                            const SizedBox(width: 4),
                            const Icon(Icons.copy_rounded, size: 10, color: _trMaroon),
                          ]),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(color: badge.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(8)),
                        child: Text(typeStr, style: TextStyle(fontSize: 10, color: badge, fontWeight: FontWeight.w900)),
                      ),
                    ]),
                  ]),
                ),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [_trGold.withValues(alpha: 0.22), _trGold.withValues(alpha: 0.10)]),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.workspace_premium_rounded, size: 13, color: _trMaroon),
                    const SizedBox(width: 4),
                    Text('$levelNameStr • ${percentVal.toStringAsFixed(percentVal % 1 == 0 ? 0 : 2)}%',
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: _trMaroon)),
                  ]),
                ),
                const Spacer(),
                const Icon(Icons.phone_rounded, size: 13, color: _trSlate),
                const SizedBox(width: 3),
                Text(a.mobile, style: const TextStyle(fontSize: 11.5, color: _trSlate, fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                mini(Icons.people_alt_rounded, '$customersCount', 'Customers'),
                const SizedBox(width: 6),
                mini(Icons.account_tree_rounded, '${a.totalDownline}', 'Downlines'),
                const SizedBox(width: 6),
                mini(Icons.currency_rupee_rounded, _trInr(businessVal), 'Business'),
              ]),
              const SizedBox(height: 10),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _openTree(a.loginId),
                  child: Ink(
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [_trMaroon, _trDeep]),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.account_tree_outlined, color: _trGoldLight, size: 17),
                      SizedBox(width: 6),
                      Text('Open Tree', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                      SizedBox(width: 2),
                      Icon(Icons.chevron_right_rounded, color: _trGoldLight, size: 18),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }

  // ───────────── Customers of the opened associate ─────────────
  Widget _customersCard(_TreeData d) {
    final code = d.rootCode.trim().toUpperCase();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Container(
          width: 4,
          height: 22,
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_trGold, _trMaroon], begin: Alignment.topCenter, end: Alignment.bottomCenter),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Text('Customers', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: _trInk)),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
          decoration: BoxDecoration(color: _trGold.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(20)),
          child: Text(_custLoading ? '...' : '${_customers.length}',
              style: const TextStyle(color: _trMaroon, fontSize: 12, fontWeight: FontWeight.w900)),
        ),
      ]),
      const SizedBox(height: 12),
      if (_custLoading)
        ...List.generate(
          2,
          (_) => Container(
            height: 84,
            margin: const EdgeInsets.only(left: 26, bottom: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F1EB),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFF1EAE4)),
            ),
          ),
        )
      else if (_custError != null)
        _custMessage(Icons.wifi_off_rounded, _custError!, const Color(0xFFDC2626), retry: () => _loadCustomers(code, force: true))
      else if (_customers.isEmpty)
        _custMessage(Icons.person_off_rounded, 'No customers registered under $code yet.', _trSlate)
      else
        for (var i = 0; i < _customers.length; i++) _customerTile(_customers[i], last: i == _customers.length - 1),
    ]);
  }

  Widget _customerTile(CustomerRecord c, {bool last = false}) {
    final s = c.status.toLowerCase();
    final sc = (s == 'inactive' || s == 'cancelled')
        ? const Color(0xFFDC2626)
        : (s == 'pending' ? const Color(0xFFD97706) : const Color(0xFF16A34A));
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
              height: last ? 36 : null,
              child: Container(width: 2, color: _trGold.withValues(alpha: 0.5)),
            ),
            Positioned(top: 36, left: 12, right: 0, child: Container(height: 2, color: _trGold.withValues(alpha: 0.5))),
            Positioned(
              top: 30,
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white, border: Border.all(color: _trGold, width: 3)),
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
              border: Border.all(color: _trGold.withValues(alpha: 0.28)),
              boxShadow: [BoxShadow(color: _trMaroon.withValues(alpha: 0.06), blurRadius: 14, offset: const Offset(0, 6))],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => _showCustomerSheet(c),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      Container(
                        width: 42,
                        height: 42,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(colors: [Color(0xFFFFF9EE), Color(0xFFF6E7C8)]),
                          border: Border.all(color: _trGold.withValues(alpha: 0.7), width: 1.5),
                        ),
                        child: Text(initials.isEmpty ? 'C' : initials,
                            style: const TextStyle(color: _trMaroon, fontWeight: FontWeight.w900, fontSize: 14)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: _trInk)),
                          const SizedBox(height: 3),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(color: _trMaroon.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(8)),
                            child: Text(c.customerId.isNotEmpty ? c.customerId : 'N/A',
                                style: const TextStyle(fontSize: 10.5, color: _trMaroon, fontWeight: FontWeight.w900)),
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
                      const Icon(Icons.phone_rounded, size: 13, color: _trSlate),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(c.mobile.isNotEmpty ? '+91 ${c.mobile}' : '—',
                            style: const TextStyle(fontSize: 12, color: _trInk, fontWeight: FontWeight.w700)),
                      ),
                      const Icon(Icons.event_rounded, size: 13, color: _trSlate),
                      const SizedBox(width: 4),
                      Text(c.joiningDate.isNotEmpty ? c.joiningDate : '—',
                          style: const TextStyle(fontSize: 11.5, color: _trSlate, fontWeight: FontWeight.w700)),
                      const SizedBox(width: 6),
                      const Icon(Icons.chevron_right_rounded, size: 18, color: _trMaroon),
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

  void _showCustomerSheet(CustomerRecord c) {
    Widget row(IconData i, String label, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(children: [
            Icon(i, size: 18, color: _trMaroon),
            const SizedBox(width: 10),
            SizedBox(width: 92, child: Text(label, style: const TextStyle(fontSize: 12.5, color: _trSlate, fontWeight: FontWeight.w700))),
            Expanded(
              child: Text(v.trim().isEmpty ? 'N/A' : v,
                  style: const TextStyle(fontSize: 13, color: _trInk, fontWeight: FontWeight.w800)),
            ),
          ]),
        );
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Center(
              child: Container(width: 42, height: 4, decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(4))),
            ),
            const SizedBox(height: 14),
            Text(c.fullName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: _trMaroon)),
            const SizedBox(height: 2),
            Text(c.customerId, style: const TextStyle(fontSize: 12, color: _trSlate, fontWeight: FontWeight.w700)),
            const Divider(height: 22),
            row(Icons.phone_rounded, 'Mobile', c.mobile.isNotEmpty ? '+91 ${c.mobile}' : ''),
            row(Icons.email_outlined, 'Email', c.email),
            row(Icons.person_pin_outlined, 'Associate', '${c.associateName} (${c.associateId})'),
            row(Icons.event_rounded, 'Joined', c.joiningDate),
            row(Icons.location_on_outlined, 'Address', c.address),
            row(Icons.verified_outlined, 'Status', c.status),
          ]),
        ),
      ),
    );
  }

  Widget _custMessage(IconData icon, String text, Color color, {VoidCallback? retry}) => Container(
        padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: _trGold.withValues(alpha: 0.3)),
        ),
        child: Column(children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color.withValues(alpha: 0.10)),
            child: Icon(icon, size: 28, color: color),
          ),
          const SizedBox(height: 10),
          Text(text, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, color: _trInk, fontSize: 13)),
          if (retry != null) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: _trMaroon, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              onPressed: retry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Retry', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ]),
      );

  Widget _treeSkeleton() {
    Widget bar(double w, double h) => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(color: const Color(0xFFF1EAE4), borderRadius: BorderRadius.circular(8)),
        );
    return Column(children: [
      Container(
        height: 150,
        decoration: BoxDecoration(color: const Color(0xFFF1EAE4), borderRadius: BorderRadius.circular(24)),
      ),
      const SizedBox(height: 16),
      for (var i = 0; i < 3; i++)
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFF1EAE4)),
          ),
          child: Row(children: [
            Container(width: 46, height: 46, decoration: const BoxDecoration(color: Color(0xFFF1EAE4), shape: BoxShape.circle)),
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
    ]);
  }

  Widget _errorBox() => Container(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFDC2626).withValues(alpha: 0.3)),
        ),
        child: Column(children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFFDC2626).withValues(alpha: 0.10)),
            child: const Icon(Icons.wifi_off_rounded, size: 30, color: Color(0xFFDC2626)),
          ),
          const SizedBox(height: 12),
          Text(_errorMessage ?? 'Error',
              textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, color: _trInk)),
          const SizedBox(height: 14),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: _trMaroon,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: _loadTreeData,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Retry', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final activeQuery = _searchCtrl.text.trim().toUpperCase();
    final isRootQuery = activeQuery == 'ROOT' || activeQuery.isEmpty;

    // Stats calculations
    int totalCustomersCount = _allCustomers.isNotEmpty ? _allCustomers.length : 0;
    double totalBusinessVal = 0.0;
    for (final a in _associates) {
      if (_allCustomers.isEmpty) {
        totalCustomersCount += a.totalCustomers;
      }
      final bVal = double.tryParse(a.totalBusiness.replaceAll(RegExp(r'[^\d.]'), '')) ?? 0.0;
      totalBusinessVal += bVal;
    }

    final treeData = _TreeData(
      rootName: isRootQuery ? 'Adi Shakti Head Office' : 'Associate $activeQuery',
      rootCode: activeQuery.isEmpty ? 'ROOT' : activeQuery,
      isCompanyRoot: isRootQuery,
      directCount: _associates.length,
      totalCustomers: totalCustomersCount,
      totalBusiness: totalBusinessVal,
      associates: _associates,
    );

    return Scaffold(
      drawer: const AdminDrawer(),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        leading: Builder(
          builder: (builderContext) => IconButton(
            icon: const Icon(Icons.menu_rounded, color: AppColors.text, size: 28),
            onPressed: () => Scaffold.of(builderContext).openDrawer(),
          ),
        ),
        title: Row(
          children: [
            Image.asset(
              AppAssets.logo,
              height: 40,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.home_work_rounded,
                color: AppColors.maroon,
                size: 28,
              ),
            ),
            const SizedBox(width: 8),
            const Flexible(
              child: Text(
                'Team Management',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none_rounded, color: AppColors.text, size: 26),
            onPressed: () => context.go('/notifications'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadTreeData,
          color: AppColors.maroon,
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              _searchCard(),
              const SizedBox(height: 16),
              if (_isLoading)
                _treeSkeleton()
              else if (_errorMessage != null)
                _errorBox()
              else ...[
                _rootCard(treeData),
                const SizedBox(height: 20),
                if (!treeData.isCompanyRoot) ...[
                  _customersCard(treeData),
                  if (treeData.associates.isNotEmpty) const SizedBox(height: 20),
                ],
                if (treeData.isCompanyRoot || treeData.associates.isNotEmpty) _directoryCard(treeData),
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

const _trMaroon = Color(0xFF6B0F1A);
const _trDeep = Color(0xFF380808);
const _trGold = Color(0xFFD4AF37);
const _trGoldLight = Color(0xFFFFE08A);
const _trInk = Color(0xFF1E293B);
const _trSlate = Color(0xFF64748B);
