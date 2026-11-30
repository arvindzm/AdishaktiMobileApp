import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../admin_associate_models/associate_model.dart';
import '../../admin_associate_services/associate_service.dart';
import '../../admin_masters_models/masters_model.dart';
import '../../admin_masters_services/masters_service.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

/// Admin > Masters – same flow as the website:
/// 1 Project → 2 Sector → 3 Block → 4 Size → 5 PLC → 6 Plot → 7 Bank
/// Every step: header card, add/edit form, and live list (search, edit, delete) from the backend.
class MastersWorkflowScreen extends StatefulWidget {
  const MastersWorkflowScreen({super.key, this.initialStep = 0});

  final int initialStep;

  @override
  State<MastersWorkflowScreen> createState() => _MastersWorkflowScreenState();
}

class _MastersWorkflowScreenState extends State<MastersWorkflowScreen> {
  // ───────── data ─────────
  List<ProjectMaster> _projects = [];
  List<SectorMaster> _sectors = [];
  List<BlockMaster> _blocks = [];
  List<PlotSizeMaster> _sizes = [];
  List<PlcMaster> _plcs = [];
  List<PlotMasterItem> _plots = [];
  List<BankMaster> _banks = [];

  late int _step;
  bool _loading = true;
  bool _saving = false;
  String? _editingId; // id of the record being edited (null = add mode)
  String _search = '';
  String _siteFilter = ''; // project id filter for sector / block lists

  // ───────── form controllers ─────────
  final _projectName = TextEditingController();
  final _projectLocation = TextEditingController();
  final _sectorName = TextEditingController();
  final _blockName = TextEditingController();
  final _width = TextEditingController();
  final _height = TextEditingController();
  final _plcName = TextEditingController();
  final _plcCharge = TextEditingController();
  final _plotNo = TextEditingController();
  final _plotPrice = TextEditingController();
  final _bankName = TextEditingController();
  final _bankBranch = TextEditingController();
  final _bankAccount = TextEditingController();
  final _bankIfsc = TextEditingController();
  final _searchCtrl = TextEditingController();
  final _stepScroll = ScrollController();

  /// Keep the active step visible in the stepper (e.g. "8 Charges" opened from the drawer).
  void _scrollStepIntoView() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_stepScroll.hasClients) return;
      final target = (_step * 118.0 - 60).clamp(0.0, _stepScroll.position.maxScrollExtent);
      _stepScroll.animateTo(target, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    });
  }

  String? _selProjectId;
  String? _selSectorId;
  String? _selBlockId;
  String? _selSizeId;
  String _sizeUnit = 'Sq/Ft'; // Measurement Unit: 'Sq/Ft' or 'Sq/M'

  // Plot Master (website: rate, status, plot series, applicable PLC)
  final _plotRate = TextEditingController();
  final _plotPrefix = TextEditingController(text: 'P-');
  final _plotFrom = TextEditingController(text: '1');
  final _plotTo = TextEditingController(text: '1');
  String _plotStatus = 'Available';
  final Set<String> _plotPlcIds = {};

  // Set Charges (TDS % + Admin Charge %)
  final _tds = TextEditingController();
  final _adminCharge = TextEditingController();
  ChargesSettings? _chargesNow;
  List<ChargesSettings> _chargeHistory = [];
  bool _chargesLoading = false;
  String? _chargesError;

  // Bank Master (website: associate + bank details)
  final _bankMobile = TextEditingController();
  final _bankEmail = TextEditingController();
  final _assocSearch = TextEditingController();
  List<AssociateRecord> _associates = [];
  AssociateRecord? _selAssociate;
  bool _assocLoaded = false;

  static const _steps = [
    (Icons.domain_rounded, 'Project'),
    (Icons.map_outlined, 'Sector'),
    (Icons.grid_on_rounded, 'Block'),
    (Icons.aspect_ratio_rounded, 'Size'),
    (Icons.star_outline_rounded, 'PLC'),
    (Icons.home_work_outlined, 'Plot'),
    (Icons.account_balance_rounded, 'Bank'),
    (Icons.percent_rounded, 'Charges'),
  ];

  @override
  void initState() {
    super.initState();
    _step = widget.initialStep.clamp(0, _steps.length - 1);
    _width.addListener(() => setState(() {}));
    _height.addListener(() => setState(() {}));
    for (final c in [_plotRate, _plotFrom, _plotTo, _plotPrefix, _assocSearch]) {
      c.addListener(() {
        if (mounted) setState(() {});
      });
    }
    if (_step == 6) _loadAssociates();
    if (_step == 7) _loadCharges();
    _scrollStepIntoView();
    _loadAll();
  }

  @override
  void didUpdateWidget(covariant MastersWorkflowScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialStep != widget.initialStep) _goStep(widget.initialStep.clamp(0, _steps.length - 1));
  }

  @override
  void dispose() {
    for (final c in [
      _projectName, _projectLocation, _sectorName, _blockName, _width, _height, _plcName, _plcCharge,
      _plotNo, _plotPrice, _bankName, _bankBranch, _bankAccount, _bankIfsc, _searchCtrl,
      _plotRate, _plotPrefix, _plotFrom, _plotTo, _bankMobile, _bankEmail, _assocSearch, _tds, _adminCharge,
    ]) {
      c.dispose();
    }
    _stepScroll.dispose();
    super.dispose();
  }

  // ═════════════════════════ DATA ═════════════════════════
  /// Loads the masters PROGRESSIVELY: each list shows as soon as it arrives,
  /// and if the server is not reachable we stop at once and show the error (no long spinner).
  Future<void> _loadAll() async {
    setState(() => _loading = true);
    String msgOf(Object e) => e.toString().replaceFirst('Exception: ', '');

    // 1. Projects first (everything else needs them)
    try {
      final projects = await MastersService.fetchProjects();
      if (!mounted) return;
      setState(() {
        _projects = projects;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _toast(msgOf(e), error: true);
      if (msgOf(e).toLowerCase().contains('not reachable')) return; // server down -> don't wait for the rest
    }

    // 2. The rest in parallel – each list updates on its own
    String? firstError;
    void fail(Object e) => firstError ??= msgOf(e);
    await Future.wait([
      MastersService.fetchAllSectors(_projects).then((v) async {
        if (mounted) setState(() => _sectors = v);
        final blocks = await MastersService.fetchAllBlocks(_projects, v);
        if (mounted) setState(() => _blocks = blocks);
      }).catchError(fail),
      MastersService.fetchPlotSizes().then((v) {
        if (mounted) setState(() => _sizes = v);
      }).catchError(fail),
      MastersService.fetchPlcs().then((v) {
        if (mounted) setState(() => _plcs = v);
      }).catchError(fail),
      MastersService.fetchPlots().then((v) {
        if (mounted) setState(() => _plots = v);
      }).catchError(fail),
      MastersService.fetchBanks().then((v) {
        if (mounted) setState(() => _banks = v);
      }).catchError(fail),
    ]);
    if (firstError != null && mounted) _toast(firstError!, error: true);
  }

  void _toast(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: error ? const Color(0xFFDC2626) : const Color(0xFF15803D),
      ));
  }

  Future<void> _loadAssociates() async {
    if (_assocLoaded) return;
    _assocLoaded = true;
    try {
      final lists = await Future.wait([
        AssociateService.fetchDirectAssociates().catchError((_) => <AssociateRecord>[]),
        AssociateService.fetchLevelAssociates().catchError((_) => <AssociateRecord>[]),
      ]);
      final seen = <String>{};
      final all = <AssociateRecord>[];
      for (final l in lists) {
        for (final a in l) {
          if (seen.add(a.loginId.toUpperCase())) all.add(a);
        }
      }
      if (mounted) setState(() => _associates = all);
    } catch (_) {
      _assocLoaded = false;
    }
  }

  Future<void> _loadCharges() async {
    setState(() {
      _chargesLoading = true;
      _chargesError = null;
    });
    try {
      final (now, history) = await MastersService.fetchCharges();
      if (!mounted) return;
      setState(() {
        _chargesNow = now;
        _chargeHistory = history;
        _tds.text = now == null ? '' : _pct(now.tds);
        _adminCharge.text = now == null ? '' : _pct(now.adminCharge);
      });
    } catch (e) {
      if (mounted) setState(() => _chargesError = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _chargesLoading = false);
    }
  }

  static String _pct(double v) => v % 1 == 0 ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  static String _niceDate(String raw) {
    final d = DateTime.tryParse(raw)?.toLocal();
    if (d == null) return raw;
    const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    return '${d.day} ${m[d.month - 1]} ${d.year}, $h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'am' : 'pm'}';
  }

  Future<void> _saveCharges() async {
    final tds = double.tryParse(_tds.text.trim());
    final adm = double.tryParse(_adminCharge.text.trim());
    if (tds == null || tds < 0 || tds > 100) return _toast('TDS (%) must be between 0 and 100', error: true);
    if (adm == null || adm < 0 || adm > 100) return _toast('Admin Charge (%) must be between 0 and 100', error: true);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Update Charges?', style: TextStyle(fontWeight: FontWeight.w900, color: _mMaroon)),
        content: Text('TDS ${_pct(tds)}% and Admin Charge ${_pct(adm)}% will apply only to NEW eligible commissions.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _mMaroon),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save & Update'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _saving = true);
    try {
      await MastersService.saveCharges(tds, adm);
      _toast('Charges updated successfully');
      await _loadCharges();
    } catch (e) {
      _toast(e.toString().replaceFirst('Exception: ', ''), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _goStep(int i) {
    if (i == 6) _loadAssociates();
    if (i == 7) _loadCharges();
    _scrollStepIntoView();
    setState(() {
      _step = i;
      _search = '';
      _searchCtrl.clear();
      _siteFilter = '';
    });
    _resetForm();
  }

  void _resetForm() {
    setState(() {
      _editingId = null;
      for (final c in [
        _projectName, _projectLocation, _sectorName, _blockName, _width, _height, _plcName, _plcCharge,
        _plotNo, _plotPrice, _bankName, _bankBranch, _bankAccount, _bankIfsc,
      ]) {
        c.clear();
      }
      _selProjectId = null;
      _selSectorId = null;
      _selBlockId = null;
      _selSizeId = null;
      _sizeUnit = 'Sq/Ft';
      _plotRate.clear();
      _plotPrefix.text = 'P-';
      _plotFrom.text = '1';
      _plotTo.text = '1';
      _plotStatus = 'Available';
      _plotPlcIds.clear();
      _bankMobile.clear();
      _bankEmail.clear();
      _assocSearch.clear();
      _selAssociate = null;
    });
  }

  /// Sectors of a site – matched by site ID or by site NAME (backend may send either).
  List<SectorMaster> _sectorsOf(String? projectId) {
    if (projectId == null || projectId.isEmpty) return const [];
    final name = _projectName_(projectId).trim().toLowerCase();
    return _sectors
        .where((s) => s.projectId == projectId || (name.isNotEmpty && s.projectName.trim().toLowerCase() == name))
        .toList();
  }

  PlotSizeMaster? get _selSize {
    final m = _sizes.where((x) => x.id == _selSizeId);
    return m.isEmpty ? null : m.first;
  }

  double get _plotBasic => (_selSize?.areaSqFt ?? 0) * (double.tryParse(_plotRate.text.trim()) ?? 0);
  double _plcAmount(PlcMaster p) => _plotBasic * p.chargePercent / 100;
  double get _plotPlcTotal => _plcs.where((p) => _plotPlcIds.contains(p.id)).fold(0.0, (a, p) => a + _plcAmount(p));
  double get _plotTotal => _plotBasic + _plotPlcTotal;
  int get _plotFromN => int.tryParse(_plotFrom.text.trim()) ?? 0;
  int get _plotToN => int.tryParse(_plotTo.text.trim()) ?? 0;
  int get _plotCount => (_plotToN >= _plotFromN && _plotFromN > 0) ? _plotToN - _plotFromN + 1 : 0;

  static String _rs(double v) {
    final s = v.toStringAsFixed(2);
    final parts = s.split('.');
    var n = parts[0];
    if (n.length > 3) {
      final last3 = n.substring(n.length - 3);
      var rest = n.substring(0, n.length - 3);
      final buf = <String>[];
      while (rest.length > 2) {
        buf.insert(0, rest.substring(rest.length - 2));
        rest = rest.substring(0, rest.length - 2);
      }
      if (rest.isNotEmpty) buf.insert(0, rest);
      n = '${buf.join(',')},$last3';
    }
    return '₹$n.${parts[1]}';
  }

  double get _area {
    final w = double.tryParse(_width.text.trim()) ?? 0;
    final h = double.tryParse(_height.text.trim()) ?? 0;
    return w * h;
  }

  String _projectName_(String id) {
    final m = _projects.where((p) => p.id == id);
    return m.isEmpty ? '' : m.first.name;
  }

  // ═════════════════════════ SAVE ═════════════════════════
  Future<void> _save() async {
    if (_saving) return;
    String? err;
    switch (_step) {
      case 0:
        if (_projectName.text.trim().isEmpty) err = 'Please enter Site / Project name';
      case 1:
        if (_selProjectId == null) err = 'Please select a Site';
        if (_sectorName.text.trim().isEmpty) err ??= 'Please enter Sector name';
      case 2:
        if (_selProjectId == null) err = 'Please select a Site';
        if (_blockName.text.trim().isEmpty) err ??= 'Please enter Block name';
      case 3:
        if (_area <= 0) err = 'Please enter Width and Height';
      case 4:
        if (_plcName.text.trim().isEmpty) err = 'Please enter PLC name';
        if (double.tryParse(_plcCharge.text.trim()) == null) err ??= 'Please enter PLC charge %';
      case 5:
        if (_selProjectId == null) err = 'Please select a Site';
        if (_selBlockId == null) err ??= 'Please select a Block';
        if (_selSizeId == null) err ??= 'Please select a Plot Size';
        if ((double.tryParse(_plotRate.text.trim()) ?? 0) <= 0) err ??= 'Please enter Rate per Sq/Ft';
        if (_editingId == null && _plotCount <= 0) err ??= 'From Plot / To Plot is not valid';
        if (_editingId == null && _plotCount > 1000) err ??= 'Max 1000 plots at a time';
        if (_editingId != null && _plotNo.text.trim().isEmpty) err ??= 'Please enter Plot number';
      case 6:
        if (_selProjectId == null) err = 'Please select a Site / Project';
        if (_selAssociate == null) err ??= 'Please select an Associate';
        if (_bankName.text.trim().isEmpty) err ??= 'Please enter Bank name';
        if (_bankAccount.text.trim().isEmpty) err ??= 'Please enter Account No';
        if (_bankIfsc.text.trim().isEmpty) err ??= 'Please enter IFSC Code';
        if (_bankBranch.text.trim().isEmpty) err ??= 'Please enter Branch';
    }
    if (err != null) {
      _toast(err, error: true);
      return;
    }

    setState(() => _saving = true);
    final id = _editingId;
    try {
      switch (_step) {
        case 0:
          final p = ProjectMaster(id: id ?? '', name: _projectName.text.trim(), address: _projectLocation.text.trim());
          id == null ? await MastersService.saveProject(p) : await MastersService.updateProject(id, p);
        case 1:
          final s = SectorMaster(
            id: id ?? '',
            projectId: _selProjectId!,
            projectName: _projectName_(_selProjectId!),
            name: _sectorName.text.trim(),
          );
          id == null ? await MastersService.createSector(s) : await MastersService.updateSector(id, s);
        case 2:
          final sec = _sectors.where((x) => x.id == _selSectorId);
          final b = BlockMaster(
            id: id ?? '',
            projectId: _selProjectId!,
            projectName: _projectName_(_selProjectId!),
            sectorId: _selSectorId ?? '',
            sectorName: sec.isEmpty ? '' : sec.first.name,
            name: _blockName.text.trim(),
          );
          id == null ? await MastersService.createBlock(b) : await MastersService.updateBlock(id, b);
        case 3:
          final s = PlotSizeMaster(
            id: id ?? '',
            widthFt: double.tryParse(_width.text.trim()) ?? 0,
            heightFt: double.tryParse(_height.text.trim()) ?? 0,
            areaSqFt: _area,
          );
          id == null
              ? await MastersService.savePlotSize(s, unit: _sizeUnit)
              : await MastersService.updatePlotSize(id, s, unit: _sizeUnit);
        case 4:
          final p = PlcMaster(id: id ?? '', name: _plcName.text.trim(), chargePercent: double.parse(_plcCharge.text.trim()));
          id == null ? await MastersService.savePlc(p) : await MastersService.updatePlc(id, p);
        case 5:
          String nameOf<T>(List<T> l, String? sel, String Function(T) idOf, String Function(T) n) {
            final m = l.where((x) => idOf(x) == sel);
            return m.isEmpty ? '' : n(m.first);
          }
          final siteName = _projectName_(_selProjectId!);
          final sectorName = nameOf<SectorMaster>(_sectors, _selSectorId, (x) => x.id, (x) => x.name);
          final blockName = nameOf<BlockMaster>(_blocks, _selBlockId, (x) => x.id, (x) => x.name);
          final size = _selSize!;
          final rate = double.tryParse(_plotRate.text.trim()) ?? 0;
          final chosen = _plcs.where((p) => _plotPlcIds.contains(p.id)).toList();
          Map<String, dynamic> body(String plotNo) => {
            'site': _selProjectId, 'siteId': _selProjectId, 'projectId': _selProjectId,
            'siteName': siteName, 'projectName': siteName,
            if (_selSectorId != null) 'sector': _selSectorId,
            if (_selSectorId != null) 'sectorId': _selSectorId,
            'sectorName': sectorName,
            'block': _selBlockId, 'blockId': _selBlockId, 'blockName': blockName,
            'plotSize': size.id, 'plotSizeId': size.id, 'size': size.displayName,
            'plotArea': size.areaSqFt, 'area': size.areaSqFt, 'unit': MastersService.sizeUnit(size.id),
            'rate': rate, 'ratePerSqFt': rate, 'basicRate': rate,
            'basicAmount': _plotBasic, 'basicPrice': _plotBasic,
            'plcs': [
              for (final p in chosen)
                {'plc': p.id, 'plcId': p.id, 'plcName': p.name, 'percentage': p.chargePercent, 'amount': _plcAmount(p)}
            ],
            'plcIds': [for (final p in chosen) p.id],
            'plcAmount': _plotPlcTotal,
            'totalAmount': _plotTotal, 'totalPrice': _plotTotal, 'price': _plotTotal,
            'status': _plotStatus,
            'plotNumber': plotNo, 'plotNo': plotNo,
            // ── Field names of the backend Plot Master API ──
            'number': plotNo,
            'plotType': 'Residential',
            'plotRate': rate, 'ratePerUnit': rate,
            'plotSizeLabel': size.displayName,
            'plotAmount': _plotBasic,
            'totalCost': _plotTotal,
            'bookingAmount': 0,
            'allotmentPercent': 0,
            'applicablePlcIds': [for (final p in chosen) p.id],
            'plcNames': chosen.map((p) => p.name).join(', '),
            'plcName': chosen.isEmpty ? '' : chosen.first.name,
            'plcId': chosen.isEmpty ? '' : chosen.first.id,
            'customerName': '',
          };
          if (id != null) {
            await MastersService.updatePlotRaw(id, body(_plotNo.text.trim()));
          } else {
            final prefix = _plotPrefix.text.trim();
            final made = await MastersService.createPlotsBulk([
              for (var n = _plotFromN; n <= _plotToN; n++) body('$prefix$n'),
            ]);
            _toast('$made plot(s) generated successfully');
          }
        case 6:
          final a = _selAssociate!;
          final bankSite = _projectName_(_selProjectId!);
          await MastersService.createBank({
            // ── Field names of the backend Bank Master API ──
            'projectId': _selProjectId, 'siteName': bankSite, 'projectName': bankSite,
            'accountHolder': a.fullName,
            'address': _bankBranch.text.trim(), 'bankAddress': _bankBranch.text.trim(),
            'status': 'Active',
            'associate': a.loginId, 'associateId': a.loginId, 'loginId': a.loginId,
            'associateName': a.fullName, 'accountHolderName': a.fullName,
            'bankName': _bankName.text.trim(),
            'accountNo': _bankAccount.text.trim(), 'accountNumber': _bankAccount.text.trim(),
            'ifsc': _bankIfsc.text.trim().toUpperCase(), 'ifscCode': _bankIfsc.text.trim().toUpperCase(),
            'branch': _bankBranch.text.trim(), 'branchName': _bankBranch.text.trim(),
            'mobile': _bankMobile.text.trim(), 'registeredMobile': _bankMobile.text.trim(),
            'email': _bankEmail.text.trim(),
          });
      }
      if (!(_step == 5 && id == null)) {
        _toast(id == null ? '${_steps[_step].$2} saved successfully' : '${_steps[_step].$2} updated successfully');
      }
      _resetForm();
      await _loadAll();
    } catch (e) {
      _toast(e.toString().replaceFirst('Exception: ', ''), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete(String id, String label) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete?', style: TextStyle(fontWeight: FontWeight.w900, color: _mMaroon)),
        content: Text('Are you sure you want to delete "$label"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      switch (_step) {
        case 0:
          await MastersService.deleteProject(id);
        case 1:
          await MastersService.deleteSector(id);
        case 2:
          await MastersService.deleteBlock(id);
        case 3:
          await MastersService.deletePlotSize(id);
        case 4:
          await MastersService.deletePlc(id);
        case 5:
          await MastersService.deletePlot(id);
        case 6:
          await MastersService.deleteBank(id);
      }
      _toast('Deleted successfully');
      await _loadAll();
    } catch (e) {
      _toast(e.toString().replaceFirst('Exception: ', ''), error: true);
    }
  }

  // ═════════════════════════ UI ═════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _mCream,
      drawer: const AdminDrawer(),
      appBar: AdminPremiumAppBar(title: 'Masters • ${_steps[_step].$2}', icon: _steps[_step].$1),
      bottomNavigationBar: const AdminBottomNavBar(currentIndex: 0),
      body: RefreshIndicator(
        color: _mMaroon,
        onRefresh: _loadAll,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            _stepper(),
            const SizedBox(height: 14),
            _headerCard(),
            const SizedBox(height: 14),
            if (_step == 7) ...[
              _chargesCard(),
              const SizedBox(height: 14),
              _chargesHistoryCard(),
            ] else ...[
              _formCard(),
              const SizedBox(height: 14),
              _listCard(),
            ],
          ],
        ),
      ),
    );
  }

  // ───────── stepper (1 Project → 7 Bank) ─────────
  Widget _stepper() => Container(
    height: 58,
    decoration: _cardDeco(),
    child: ListView.separated(
      controller: _stepScroll,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      itemCount: _steps.length,
      separatorBuilder: (_, __) => const Center(
        child: Icon(Icons.chevron_right_rounded, size: 16, color: Color(0xFFCBD5E1)),
      ),
      itemBuilder: (_, i) {
        final active = i == _step;
        return InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            HapticFeedback.selectionClick();
            _goStep(i);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: active ? _mMaroon.withValues(alpha: 0.08) : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: active ? _mMaroon.withValues(alpha: 0.35) : Colors.transparent),
            ),
            child: Row(children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: active ? const LinearGradient(colors: [_mMaroon, _mDeep]) : null,
                  color: active ? null : const Color(0xFFF1F5F9),
                ),
                child: Text('${i + 1}',
                    style: TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w900, color: active ? _mGoldLight : _mSlate)),
              ),
              const SizedBox(width: 6),
              Text(_steps[i].$2,
                  style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w800, color: active ? _mMaroon : const Color(0xFF475569))),
            ]),
          ),
        );
      },
    ),
  );

  // ───────── header card ─────────
  Widget _headerCard() {
    final (title, sub, total, label) = switch (_step) {
      0 => ('Project / Site Master', 'Add and manage Sites — all sites are stored in MongoDB', _projects.length, 'Total Sites'),
      1 => ('Sector Master', 'Add Sectors under Sites — saved directly in MongoDB', _sectors.length, 'Total Sectors'),
      2 => ('Block Master', 'Add Blocks under Sites & Sectors — saved in MongoDB', _blocks.length, 'Total Blocks'),
      3 => ('Plot Size Master', 'Standard plot dimensions and square feet area', _sizes.length, 'Total Sizes'),
      4 => ('PLC Master', 'Preferential Location Charges (%)', _plcs.length, 'Total PLC'),
      5 => ('Plot Master', 'Generate plots with rate, status & applicable PLC', _plots.length, 'Total Plots'),
      6 => ('Bank Master', 'Associate bank details – shown on the Associate Dashboard', _banks.length, 'Total Banks'),
      _ => ('Set Charges', 'Default TDS (%) and Admin Charge (%) for new eligible plot sale commissions',
      _chargeHistory.length, 'Versions'),
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDeco(),
      child: Row(children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: const LinearGradient(colors: [_mMaroon, _mDeep]),
            boxShadow: [BoxShadow(color: _mMaroon.withValues(alpha: 0.25), blurRadius: 10, offset: const Offset(0, 4))],
          ),
          child: Icon(_steps[_step].$1, color: _mGoldLight, size: 23),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: _mInk)),
            const SizedBox(height: 2),
            Text(sub, style: const TextStyle(fontSize: 11.5, color: _mSlate, fontWeight: FontWeight.w600)),
          ]),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: _mGold.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _mGold.withValues(alpha: 0.45)),
          ),
          child: Column(children: [
            Text(_loading ? '…' : '$total',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: _mMaroon)),
            Text(label, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: _mGoldDark)),
          ]),
        ),
      ]),
    );
  }

  // ───────── add / edit form ─────────
  Widget _formCard() {
    final editing = _editingId != null;
    final name = _steps[_step].$2;
    final List<Widget> fields = switch (_step) {
      0 => [
        _field(_projectName, 'Site / Project Name *', 'e.g. Harika Paradise', Icons.domain_rounded),
        _field(_projectLocation, 'Location', 'City / Area, State', Icons.location_on_outlined),
      ],
      1 => [
        _projectDropdown(),
        _field(_sectorName, 'Sector Name *', 'e.g. Sector A', Icons.map_outlined),
      ],
      2 => [
        _projectDropdown(resetChildren: true),
        _dropdown<String>(
          _selProjectId == null
              ? 'Select Site first'
              : (_sectorsOf(_selProjectId).isEmpty ? 'No sector in this site' : 'Select Sector (Optional)'),
          Icons.map_outlined,
          _selSectorId,
          {for (final s in _sectorsOf(_selProjectId)) s.id: s.name},
              (v) => setState(() => _selSectorId = v),
        ),
        _field(_blockName, 'Block Name *', 'e.g. Block A', Icons.grid_on_rounded),
      ],
      3 => [
        _unitPicker(),
        Row(children: [
          Expanded(
            child: _field(_width, 'Width (${_sizeUnit == 'Sq/M' ? 'Meter' : 'Feet'}) *', '0',
                Icons.swap_horiz_rounded, number: true),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _field(_height, 'Height (${_sizeUnit == 'Sq/M' ? 'Meter' : 'Feet'}) *', '0',
                Icons.swap_vert_rounded, number: true),
          ),
        ]),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: _mGold.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _mGold.withValues(alpha: 0.4)),
          ),
          child: Row(children: [
            const Icon(Icons.square_foot_rounded, color: _mGoldDark, size: 20),
            const SizedBox(width: 8),
            Text('Total Plot Area ($_sizeUnit)',
                style: const TextStyle(fontWeight: FontWeight.w700, color: _mSlate, fontSize: 12.5)),
            const Spacer(),
            Text('${_area.toStringAsFixed(2)} $_sizeUnit',
                style: const TextStyle(fontWeight: FontWeight.w900, color: _mMaroon, fontSize: 15)),
          ]),
        ),
      ],
      4 => [
        _field(_plcName, 'PLC Name *', 'e.g. Corner Plot', Icons.star_outline_rounded),
        _field(_plcCharge, 'PLC Charge (%) *', '0.00', Icons.percent_rounded, number: true),
      ],
      5 => [
        _section('1', 'Location'),
        _projectDropdown(resetChildren: true),
        _dropdown<String>(
          _selProjectId == null ? 'Select Site first' : 'Select Sector',
          Icons.map_outlined,
          _selSectorId,
          {for (final s in _sectorsOf(_selProjectId)) s.id: s.name},
              (v) => setState(() {
            _selSectorId = v;
            _selBlockId = null;
          }),
        ),
        _dropdown<String>(
          'Select Block *',
          Icons.grid_on_rounded,
          _selBlockId,
          {
            for (final b in _blocks.where((b) {
              final siteName = _projectName_(_selProjectId ?? '').toLowerCase();
              final siteOk = _selProjectId == null ||
                  b.projectId == _selProjectId ||
                  (siteName.isNotEmpty && b.projectName.toLowerCase() == siteName);
              final sectorOk = _selSectorId == null || b.sectorId.isEmpty || b.sectorId == _selSectorId;
              return siteOk && sectorOk;
            }))
              b.id: b.name,
          },
              (v) => setState(() => _selBlockId = v),
        ),
        _section('2', 'Size & Price'),
        _dropdown<String>('Select Plot Size *', Icons.aspect_ratio_rounded, _selSizeId,
            {for (final s in _sizes) s.id: '${s.displayName} – ${MastersService.sizeUnit(s.id)}'},
                (v) => setState(() => _selSizeId = v)),
        _field(_plotRate, 'Rate per ${_selSize == null ? 'Sq/Ft' : MastersService.sizeUnit(_selSize!.id)} (₹) *', 'e.g. 1500',
            Icons.currency_rupee_rounded, number: true),
        _calcBox('Basic Plot Amount', _rs(_plotBasic), 'AUTO CALCULATED'),
        Row(children: [
          Expanded(
            child: _dropdown<String>('Status', Icons.flag_outlined, _plotStatus,
                const {'Available': 'Available', 'Hold': 'Hold', 'Booked': 'Booked', 'Sold': 'Sold'},
                    (v) => setState(() => _plotStatus = v ?? 'Available')),
          ),
        ]),
        _section('3', _editingId == null ? 'Plot Series' : 'Plot Number'),
        if (_editingId != null)
          _field(_plotNo, 'Plot Number *', 'e.g. P-101', Icons.tag_rounded)
        else ...[
          _field(_plotPrefix, 'Plot Prefix', 'P-', Icons.text_fields_rounded),
          Row(children: [
            Expanded(child: _field(_plotFrom, 'From Plot *', '1', Icons.first_page_rounded, number: true)),
            const SizedBox(width: 10),
            Expanded(child: _field(_plotTo, 'To Plot *', '1', Icons.last_page_rounded, number: true)),
          ]),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: const Color(0xFF0EA5E9).withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF0EA5E9).withValues(alpha: 0.3)),
            ),
            child: Row(children: [
              const Icon(Icons.tag_rounded, size: 18, color: Color(0xFF0369A1)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _plotCount <= 0
                      ? 'Enter a valid From / To plot'
                      : 'Plot Series to Generate: $_plotCount Plot${_plotCount > 1 ? 's' : ''} '
                      '(${_plotPrefix.text.trim()}$_plotFromN to ${_plotPrefix.text.trim()}$_plotToN)',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF0369A1)),
                ),
              ),
            ]),
          ),
        ],
        _section('4', 'Select Applicable PLC'),
        const Text('Charges that apply to this plot – calculated as a % of the Basic Plot Amount.',
            style: TextStyle(fontSize: 11.5, color: _mSlate, fontWeight: FontWeight.w600)),
        if (_plcs.isEmpty)
          const Text('No PLC found – add PLC in step 5 first.',
              style: TextStyle(fontSize: 12.5, color: _mSlate, fontWeight: FontWeight.w700))
        else
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(children: [
              for (var i = 0; i < _plcs.length; i++) _plcTile(_plcs[i], last: i == _plcs.length - 1),
            ]),
          ),
        _totalCard(),
      ],
      _ => [
        _projectDropdown(),
        _assocPicker(),
        _field(_bankName, 'Bank Name *', 'e.g. State Bank of India', Icons.account_balance_rounded),
        _field(_bankAccount, 'Account No *', 'e.g. 123456789012', Icons.numbers_rounded, number: true),
        _field(_bankIfsc, 'IFSC Code *', 'e.g. SBIN0001234', Icons.qr_code_rounded),
        _field(_bankBranch, 'Branch *', 'e.g. Main Branch, Hazratganj', Icons.location_on_outlined),
        _field(_bankMobile, 'Registered Mobile No', 'e.g. 9876543210', Icons.phone_rounded, number: true),
        _field(_bankEmail, 'Email', 'e.g. associate@example.com', Icons.email_outlined),
      ],
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDeco(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Container(
            width: 4,
            height: 20,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [_mGold, _mMaroon], begin: Alignment.topCenter, end: Alignment.bottomCenter),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(editing ? 'Edit $name' : (_step == 0 ? 'Add New Site / Project' : 'Add New $name'),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: _mInk)),
          ),
          if (editing)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: const Color(0xFF0EA5E9).withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
              child: const Text('EDIT MODE', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900, color: Color(0xFF0369A1))),
            ),
        ]),
        const SizedBox(height: 14),
        for (final f in fields) ...[f, const SizedBox(height: 12)],
        const SizedBox(height: 2),
        Row(children: [
          if (editing)
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  foregroundColor: _mSlate,
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _saving ? null : _resetForm,
                child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          if (editing) const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF7B1F27), _mDeep]),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [BoxShadow(color: _mMaroon.withValues(alpha: 0.25), blurRadius: 12, offset: const Offset(0, 5))],
              ),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Icon(editing ? Icons.check_rounded : Icons.add_rounded, size: 20),
                label: Text(
                  editing
                      ? 'Update $name'
                      : (_step == 0
                      ? 'Save Site'
                      : _step == 5
                      ? 'Generate ${_plotCount > 1 ? '$_plotCount Plots' : 'Plot'}'
                      : 'Save $name'),
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                ),
              ),
            ),
          ),
        ]),
      ]),
    );
  }

  // ───────── SET CHARGES ─────────
  Widget _chargesCard() {
    final now = _chargesNow;
    Widget stat(String label, String value, {String? sub}) => Expanded(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label.toUpperCase(),
            style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: _mSlate, letterSpacing: 0.5)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: _mInk)),
        if (sub != null) Text(sub, style: const TextStyle(fontSize: 10.5, color: _mSlate, fontWeight: FontWeight.w600)),
      ]),
    );
    return Container(
      decoration: _cardDeco(),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          decoration: const BoxDecoration(gradient: LinearGradient(colors: [_mMaroon, _mDeep])),
          child: Row(children: [
            const Icon(Icons.percent_rounded, color: _mGoldLight, size: 20),
            const SizedBox(width: 8),
            const Expanded(
              child: Text('Commission Deduction Settings',
                  style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _mGold.withValues(alpha: 0.6)),
              ),
              child: const Text('Database', style: TextStyle(color: _mGoldLight, fontSize: 10, fontWeight: FontWeight.w800)),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (_chargesError != null)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: const Color(0xFFFEE2E2), borderRadius: BorderRadius.circular(12)),
                child: Row(children: [
                  const Icon(Icons.error_outline_rounded, color: Color(0xFFDC2626), size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_chargesError!, style: const TextStyle(color: Color(0xFF991B1B), fontWeight: FontWeight.w700, fontSize: 12))),
                  TextButton(onPressed: _loadCharges, child: const Text('Retry')),
                ]),
              ),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: _chargesLoading
                  ? const Center(child: Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator(color: _mMaroon)))
                  : Column(children: [
                Row(children: [
                  stat('Currently active TDS', now == null ? '—' : '${now.tds.toStringAsFixed(2)}%'),
                  stat('Active admin charge', now == null ? '—' : '${now.adminCharge.toStringAsFixed(2)}%'),
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  stat('Last updated by', now == null || now.updatedBy.isEmpty ? '—' : now.updatedBy,
                      sub: now == null || now.updatedAt.isEmpty ? null : _niceDate(now.updatedAt)),
                ]),
              ]),
            ),
            const SizedBox(height: 14),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: _field(_tds, 'TDS (%) *', '2', Icons.percent_rounded, number: true)),
              const SizedBox(width: 10),
              Expanded(child: _field(_adminCharge, 'Admin Charge (%) *', '1', Icons.percent_rounded, number: true)),
            ]),
            const SizedBox(height: 4),
            const Text('TDS = Tax Deducted at Source on Gross Commission (0% – 100%).  '
                'Admin Charge = processing deduction on Gross Commission (0% – 100%).',
                style: TextStyle(fontSize: 10.5, color: _mSlate, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _mGold.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _mGold.withValues(alpha: 0.4)),
              ),
              child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(Icons.verified_user_outlined, size: 17, color: _mGoldDark),
                  SizedBox(width: 6),
                  Text('Important Business Rule', style: TextStyle(fontWeight: FontWeight.w900, color: _mInk, fontSize: 13)),
                ]),
                SizedBox(height: 6),
                Text('• TDS and Admin Charge are calculated strictly on Gross Designation Commission, NOT on the entire Plot Sale Price.',
                    style: TextStyle(fontSize: 11.5, color: Color(0xFF334155), fontWeight: FontWeight.w600)),
                SizedBox(height: 3),
                Text('• Updating these percentages applies only to NEW eligible commission transactions. '
                    'Past transactions and existing monthly payout records stay unchanged.',
                    style: TextStyle(fontSize: 11.5, color: Color(0xFF334155), fontWeight: FontWeight.w600)),
              ]),
            ),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    foregroundColor: _mSlate,
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _saving
                      ? null
                      : () => setState(() {
                    _tds.text = now == null ? '' : _pct(now.tds);
                    _adminCharge.text = now == null ? '' : _pct(now.adminCharge);
                  }),
                  icon: const Icon(Icons.restart_alt_rounded, size: 18),
                  label: const Text('Reset', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF7B1F27), _mDeep]),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: _saving ? null : _saveCharges,
                    icon: _saving
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.save_rounded, size: 19),
                    label: const Text('Save & Update Charges', style: TextStyle(fontWeight: FontWeight.w900)),
                  ),
                ),
              ),
            ]),
          ]),
        ),
      ]),
    );
  }

  Widget _chargesHistoryCard() => Container(
    padding: const EdgeInsets.all(14),
    decoration: _cardDeco(),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        const Icon(Icons.history_rounded, color: _mMaroon, size: 20),
        const SizedBox(width: 8),
        const Expanded(
          child: Text('Settings Update History',
              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: _mInk)),
        ),
        Text('${_chargeHistory.length} record(s)',
            style: const TextStyle(fontSize: 11, color: _mSlate, fontWeight: FontWeight.w700)),
      ]),
      const SizedBox(height: 10),
      if (_chargesLoading)
        const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator(color: _mMaroon)))
      else if (_chargeHistory.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 18),
          child: Text('No history yet', textAlign: TextAlign.center,
              style: TextStyle(color: _mSlate, fontWeight: FontWeight.w700)),
        )
      else
        for (var i = 0; i < _chargeHistory.length; i++)
          Builder(builder: (_) {
            final h = _chargeHistory[i];
            final active = h.active || (i == 0 && !_chargeHistory.any((x) => x.active));
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: active ? const Color(0xFF16A34A).withValues(alpha: 0.4) : _mGold.withValues(alpha: 0.25)),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text('v${_chargeHistory.length - i}',
                      style: const TextStyle(fontWeight: FontWeight.w900, color: _mMaroon, fontSize: 13)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(_niceDate(h.updatedAt),
                        style: const TextStyle(fontSize: 11.5, color: _mSlate, fontWeight: FontWeight.w700)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: active ? const Color(0xFFDCFCE7) : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(active ? 'Currently Active' : 'Archived',
                        style: TextStyle(
                            fontSize: 10, fontWeight: FontWeight.w900,
                            color: active ? const Color(0xFF15803D) : _mSlate)),
                  ),
                ]),
                const SizedBox(height: 6),
                Text.rich(TextSpan(children: [
                  const TextSpan(text: 'TDS: ', style: TextStyle(color: _mSlate, fontWeight: FontWeight.w600)),
                  TextSpan(text: '${h.tds.toStringAsFixed(2)}%   ', style: const TextStyle(color: _mInk, fontWeight: FontWeight.w800)),
                  const TextSpan(text: 'Admin: ', style: TextStyle(color: _mSlate, fontWeight: FontWeight.w600)),
                  TextSpan(text: '${h.adminCharge.toStringAsFixed(2)}%   ', style: const TextStyle(color: _mInk, fontWeight: FontWeight.w800)),
                  const TextSpan(text: 'Total: ', style: TextStyle(color: _mSlate, fontWeight: FontWeight.w600)),
                  TextSpan(text: '${(h.tds + h.adminCharge).toStringAsFixed(2)}%', style: const TextStyle(color: _mMaroon, fontWeight: FontWeight.w900)),
                ]), style: const TextStyle(fontSize: 12.5)),
                if (h.updatedBy.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text('Updated by ${h.updatedBy}',
                        style: const TextStyle(fontSize: 11.5, color: _mSlate, fontWeight: FontWeight.w600)),
                  ),
              ]),
            );
          }),
    ]),
  );

  Widget _section(String n, String title) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Row(children: [
      Container(
        width: 22,
        height: 22,
        alignment: Alignment.center,
        decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [_mGoldLight, _mGold])),
        child: Text(n, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: _mDeep)),
      ),
      const SizedBox(width: 8),
      Text(title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: _mMaroon)),
      const SizedBox(width: 8),
      Expanded(child: Container(height: 1, color: _mGold.withValues(alpha: 0.3))),
    ]),
  );

  Widget _calcBox(String label, String value, String tag) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: _mGold.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: _mGold.withValues(alpha: 0.4)),
    ),
    child: Row(children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700, color: _mSlate, fontSize: 12)),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w900, color: _mMaroon, fontSize: 17)),
        ]),
      ),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(color: _mMaroon.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(8)),
        child: Text(tag, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: _mMaroon, letterSpacing: 0.4)),
      ),
    ]),
  );

  Widget _plcTile(PlcMaster p, {bool last = false}) {
    final on = _plotPlcIds.contains(p.id);
    return InkWell(
      onTap: () => setState(() => on ? _plotPlcIds.remove(p.id) : _plotPlcIds.add(p.id)),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: on ? _mMaroon.withValues(alpha: 0.05) : null,
          border: last ? null : const Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
        ),
        child: Row(children: [
          Checkbox(
            value: on,
            activeColor: _mMaroon,
            visualDensity: VisualDensity.compact,
            onChanged: (v) => setState(() => v == true ? _plotPlcIds.add(p.id) : _plotPlcIds.remove(p.id)),
          ),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.name, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: _mInk)),
              const SizedBox(height: 2),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(6)),
                child: Text('${p.chargePercent.toStringAsFixed(2)}%',
                    style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: Color(0xFF15803D))),
              ),
            ]),
          ),
          Text(_rs(on ? _plcAmount(p) : 0),
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: on ? _mMaroon : const Color(0xFF94A3B8))),
          const SizedBox(width: 6),
        ]),
      ),
    );
  }

  Widget _totalCard() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [_mMaroon, _mDeep]),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _mGold.withValues(alpha: 0.6)),
    ),
    child: Column(children: [
      for (final r in [
        ('Basic Amount', _rs(_plotBasic)),
        ('PLC Amount (${_plotPlcIds.length})', _rs(_plotPlcTotal)),
      ])
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(children: [
            Text(r.$1, style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 12.5, fontWeight: FontWeight.w600)),
            const Spacer(),
            Text(r.$2, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800)),
          ]),
        ),
      Container(height: 1, color: _mGold.withValues(alpha: 0.4), margin: const EdgeInsets.symmetric(vertical: 4)),
      Row(children: [
        const Text('Total per Plot', style: TextStyle(color: _mGoldLight, fontSize: 13.5, fontWeight: FontWeight.w900)),
        const Spacer(),
        Text(_rs(_plotTotal), style: const TextStyle(color: _mGoldLight, fontSize: 18, fontWeight: FontWeight.w900)),
      ]),
    ]),
  );

  /// Search Associate (ID / Name / Mobile) – website: bank details are linked to this associate.
  Widget _assocPicker() {
    final q = _assocSearch.text.trim().toLowerCase();
    final hits = q.isEmpty
        ? <AssociateRecord>[]
        : _associates
        .where((a) =>
    a.loginId.toLowerCase().contains(q) || a.fullName.toLowerCase().contains(q) || a.mobile.contains(q))
        .take(6)
        .toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('Search Associate (ID / Name / Mobile) *',
          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF334155))),
      const SizedBox(height: 2),
      const Text('Associate ki ID daal kar select karein – unke account mein bank detail link ho jayegi',
          style: TextStyle(fontSize: 11, color: _mSlate, fontWeight: FontWeight.w600)),
      const SizedBox(height: 6),
      if (_selAssociate != null)
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: _mMaroon.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _mMaroon.withValues(alpha: 0.3)),
          ),
          child: Row(children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: _mDeep,
              child: Text(
                _selAssociate!.fullName.trim().isEmpty ? 'A' : _selAssociate!.fullName.trim()[0].toUpperCase(),
                style: const TextStyle(color: _mGoldLight, fontWeight: FontWeight.w900),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_selAssociate!.fullName, style: const TextStyle(fontWeight: FontWeight.w900, color: _mInk)),
                Text('${_selAssociate!.loginId}  •  ${_selAssociate!.mobile}',
                    style: const TextStyle(fontSize: 11.5, color: _mSlate, fontWeight: FontWeight.w700)),
              ]),
            ),
            IconButton(
              tooltip: 'Change',
              onPressed: () => setState(() => _selAssociate = null),
              icon: const Icon(Icons.close_rounded, color: _mMaroon),
            ),
          ]),
        )
      else ...[
        TextField(
          controller: _assocSearch,
          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: _mInk),
          decoration: _inputDeco('e.g. DIR-3568, LVL-881253, Rahul Sharma...', Icons.search_rounded),
        ),
        if (q.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: hits.isEmpty
                ? Padding(
              padding: const EdgeInsets.all(12),
              child: Text(_associates.isEmpty ? 'Loading associates…' : 'No associate found',
                  style: const TextStyle(color: _mSlate, fontWeight: FontWeight.w700)),
            )
                : Column(children: [
              for (final a in hits)
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.person_rounded, color: _mMaroon),
                  title: Text(a.fullName, style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text('${a.loginId}  •  ${a.mobile}'),
                  onTap: () => setState(() {
                    _selAssociate = a;
                    if (_bankMobile.text.trim().isEmpty) _bankMobile.text = a.mobile;
                    _assocSearch.clear();
                  }),
                ),
            ]),
          ),
      ],
    ]);
  }

  /// Measurement Unit – Square Feet (Sq/Ft) / Square Meter (Sq/M), like the website.
  Widget _unitPicker() {
    Widget opt(String value, String label) {
      final on = _sizeUnit == value;
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => setState(() => _sizeUnit = value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            decoration: BoxDecoration(
              gradient: on ? const LinearGradient(colors: [_mMaroon, _mDeep]) : null,
              color: on ? null : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: on ? _mMaroon : const Color(0xFFE2E8F0)),
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(on ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                  size: 18, color: on ? _mGoldLight : _mSlate),
              const SizedBox(width: 6),
              Flexible(
                child: Text(label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: on ? Colors.white : _mInk)),
              ),
            ]),
          ),
        ),
      );
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Measurement Unit *', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF334155))),
      const SizedBox(height: 6),
      Row(children: [
        opt('Sq/Ft', 'Sq. Feet (Sq/Ft)'),
        const SizedBox(width: 10),
        opt('Sq/M', 'Sq. Meter (Sq/M)'),
      ]),
    ]);
  }

  Widget _projectDropdown({bool resetChildren = false}) => _dropdown<String>(
    'Select Site *',
    Icons.domain_rounded,
    _selProjectId,
    {for (final p in _projects) p.id: p.name},
        (v) => setState(() {
      _selProjectId = v;
      if (resetChildren) {
        _selSectorId = null;
        _selBlockId = null;
      }
    }),
  );

  // ───────── list card ─────────
  Widget _listCard() {
    final q = _search.toLowerCase();
    bool hit(List<String> parts) => q.isEmpty || parts.any((p) => p.toLowerCase().contains(q));

    final List<_RowData> rows = switch (_step) {
      0 => [
        for (final p in _projects)
          if (hit([p.name, p.address]))
            _RowData(p.id, p.name, [('Location', p.address)], () {
              setState(() {
                _editingId = p.id;
                _projectName.text = p.name;
                _projectLocation.text = p.address;
              });
            }),
      ],
      1 => [
        for (final s in _sectors)
          if ((_siteFilter.isEmpty || _sectorsOf(_siteFilter).contains(s)) && hit([s.name, s.projectName]))
            _RowData(s.id, s.name, [('Site', s.projectName)], () {
              setState(() {
                _editingId = s.id;
                _selProjectId = _projects.any((p) => p.id == s.projectId) ? s.projectId : null;
                _sectorName.text = s.name;
              });
            }),
      ],
      2 => [
        for (final b in _blocks)
          if ((_siteFilter.isEmpty || b.projectId == _siteFilter) && hit([b.name, b.sectorName, b.projectName]))
            _RowData(b.id, b.name, [('Site', b.projectName), ('Sector', b.sectorName)], () {
              setState(() {
                _editingId = b.id;
                _selProjectId = _projects.any((p) => p.id == b.projectId) ? b.projectId : null;
                _selSectorId = _sectors.any((s) => s.id == b.sectorId) ? b.sectorId : null;
                _blockName.text = b.name;
              });
            }),
      ],
      3 => [
        for (final s in _sizes)
          if (hit([s.widthFt.toString(), s.heightFt.toString(), s.areaSqFt.toString()]))
            _RowData(
              s.id,
              '${s.widthFt.toStringAsFixed(2)} × ${s.heightFt.toStringAsFixed(2)} ${MastersService.sizeUnit(s.id) == 'Sq/M' ? 'm' : 'ft'}',
              [
                ('Plot Area', '${s.areaSqFt.toStringAsFixed(2)} ${MastersService.sizeUnit(s.id)}'),
                ('Unit', MastersService.sizeUnit(s.id) == 'Sq/M' ? 'Square Meter (Sq/M)' : 'Square Feet (Sq/Ft)'),
              ],
                  () {
                setState(() {
                  _editingId = s.id;
                  _sizeUnit = MastersService.sizeUnit(s.id);
                  _width.text = s.widthFt.toStringAsFixed(s.widthFt % 1 == 0 ? 0 : 2);
                  _height.text = s.heightFt.toStringAsFixed(s.heightFt % 1 == 0 ? 0 : 2);
                });
              },
            ),
      ],
      4 => [
        for (final p in _plcs)
          if (hit([p.name]))
            _RowData(p.id, p.name.toUpperCase(), [('PLC Charge', '${p.chargePercent.toStringAsFixed(2)} %')], () {
              setState(() {
                _editingId = p.id;
                _plcName.text = p.name;
                _plcCharge.text = p.chargePercent.toStringAsFixed(2);
              });
            }),
      ],
      5 => [
        for (final p in _plots)
          if (hit([p.plotNumber, p.projectName, p.blockName, p.sectorName]))
            _RowData(p.id, p.plotNumber.isEmpty ? 'Plot' : p.plotNumber, [
              ('Site', p.projectName),
              ('Sector / Block', [p.sectorName, p.blockName].where((x) => x.isNotEmpty).join(' / ')),
              ('Size', p.sizeDisplayName),
              ('Price', p.price),
            ], () {
              setState(() {
                _editingId = p.id;
                _plotNo.text = p.plotNumber.replaceAll(RegExp(r'^plot\s*#?\s*', caseSensitive: false), '');
                _plotPrice.text = p.price.replaceAll(RegExp(r'[^0-9.]'), '');
                final pr = _projects.where((x) => x.name == p.projectName);
                _selProjectId = pr.isEmpty ? null : pr.first.id;
              });
            }),
      ],
      _ => [
        for (final b in _banks)
          if (hit([b.bankName, b.branchName, b.ifscCode]))
            _RowData(b.id, b.bankName, [('Branch', b.branchName), ('A/C', b.accountNumber), ('IFSC', b.ifscCode)], null),
      ],
    };

    final hasSiteFilter = _step == 1 || _step == 2;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDeco(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Icon(Icons.list_alt_rounded, color: _mMaroon, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text('${_steps[_step].$2} List',
                style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: _mInk)),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadAll,
            icon: const Icon(Icons.refresh_rounded, color: _mMaroon),
          ),
        ]),
        const SizedBox(height: 6),
        TextField(
          controller: _searchCtrl,
          onChanged: (v) => setState(() => _search = v),
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _mInk),
          decoration: _inputDeco('Search ${_steps[_step].$2.toLowerCase()}...', Icons.search_rounded),
        ),
        if (hasSiteFilter) ...[
          const SizedBox(height: 10),
          _dropdown<String>(
            'All Sites',
            Icons.filter_alt_outlined,
            _siteFilter.isEmpty ? null : _siteFilter,
            {'': 'All Sites', for (final p in _projects) p.id: p.name},
                (v) => setState(() => _siteFilter = v ?? ''),
          ),
        ],
        const SizedBox(height: 12),
        if (_loading)
          ...List.generate(
            3,
                (_) => Container(
              height: 74,
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(color: const Color(0xFFF7F1EB), borderRadius: BorderRadius.circular(16)),
            ),
          )
        else if (rows.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 26),
            child: Column(children: [
              Icon(Icons.inbox_outlined, size: 40, color: _mSlate.withValues(alpha: 0.5)),
              const SizedBox(height: 8),
              Text(_search.isEmpty ? 'No ${_steps[_step].$2.toLowerCase()} added yet' : 'No match found',
                  style: const TextStyle(color: _mSlate, fontWeight: FontWeight.w700)),
            ]),
          )
        else
          for (var i = 0; i < rows.length; i++) _row(i + 1, rows[i]),
      ]),
    );
  }

  Widget _row(int sn, _RowData r) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _mGold.withValues(alpha: 0.25)),
      boxShadow: [BoxShadow(color: _mMaroon.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4))],
    ),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        width: 30,
        height: 30,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: _mMaroon.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(10)),
        child: Text('$sn', style: const TextStyle(fontWeight: FontWeight.w900, color: _mMaroon, fontSize: 12)),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(r.title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: _mInk)),
          for (final f in r.fields)
            if (f.$2.trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text.rich(TextSpan(children: [
                  TextSpan(text: '${f.$1}: ', style: const TextStyle(color: _mSlate, fontWeight: FontWeight.w600)),
                  TextSpan(text: f.$2, style: const TextStyle(color: _mInk, fontWeight: FontWeight.w700)),
                ]), style: const TextStyle(fontSize: 12)),
              ),
        ]),
      ),
      if (r.onEdit != null) ...[
        _miniBtn(Icons.edit_rounded, const Color(0xFF0EA5E9), 'Edit', () {
          r.onEdit!();
          _toast('Editing "${r.title}" – change and press Update');
        }),
        const SizedBox(width: 6),
        _miniBtn(Icons.delete_outline_rounded, const Color(0xFFEF4444), 'Delete', () => _delete(r.id, r.title)),
      ],
    ]),
  );

  Widget _miniBtn(IconData icon, Color c, String tip, VoidCallback onTap) => Tooltip(
    message: tip,
    child: Material(
      color: c.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: SizedBox(width: 34, height: 34, child: Icon(icon, size: 18, color: c)),
      ),
    ),
  );

  // ───────── small inputs ─────────
  Widget _field(TextEditingController c, String label, String hint, IconData icon, {bool number = false}) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF334155))),
        const SizedBox(height: 6),
        TextField(
          controller: c,
          keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
          inputFormatters: number ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))] : null,
          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: _mInk),
          decoration: _inputDeco(hint, icon),
        ),
      ]);

  Widget _dropdown<T>(String label, IconData icon, T? value, Map<T, String> items, ValueChanged<T?> onChanged) {
    final T? safeValue = items.containsKey(value) ? value : null;
    return DropdownButtonFormField<T>(
      initialValue: safeValue,
      key: ValueKey('$label-$safeValue-${items.length}'),
      isExpanded: true,
      decoration: _inputDeco(label, icon),
      hint: Text(label, style: const TextStyle(color: _mSlate, fontSize: 13.5)),
      borderRadius: BorderRadius.circular(14),
      dropdownColor: Colors.white,
      items: [
        for (final e in items.entries)
          DropdownMenuItem<T>(
            value: e.key,
            child: Text(e.value, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _mInk)),
          ),
      ],
      onChanged: onChanged,
    );
  }

  InputDecoration _inputDeco(String hint, IconData icon) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13.5, fontWeight: FontWeight.w500),
    prefixIcon: Icon(icon, color: _mMaroon, size: 20),
    filled: true,
    fillColor: const Color(0xFFF8FAFC),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _mMaroon, width: 1.5),
    ),
  );

  BoxDecoration _cardDeco() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: _mGold.withValues(alpha: 0.25)),
    boxShadow: [BoxShadow(color: _mMaroon.withValues(alpha: 0.05), blurRadius: 16, offset: const Offset(0, 6))],
  );
}

class _RowData {
  const _RowData(this.id, this.title, this.fields, this.onEdit);
  final String id;
  final String title;
  final List<(String, String)> fields;
  final VoidCallback? onEdit;
}

const _mMaroon = Color(0xFF6B0F1A);
const _mDeep = Color(0xFF380808);
const _mGold = Color(0xFFD4AF37);
const _mGoldDark = Color(0xFFB8860B);
const _mGoldLight = Color(0xFFFFE08A);
const _mInk = Color(0xFF1E293B);
const _mSlate = Color(0xFF64748B);
const _mCream = Color(0xFFFBF8F4);