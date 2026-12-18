import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../admin_associate_models/associate_model.dart';
import '../../../../core/storage/session_storage.dart';
import '../../common/associate_api.dart';
import '../models/associate_tree_node_model.dart';
import '../services/associate_team_service.dart';
import '../widgets/binary_tree_node_widget.dart';

class AssociateBinaryTreeViewScreen extends StatefulWidget {
  const AssociateBinaryTreeViewScreen({super.key});

  @override
  State<AssociateBinaryTreeViewScreen> createState() => _AssociateBinaryTreeViewScreenState();
}

class _AssociateBinaryTreeViewScreenState extends State<AssociateBinaryTreeViewScreen> {
  AssociateTreeNodeModel _binaryTreeRoot = const AssociateTreeNodeModel(id: '', name: 'Loading...', designation: '');
  bool _isLoading = false;
  bool _fromSponsorData = false;

  @override
  void initState() {
    super.initState();
    _loadBinaryData();
  }

  static double _amount(String v) => double.tryParse(v.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0;

  /// API JSON node -> model (leftChild / rightChild recursive)
  static AssociateTreeNodeModel? _fromJson(dynamic d, int level) {
    if (d is! Map) return null;
    final j = Map<String, dynamic>.from(d);
    final p = AssociateApi.pick;
    return AssociateTreeNodeModel(
      id: p(j, ['id', 'loginId', 'associateCode', 'associateId']),
      name: p(j, ['name', 'fullName', 'associateName'], 'Vacant'),
      designation: p(j, ['designation', 'rank'], ''),
      joinDate: AssociateApi.niceDate(p(j, ['joinDate', 'joiningDate', 'createdAt'])),
      mobile: p(j, ['mobile']),
      status: p(j, ['status'], 'Active'),
      level: level,
      leftBV: AssociateApi.rupees(p(j, ['leftBV', 'leftBusiness'], '0')),
      rightBV: AssociateApi.rupees(p(j, ['rightBV', 'rightBusiness'], '0')),
      totalBusiness: AssociateApi.rupees(p(j, ['totalBusiness', 'networkBusiness'], '0')),
      leftChild: _fromJson(j['leftChild'] ?? j['left'], level + 1),
      rightChild: _fromJson(j['rightChild'] ?? j['right'], level + 1),
    );
  }

  Future<void> _loadBinaryData() async {
    setState(() => _isLoading = true);
    AssociateTreeNodeModel? root;
    var fromSponsor = false;

    // 1) Binary tree API (if backend has it)
    try {
      root = _fromJson(AssociateApi.objectOf(await AssociateApi.get(AssociateEndpoints.binaryTree)), 0);
      if (root != null && root.id.isEmpty) root = null;
    } catch (_) {}

    // 2) Build from live team data (sponsor relation): first two directs = left / right leg
    if (root == null) {
      fromSponsor = true;
      final me = ((await SessionStorage.getUserId()) ?? '').trim().toUpperCase();
      final myName = ((await SessionStorage.getUserName()) ?? '').trim();
      List<AssociateRecord> all = const [];
      try {
        all = await AssociateTeamService.everyone(force: true);
      } catch (_) {}
      final bySponsor = <String, List<AssociateRecord>>{};
      AssociateRecord? self;
      for (final a in all) {
        if (a.loginId.trim().toUpperCase() == me) self = a;
        bySponsor.putIfAbsent(a.sponsorId.trim().toUpperCase(), () => []).add(a);
      }

      double legBusiness(AssociateRecord a, Set<String> seen) {
        final id = a.loginId.trim().toUpperCase();
        if (!seen.add(id)) return 0;
        var t = _amount(a.networkBusiness);
        for (final c in bySponsor[id] ?? const <AssociateRecord>[]) {
          t += legBusiness(c, seen);
        }
        return t;
      }

      AssociateTreeNodeModel vacant(int level) =>
          AssociateTreeNodeModel(id: '', name: 'Vacant', designation: 'Open position', status: 'Vacant', level: level);

      AssociateTreeNodeModel node(AssociateRecord a, int level, Set<String> seen) {
        final id = a.loginId.trim().toUpperCase();
        seen.add(id);
        final kids = (bySponsor[id] ?? const <AssociateRecord>[]).where((k) => !seen.contains(k.loginId.trim().toUpperCase())).toList();
        final left = kids.isNotEmpty ? kids[0] : null;
        final right = kids.length > 1 ? kids[1] : null;
        return AssociateTreeNodeModel(
          id: a.loginId,
          name: a.fullName.trim().isEmpty ? a.loginId : a.fullName.trim(),
          designation: a.designation,
          joinDate: a.joiningDate,
          mobile: a.mobile,
          status: a.status,
          level: level,
          totalBusiness: AssociateApi.rupees(_amount(a.networkBusiness)),
          leftBV: AssociateApi.rupees(left == null ? 0 : legBusiness(left, {...seen})),
          rightBV: AssociateApi.rupees(right == null ? 0 : legBusiness(right, {...seen})),
          leftChild: level >= 3 ? null : (left == null ? vacant(level + 1) : node(left, level + 1, seen)),
          rightChild: level >= 3 ? null : (right == null ? vacant(level + 1) : node(right, level + 1, seen)),
        );
      }

      final meRecord = self ??
          AssociateRecord(
            id: '',
            loginId: me,
            firstName: myName.isEmpty ? me : myName,
            mobile: '',
            address: '',
            sponsorId: '',
            sponsorName: '',
            designation: 'Associate',
            joiningDate: '',
            directPercentage: '',
            networkBusiness: '0',
            status: 'Active',
          );
      root = node(meRecord, 0, <String>{});
    }

    if (!mounted) return;
    setState(() {
      _binaryTreeRoot = root!;
      _fromSponsorData = fromSponsor;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Card with Left/Right Volume Summary
          Card(
            elevation: 3,
            shadowColor: AppColors.maroon.withValues(alpha: 0.10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: AppColors.line),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          DecoratedBox(
                            decoration: BoxDecoration(gradient: AppColors.heroGradient, borderRadius: BorderRadius.all(Radius.circular(12))),
                            child: SizedBox(width: 40, height: 40, child: Icon(Icons.alt_route_outlined, color: AppColors.goldLight, size: 20)),
                          ),
                          SizedBox(width: 4),
                          SizedBox(width: 8),
                          Text(
                            'Binary Genealogy Tree',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.deepMaroon),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.refresh_rounded, color: AppColors.maroon),
                        onPressed: _loadBinaryData,
                        tooltip: 'Refresh Tree',
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Binary leg placement visualization with Business Volume (BV) tracking.',
                    style: TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                  if (_fromSponsorData) ...[
                    const SizedBox(height: 6),
                    const Text(
                      'Built from your live team list: your first two direct associates are shown as left and right legs.',
                      style: TextStyle(color: AppColors.muted, fontSize: 11, fontStyle: FontStyle.italic),
                    ),
                  ],
                  const SizedBox(height: 14),
                  const Divider(height: 1),
                  const SizedBox(height: 12),

                  // Volume Summary Row
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF3F5E78).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFF3F5E78).withValues(alpha: 0.3)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('LEFT LEG VOLUME', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFF3F5E78))),
                              const SizedBox(height: 2),
                              Text(_binaryTreeRoot.leftBV, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF3F5E78))),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2F7D52).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFF2F7D52).withValues(alpha: 0.3)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('RIGHT LEG VOLUME', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFF2F7D52))),
                              const SizedBox(height: 2),
                              Text(_binaryTreeRoot.rightBV, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF2F7D52))),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Binary Tree View
          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(color: AppColors.maroon),
              ),
            )
          else
            Card(
              elevation: 3,
              shadowColor: AppColors.maroon.withValues(alpha: 0.10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: AppColors.line),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: BinaryTreeNodeWidget(
                  node: _binaryTreeRoot,
                  isRoot: true,
                ),
              ),
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
