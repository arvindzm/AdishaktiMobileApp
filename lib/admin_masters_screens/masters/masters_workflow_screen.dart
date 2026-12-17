import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:dio/dio.dart' as dio;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../admin_associate_models/associate_model.dart';
import '../../admin_associate_services/associate_service.dart';
import '../../admin_masters_models/masters_model.dart';
import '../../admin_masters_services/masters_service.dart';
import '../../admin_plot_models/booking_model.dart';
import '../../admin_plot_services/booking_service.dart';
import '../../core/storage/session_storage.dart';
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
      _projectName,
      _projectLocation,
      _sectorName,
      _blockName,
      _width,
      _height,
      _plcName,
      _plcCharge,
      _plotNo,
      _plotPrice,
      _bankName,
      _bankBranch,
      _bankAccount,
      _bankIfsc,
      _searchCtrl,
      _plotRate,
      _plotPrefix,
      _plotFrom,
      _plotTo,
      _bankMobile,
      _bankEmail,
      _assocSearch,
      _tds,
      _adminCharge,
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
    final errors = <String>[];
    Future<void> load(String name, Future<void> Function() job) async {
      try {
        await job();
      } catch (e) {
        debugPrint('[MASTERS] $name failed: $e');
        errors.add('$name: ${msgOf(e)}');
      }
    }

    await Future.wait([
      load('Sector', () async {
        final v = await MastersService.fetchAllSectors(_projects);
        if (mounted) setState(() => _sectors = v);
        await load('Block', () async {
          final blocks = await MastersService.fetchAllBlocks(_projects, v);
          if (mounted) setState(() => _blocks = blocks);
        });
      }),
      load('Plot Size', () async {
        final v = await MastersService.fetchPlotSizes();
        if (mounted) setState(() => _sizes = v);
      }),
      load('PLC', () async {
        final v = await MastersService.fetchPlcs();
        if (mounted) setState(() => _plcs = v);
      }),
      load('Plot', () async {
        final v = await MastersService.fetchPlots();
        if (mounted) setState(() => _plots = v);
      }),
      load('Bank', () async {
        final v = await MastersService.fetchBanks();
        if (mounted) setState(() => _banks = v);
      }),
    ]);
    if (errors.isNotEmpty && mounted) _toast(errors.join('\n'), error: true);
  }

  void _toast(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: error ? const Color(0xFFB4232C) : const Color(0xFF2F7D52),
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
        _projectName,
        _projectLocation,
        _sectorName,
        _blockName,
        _width,
        _height,
        _plcName,
        _plcCharge,
        _plotNo,
        _plotPrice,
        _bankName,
        _bankBranch,
        _bankAccount,
        _bankIfsc,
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
    return _sectors.where((s) => s.projectId == projectId || (name.isNotEmpty && s.projectName.trim().toLowerCase() == name)).toList();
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
          id == null ? await MastersService.savePlotSize(s, unit: _sizeUnit) : await MastersService.updatePlotSize(id, s, unit: _sizeUnit);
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
          final unit = MastersService.sizeUnit(size.id);
          String n0(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
          final sizeLabel = '${n0(size.widthFt)} × ${n0(size.heightFt)} ${unit == 'Sq/M' ? 'Meter' : 'Feet'} = ${n0(size.areaSqFt)} $unit';
          // POST /plots  (new Plot Master API)
          Map<String, dynamic> body({String plotNumber = '', int? fromPlot, int? toPlot, String prefix = ''}) => {
            'plotType': 'Regular Plot',
            'siteName': siteName,
            'sectorName': sectorName,
            'blockName': blockName,
            'plotSizeId': size.id,
            'plotSize': sizeLabel,
            'areaSqFt': size.areaSqFt,
            'plotRate': rate,
            'bookingAmount': 0,
            'allotmentPercent': 0,
            'status': _plotStatus,
            'prefix': prefix,
            'plotNumber': plotNumber,
            'fromPlot': fromPlot,
            'toPlot': toPlot,
            'applicablePlcs': [for (final p in chosen) p.name],
            'facing': '',
            'remarks': '',
          };
          if (id != null) {
            await MastersService.updatePlotRaw(id, body(plotNumber: _plotNo.text.trim()));
          } else {
            final prefix = _plotPrefix.text.trim();
            if (_plotFromN == _plotToN) {
              await MastersService.createPlotRange(body(plotNumber: '$prefix$_plotFromN', prefix: prefix));
            } else {
              await MastersService.createPlotRange(body(fromPlot: _plotFromN, toPlot: _plotToN, prefix: prefix));
            }
            _toast('${_plotToN - _plotFromN + 1} plot(s) generated successfully');
          }
        case 6:
          final a = _selAssociate!;
          // POST /banks  (new Bank Master API)
          await MastersService.createBank({
            'bankName': _bankName.text.trim(),
            'accountNumber': _bankAccount.text.trim(),
            'ifscCode': _bankIfsc.text.trim().toUpperCase(),
            'branch': _bankBranch.text.trim(),
            'associateCode': a.loginId,
            'associateName': a.fullName,
            'registeredMobile': _bankMobile.text.trim(),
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
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB4232C)),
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
        child: Icon(Icons.chevron_right_rounded, size: 16, color: Color(0xFFD9CEC6)),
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
                  color: active ? null : const Color(0xFFF6F0E8),
                ),
                child: Text('${i + 1}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: active ? _mGoldLight : _mSlate)),
              ),
              const SizedBox(width: 6),
              Text(_steps[i].$2, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: active ? _mMaroon : const Color(0xFF5E4E4A))),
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
      _ => ('Set Charges', 'Default TDS (%) and Admin Charge (%) for new eligible plot sale commissions', _chargeHistory.length, 'Versions'),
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
            Text(_loading ? '…' : '$total', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: _mMaroon)),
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
          _selProjectId == null ? 'Select Site first' : (_sectorsOf(_selProjectId).isEmpty ? 'No sector in this site' : 'Select Sector (Optional)'),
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
            child: _field(_width, 'Width (${_sizeUnit == 'Sq/M' ? 'Meter' : 'Feet'}) *', '0', Icons.swap_horiz_rounded, number: true),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _field(_height, 'Height (${_sizeUnit == 'Sq/M' ? 'Meter' : 'Feet'}) *', '0', Icons.swap_vert_rounded, number: true),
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
            Text('Total Plot Area ($_sizeUnit)', style: const TextStyle(fontWeight: FontWeight.w700, color: _mSlate, fontSize: 12.5)),
            const Spacer(),
            Text('${_area.toStringAsFixed(2)} $_sizeUnit', style: const TextStyle(fontWeight: FontWeight.w900, color: _mMaroon, fontSize: 15)),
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
              final siteOk =
                  _selProjectId == null || b.projectId == _selProjectId || (siteName.isNotEmpty && b.projectName.toLowerCase() == siteName);
              final sectorOk = _selSectorId == null || b.sectorId.isEmpty || b.sectorId == _selSectorId;
              return siteOk && sectorOk;
            }))
              b.id: b.name,
          },
              (v) => setState(() => _selBlockId = v),
        ),
        _section('2', 'Size & Price'),
        _dropdown<String>('Select Plot Size *', Icons.aspect_ratio_rounded, _selSizeId,
            {for (final s in _sizes) s.id: '${s.displayName} – ${MastersService.sizeUnit(s.id)}'}, (v) => setState(() => _selSizeId = v)),
        _field(_plotRate, 'Rate per ${_selSize == null ? 'Sq/Ft' : MastersService.sizeUnit(_selSize!.id)} (₹) *', 'e.g. 1500',
            Icons.currency_rupee_rounded,
            number: true),
        _calcBox('Basic Plot Amount', _rs(_plotBasic), 'AUTO CALCULATED'),
        Row(children: [
          Expanded(
            child: _dropdown<String>(
                'Status',
                Icons.flag_outlined,
                _plotStatus,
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
              color: const Color(0xFF3F5E78).withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF3F5E78).withValues(alpha: 0.3)),
            ),
            child: Row(children: [
              const Icon(Icons.tag_rounded, size: 18, color: Color(0xFF3F5E78)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _plotCount <= 0
                      ? 'Enter a valid From / To plot'
                      : 'Plot Series to Generate: $_plotCount Plot${_plotCount > 1 ? 's' : ''} '
                      '(${_plotPrefix.text.trim()}$_plotFromN to ${_plotPrefix.text.trim()}$_plotToN)',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF3F5E78)),
                ),
              ),
            ]),
          ),
        ],
        _section('4', 'Select Applicable PLC'),
        const Text('Charges that apply to this plot – calculated as a % of the Basic Plot Amount.',
            style: TextStyle(fontSize: 11.5, color: _mSlate, fontWeight: FontWeight.w600)),
        if (_plcs.isEmpty)
          const Text('No PLC found – add PLC in step 5 first.', style: TextStyle(fontSize: 12.5, color: _mSlate, fontWeight: FontWeight.w700))
        else
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFECE3D8)),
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
              decoration: BoxDecoration(color: const Color(0xFF3F5E78).withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
              child: const Text('EDIT MODE', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900, color: Color(0xFF3F5E78))),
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
                  side: const BorderSide(color: Color(0xFFECE3D8)),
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
        Text(label.toUpperCase(), style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: _mSlate, letterSpacing: 0.5)),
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
              child: Text('Commission Deduction Settings', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900)),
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
                decoration: BoxDecoration(color: const Color(0xFFFBEFEF), borderRadius: BorderRadius.circular(12)),
                child: Row(children: [
                  const Icon(Icons.error_outline_rounded, color: Color(0xFFB4232C), size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_chargesError!, style: const TextStyle(color: Color(0xFF8E1B22), fontWeight: FontWeight.w700, fontSize: 12))),
                  TextButton(onPressed: _loadCharges, child: const Text('Retry')),
                ]),
              ),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFAF6F0),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFECE3D8)),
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
            const Text(
                'TDS = Tax Deducted at Source on Gross Commission (0% – 100%).  '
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
                    style: TextStyle(fontSize: 11.5, color: Color(0xFF2B1D1F), fontWeight: FontWeight.w600)),
                SizedBox(height: 3),
                Text(
                    '• Updating these percentages applies only to NEW eligible commission transactions. '
                        'Past transactions and existing monthly payout records stay unchanged.',
                    style: TextStyle(fontSize: 11.5, color: Color(0xFF2B1D1F), fontWeight: FontWeight.w600)),
              ]),
            ),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    foregroundColor: _mSlate,
                    side: const BorderSide(color: Color(0xFFECE3D8)),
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
          child: Text('Settings Update History', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: _mInk)),
        ),
        Text('${_chargeHistory.length} record(s)', style: const TextStyle(fontSize: 11, color: _mSlate, fontWeight: FontWeight.w700)),
      ]),
      const SizedBox(height: 10),
      if (_chargesLoading)
        const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator(color: _mMaroon)))
      else if (_chargeHistory.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 18),
          child: Text('No history yet', textAlign: TextAlign.center, style: TextStyle(color: _mSlate, fontWeight: FontWeight.w700)),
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
                border: Border.all(color: active ? const Color(0xFF2F7D52).withValues(alpha: 0.4) : _mGold.withValues(alpha: 0.25)),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text('v${_chargeHistory.length - i}', style: const TextStyle(fontWeight: FontWeight.w900, color: _mMaroon, fontSize: 13)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(_niceDate(h.updatedAt), style: const TextStyle(fontSize: 11.5, color: _mSlate, fontWeight: FontWeight.w700)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: active ? const Color(0xFFE6F2EA) : const Color(0xFFF6F0E8),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(active ? 'Currently Active' : 'Archived',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: active ? const Color(0xFF2F7D52) : _mSlate)),
                  ),
                ]),
                const SizedBox(height: 6),
                Text.rich(
                    TextSpan(children: [
                      const TextSpan(text: 'TDS: ', style: TextStyle(color: _mSlate, fontWeight: FontWeight.w600)),
                      TextSpan(text: '${h.tds.toStringAsFixed(2)}%   ', style: const TextStyle(color: _mInk, fontWeight: FontWeight.w800)),
                      const TextSpan(text: 'Admin: ', style: TextStyle(color: _mSlate, fontWeight: FontWeight.w600)),
                      TextSpan(
                          text: '${h.adminCharge.toStringAsFixed(2)}%   ', style: const TextStyle(color: _mInk, fontWeight: FontWeight.w800)),
                      const TextSpan(text: 'Total: ', style: TextStyle(color: _mSlate, fontWeight: FontWeight.w600)),
                      TextSpan(
                          text: '${(h.tds + h.adminCharge).toStringAsFixed(2)}%',
                          style: const TextStyle(color: _mMaroon, fontWeight: FontWeight.w900)),
                    ]),
                    style: const TextStyle(fontSize: 12.5)),
                if (h.updatedBy.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text('Updated by ${h.updatedBy}', style: const TextStyle(fontSize: 11.5, color: _mSlate, fontWeight: FontWeight.w600)),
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
          border: last ? null : const Border(bottom: BorderSide(color: Color(0xFFF6F0E8))),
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
                decoration: BoxDecoration(color: const Color(0xFFE6F2EA), borderRadius: BorderRadius.circular(6)),
                child: Text('${p.chargePercent.toStringAsFixed(2)}%',
                    style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: Color(0xFF2F7D52))),
              ),
            ]),
          ),
          Text(_rs(on ? _plcAmount(p) : 0),
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: on ? _mMaroon : const Color(0xFFB8ABA5))),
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
        .where((a) => a.loginId.toLowerCase().contains(q) || a.fullName.toLowerCase().contains(q) || a.mobile.contains(q))
        .take(6)
        .toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('Search Associate (ID / Name / Mobile) *', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF2B1D1F))),
      const SizedBox(height: 2),
      const Text('Enter and select the Associate ID – the bank details will be linked to their account',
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
              border: Border.all(color: const Color(0xFFECE3D8)),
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
              color: on ? null : const Color(0xFFFAF6F0),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: on ? _mMaroon : const Color(0xFFECE3D8)),
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(on ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, size: 18, color: on ? _mGoldLight : _mSlate),
              const SizedBox(width: 6),
              Flexible(
                child: Text(label,
                    overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: on ? Colors.white : _mInk)),
              ),
            ]),
          ),
        ),
      );
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Measurement Unit *', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF2B1D1F))),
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
            child: Text('${_steps[_step].$2} List', style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: _mInk)),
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
                child: Text.rich(
                    TextSpan(children: [
                      TextSpan(text: '${f.$1}: ', style: const TextStyle(color: _mSlate, fontWeight: FontWeight.w600)),
                      TextSpan(text: f.$2, style: const TextStyle(color: _mInk, fontWeight: FontWeight.w700)),
                    ]),
                    style: const TextStyle(fontSize: 12)),
              ),
        ]),
      ),
      if (r.onEdit != null) ...[
        _miniBtn(Icons.edit_rounded, const Color(0xFF3F5E78), 'Edit', () {
          r.onEdit!();
          _toast('Editing "${r.title}" – change and press Update');
        }),
        const SizedBox(width: 6),
        _miniBtn(Icons.delete_outline_rounded, const Color(0xFFB4232C), 'Delete', () => _delete(r.id, r.title)),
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
        Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF2B1D1F))),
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
    hintStyle: const TextStyle(color: Color(0xFFB8ABA5), fontSize: 13.5, fontWeight: FontWeight.w500),
    prefixIcon: Icon(icon, color: _mMaroon, size: 20),
    filled: true,
    fillColor: const Color(0xFFFAF6F0),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFFECE3D8)),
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
const _mDeep = Color(0xFF3A0A10);
const _mGold = Color(0xFFC9A24A);
const _mGoldDark = Color(0xFF9C7A2E);
const _mGoldLight = Color(0xFFF3E3B5);
const _mInk = Color(0xFF2B1D1F);
const _mSlate = Color(0xFF7D6E6A);
const _mCream = Color(0xFFFAF6F0);

// ═══════════════════════════════════════════════════════════════════════════
//  PLOT DETAIL — Site Map with Sector / Block / Plot PINS
//  Drawer: Masters › Plot Detail   Route: /admin/masters/plot-detail
//  Backend (Bearer token):
//    GET    /plot-detail                         projects (+ plot / pin counts)
//    GET    /plot-detail/:projectId              map image, pins, master lists
//    PUT    /plot-detail/:projectId/map          multipart  mapImage=<file>
//    GET    /plot-detail/:projectId/match-plot?plotNumber=&blockId=
//    POST   /plot-detail/:projectId/pins         {pinType, sectorId, blockId, plotId, x, y}  (x,y = 0..100 %)
//    GET    /plot-detail/:projectId/pins/:type/:pinId/details
//    PUT    /plot-detail/:projectId/pins/:type/:pinId   {x, y}
//    DELETE /plot-detail/:projectId/pins/:type/:pinId
//  Status colours come from Plot inventory (GET /plots/inventory) + bookings.
// ═══════════════════════════════════════════════════════════════════════════

class _PdApi {
  static String get root => 'http://${BookingService.serverIp}:5001';
  static List<String> get _roots => [root, if (!kIsWeb) 'http://10.0.2.2:5001'];
  static String? _working;

  static final dio.Dio _d = dio.Dio(dio.BaseOptions(
    connectTimeout: const Duration(seconds: 6),
    receiveTimeout: const Duration(seconds: 40),
    sendTimeout: const Duration(seconds: 90),
  ));

  static Future<Map<String, dynamic>> _headers() async {
    final t = (await SessionStorage.getToken()) ?? '';
    return {'Accept': 'application/json', if (t.isNotEmpty) 'Authorization': 'Bearer $t'};
  }

  static String _msg(dio.DioException e) {
    final d = e.response?.data;
    if (d is Map) {
      final m = d['message'] ?? d['error'] ?? d['msg'];
      if (m != null && '$m'.trim().isNotEmpty) return '$m';
    }
    final c = e.response?.statusCode;
    if (c == 401) return 'Session expired (401). Please log in again.';
    if (c == 404) return 'API not found (404)';
    return 'Server error ${c ?? ''}'.trim();
  }

  static Future<dynamic> req(String method, String path,
      {Object? data, Map<String, dynamic>? query, bool bytes = false, bool json = true}) async {
    final roots = [if (_working != null) _working!, ..._roots.where((r) => r != _working)];
    final h = await _headers();
    if (json && data != null) h['Content-Type'] = 'application/json';
    Object? last;
    for (final r in roots) {
      try {
        final res = await _d.request(
          bytes ? path.startsWith('http') ? path : '$r$path' : '$r/api$path',
          data: data,
          queryParameters: query,
          options: dio.Options(method: method, headers: h, responseType: bytes ? dio.ResponseType.bytes : dio.ResponseType.json),
        );
        _working = r;
        return res.data;
      } on dio.DioException catch (e) {
        last = e;
        if (e.response != null) {
          _working = r;
          debugPrint('[PLOT DETAIL] $method $path -> ${e.response?.statusCode} ${e.response?.data}');
          throw Exception(_msg(e));
        }
      }
    }
    debugPrint('[PLOT DETAIL] $method $path -> $last');
    throw Exception('Could not connect to server. Is the backend running?');
  }

  static Future<dynamic> projects() => req('GET', '/plot-detail');
  static Future<dynamic> project(String id) => req('GET', '/plot-detail/${Uri.encodeComponent(id)}');

  static Future<dynamic> uploadMap(String id, Uint8List bytes, String fileName) {
    var ext = fileName.contains('.') ? fileName.split('.').last.toLowerCase() : 'jpg';
    if (!['png', 'jpg', 'jpeg', 'webp'].contains(ext)) ext = 'jpg';
    final form = dio.FormData.fromMap({
      'mapImage': dio.MultipartFile.fromBytes(bytes,
          filename: 'site_map.$ext', contentType: dio.DioMediaType('image', ext == 'jpg' ? 'jpeg' : ext)),
    });
    return req('PUT', '/plot-detail/${Uri.encodeComponent(id)}/map', data: form, json: false);
  }

  static Future<dynamic> matchPlot(String id, String plotNumber, {String blockId = ''}) =>
      req('GET', '/plot-detail/${Uri.encodeComponent(id)}/match-plot',
          query: {'plotNumber': plotNumber, if (blockId.isNotEmpty) 'blockId': blockId});

  static Future<dynamic> addPin(String id, Map<String, dynamic> body) =>
      req('POST', '/plot-detail/${Uri.encodeComponent(id)}/pins', data: body);

  static Future<dynamic> details(String id, String type, String pinId) =>
      req('GET', '/plot-detail/${Uri.encodeComponent(id)}/pins/$type/${Uri.encodeComponent(pinId)}/details');

  static Future<dynamic> movePin(String id, String type, String pinId, double x, double y) =>
      req('PUT', '/plot-detail/${Uri.encodeComponent(id)}/pins/$type/${Uri.encodeComponent(pinId)}',
          data: {'x': double.parse(x.toStringAsFixed(3)), 'y': double.parse(y.toStringAsFixed(3))});

  static Future<dynamic> deletePin(String id, String type, String pinId) =>
      req('DELETE', '/plot-detail/${Uri.encodeComponent(id)}/pins/$type/${Uri.encodeComponent(pinId)}');

  static Future<Uint8List> imageBytes(String url) async {
    final r = await req('GET', url, bytes: true);
    if (r is Uint8List) return r;
    if (r is List<int>) return Uint8List.fromList(r);
    throw Exception('Map image not found');
  }

  static String fullUrl(String p) {
    if (p.startsWith('http')) return p;
    return '${_working ?? root}${p.startsWith('/') ? '' : '/'}$p';
  }
}

// ───────── JSON helpers (backend shape may vary a little) ─────────
String _pdId(dynamic v) {
  if (v is Map) return '${v['_id'] ?? v['id'] ?? ''}';
  if (v == null) return '';
  final s = '$v'.trim();
  return s == 'null' ? '' : s;
}

double? _pdDouble(dynamic v) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}

/// First list of maps inside a response (data / projects / items ...).
List<Map> _pdList(dynamic d, [int depth = 0]) {
  if (d is List) return d.whereType<Map>().toList();
  if (d is! Map || depth > 3) return const [];
  for (final k in ['data', 'projects', 'items', 'results', 'list']) {
    final v = d[k];
    if (v is List) return v.whereType<Map>().toList();
  }
  for (final v in d.values) {
    if (v is List && v.isNotEmpty && v.first is Map) return v.whereType<Map>().toList();
  }
  for (final v in d.values) {
    final l = _pdList(v, depth + 1);
    if (l.isNotEmpty) return l;
  }
  return const [];
}

/// Map image path anywhere in the project response.
String _pdFindMap(dynamic d, [int depth = 0]) {
  if (depth > 4) return '';
  if (d is Map) {
    for (final k in ['mapImage', 'mapImageUrl', 'mapUrl', 'map_image', 'siteMap']) {
      final v = d[k];
      if (v is String && v.trim().isNotEmpty) return v.trim();
      if (v is Map) {
        final u = v['url'] ?? v['path'];
        if (u is String && u.trim().isNotEmpty) return u.trim();
      }
    }
    for (final v in d.values) {
      final r = _pdFindMap(v, depth + 1);
      if (r.isNotEmpty) return r;
    }
  } else if (d is List) {
    for (final v in d) {
      final r = _pdFindMap(v, depth + 1);
      if (r.isNotEmpty) return r;
    }
  }
  return '';
}

String _pdTypeHint(String key) {
  final k = key.toLowerCase();
  if (k.contains('plot')) return 'plot';
  if (k.contains('block')) return 'block';
  if (k.contains('sector')) return 'sector';
  return '';
}

/// Every object with numeric x & y = a pin.
void _pdCollectPins(dynamic node, String hint, List<_PdPin> out, Set<String> seen, [int depth = 0]) {
  if (depth > 6) return;
  if (node is List) {
    for (final e in node) {
      _pdCollectPins(e, hint, out, seen, depth + 1);
    }
    return;
  }
  if (node is! Map) return;
  final x = _pdDouble(node['x']), y = _pdDouble(node['y']);
  if (x != null && y != null) {
    var type = '${node['pinType'] ?? node['type'] ?? ''}'.toLowerCase();
    if (!['sector', 'block', 'plot'].contains(type)) type = hint;
    if (type.isEmpty) {
      if (_pdId(node['plotId']).isNotEmpty || node['plot'] != null) {
        type = 'plot';
      } else if (_pdId(node['blockId']).isNotEmpty) {
        type = 'block';
      } else {
        type = 'sector';
      }
    }
    final id = _pdId(node['_id'] ?? node['id'] ?? node['pinId']);
    final key = '$type:$id';
    if (id.isNotEmpty && !seen.contains(key)) {
      seen.add(key);
      out.add(_PdPin(
        id: id,
        type: type,
        x: x,
        y: y,
        sectorId: _pdId(node['sectorId'] ?? node['sector']),
        blockId: _pdId(node['blockId'] ?? node['block']),
        plotId: _pdId(node['plotId'] ?? node['plot']),
        raw: Map<String, dynamic>.from(node),
      ));
    }
    return;
  }
  node.forEach((k, v) {
    final h = _pdTypeHint('$k');
    _pdCollectPins(v, h.isNotEmpty ? h : hint, out, seen, depth + 1);
  });
}

class _PdPin {
  _PdPin({required this.id, required this.type, required this.x, required this.y, this.sectorId = '', this.blockId = '', this.plotId = '', this.raw = const {}});

  final String id;
  final String type; // sector | block | plot
  double x; // 0..100 %
  double y; // 0..100 %
  String sectorId;
  String blockId;
  String plotId;
  final Map<String, dynamic> raw;

  String get key => '$type:$id';
  String get linkId => type == 'plot' ? plotId : (type == 'block' ? blockId : sectorId);
}

enum _PdTool { select, move, rect, polygon, line, divide, pin }

/// A drawn outline on the site map (Sector / Block / Plot / reference line).
/// Points are stored in % (0..100) of the map image, like pins.
class _PdShape {
  _PdShape({required this.id, required this.level, required this.pts, this.linkId = ''});

  final String id;
  String level; // sector | block | plot | line
  List<Offset> pts;
  String linkId; // Master record id (sector / block / plot)

  Map<String, dynamic> toJson() => {
        'id': id,
        'level': level,
        'pts': [
          for (final p in pts) [double.parse(p.dx.toStringAsFixed(4)), double.parse(p.dy.toStringAsFixed(4))]
        ],
        'linkId': linkId,
      };

  static _PdShape? fromJson(dynamic j) {
    if (j is! Map) return null;
    final pts = <Offset>[];
    final raw = j['pts'];
    if (raw is List) {
      for (final p in raw) {
        if (p is List && p.length == 2 && p[0] is num && p[1] is num) {
          pts.add(Offset((p[0] as num).toDouble(), (p[1] as num).toDouble()));
        }
      }
    }
    if (pts.length < 2) return null;
    return _PdShape(id: '${j['id']}', level: '${j['level']}', pts: pts, linkId: '${j['linkId'] ?? ''}');
  }

  Rect get bounds {
    var l = pts.first.dx, t = pts.first.dy, r = l, b = t;
    for (final p in pts) {
      if (p.dx < l) l = p.dx;
      if (p.dx > r) r = p.dx;
      if (p.dy < t) t = p.dy;
      if (p.dy > b) b = p.dy;
    }
    return Rect.fromLTRB(l, t, r, b);
  }

  /// Centre of the shape (polygon centroid) in %.
  Offset get center {
    if (level == 'line' || pts.length < 3) return bounds.center;
    double a = 0, cx = 0, cy = 0;
    for (var i = 0; i < pts.length; i++) {
      final p = pts[i], q = pts[(i + 1) % pts.length];
      final cr = p.dx * q.dy - q.dx * p.dy;
      a += cr;
      cx += (p.dx + q.dx) * cr;
      cy += (p.dy + q.dy) * cr;
    }
    if (a.abs() < 1e-9) return bounds.center;
    a *= 0.5;
    return Offset(cx / (6 * a), cy / (6 * a));
  }
}

double _pdDistToSegment(Offset p, Offset a, Offset b) {
  final ab = b - a;
  final len2 = ab.dx * ab.dx + ab.dy * ab.dy;
  if (len2 == 0) return (p - a).distance;
  final t = (((p.dx - a.dx) * ab.dx + (p.dy - a.dy) * ab.dy) / len2).clamp(0.0, 1.0);
  return (p - (a + ab * t)).distance;
}

bool _pdInPoly(Offset q, List<Offset> pts) {
  var inside = false;
  for (var i = 0, j = pts.length - 1; i < pts.length; j = i++) {
    final a = pts[i], b = pts[j];
    if (((a.dy > q.dy) != (b.dy > q.dy)) && (q.dx < (b.dx - a.dx) * (q.dy - a.dy) / (b.dy - a.dy) + a.dx)) inside = !inside;
  }
  return inside;
}

/// Outline points sent by the server with a pin (if the backend stores them).
List<Offset> _pdRawPoints(Map raw) {
  dynamic v = raw['points'] ?? raw['polygon'] ?? raw['coordinates'] ?? raw['shapePoints'];
  final shape = raw['shape'];
  if (v == null && shape is Map) v = shape['points'] ?? shape['coordinates'];
  if (v is! List) return const [];
  final out = <Offset>[];
  for (final p in v) {
    double? x, y;
    if (p is Map) {
      x = _pdDouble(p['x']);
      y = _pdDouble(p['y']);
    } else if (p is List && p.length >= 2) {
      x = _pdDouble(p[0]);
      y = _pdDouble(p[1]);
    }
    if (x != null && y != null) out.add(Offset(x, y));
  }
  return out;
}

String _pdNorm(String s) => s.toLowerCase().replaceAll(RegExp(r'plot\s*#?'), '').replaceAll(RegExp(r'[^a-z0-9]'), '');

/// Backend status → Available, Booked, On Hold, Registered, Cancelled
String _pdStatus(String s) {
  final x = s.toLowerCase();
  if (x.contains('cancel')) return 'Cancelled';
  if (x.contains('regist')) return 'Registered';
  if (x.contains('hold')) return 'On Hold';
  if (x.contains('book') || x.contains('sold') || x.contains('allot')) return 'Booked';
  return 'Available';
}

const Color _pdUnlinked = Color(0xFF9E9E9E);

const Map<String, Color> _pdStatusColor = {
  'Available': Color(0xFF2F7D52),
  'Booked': Color(0xFFB4232C),
  'On Hold': Color(0xFFC9922A),
  'Registered': Color(0xFF3F5E78),
  'Cancelled': Color(0xFF8A7F7B),
};
const _pdSectorColor = Color(0xFF6B0F1A);
const _pdBlockColor = Color(0xFF3F5E78);

class _PdPlot {
  _PdPlot(this.p);
  final BookingPlot p;
  String status = 'Available';
  String customer = '';
  String bookingNo = '';
  String get key => '${_pdNorm(p.sectorName)}|${_pdNorm(p.blockName)}|${_pdNorm(p.plotNumber)}';
}

class PlotDetailMapScreen extends StatefulWidget {
  const PlotDetailMapScreen({super.key});

  @override
  State<PlotDetailMapScreen> createState() => _PlotDetailMapScreenState();
}

class _PlotDetailMapScreenState extends State<PlotDetailMapScreen> {
  // ───────── master + live data ─────────
  List<ProjectMaster> _projects = [];
  final Map<String, (int, int)> _projectCounts = {}; // id -> (plots, pins)
  List<SectorMaster> _allSectors = [];
  List<BlockMaster> _allBlocks = [];
  List<_PdPlot> _allPlots = [];
  bool _loading = true;
  String? _loadError;

  String? _projectId;
  String? _sectorId;
  String? _blockId;
  String _level = 'plot';
  _PdTool _tool = _PdTool.select;

  // ───────── map + pins ─────────
  Uint8List? _img;
  String? _imgUrl; // used only if bytes could not be downloaded
  Size _imgSize = Size.zero;
  bool _mapLoading = false;
  String? _mapError;
  List<_PdPin> _pins = [];
  String? _selKey;
  bool _busy = false;
  final _tc = TransformationController();
  Size _viewport = Size.zero;
  bool _fitted = false;

  int _pointers = 0;
  Offset? _downAt;
  Offset? _downGlobal;
  _PdPin? _dragPin;
  Offset? _dragFrom; // original % position
  bool _dragMoved = false;
  _PdPlot? _pendingPlot; // "+ Pin lagao" from inventory

  String _search = '';
  bool _mapTouch = false;
  String _invFilter = 'All';
  int _invLimit = 40;
  final Set<String> _hiddenStatus = {};

  // ───────── drawn shapes (Rect / Polygon / Line / Divide) ─────────
  List<_PdShape> _shapes = [];
  String? _selShapeId;
  final List<String> _undo = [];
  final List<String> _redo = [];
  Offset? _dragStart; // px – rect / line draft
  Offset? _dragNow;
  final List<Offset> _poly = []; // px – polygon draft
  _PdShape? _moveShape;
  Offset? _moveLast;
  String? _moveSnap;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _tc.dispose();
    super.dispose();
  }

  // ═════════════════════════ DATA ═════════════════════════
  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    List<ProjectMaster> projects = [];
    try {
      final res = await _PdApi.projects();
      for (final m in _pdList(res)) {
        final j = Map<String, dynamic>.from(m);
        final id = _pdId(j['_id'] ?? j['id'] ?? j['projectId']);
        final name = bkStr(j, ['name', 'projectName', 'siteName', 'title']);
        if (id.isEmpty || name.isEmpty) continue;
        projects.add(ProjectMaster(id: id, name: name, address: bkStr(j, ['location', 'address'])));
        _projectCounts[id] = (
          bkNum(j, ['plotCount', 'totalPlots', 'plotsCount', 'plots', 'counts.plots']).round(),
          bkNum(j, ['pinCount', 'totalPins', 'pinsCount', 'pins', 'counts.pins', 'plotPins']).round(),
        );
      }
    } catch (e) {
      debugPrint('[PLOT DETAIL] projects: $e');
      _loadError = 'Plot Detail API: ${e.toString().replaceFirst('Exception: ', '')}';
    }
    try {
      if (projects.isEmpty) projects = await MastersService.fetchProjects();
    } catch (e) {
      debugPrint('[PLOT DETAIL] master projects: $e');
    }
    List<SectorMaster> sectors = [];
    List<BlockMaster> blocks = [];
    try {
      sectors = await MastersService.fetchAllSectors(projects);
    } catch (e) {
      debugPrint('[PLOT DETAIL] sectors: $e');
    }
    try {
      blocks = await MastersService.fetchAllBlocks(projects, sectors);
    } catch (e) {
      debugPrint('[PLOT DETAIL] blocks: $e');
    }
    List<_PdPlot> plots = [];
    try {
      plots = (await BookingService.fetchAllPlots()).map(_PdPlot.new).toList();
    } catch (e) {
      debugPrint('[PLOT DETAIL] plots: $e');
    }
    try {
      final bookings = await BookingService.getBookings();
      final byKey = <String, BookingApiRecord>{};
      for (final b in bookings) {
        if (b.status.toLowerCase().contains('cancel')) continue;
        byKey['${_pdNorm(b.siteName)}|${_pdNorm(b.sectorName)}|${_pdNorm(b.blockName)}|${_pdNorm(b.plotNumber)}'] = b;
      }
      for (final pl in plots) {
        final b = byKey['${_pdNorm(pl.p.siteName)}|${pl.key}'];
        if (b != null) {
          pl.customer = b.customerName;
          pl.bookingNo = b.bookingNumber;
        }
      }
    } catch (e) {
      debugPrint('[PLOT DETAIL] bookings: $e');
    }
    for (final pl in plots) {
      var st = _pdStatus(pl.p.status);
      if (st == 'Available' && pl.bookingNo.isNotEmpty) st = 'Booked';
      pl.status = st;
      if (pl.customer.isEmpty) pl.customer = bkStr(pl.p.raw, ['customerName', 'customer.name', 'bookedBy']);
      if (pl.bookingNo.isEmpty) pl.bookingNo = bkStr(pl.p.raw, ['bookingNo', 'bookingNumber', 'booking.bookingNo']);
    }
    if (!mounted) return;
    setState(() {
      _projects = projects;
      _allSectors = sectors;
      _allBlocks = blocks;
      _allPlots = plots;
      _loading = false;
      if (projects.isEmpty && _loadError == null) _loadError = 'No projects found';
    });
    final keep = _projectId != null && projects.any((p) => p.id == _projectId);
    if (keep) {
      await _loadProject(keepImage: true);
    } else if (projects.isNotEmpty) {
      await _selectProject(projects.first.id);
    }
  }

  ProjectMaster? get _project {
    final m = _projects.where((p) => p.id == _projectId);
    return m.isEmpty ? null : m.first;
  }

  List<SectorMaster> get _sectors {
    final p = _project;
    if (p == null) return const [];
    return _allSectors
        .where((s) => s.projectId == p.id || (s.projectName.trim().toLowerCase() == p.name.trim().toLowerCase()))
        .toList();
  }

  List<BlockMaster> get _blocks {
    final ids = _sectors.map((s) => s.id).toSet();
    final p = _project;
    return _allBlocks
        .where((b) => _sectorId == null ? (ids.contains(b.sectorId) || (p != null && b.projectId == p.id)) : b.sectorId == _sectorId)
        .toList();
  }

  List<_PdPlot> _plotsOf(ProjectMaster x) =>
      _allPlots.where((q) => q.p.projectId == x.id || _pdNorm(q.p.siteName) == _pdNorm(x.name)).toList();

  List<_PdPlot> get _plots {
    final p = _project;
    if (p == null) return const [];
    return _plotsOf(p)..sort((a, b) => _natCmp(a.p.plotNumber, b.p.plotNumber));
  }

  static int _natCmp(String a, String b) {
    final na = int.tryParse(a.replaceAll(RegExp(r'[^0-9]'), ''));
    final nb = int.tryParse(b.replaceAll(RegExp(r'[^0-9]'), ''));
    final pa = a.replaceAll(RegExp(r'[0-9]'), ''), pb = b.replaceAll(RegExp(r'[0-9]'), '');
    if (pa != pb) return pa.compareTo(pb);
    if (na != null && nb != null) return na.compareTo(nb);
    return a.compareTo(b);
  }

  SectorMaster? _sectorById(String id) => _allSectors.where((s) => s.id == id).firstOrNull;
  BlockMaster? _blockById(String id) => _allBlocks.where((b) => b.id == id).firstOrNull;
  _PdPlot? _plotById(String id) => _allPlots.where((p) => p.p.id == id).firstOrNull;
  _PdPin? get _sel => _pins.where((p) => p.key == _selKey).firstOrNull;

  String _pinLabel(_PdPin p) {
    switch (p.type) {
      case 'sector':
        return _sectorById(p.sectorId)?.name ?? bkStr(p.raw, ['sectorName', 'sector.name', 'name', 'label']);
      case 'block':
        return _blockById(p.blockId)?.name ?? bkStr(p.raw, ['blockName', 'block.name', 'name', 'label']);
      default:
        return _plotById(p.plotId)?.p.plotNumber ?? bkStr(p.raw, ['plotNumber', 'plot.plotNumber', 'plotNo', 'name', 'label']);
    }
  }

  String _pinStatus(_PdPin p) {
    final pl = _plotById(p.plotId);
    if (pl != null) return pl.status;
    final s = bkStr(p.raw, ['status', 'plotStatus', 'plot.status', 'bookingStatus']);
    return _pdStatus(s);
  }

  Future<void> _selectProject(String id) async {
    setState(() {
      _projectId = id;
      _sectorId = null;
      _blockId = null;
      _img = null;
      _imgUrl = null;
      _imgSize = Size.zero;
      _pins = [];
      _selKey = null;
      _pendingPlot = null;
      _fitted = false;
      _shapes = [];
      _selShapeId = null;
      _undo.clear();
      _redo.clear();
      _poly.clear();
      _dragStart = null;
      _dragNow = null;
    });
    await _loadProject();
  }

  /// GET /plot-detail/:id  → map image + pins
  Future<void> _loadProject({bool keepImage = false}) async {
    final id = _projectId;
    if (id == null) return;
    setState(() {
      _mapLoading = true;
      _mapError = null;
    });
    try {
      final res = await _PdApi.project(id);
      if (!mounted || _projectId != id) return;
      final pins = <_PdPin>[];
      _pdCollectPins(res, '', pins, <String>{});
      final mapPath = _pdFindMap(res);
      setState(() => _pins = pins);
      if (!keepImage) await _loadLocalShapes(id);
      if (!mounted || _projectId != id) return;
      _mergeServerShapes();
      if (mapPath.isEmpty) {
        setState(() {
          _img = null;
          _imgUrl = null;
          _imgSize = Size.zero;
        });
      } else if (!keepImage || (_img == null && _imgUrl == null)) {
        await _loadImage(_PdApi.fullUrl(mapPath));
      }
    } catch (e) {
      if (mounted) setState(() => _mapError = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _mapLoading = false);
    }
  }

  Future<void> _loadImage(String url) async {
    try {
      final bytes = await _PdApi.imageBytes(url);
      await _setImageBytes(bytes);
      return;
    } catch (e) {
      debugPrint('[PLOT DETAIL] map bytes failed ($url): $e – trying Image.network');
    }
    // fallback: let the image widget load it directly
    final provider = NetworkImage(url);
    final stream = provider.resolve(ImageConfiguration.empty);
    late ImageStreamListener l;
    l = ImageStreamListener((info, _) {
      stream.removeListener(l);
      if (!mounted) return;
      setState(() {
        _img = null;
        _imgUrl = url;
        _imgSize = Size(info.image.width.toDouble(), info.image.height.toDouble());
        _fitted = false;
      });
    }, onError: (e, _) {
      stream.removeListener(l);
      if (mounted) setState(() => _mapError = 'Could not load map image: $url');
    });
    stream.addListener(l);
  }

  Future<void> _setImageBytes(Uint8List bytes) async {
    final decoded = await decodeImageFromList(bytes);
    final size = Size(decoded.width.toDouble(), decoded.height.toDouble());
    decoded.dispose();
    if (!mounted) return;
    setState(() {
      _img = bytes;
      _imgUrl = null;
      _imgSize = size;
      _fitted = false;
    });
  }

  bool get _hasMap => _img != null || _imgUrl != null;

  Future<void> _uploadMap() async {
    final id = _projectId;
    if (id == null) {
      _toast('Please select a project first');
      return;
    }
    if (_hasMap && (_pins.isNotEmpty || _shapes.isNotEmpty)) {
      final ok = await _confirm('Replace Map', 'Existing pins and drawings may not line up with a new map. Replace the map anyway?', yes: 'Replace', no: 'Cancel');
      if (!ok) return;
    }
    XFile? x;
    try {
      x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 3000, maxHeight: 3000, imageQuality: 85);
    } catch (e) {
      _toast('Could not select image: $e');
      return;
    }
    if (x == null) return;
    final bytes = await x.readAsBytes();
    if (bytes.length > 5 * 1024 * 1024) {
      _toast('Image is larger than 5 MB (${(bytes.length / 1048576).toStringAsFixed(1)} MB). Please choose a smaller image.');
      return;
    }
    setState(() => _busy = true);
    try {
      await _PdApi.uploadMap(id, bytes, x.name);
      await _setImageBytes(bytes);
      _toast('Map uploaded successfully');
      await _loadProject(keepImage: true);
    } catch (e) {
      _toast('Upload failed: ${e.toString().replaceFirst('Exception: ', '')}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ═════════════════════════ PINS ═════════════════════════
  double get _scale => _tc.value.getMaxScaleOnAxis();

  Offset _toPx(_PdPin p) => Offset(p.x / 100 * _imgSize.width, p.y / 100 * _imgSize.height);

  static double _radius(String type) => type == 'sector' ? 15 : (type == 'block' ? 12 : 9);

  _PdPin? _hit(Offset q) {
    _PdPin? best;
    var bestD = double.infinity;
    for (final p in _pins) {
      if (p.type == 'plot' && _hiddenStatus.contains(_pinStatus(p))) continue;
      final d = (q - _toPx(p)).distance;
      final r = (_radius(p.type) + 8) / _scale;
      if (d <= r && d < bestD) {
        bestD = d;
        best = p;
      }
    }
    return best;
  }

  void _onDown(PointerDownEvent e) {
    _pointers++;
    if (_pointers > 1) {
      _cancelDrag();
      return;
    }
    final q = e.localPosition;
    _downAt = q;
    _downGlobal = e.position;
    switch (_tool) {
      case _PdTool.move:
        final h = _hit(q);
        if (h != null) {
          setState(() {
            _selKey = h.key;
            _selShapeId = null;
            _dragPin = h;
            _dragFrom = Offset(h.x, h.y);
            _dragMoved = false;
          });
          return;
        }
        final s = _hitShape(q);
        if (s != null) {
          setState(() {
            _selShapeId = s.id;
            _selKey = null;
            _moveShape = s;
            _moveLast = q;
            _moveSnap = _shapesJson();
          });
        }
      case _PdTool.rect:
      case _PdTool.line:
        setState(() {
          _dragStart = q;
          _dragNow = q;
        });
      case _PdTool.select:
      case _PdTool.polygon:
      case _PdTool.divide:
      case _PdTool.pin:
        break;
    }
  }

  void _cancelDrag() {
    final p = _dragPin, f = _dragFrom;
    if (p != null && f != null) {
      p.x = f.dx;
      p.y = f.dy;
    }
    final snap = _moveShape != null ? _moveSnap : null;
    setState(() {
      _dragPin = null;
      _dragFrom = null;
      _dragMoved = false;
      _dragStart = null;
      _dragNow = null;
      if (snap != null) _restore(snap);
      _moveShape = null;
      _moveLast = null;
      _moveSnap = null;
    });
  }

  void _onMove(PointerMoveEvent e) {
    if (_pointers > 1 || _imgSize == Size.zero) return;
    final q = e.localPosition;
    if (_dragPin != null) {
      setState(() {
        _dragPin!.x = (q.dx / _imgSize.width * 100).clamp(0.0, 100.0);
        _dragPin!.y = (q.dy / _imgSize.height * 100).clamp(0.0, 100.0);
        _dragMoved = true;
      });
    } else if (_dragStart != null) {
      setState(() => _dragNow = q);
    } else if (_moveShape != null && _moveLast != null) {
      final d = Offset((q.dx - _moveLast!.dx) / _imgSize.width * 100, (q.dy - _moveLast!.dy) / _imgSize.height * 100);
      setState(() {
        _moveShape!.pts = [for (final p in _moveShape!.pts) p + d];
        _moveLast = q;
      });
    }
  }

  Future<void> _onUp(PointerUpEvent e) async {
    _pointers = (_pointers - 1).clamp(0, 10);
    final q = e.localPosition;
    final tap = _downAt != null && _downGlobal != null && (e.position - _downGlobal!).distance < 8;
    _downAt = null;
    _downGlobal = null;

    if (_dragPin != null) {
      final p = _dragPin!, from = _dragFrom!;
      final moved = _dragMoved;
      setState(() {
        _dragPin = null;
        _dragFrom = null;
        _dragMoved = false;
      });
      if (!moved) return;
      try {
        await _PdApi.movePin(_projectId!, p.type, p.id, p.x, p.y);
        _toast('${_pinLabel(p)} position saved');
      } catch (err) {
        setState(() {
          p.x = from.dx;
          p.y = from.dy;
        });
        _toast('Could not save position: ${err.toString().replaceFirst('Exception: ', '')}');
      }
      return;
    }

    if (_dragStart != null && _dragNow != null) {
      final a = _dragStart!, b = _dragNow!;
      setState(() {
        _dragStart = null;
        _dragNow = null;
      });
      if ((b - a).distance < 8 / _scale) return;
      final pa = _px2pct(a), pb = _px2pct(b);
      if (_tool == _PdTool.rect) {
        await _addShape(_PdShape(id: _newId(), level: _level, pts: [pa, Offset(pb.dx, pa.dy), pb, Offset(pa.dx, pb.dy)]));
      } else {
        await _addShape(_PdShape(id: _newId(), level: 'line', pts: [pa, pb]));
      }
      return;
    }

    if (_moveShape != null) {
      final snap = _moveSnap;
      final changed = snap != null && _shapesJson() != snap;
      setState(() {
        _moveShape = null;
        _moveLast = null;
        _moveSnap = null;
      });
      if (changed) {
        _snapshot(snap);
        _persist();
      }
      return;
    }

    if (!tap || _imgSize == Size.zero) return;
    if (q.dx < 0 || q.dy < 0 || q.dx > _imgSize.width || q.dy > _imgSize.height) return;

    switch (_tool) {
      case _PdTool.select:
      case _PdTool.move:
        final h = _hit(q);
        if (h != null) {
          setState(() {
            _selKey = h.key;
            _selShapeId = _shapeForPin(h)?.id;
          });
          if (_tool == _PdTool.select) await _openPinSheet(h);
          return;
        }
        final s = _hitShape(q);
        setState(() {
          _selShapeId = s?.id;
          _selKey = s == null ? null : _pinFor(s)?.key;
        });
        if (s != null && _tool == _PdTool.select) await _openShapeSheet(s);
      case _PdTool.pin:
        final hp = _hit(q);
        if (hp != null) {
          setState(() => _selKey = hp.key);
          await _openPinSheet(hp);
          return;
        }
        await _placePinAt(q.dx / _imgSize.width * 100, q.dy / _imgSize.height * 100);
      case _PdTool.polygon:
        if (_poly.length >= 3 && (q - _poly.first).distance < 14 / _scale) {
          await _finishPolygon();
        } else {
          setState(() => _poly.add(q));
        }
      case _PdTool.divide:
        final ds = _hitShape(q);
        setState(() => _selShapeId = ds?.id);
        if (ds == null) {
          _toast('Tap inside a drawn shape to divide it');
        } else if (ds.level == 'line') {
          _toast('A line cannot be divided');
        } else {
          await _divideDialog(ds);
        }
      case _PdTool.rect:
      case _PdTool.line:
        break;
    }
  }

  /// Place a pin at x,y (%) – asks which Master record it is.
  Future<void> _placePinAt(double x, double y) async {
    final id = _projectId;
    if (id == null) return;
    Map<String, dynamic>? body;
    if (_pendingPlot != null) {
      body = _plotPinBody(_pendingPlot!);
    } else {
      final picked = await _pickRecord(_level);
      if (picked == null) return;
      body = picked;
    }
    body['x'] = double.parse(x.toStringAsFixed(3));
    body['y'] = double.parse(y.toStringAsFixed(3));
    setState(() => _busy = true);
    try {
      await _PdApi.addPin(id, body);
      final label = _pendingPlot?.p.plotNumber;
      setState(() => _pendingPlot = null);
      _toast(label != null ? 'Pin added for Plot $label' : 'Pin added');
      await _loadProject(keepImage: true);
    } catch (e) {
      _toast('Could not save pin: ${e.toString().replaceFirst('Exception: ', '')}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Map<String, dynamic> _plotPinBody(_PdPlot pl) {
    final sec = _sectors.where((s) => _pdNorm(s.name) == _pdNorm(pl.p.sectorName)).firstOrNull;
    final blk = _allBlocks
        .where((b) => _pdNorm(b.name) == _pdNorm(pl.p.blockName) && (sec == null || b.sectorId.isEmpty || b.sectorId == sec.id))
        .firstOrNull;
    return {
      'pinType': 'plot',
      'plotId': pl.p.id,
      if (sec != null) 'sectorId': sec.id,
      if (blk != null) 'blockId': blk.id,
    };
  }

  Set<String> _pinnedIds(String type) => {for (final p in _pins) if (p.type == type && p.linkId.isNotEmpty) p.linkId};

  /// Dialog: choose Sector / Block / Plot record for a new pin. Returns pin body (without x,y).
  Future<Map<String, dynamic>?> _pickRecord(String level, {Set<String>? used, bool forShape = false}) async {
    final usedIds = used ?? _pinnedIds(level);
    final lvl = level[0].toUpperCase() + level.substring(1);
    final opts = <(String, String, String, bool)>[]; // id, title, subtitle, used
    if (level == 'sector') {
      for (final s in _sectors) {
        opts.add((s.id, s.name, s.projectName, usedIds.contains(s.id)));
      }
    } else if (level == 'block') {
      for (final b in _blocks) {
        opts.add((b.id, b.name, b.sectorName, usedIds.contains(b.id)));
      }
    } else {
      final sec = _sectorId == null ? null : _sectorById(_sectorId!);
      final blk = _blockId == null ? null : _blockById(_blockId!);
      for (final p in _plots) {
        if (sec != null && _pdNorm(p.p.sectorName) != _pdNorm(sec.name)) continue;
        if (blk != null && _pdNorm(p.p.blockName) != _pdNorm(blk.name)) continue;
        opts.add((p.p.id, 'Plot ${p.p.plotNumber}', '${p.p.sectorName} • ${p.p.blockName} • ${p.status}', usedIds.contains(p.p.id)));
      }
    }
    var q = '';
    var matching = false;
    String? matchMsg;
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setD) {
        final list = opts.where((o) => q.isEmpty || '${o.$2} ${o.$3}'.toLowerCase().contains(q.toLowerCase())).toList();
        Future<void> doMatch() async {
          if (q.trim().isEmpty || _projectId == null) return;
          setD(() {
            matching = true;
            matchMsg = null;
          });
          try {
            final r = await _PdApi.matchPlot(_projectId!, q.trim(), blockId: _blockId ?? '');
            final m = r is Map ? Map<String, dynamic>.from(r) : <String, dynamic>{};
            final inner = m['data'] is Map ? Map<String, dynamic>.from(m['data']) : m;
            final pid = bkStr(inner, ['plot._id', 'plot.id', 'plotId', '_id', 'id']);
            if (pid.isNotEmpty && ctx.mounted) {
              Navigator.pop(ctx, pid);
              return;
            }
            setD(() => matchMsg = '"$q" not found in Plot Master');
          } catch (e) {
            setD(() => matchMsg = e.toString().replaceFirst('Exception: ', ''));
          } finally {
            if (ctx.mounted) setD(() => matching = false);
          }
        }

        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.7,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(forShape ? 'Link $lvl Shape' : 'Add $lvl Pin', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: _mMaroon)),
                Text(forShape ? 'Which $lvl Master record is this shape? (close to leave it unlinked)' : 'Which $lvl Master record is this pin for?', style: const TextStyle(fontSize: 12.5, color: _mSlate)),
                const SizedBox(height: 10),
                TextField(
                  autofocus: false,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    isDense: true,
                    filled: true,
                    fillColor: const Color(0xFFFFFCF7),
                    prefixIcon: const Icon(Icons.search_rounded, color: _mMaroon),
                    hintText: level == 'plot' ? 'Enter plot number (e.g. A-101)' : 'Search $lvl...',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    suffixIcon: level == 'plot'
                        ? (matching
                            ? const Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)))
                            : IconButton(tooltip: 'Match with Plot Master', onPressed: doMatch, icon: const Icon(Icons.manage_search_rounded, color: _mMaroon)))
                        : null,
                  ),
                  onChanged: (v) => setD(() => q = v),
                  onSubmitted: (_) {
                    if (level == 'plot' && list.isEmpty) doMatch();
                  },
                ),
                if (matchMsg != null)
                  Padding(padding: const EdgeInsets.only(top: 6), child: Text(matchMsg!, style: const TextStyle(color: Color(0xFFB4232C), fontSize: 12))),
                const SizedBox(height: 8),
                Expanded(
                  child: list.isEmpty
                      ? Center(
                          child: Text(
                            opts.isEmpty
                                ? 'No Master records found for this level.\nCheck the Sector / Block filter above.'
                                : (level == 'plot' ? 'Not in list – use the 🔍 button to match in Plot Master' : 'No match'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: _mSlate),
                          ),
                        )
                      : ListView.separated(
                          itemCount: list.length,
                          separatorBuilder: (c, i) => const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final o = list[i];
                            return Opacity(
                              opacity: o.$4 ? 0.45 : 1,
                              child: _stripCard(
                                o.$4 ? const Color(0xFFB8ABA5) : _mMaroon,
                                Row(children: [
                                  Expanded(
                                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                      Text(o.$2, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                                      if (o.$3.isNotEmpty) Text(o.$3, style: const TextStyle(fontSize: 11.5, color: _mSlate)),
                                    ]),
                                  ),
                                  Text(o.$4 ? (forShape ? 'Drawn' : 'Pinned') : 'Select ›',
                                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: o.$4 ? _mSlate : _mMaroon)),
                                ]),
                                onTap: o.$4 ? null : () => Navigator.pop(ctx, o.$1),
                              ),
                            );
                          },
                        ),
                ),
              ]),
            ),
          ),
        );
      }),
    );
    if (picked == null) return null;
    return _bodyFor(level, picked);
  }

  /// Pin body (without x,y) for a Master record.
  Map<String, dynamic> _bodyFor(String level, String picked) {
    if (level == 'sector') return {'pinType': 'sector', 'sectorId': picked};
    if (level == 'block') {
      final b = _blockById(picked);
      var sid = b?.sectorId ?? '';
      if (sid.isEmpty && b != null) {
        sid = _sectors.where((s) => _pdNorm(s.name) == _pdNorm(b.sectorName)).map((s) => s.id).firstOrNull ?? '';
      }
      if (sid.isEmpty) sid = _sectorId ?? '';
      return {'pinType': 'block', 'blockId': picked, if (sid.isNotEmpty) 'sectorId': sid};
    }
    final pl = _plotById(picked);
    if (pl != null) return _plotPinBody(pl);
    return {
      'pinType': 'plot',
      'plotId': picked,
      if (_sectorId != null) 'sectorId': _sectorId,
      if (_blockId != null) 'blockId': _blockId,
    };
  }

  Future<void> _deletePin(_PdPin p, {bool ask = true}) async {
    final ok = !ask || await _confirm('Remove pin?', 'The pin for ${_pinLabel(p)} will be removed from the map. The Master record will not be affected.',
        yes: 'Remove', no: 'Cancel');
    if (!ok) return;
    setState(() => _busy = true);
    try {
      await _PdApi.deletePin(_projectId!, p.type, p.id);
      setState(() {
        _pins.remove(p);
        if (_selKey == p.key) _selKey = null;
      });
      _toast('Pin removed');
    } catch (e) {
      _toast('Could not remove pin: ${e.toString().replaceFirst('Exception: ', '')}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ═════════════════════════ SHAPES (Rect / Polygon / Line / Divide) ═════════════════════════
  String _newId() => DateTime.now().microsecondsSinceEpoch.toString();

  _PdShape? get _selShape => _shapes.where((s) => s.id == _selShapeId).firstOrNull;

  Offset _pct2px(Offset p) => Offset(p.dx / 100 * _imgSize.width, p.dy / 100 * _imgSize.height);
  Offset _px2pct(Offset p) =>
      Offset((p.dx / _imgSize.width * 100).clamp(0.0, 100.0), (p.dy / _imgSize.height * 100).clamp(0.0, 100.0));

  String _shapeStatus(_PdShape s) => s.level == 'plot' && s.linkId.isNotEmpty ? (_plotById(s.linkId)?.status ?? 'Available') : '';

  _PdShape? _hitShape(Offset q) {
    final tol = 8 / _scale;
    _PdShape? best;
    var bestA = double.infinity;
    for (final s in _shapes) {
      if (s.level == 'plot' && _hiddenStatus.contains(_shapeStatus(s))) continue;
      final pts = [for (final p in s.pts) _pct2px(p)];
      final inside = (s.level == 'line' || pts.length < 3)
          ? pts.length >= 2 && _pdDistToSegment(q, pts[0], pts[1]) <= tol
          : _pdInPoly(q, pts) || (s.level == 'plot' && (q - _pct2px(s.center)).distance <= (_radius('plot') + 8) / _scale);
      if (!inside) continue;
      final b = s.bounds;
      final a = s.level == 'line' ? 0.0 : b.width * b.height;
      if (a < bestA) {
        bestA = a;
        best = s;
      }
    }
    return best;
  }

  _PdPin? _pinFor(_PdShape s) =>
      s.linkId.isEmpty ? null : _pins.where((p) => p.type == s.level && p.linkId == s.linkId).firstOrNull;

  _PdShape? _shapeForPin(_PdPin p) =>
      p.linkId.isEmpty ? null : _shapes.where((s) => s.level == p.type && s.linkId == p.linkId).firstOrNull;

  String _labelFor(String level, String id) {
    switch (level) {
      case 'sector':
        return _sectorById(id)?.name ?? '';
      case 'block':
        return _blockById(id)?.name ?? '';
      case 'plot':
        return _plotById(id)?.p.plotNumber ?? '';
    }
    return '';
  }

  String _shapeLabel(_PdShape s) {
    if (s.level == 'line') return '';
    if (s.linkId.isEmpty) return '?';
    final l = _labelFor(s.level, s.linkId);
    if (l.isNotEmpty) return l;
    final pin = _pinFor(s);
    return pin == null ? '' : _pinLabel(pin);
  }

  String _shapeTitle(_PdShape s) {
    if (s.level == 'line') return 'Reference line';
    final lvl = s.level[0].toUpperCase() + s.level.substring(1);
    if (s.linkId.isEmpty) return 'Unlinked $lvl shape';
    final l = _shapeLabel(s);
    return s.level == 'plot' ? 'Plot $l' : '$lvl $l';
  }

  /// Linked shapes whose server pin is missing or not at the shape centre.
  List<_PdShape> get _unsynced => [
        for (final s in _shapes)
          if (s.level != 'line' && s.linkId.isNotEmpty)
            if (_pinFor(s) == null || (Offset(_pinFor(s)!.x, _pinFor(s)!.y) - s.center).distance > 0.05) s
      ];

  Set<String> _mappedIds(String type) => {..._pinnedIds(type), for (final s in _shapes) if (s.level == type && s.linkId.isNotEmpty) s.linkId};

  // ───────── undo / redo + local storage ─────────
  String _shapesJson() => jsonEncode([for (final s in _shapes) s.toJson()]);

  void _snapshot([String? before]) {
    _undo.add(before ?? _shapesJson());
    if (_undo.length > 60) _undo.removeAt(0);
    _redo.clear();
  }

  void _restore(String json) {
    final out = <_PdShape>[];
    final l = jsonDecode(json);
    if (l is List) {
      for (final j in l) {
        final s = _PdShape.fromJson(j);
        if (s != null) out.add(s);
      }
    }
    _shapes = out;
    if (!_shapes.any((s) => s.id == _selShapeId)) _selShapeId = null;
  }

  void _doUndo() {
    if (_undo.isEmpty) return;
    setState(() {
      _redo.add(_shapesJson());
      _restore(_undo.removeLast());
    });
    _persist();
  }

  void _doRedo() {
    if (_redo.isEmpty) return;
    setState(() {
      _undo.add(_shapesJson());
      _restore(_redo.removeLast());
    });
    _persist();
  }

  String _prefsKey(String projectId) => 'pd_shapes_v2_$projectId';

  Future<void> _loadLocalShapes(String id) async {
    try {
      final sp = await SharedPreferences.getInstance();
      final raw = sp.getString(_prefsKey(id));
      if (!mounted || _projectId != id) return;
      setState(() {
        if (raw == null) {
          _shapes = [];
        } else {
          _restore(raw);
        }
      });
    } catch (e) {
      debugPrint('[PLOT DETAIL] local shapes: $e');
    }
  }

  void _persist() {
    final id = _projectId;
    if (id == null) return;
    final data = _shapesJson();
    SharedPreferences.getInstance().then((sp) => sp.setString(_prefsKey(id), data)).catchError((Object e) {
      debugPrint('[PLOT DETAIL] save shapes: $e');
      return false;
    });
  }

  /// If the server sends outline points with a pin, show them as shapes too.
  void _mergeServerShapes() {
    var added = false;
    for (final p in _pins) {
      if (p.linkId.isEmpty || _shapeForPin(p) != null) continue;
      final pts = _pdRawPoints(p.raw);
      if (pts.length < 3) continue;
      _shapes.add(_PdShape(id: 'srv_${p.key}', level: p.type, pts: pts, linkId: p.linkId));
      added = true;
    }
    if (added) setState(() {});
  }

  // ───────── add / link / divide / delete ─────────
  Future<void> _addShape(_PdShape s) async {
    _snapshot();
    setState(() {
      _shapes.add(s);
      _selShapeId = s.id;
      _selKey = null;
    });
    _persist();
    if (s.level == 'line') return;
    final pending = _pendingPlot;
    if (pending != null && s.level == 'plot') {
      _linkShape(s, pending.p.id);
      setState(() => _pendingPlot = null);
      _toast('Plot ${pending.p.plotNumber} drawn – tap Save Hierarchy to save it');
      return;
    }
    await _linkShapeDialog(s);
  }

  Future<void> _linkShapeDialog(_PdShape s) async {
    final used = {for (final x in _shapes) if (x.level == s.level && x.id != s.id && x.linkId.isNotEmpty) x.linkId};
    final body = await _pickRecord(s.level, used: used, forShape: true);
    if (body == null || !mounted) return;
    final key = s.level == 'plot' ? 'plotId' : (s.level == 'block' ? 'blockId' : 'sectorId');
    final id = '${body[key] ?? ''}';
    if (id.isNotEmpty) _linkShape(s, id);
  }

  void _linkShape(_PdShape s, String id) {
    _snapshot();
    setState(() {
      s.linkId = id;
      if (s.level == 'sector') {
        _sectorId = id;
        _blockId = null;
      }
      if (s.level == 'block') {
        _blockId = id;
        final b = _blockById(id);
        if (b != null && b.sectorId.isNotEmpty) _sectorId = b.sectorId;
      }
    });
    _persist();
  }

  Future<void> _finishPolygon() async {
    if (_poly.length < 3) {
      _toast('A polygon needs at least 3 points');
      return;
    }
    final pts = [for (final p in _poly) _px2pct(p)];
    setState(() => _poly.clear());
    await _addShape(_PdShape(id: _newId(), level: _level, pts: pts));
  }

  Future<void> _divideDialog(_PdShape s) async {
    final rows = TextEditingController(text: '2');
    final cols = TextEditingController(text: '10');
    final blk = _blockId == null ? null : _blockById(_blockId!);
    var autoLink = blk != null;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Divide into Plots', style: TextStyle(color: _mMaroon, fontWeight: FontWeight.w900)),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Split the selected shape into equal plots (rows × columns).', style: TextStyle(fontSize: 13, color: _mSlate)),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                  child: TextField(controller: rows, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Rows'))),
              const SizedBox(width: 12),
              Expanded(
                  child:
                      TextField(controller: cols, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Columns'))),
            ]),
            const SizedBox(height: 8),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: autoLink,
              activeColor: _mMaroon,
              onChanged: blk == null ? null : (v) => setD(() => autoLink = v ?? false),
              title: Text(
                  blk == null
                      ? 'Select a Block (Drawing Level row) to auto-link plots'
                      : 'Link to unmapped plots of ${blk.name} in order',
                  style: const TextStyle(fontSize: 13)),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(
                style: FilledButton.styleFrom(backgroundColor: _mMaroon), onPressed: () => Navigator.pop(ctx, true), child: const Text('Divide')),
          ],
        ),
      ),
    );
    final r = int.tryParse(rows.text.trim()) ?? 0, c = int.tryParse(cols.text.trim()) ?? 0;
    rows.dispose();
    cols.dispose();
    if (ok != true || !mounted) return;
    if (r < 1 || c < 1) {
      _toast('Rows and Columns must be at least 1');
      return;
    }
    if (r * c > 400) {
      _toast('Maximum 400 plots at a time');
      return;
    }
    final b = s.bounds;
    final w = b.width / c, h = b.height / r;
    final mapped = _mappedIds('plot');
    final free = autoLink && blk != null
        ? _plots.where((p) => _pdNorm(p.p.blockName) == _pdNorm(blk.name) && !mapped.contains(p.p.id)).toList()
        : <_PdPlot>[];
    final polyClip = s.pts.length > 4;
    _snapshot();
    var made = 0, linked = 0;
    setState(() {
      if (s.level == 'plot' && s.linkId.isEmpty) _shapes.remove(s);
      final base = _newId();
      for (var i = 0; i < r; i++) {
        for (var j = 0; j < c; j++) {
          final l = b.left + j * w, t = b.top + i * h;
          if (polyClip && !_pdInPoly(Offset(l + w / 2, t + h / 2), s.pts)) continue;
          final link = linked < free.length ? free[linked] : null;
          if (link != null) linked++;
          made++;
          _shapes.add(_PdShape(
            id: '${base}_${i}_$j',
            level: 'plot',
            pts: [Offset(l, t), Offset(l + w, t), Offset(l + w, t + h), Offset(l, t + h)],
            linkId: link?.p.id ?? '',
          ));
        }
      }
      _selShapeId = null;
    });
    _persist();
    _toast('$made plots created, $linked linked. Tap Save Hierarchy to save.');
  }

  Future<void> _deleteSelected() async {
    final s = _selShape;
    if (s == null) {
      final p = _sel;
      if (p != null) await _deletePin(p);
      return;
    }
    final pin = _pinFor(s);
    var alsoPin = false;
    if (pin != null) {
      final r = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Delete shape', style: TextStyle(color: _mMaroon, fontWeight: FontWeight.w900)),
          content: Text('${_shapeTitle(s)} also has a pin on the server. Remove the pin too?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(ctx, 'shape'), child: const Text('Shape only')),
            FilledButton(
                style: FilledButton.styleFrom(backgroundColor: _mMaroon),
                onPressed: () => Navigator.pop(ctx, 'both'),
                child: const Text('Shape + Pin')),
          ],
        ),
      );
      if (r == null) return;
      alsoPin = r == 'both';
    }
    _snapshot();
    setState(() {
      _shapes.remove(s);
      _selShapeId = null;
    });
    _persist();
    if (alsoPin && pin != null) await _deletePin(pin, ask: false);
  }

  // ───────── Save Hierarchy → one pin per linked shape (at its centre) ─────────
  Future<void> _saveHierarchy() async {
    final id = _projectId;
    if (id == null) return;
    if (_poly.isNotEmpty) await _finishPolygon();
    final todo = _unsynced;
    final unlinked = _shapes.where((s) => s.level != 'line' && s.linkId.isEmpty).length;
    if (todo.isEmpty) {
      _toast(unlinked > 0
          ? 'Everything is saved. $unlinked shape(s) are not linked to a Master record yet.'
          : 'Everything is already saved');
      return;
    }
    const rank = {'sector': 0, 'block': 1, 'plot': 2};
    todo.sort((a, b) => (rank[a.level] ?? 3).compareTo(rank[b.level] ?? 3));
    setState(() => _busy = true);
    var ok = 0;
    final errors = <String>[];
    for (final s in todo) {
      final c = s.center;
      final x = double.parse(c.dx.clamp(0.0, 100.0).toStringAsFixed(3));
      final y = double.parse(c.dy.clamp(0.0, 100.0).toStringAsFixed(3));
      try {
        final pin = _pinFor(s);
        if (pin != null) {
          await _PdApi.movePin(id, pin.type, pin.id, x, y);
          pin.x = x;
          pin.y = y;
        } else {
          await _PdApi.addPin(id, _bodyFor(s.level, s.linkId)
            ..['x'] = x
            ..['y'] = y);
        }
        ok++;
      } catch (e) {
        errors.add('${_shapeTitle(s)}: ${e.toString().replaceFirst('Exception: ', '')}');
      }
    }
    _persist();
    await _loadProject(keepImage: true);
    if (!mounted) return;
    setState(() => _busy = false);
    if (errors.isEmpty) {
      _toast('Hierarchy saved – $ok item(s) synced to server${unlinked > 0 ? ' ($unlinked unlinked shape(s) skipped)' : ''}');
    } else {
      debugPrint('[PLOT DETAIL] save hierarchy errors: $errors');
      _toast('Saved $ok, failed ${errors.length}. ${errors.first}');
    }
  }

  void _zoom(double f) {
    final c = Offset(_viewport.width / 2, _viewport.height / 2);
    final m = Matrix4.translationValues(c.dx, c.dy, 0)
      ..multiply(Matrix4.diagonal3Values(f, f, 1))
      ..multiply(Matrix4.translationValues(-c.dx, -c.dy, 0));
    setState(() => _tc.value = m..multiply(_tc.value));
  }

  void _fit() {
    if (_imgSize == Size.zero || _viewport == Size.zero) return;
    final s = (_viewport.width / _imgSize.width) < (_viewport.height / _imgSize.height)
        ? _viewport.width / _imgSize.width
        : _viewport.height / _imgSize.height;
    final dx = (_viewport.width - _imgSize.width * s) / 2;
    final dy = (_viewport.height - _imgSize.height * s) / 2;
    _tc.value = Matrix4.diagonal3Values(s, s, 1)..setTranslationRaw(dx, dy, 0);
    _fitted = true;
  }

  // ═════════════════════════ UI ═════════════════════════
  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final wide = w >= 1000;
    return Scaffold(
      backgroundColor: _mCream,
      drawer: const AdminDrawer(),
      appBar: const AdminPremiumAppBar(title: 'Masters • Plot Detail', icon: Icons.map_rounded),
      bottomNavigationBar: const AdminBottomNavBar(currentIndex: 0),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _mMaroon))
          : RefreshIndicator(
              color: _mMaroon,
              onRefresh: _loadAll,
              child: ListView(
                // map par ungli ho to page scroll na ho (drawing / pan ke liye)
                physics: _mapTouch ? const NeverScrollableScrollPhysics() : const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
                children: [
                  if (_loadError != null) _errorCard(),
                  _heroCard(),
                  const SizedBox(height: 12),
                  ..._banners(),
                  _statTiles(wide),
                  const SizedBox(height: 12),
                  if (wide)
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(child: _mapCard(600)),
                      const SizedBox(width: 12),
                      SizedBox(width: 320, child: _hierarchyCard()),
                    ])
                  else ...[
                    _mapCard((MediaQuery.of(context).size.height * 0.55).clamp(340.0, 560.0)),
                    const SizedBox(height: 12),
                    _hierarchyCard(),
                  ],
                  const SizedBox(height: 16),
                  _inventorySection(wide),
                ],
              ),
            ),
    );
  }

  BoxDecoration _deco({Color? color}) => BoxDecoration(
        color: color ?? Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF0E7DC)),
        boxShadow: [BoxShadow(color: _mDeep.withValues(alpha: 0.06), blurRadius: 14, offset: const Offset(0, 4))],
      );

  /// Card with a coloured strip on the left (like My Leaves / attendance tiles).
  Widget _stripCard(Color c, Widget child, {EdgeInsets padding = const EdgeInsets.all(12), VoidCallback? onTap, Color? bg}) {
    return Container(
      decoration: _deco(color: bg),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Container(width: 4, color: c),
                Expanded(child: Padding(padding: padding, child: child)),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _errorCard() => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: const Color(0xFFFBE3E5), borderRadius: BorderRadius.circular(16)),
        child: Text(_loadError!, style: const TextStyle(color: Color(0xFFB4232C), fontWeight: FontWeight.w700)),
      );

  // ───────── hero (project + map buttons) ─────────
  Widget _heroCard() {
    final p = _project;
    final hasMap = _hasMap;
    Widget hb(IconData i, String t, VoidCallback? f, {bool gold = true}) => Expanded(
          child: Material(
            color: gold ? const Color(0xFFD9B13E) : Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(13),
            child: InkWell(
              borderRadius: BorderRadius.circular(13),
              onTap: f,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
                decoration: gold
                    ? null
                    : BoxDecoration(borderRadius: BorderRadius.circular(13), border: Border.all(color: Colors.white.withValues(alpha: 0.35))),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(i, size: 16, color: gold ? _mDeep : Colors.white),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(t,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: gold ? _mDeep : Colors.white)),
                  ),
                ]),
              ),
            ),
          ),
        );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF8B1A2B), Color(0xFF5A0E17), Color(0xFF4A0B13)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          const BoxShadow(color: Color(0xFFE8D4D4), offset: Offset(0, 6)),
          BoxShadow(color: _mDeep.withValues(alpha: 0.25), blurRadius: 16, offset: const Offset(0, 8)),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: _mGold)),
          child: const Text('MASTERS • PLOT DETAIL',
              style: TextStyle(color: Color(0xFFF3D58A), fontSize: 10.5, fontWeight: FontWeight.w900, letterSpacing: 1)),
        ),
        const SizedBox(height: 10),
        InkWell(
          onTap: _pickProject,
          borderRadius: BorderRadius.circular(8),
          child: Row(children: [
            Expanded(
              child: Text(p?.name ?? 'Select Project',
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
            ),
            const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white),
          ]),
        ),
        const SizedBox(height: 4),
        Text.rich(
          TextSpan(style: TextStyle(color: _mGoldLight.withValues(alpha: 0.9), fontSize: 12, height: 1.35), children: const [
            TextSpan(text: 'Place pins for '),
            TextSpan(text: 'Sector → Block → Plot', style: TextStyle(color: Color(0xFFF3C553), fontWeight: FontWeight.w800)),
            TextSpan(text: ' on the site map. Plot colour shows booking status.'),
          ]),
        ),
        const SizedBox(height: 12),
        Row(children: [
          hb(Icons.upload_rounded, hasMap ? 'Replace Map' : 'Upload Map', _projectId == null || _busy ? null : _uploadMap),
          const SizedBox(width: 8),
          hb(Icons.refresh_rounded, 'Refresh', _loadAll, gold: false),
          const SizedBox(width: 8),
          hb(Icons.push_pin_rounded, 'Add Pin', !hasMap ? null : () => _setTool(_PdTool.pin)),
        ]),
      ]),
    );
  }

  Future<void> _pickProject() async {
    final id = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.6),
          child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
            const Text('Select Project', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: _mMaroon)),
            const SizedBox(height: 10),
            for (final x in _projects)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _stripCard(
                  x.id == _projectId ? _mMaroon : const Color(0xFFE5D9CB),
                  Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(x.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                        Text(_countText(x), style: const TextStyle(fontSize: 12, color: _mSlate)),
                      ]),
                    ),
                    if (x.id == _projectId) const Icon(Icons.check_circle, color: _mMaroon),
                  ]),
                  onTap: () => Navigator.pop(ctx, x.id),
                ),
              ),
          ]),
        ),
      ),
    );
    if (id != null) await _selectProject(id);
  }

  String _countText(ProjectMaster x) {
    final c = _projectCounts[x.id];
    final plots = (c != null && c.$1 > 0) ? c.$1 : _plotsOf(x).length;
    return c != null ? '$plots plots • ${c.$2} pins' : '$plots plots';
  }

  List<Widget> _banners() {
    Widget b(IconData i, String t, Color fg, Color bg, Color bd, {Widget? action}) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16), border: Border.all(color: bd, width: 1.5)),
            child: Row(children: [
              Icon(i, size: 18, color: fg),
              const SizedBox(width: 8),
              Expanded(child: Text(t, style: TextStyle(fontSize: 12.5, color: fg, fontWeight: FontWeight.w600, height: 1.35))),
              if (action != null) action,
            ]),
          ),
        );
    return [
      if (_mapError != null)
        b(Icons.info_outline_rounded, _mapError!, const Color(0xFF9A5B0D), const Color(0xFFFFF8E6), const Color(0xFFF0D48E),
            action: TextButton(onPressed: () => _loadProject(), child: const Text('Retry'))),
      if (_unsynced.isNotEmpty)
        b(Icons.cloud_upload_outlined, '${_unsynced.length} drawn item(s) not saved to the server yet.', const Color(0xFF2F7D52),
            const Color(0xFFEAF5EE), const Color(0xFFA9D3B8),
            action: TextButton(onPressed: _busy ? null : _saveHierarchy, child: const Text('Save'))),
      if (_pendingPlot != null)
        b(Icons.push_pin_rounded, 'Mark Plot ${_pendingPlot!.p.plotNumber} on the map: tap with Pin, or draw it with Rect / Polygon', _mMaroon,
            const Color(0xFFFBF3E4), _mGold,
            action: TextButton(onPressed: () => setState(() => _pendingPlot = null), child: const Text('Cancel'))),
    ];
  }

  // ───────── stat tiles ─────────
  Widget _statTiles(bool wide) {
    final plots = _plots;
    final ids = plots.map((p) => p.p.id).toSet();
    final mapped = _mappedIds('plot').where(ids.contains).length;
    int c(String st) => plots.where((p) => p.status == st).length;
    final tiles = [
      (Icons.check_circle_rounded, c('Available'), 'AVAILABLE', _pdStatusColor['Available']!),
      (Icons.bookmark_rounded, c('Booked'), 'BOOKED', _pdStatusColor['Booked']!),
      (Icons.schedule_rounded, c('On Hold'), 'ON HOLD', _pdStatusColor['On Hold']!),
      (Icons.verified_rounded, c('Registered'), 'REGISTERED', _pdStatusColor['Registered']!),
      (Icons.location_on_rounded, mapped, 'MAPPED', _mMaroon),
      (Icons.crop_free_rounded, plots.length - mapped, 'UNMAPPED', const Color(0xFF7E57C2)),
    ];
    return LayoutBuilder(builder: (ctx, cons) {
      final cols = wide ? 6 : 3;
      const gap = 8.0;
      final tw = (cons.maxWidth - gap * (cols - 1)) / cols;
      return Wrap(spacing: gap, runSpacing: gap, children: [
        for (final t in tiles)
          SizedBox(
            width: tw,
            child: _stripCard(
              t.$4,
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(t.$1, size: 17, color: t.$4),
                const SizedBox(height: 4),
                Text('${t.$2}', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: t.$4)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(t.$3, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: _mSlate, letterSpacing: 0.4)),
                ),
              ]),
              padding: const EdgeInsets.fromLTRB(10, 10, 8, 9),
            ),
          ),
      ]);
    });
  }

  Widget _iconBox(IconData i, {double size = 38}) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_mMaroon, _mDeep], begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(11)),
        child: Icon(i, color: _mGoldLight, size: size * 0.48),
      );

  InputDecoration _dd(String label, IconData icon) => InputDecoration(
        labelText: label,
        isDense: true,
        filled: true,
        fillColor: const Color(0xFFFFFCF7),
        prefixIcon: Icon(icon, color: _mMaroon, size: 19),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFECE3D8))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFECE3D8))),
      );

  Widget _pill(String t, bool on, VoidCallback f) => Padding(
        padding: const EdgeInsets.only(right: 7),
        child: Material(
          color: on ? _mMaroon : Colors.white,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: f,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20), border: Border.all(color: on ? _mMaroon : const Color(0xFFE5D9CB), width: 1.5)),
              child: Text(t, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: on ? Colors.white : _mInk)),
            ),
          ),
        ),
      );

  Widget _levelPills() => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          _pill('1. Sector', _level == 'sector', () => setState(() => _level = 'sector')),
          _pill('2. Block', _level == 'block', () => setState(() => _level = 'block')),
          _pill('3. Plot', _level == 'plot', () => setState(() => _level = 'plot')),
        ]),
      );

  // ───────── map card ─────────
  Widget _mapCard(double height) {
    Widget leg(String l, String t, Color c) => Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(color: c.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(4)),
            child: Text(l, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900, color: c)),
          ),
          const SizedBox(width: 4),
          Text(t, style: const TextStyle(fontSize: 11.5, color: Color(0xFF5E4E4A))),
        ]);
    final blk = _blockId == null ? null : _blockById(_blockId!);
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: _deco(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(child: Text('Site Map', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: _mInk))),
          if (blk != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: const Color(0xFFF6E9E7), borderRadius: BorderRadius.circular(10)),
              child: Text(blk.name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _mMaroon)),
            ),
        ]),
        const SizedBox(height: 2),
        Text(_toolHint(), style: const TextStyle(fontSize: 11.5, color: _mSlate)),
        const SizedBox(height: 8),
        Wrap(spacing: 10, runSpacing: 6, children: [
          leg('A', 'Available', _pdStatusColor['Available']!),
          leg('B', 'Booked', _pdStatusColor['Booked']!),
          leg('H', 'Hold', _pdStatusColor['On Hold']!),
          leg('R', 'Regd', _pdStatusColor['Registered']!),
          leg('C', 'Cancelled', _pdStatusColor['Cancelled']!),
          leg('U', 'Unlinked', _pdUnlinked),
        ]),
        const SizedBox(height: 10),
        _levelSection(),
        const SizedBox(height: 10),
        _toolbar(),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Container(
            height: height,
            decoration: BoxDecoration(border: Border.all(color: const Color(0xFFF0E7DC)), borderRadius: BorderRadius.circular(16)),
            child: !_hasMap
                ? (_mapLoading ? const Center(child: CircularProgressIndicator(color: _mMaroon)) : _uploadBox())
                : Listener(
                    onPointerDown: (_) {
                      if (!_mapTouch) setState(() => _mapTouch = true);
                    },
                    onPointerUp: (_) => setState(() => _mapTouch = false),
                    onPointerCancel: (_) => setState(() => _mapTouch = false),
                    child: Stack(children: [
                      Positioned.fill(child: _mapView()),
                      if (_poly.isNotEmpty) Positioned(left: 8, right: 8, bottom: 8, child: _polygonBar()),
                      if (_busy || _mapLoading)
                        const Positioned(left: 0, right: 0, top: 0, child: LinearProgressIndicator(minHeight: 3, color: _mGold, backgroundColor: Colors.transparent)),
                      Positioned(
                        left: 8,
                        top: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(10)),
                          child: Text('${_pins.length} pins • ${_shapes.length} shapes', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: _mMaroon)),
                        ),
                      ),
                    ]),
                  ),
          ),
        ),
        const SizedBox(height: 6),
        const Text('Outlines are kept on this device. Save Hierarchy sends one pin per Sector / Block / Plot to the server.',
            style: TextStyle(fontSize: 11, color: _mSlate)),
      ]),
    );
  }

  String _toolHint() {
    final lvl = _level == 'plot' ? 'Plot' : (_level == 'block' ? 'Block' : 'Sector');
    switch (_tool) {
      case _PdTool.select:
        return 'Tap a pin or shape to see details. Drag to pan, pinch to zoom.';
      case _PdTool.move:
        return 'Drag a pin or shape to move it. Pins save on release; shapes need Save Hierarchy.';
      case _PdTool.rect:
        return 'Drag on the map to draw a $lvl rectangle, then pick its Master record.';
      case _PdTool.polygon:
        return 'Tap the corners of the $lvl. Tap the first point or Finish to close it.';
      case _PdTool.line:
        return 'Drag to draw a reference line (road, boundary).';
      case _PdTool.divide:
        return 'Tap a drawn shape to split it into equal plots.';
      case _PdTool.pin:
        return 'Tap the map where the $lvl is – then select the Master record.';
    }
  }

  void _setTool(_PdTool tool) {
    setState(() {
      _tool = tool;
      if (tool != _PdTool.polygon) _poly.clear();
      if (tool != _PdTool.pin && tool != _PdTool.rect && tool != _PdTool.polygon) _pendingPlot = null;
    });
  }

  /// Drawing Level + Sector / Block (like the web portal).
  Widget _levelSection() {
    final sectors = _sectors;
    final blocks = _blocks;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: const Color(0xFFFFFCF7), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFF0E7DC))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('DRAWING LEVEL', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: _mSlate, letterSpacing: 0.8)),
        const SizedBox(height: 6),
        _levelPills(),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: DropdownButtonFormField<String?>(
              key: ValueKey('sec_${_projectId}_$_sectorId'),
              initialValue: sectors.any((s) => s.id == _sectorId) ? _sectorId : null,
              isExpanded: true,
              decoration: _dd('Sector', Icons.grid_view_rounded),
              items: [
                const DropdownMenuItem<String?>(value: null, child: Text('All sectors', overflow: TextOverflow.ellipsis)),
                for (final s in sectors) DropdownMenuItem<String?>(value: s.id, child: Text(s.name, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => setState(() {
                _sectorId = v;
                _blockId = null;
              }),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: DropdownButtonFormField<String?>(
              key: ValueKey('blk_${_projectId}_${_sectorId}_$_blockId'),
              initialValue: blocks.any((b) => b.id == _blockId) ? _blockId : null,
              isExpanded: true,
              decoration: _dd('Block', Icons.view_module_rounded),
              items: [
                const DropdownMenuItem<String?>(value: null, child: Text('All blocks', overflow: TextOverflow.ellipsis)),
                for (final b in blocks) DropdownMenuItem<String?>(value: b.id, child: Text(b.name, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => setState(() => _blockId = v),
            ),
          ),
        ]),
      ]),
    );
  }

  /// Tool bar: Select / Move / Rect / Polygon / Line / Divide / Pin, undo / redo, zoom, Save Hierarchy.
  Widget _toolbar() {
    Widget tool(_PdTool t, IconData i, String label) {
      final on = _tool == t;
      return Padding(
        padding: const EdgeInsets.only(right: 6),
        child: Material(
          color: on ? const Color(0xFFFBF3E4) : Colors.white,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: _hasMap ? () => _setTool(t) : null,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10), border: Border.all(color: on ? _mGoldDark : const Color(0xFFE5D9CB), width: on ? 1.6 : 1)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(i, size: 16, color: on ? _mGoldDark : _mInk),
                const SizedBox(width: 5),
                Text(label, style: TextStyle(fontSize: 12.5, fontWeight: on ? FontWeight.w900 : FontWeight.w700, color: on ? _mGoldDark : _mInk)),
              ]),
            ),
          ),
        ),
      );
    }

    Widget ib(IconData i, String tip, VoidCallback? f) => Tooltip(
          message: tip,
          child: InkWell(
            borderRadius: BorderRadius.circular(9),
            onTap: f,
            child: SizedBox(width: 34, height: 34, child: Icon(i, size: 18, color: f == null ? const Color(0xFFCFC4BC) : _mMaroon)),
          ),
        );

    Widget group(List<Widget> kids) => Container(
          decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(11), border: Border.all(color: const Color(0xFFE5D9CB))),
          child: Row(mainAxisSize: MainAxisSize.min, children: kids),
        );

    final pending = _unsynced.length;
    final canDelete = _selShape != null || _sel != null;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          tool(_PdTool.select, Icons.near_me_outlined, 'Select'),
          tool(_PdTool.move, Icons.open_with_rounded, 'Move'),
          tool(_PdTool.rect, Icons.crop_square_rounded, 'Rect'),
          tool(_PdTool.polygon, Icons.pentagon_outlined, 'Polygon'),
          tool(_PdTool.line, Icons.show_chart_rounded, 'Line'),
          tool(_PdTool.divide, Icons.content_cut_rounded, 'Divide'),
          tool(_PdTool.pin, Icons.add_location_alt_outlined, 'Pin'),
        ]),
      ),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
        group([
          ib(Icons.undo_rounded, 'Undo', _undo.isEmpty ? null : _doUndo),
          ib(Icons.redo_rounded, 'Redo', _redo.isEmpty ? null : _doRedo),
          ib(Icons.delete_outline_rounded, 'Delete selected', canDelete ? _deleteSelected : null),
        ]),
        group([
          ib(Icons.remove_rounded, 'Zoom out', _hasMap ? () => _zoom(0.8) : null),
          SizedBox(
            width: 44,
            child: Text('${(_scale * 100).round()}%',
                textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: _mMaroon)),
          ),
          ib(Icons.add_rounded, 'Zoom in', _hasMap ? () => _zoom(1.25) : null),
          ib(Icons.fit_screen_rounded, 'Fit map', _hasMap ? () => setState(_fit) : null),
        ]),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF2F7D52),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
          ),
          onPressed: _busy || _projectId == null ? null : _saveHierarchy,
          icon: const Icon(Icons.save_rounded, size: 18),
          label: Text(pending > 0 ? 'Save Hierarchy ($pending)' : 'Save Hierarchy', style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
      ]),
    ]);
  }

  Widget _polygonBar() => Container(
        padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: _mDeep.withValues(alpha: 0.2), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: Row(children: [
          Expanded(
            child: Text('${_poly.length} point(s) – tap the first point to close',
                maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _mInk)),
          ),
          TextButton(onPressed: () => setState(() => _poly.removeLast()), child: const Text('Undo point')),
          TextButton(onPressed: () => setState(() => _poly.clear()), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _mMaroon, visualDensity: VisualDensity.compact),
            onPressed: _poly.length >= 3 ? _finishPolygon : null,
            child: const Text('Finish'),
          ),
        ]),
      );

  Widget _uploadBox() => Container(
        color: const Color(0xFFFFFCF7),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 460),
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: const Color(0xFFFBF3E4),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _mGold, width: 1.5),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              _iconBox(Icons.map_rounded, size: 60),
              const SizedBox(height: 12),
              const Text('Upload the project Site Map',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: _mMaroon)),
              const SizedBox(height: 6),
              Text(
                  _projectId == null
                      ? 'Select a project above first.'
                      : 'Choose a layout image (JPG / PNG / WEBP, max 5 MB). Then place Sector, Block and Plot pins on it.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12.5, color: _mSlate, height: 1.4)),
              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: _mMaroon,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                onPressed: _projectId == null || _busy ? null : _uploadMap,
                icon: const Icon(Icons.upload_rounded),
                label: const Text('Choose Map Image', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ]),
          ),
        ),
      );

  Widget _mapView() {
    final drawing = _dragPin != null || _moveShape != null || _tool == _PdTool.rect || _tool == _PdTool.line;
    return LayoutBuilder(builder: (ctx, c) {
      _viewport = Size(c.maxWidth, c.maxHeight);
      if (!_fitted) WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? setState(_fit) : null);
      return Container(
        color: const Color(0xFFF4EFE6),
        child: InteractiveViewer(
          transformationController: _tc,
          constrained: false,
          minScale: 0.05,
          maxScale: 12,
          boundaryMargin: const EdgeInsets.all(3000),
          panEnabled: !drawing,
          onInteractionUpdate: (_) => setState(() {}),
          child: Listener(
            onPointerDown: _onDown,
            onPointerMove: _onMove,
            onPointerUp: _onUp,
            onPointerCancel: (_) {
              _pointers = 0;
              _cancelDrag();
            },
            child: SizedBox(
              width: _imgSize.width,
              height: _imgSize.height,
              child: Stack(children: [
                Positioned.fill(
                  child: _img != null
                      ? Image.memory(_img!, fit: BoxFit.fill, gaplessPlayback: true)
                      : Image.network(_imgUrl!, fit: BoxFit.fill, gaplessPlayback: true),
                ),
                Positioned.fill(
                  child: CustomPaint(
                    painter: _PdPainter(
                      pins: _pins,
                      shapes: _shapes,
                      selShapeId: _selShapeId,
                      shapeLabel: _shapeLabel,
                      shapeStatus: _shapeStatus,
                      covered: {for (final s in _shapes) if (s.linkId.isNotEmpty) '${s.level}:${s.linkId}'},
                      draftA: _dragStart,
                      draftB: _dragNow,
                      draftLine: _tool == _PdTool.line,
                      poly: List<Offset>.from(_poly),
                      selKey: _selKey,
                      labelOf: _pinLabel,
                      statusOf: _pinStatus,
                      hidden: _hiddenStatus,
                      scale: _scale,
                      imgSize: _imgSize,
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ),
      );
    });
  }

  // ───────── hierarchy (Sector → Block progress) ─────────
  Widget _hierarchyCard() {
    final plots = _plots;
    final mappedIds = _mappedIds('plot');
    final drawnSec = _mappedIds('sector');
    final drawnBlk = _mappedIds('block');
    final pct = plots.isEmpty ? 0 : (plots.where((p) => mappedIds.contains(p.p.id)).length * 100 / plots.length).round();
    final sectors = _sectors;
    final rows = <Widget>[];
    for (final s in sectors) {
      rows.add(Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(children: [
          Icon(drawnSec.contains(s.id) ? Icons.check_circle_rounded : Icons.radio_button_unchecked, size: 16,
              color: drawnSec.contains(s.id) ? const Color(0xFF2F7D52) : const Color(0xFFB8ABA5)),
          const SizedBox(width: 6),
          Expanded(child: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5))),
          Text(drawnSec.contains(s.id) ? 'mapped' : 'not mapped',
              style: TextStyle(
                  fontSize: 11.5, fontWeight: FontWeight.w700, color: drawnSec.contains(s.id) ? const Color(0xFF2F7D52) : const Color(0xFFB7832F))),
        ]),
      ));
      for (final b in _allBlocks.where((b) => b.sectorId == s.id)) {
        final bp = plots.where((p) => _pdNorm(p.p.blockName) == _pdNorm(b.name) && _pdNorm(p.p.sectorName) == _pdNorm(s.name)).toList();
        final m = bp.where((p) => mappedIds.contains(p.p.id)).length;
        final c = bp.isEmpty
            ? _mSlate
            : m == bp.length
                ? const Color(0xFF2F7D52)
                : (m == 0 ? const Color(0xFFB4232C) : const Color(0xFFB7832F));
        rows.add(InkWell(
          onTap: () => setState(() {
            _sectorId = s.id;
            _blockId = b.id;
          }),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 5, 0, 0),
            child: Row(children: [
              Icon(Icons.view_module_rounded, size: 14, color: drawnBlk.contains(b.id) ? _pdBlockColor : const Color(0xFFB8ABA5)),
              const SizedBox(width: 6),
              Expanded(
                  child: Text(b.name,
                      style: TextStyle(fontSize: 13, fontWeight: _blockId == b.id ? FontWeight.w900 : FontWeight.w600, color: _mInk))),
              Text('$m / ${bp.length} plots', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: c)),
            ]),
          ),
        ));
      }
    }
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _deco(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.account_tree_rounded, color: _mMaroon, size: 19),
          const SizedBox(width: 8),
          const Expanded(child: Text('Drawing Hierarchy', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(color: const Color(0xFFF6F0E2), borderRadius: BorderRadius.circular(10)),
            child: Text('$pct% done', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: _mGoldDark)),
          ),
        ]),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(value: pct / 100, minHeight: 7, backgroundColor: const Color(0xFFECE3D8), color: _mGold),
        ),
        const SizedBox(height: 4),
        if (rows.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text('No Sector Master records found for this project.', style: TextStyle(fontSize: 12.5, color: _mSlate)),
          )
        else
          ...rows,
      ]),
    );
  }

  // ───────── Plot Inventory (My Leaves style cards) ─────────
  Widget _inventorySection(bool wide) {
    final mappedIds = _mappedIds('plot');
    final q = _search.trim().toLowerCase();
    final sec = _sectorId == null ? null : _sectorById(_sectorId!);
    final blk = _blockId == null ? null : _blockById(_blockId!);
    final rows = _plots.where((p) {
      if (sec != null && _pdNorm(p.p.sectorName) != _pdNorm(sec.name)) return false;
      if (blk != null && _pdNorm(p.p.blockName) != _pdNorm(blk.name)) return false;
      if (_invFilter == 'Unmapped' && mappedIds.contains(p.p.id)) return false;
      if (_invFilter != 'All' && _invFilter != 'Unmapped' && p.status != _invFilter) return false;
      if (q.isEmpty) return true;
      return [p.p.plotNumber, p.p.sectorName, p.p.blockName, p.p.plcNames, p.status, p.customer, p.bookingNo]
          .any((x) => x.toLowerCase().contains(q));
    }).toList();
    final shown = rows.take(_invLimit).toList();

    Widget card(_PdPlot p) {
      final c = _pdStatusColor[p.status] ?? _mSlate;
      final mapped = mappedIds.contains(p.p.id);
      return _stripCard(
        c,
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(color: const Color(0xFFFBF3E4), borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.crop_square_rounded, size: 18, color: _mMaroon),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Plot ${p.p.plotNumber}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(
                    [p.p.sectorName, p.p.blockName, p.p.sizeLabel, if (p.p.plcNames.isNotEmpty) 'PLC ${p.p.plcNames}']
                        .where((x) => x.isNotEmpty)
                        .join(' • '),
                    style: const TextStyle(fontSize: 11.5, color: _mSlate)),
              ]),
            ),
            const SizedBox(width: 6),
            _statusPill(p.status),
          ]),
          if (p.customer.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text.rich(TextSpan(children: [
              TextSpan(text: p.customer, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              if (p.bookingNo.isNotEmpty) TextSpan(text: '  •  ${p.bookingNo}', style: const TextStyle(color: _mSlate, fontSize: 12)),
            ])),
          ],
          const SizedBox(height: 8),
          Row(children: [
            Icon(mapped ? Icons.location_on_rounded : Icons.radio_button_unchecked, size: 15,
                color: mapped ? const Color(0xFF2F7D52) : const Color(0xFFB8ABA5)),
            const SizedBox(width: 4),
            Text(mapped ? 'Mapped' : 'Unmapped',
                style: TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w700, color: mapped ? const Color(0xFF2F7D52) : const Color(0xFF9E928D))),
            const Spacer(),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: _mMaroon, visualDensity: VisualDensity.compact),
              onPressed: !_hasMap ? null : () => mapped ? _focusPlot(p) : _startDrawFor(p),
              child: Text(mapped ? 'View on Map ›' : '+ Map Plot', style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
          ]),
        ]),
      );
    }

    const filters = ['All', 'Unmapped', 'Available', 'Booked', 'On Hold', 'Registered', 'Cancelled'];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Icon(Icons.grid_view_rounded, color: _mMaroon, size: 20),
        const SizedBox(width: 8),
        const Expanded(child: Text('Plot Inventory', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
        Text('${rows.length} plots', style: const TextStyle(fontSize: 12.5, color: _mSlate, fontWeight: FontWeight.w600)),
      ]),
      const SizedBox(height: 10),
      TextField(
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: Colors.white,
          prefixIcon: const Icon(Icons.search_rounded, color: _mMaroon),
          hintText: 'Search plot, customer, booking...',
          contentPadding: const EdgeInsets.symmetric(vertical: 13),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFEFE3CF))),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFEFE3CF), width: 1.5)),
        ),
        onChanged: (v) => setState(() {
          _search = v;
          _invLimit = 40;
        }),
      ),
      const SizedBox(height: 10),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final f in filters)
            _pill(f, _invFilter == f, () => setState(() {
                  _invFilter = f;
                  _invLimit = 40;
                })),
        ]),
      ),
      const SizedBox(height: 4),
      if (rows.isEmpty)
        Container(
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.all(22),
          width: double.infinity,
          decoration: _deco(),
          child: const Text('No plots found', textAlign: TextAlign.center, style: TextStyle(color: _mSlate, fontWeight: FontWeight.w700)),
        )
      else if (wide)
        LayoutBuilder(builder: (ctx, cons) {
          final cw = (cons.maxWidth - 10) / 2;
          return Wrap(spacing: 10, runSpacing: 10, children: [for (final p in shown) SizedBox(width: cw, child: card(p))]);
        })
      else
        for (final p in shown) Padding(padding: const EdgeInsets.only(top: 10), child: card(p)),
      if (rows.length > shown.length)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Center(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(foregroundColor: _mMaroon, side: const BorderSide(color: _mGold)),
              onPressed: () => setState(() => _invLimit += 40),
              child: Text('Show more (${rows.length - shown.length})'),
            ),
          ),
        ),
    ]);
  }

  void _focusPlot(_PdPlot p) {
    final s = _pins.where((x) => x.type == 'plot' && x.plotId == p.p.id).firstOrNull;
    final sh = _shapes.where((x) => x.level == 'plot' && x.linkId == p.p.id).firstOrNull;
    if (s == null && sh == null) return;
    if (_viewport != Size.zero && _imgSize != Size.zero) {
      final fitK = (_viewport.width / _imgSize.width) < (_viewport.height / _imgSize.height)
          ? _viewport.width / _imgSize.width
          : _viewport.height / _imgSize.height;
      final k = (fitK * 4).clamp(0.05, 12.0);
      final c = s != null ? _toPx(s) : _pct2px(sh!.center);
      _tc.value = Matrix4.diagonal3Values(k, k, 1)..setTranslationRaw(_viewport.width / 2 - c.dx * k, _viewport.height / 2 - c.dy * k, 0);
    }
    setState(() {
      _selKey = s?.key;
      _selShapeId = sh?.id;
      _tool = _PdTool.select;
    });
    _toast('Plot ${p.p.plotNumber} is highlighted on the map above');
  }

  void _startDrawFor(_PdPlot p) {
    setState(() {
      _level = 'plot';
      _tool = _PdTool.pin;
      _pendingPlot = p;
    });
    _toast('Mark Plot ${p.p.plotNumber}: tap with Pin, or draw it with Rect / Polygon');
  }

  // ───────── pin detail bottom sheet (live details API) ─────────
  static const _skipKeys = {'_id', 'id', '__v', 'x', 'y', 'createdAt', 'updatedAt', 'projectId', 'sectorId', 'blockId', 'plotId', 'success', 'pinType', 'password'};

  String _pretty(String k) {
    final s = k.replaceAllMapped(RegExp(r'([a-z])([A-Z])'), (m) => '${m[1]} ${m[2]}').replaceAll('_', ' ');
    return s.isEmpty ? k : s[0].toUpperCase() + s.substring(1);
  }

  /// Flatten simple values of the details response (max 2 levels) for display.
  List<(String, String)> _flatDetails(dynamic d) {
    final out = <(String, String)>[];
    final seen = <String>{};
    void walk(dynamic n, String prefix, int depth) {
      if (n is! Map || depth > 2 || out.length >= 16) return;
      n.forEach((k, v) {
        final key = '$k';
        if (_skipKeys.contains(key) || out.length >= 16) return;
        if (v is Map) {
          walk(v, key == 'data' || key == 'details' ? prefix : key, depth + 1);
        } else if (v is List) {
          if (v.isNotEmpty && v.first is! Map) {
            final t = v.join(', ');
            if (t.isNotEmpty && seen.add(key)) out.add((_pretty(key), t));
          } else if (seen.add(key)) {
            out.add((_pretty(key), '${v.length}'));
          }
        } else if (v != null) {
          final t = '$v'.trim();
          if (t.isEmpty || t == 'null' || RegExp(r'^[a-f0-9]{24}$').hasMatch(t)) return;
          final label = prefix.isEmpty || prefix == 'data' ? _pretty(key) : '${_pretty(prefix)} ${_pretty(key)}';
          if (seen.add(label)) out.add((label, t.length > 10 && RegExp(r'^\d{4}-\d{2}-\d{2}T').hasMatch(t) ? bkDate(t) : t));
        }
      });
    }

    if (d is Map) walk(d['data'] is Map ? d['data'] : d, '', 0);
    return out;
  }

  Future<void> _openPinSheet(_PdPin pin, {_PdShape? shape}) async {
    final pid = _projectId;
    if (pid == null) return;
    final future = _PdApi.details(pid, pin.type, pin.id);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) {
        final lvl = pin.type[0].toUpperCase() + pin.type.substring(1);
        final pl = pin.type == 'plot' ? _plotById(pin.plotId) : null;
        final label = _pinLabel(pin);
        Widget kv(String a, String b, {Color? c}) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
              decoration: BoxDecoration(
                  color: const Color(0xFFFBF7F0), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFF0E7DC))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(a.toUpperCase(),
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: _mSlate, letterSpacing: 0.4)),
                const SizedBox(height: 3),
                Text(b.isEmpty ? '—' : b,
                    maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: c ?? _mInk)),
              ]),
            );
        Widget grid(List<Widget> kids) => LayoutBuilder(builder: (c, cons) {
              final w = (cons.maxWidth - 8) / 2;
              return Wrap(spacing: 8, runSpacing: 8, children: [for (final k in kids) SizedBox(width: w, child: k)]);
            });
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.85),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(
                    child: Text(label.isEmpty ? '$lvl pin' : (pin.type == 'plot' ? 'Plot $label' : '$lvl $label'),
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: _mMaroon)),
                  ),
                  if (pin.type == 'plot') _statusPill(_pinStatus(pin)) else _statusPill(lvl),
                ]),
                if (pl != null) Text('${pl.p.sectorName} • ${pl.p.blockName} • ${pl.p.siteName}', style: const TextStyle(fontSize: 12, color: _mSlate)),
                const SizedBox(height: 12),
                if (pl != null) ...[
                  grid([
                    kv('Size', pl.p.sizeLabel),
                    kv('Area', pl.p.area > 0 ? pl.p.area.toStringAsFixed(0) : ''),
                    kv('PLC', pl.p.plcNames.isEmpty ? 'NO' : pl.p.plcNames),
                    kv('Total Cost', pl.p.totalCost > 0 ? '₹ ${pl.p.totalCost.toStringAsFixed(0)}' : ''),
                  ]),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFF7A1220), Color(0xFF4A0B13)]), borderRadius: BorderRadius.circular(16)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('CUSTOMER / BOOKING', style: TextStyle(color: _mGold, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.6)),
                      const SizedBox(height: 8),
                      _credRow('Name', pl.customer),
                      const SizedBox(height: 5),
                      _credRow('Booking No', pl.bookingNo),
                    ]),
                  ),
                  const SizedBox(height: 12),
                ],
                Row(children: [
                  const Icon(Icons.bolt_rounded, size: 18, color: _mGoldDark),
                  const SizedBox(width: 4),
                  const Text('Live details', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                  const Spacer(),
                  Text('${pin.x.toStringAsFixed(1)}%, ${pin.y.toStringAsFixed(1)}%', style: const TextStyle(fontSize: 11, color: _mSlate)),
                ]),
                const SizedBox(height: 8),
                FutureBuilder<dynamic>(
                  future: future,
                  builder: (c, snap) {
                    if (snap.connectionState != ConnectionState.done) {
                      return const Padding(
                          padding: EdgeInsets.all(14), child: Center(child: CircularProgressIndicator(color: _mMaroon, strokeWidth: 2.5)));
                    }
                    if (snap.hasError) {
                      return Text('Could not load details: ${snap.error.toString().replaceFirst('Exception: ', '')}',
                          style: const TextStyle(color: Color(0xFFB4232C), fontSize: 12.5));
                    }
                    final items = _flatDetails(snap.data);
                    if (items.isEmpty) return const Text('No additional details', style: TextStyle(color: _mSlate, fontSize: 12.5));
                    return grid([for (final it in items) kv(it.$1, it.$2)]);
                  },
                ),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(
                    child: _sheetBtn(Icons.open_with_rounded, 'Move', _mMaroon, const Color(0xFFF6E9E7), () {
                      Navigator.pop(ctx);
                      setState(() {
                        _selKey = pin.key;
                        _tool = _PdTool.move;
                      });
                      _toast('Drag the pin to its new position');
                    }),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _sheetBtn(Icons.delete_outline_rounded, 'Remove', const Color(0xFFB4232C), const Color(0xFFFBEAEA), () {
                      Navigator.pop(ctx);
                      final sh = shape ?? _shapeForPin(pin);
                      if (sh != null) {
                        setState(() => _selShapeId = sh.id);
                        _deleteSelected();
                      } else {
                        _deletePin(pin);
                      }
                    }),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _sheetBtn(Icons.close_rounded, 'Close', const Color(0xFF3F5E78), const Color(0xFFEEF1F4), () => Navigator.pop(ctx)),
                  ),
                ]),
              ]),
            ),
          ),
        );
      },
    );
  }

  /// Tap on a drawn shape. If it already has a server pin, show the live pin details.
  Future<void> _openShapeSheet(_PdShape s) async {
    final pin = _pinFor(s);
    if (pin != null) {
      await _openPinSheet(pin, shape: s);
      return;
    }
    final pl = s.level == 'plot' && s.linkId.isNotEmpty ? _plotById(s.linkId) : null;
    final synced = !_unsynced.contains(s);
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(_shapeTitle(s), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: _mMaroon))),
              if (pl != null) _statusPill(pl.status),
            ]),
            if (pl != null) Text('${pl.p.sectorName} • ${pl.p.blockName} • ${pl.p.sizeLabel}', style: const TextStyle(fontSize: 12, color: _mSlate)),
            const SizedBox(height: 10),
            if (s.level != 'line')
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                    color: const Color(0xFFFFF8E6), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFF0D48E))),
                child: Text(
                    s.linkId.isEmpty
                        ? 'Not linked to a Master record yet. Tap Link to choose one.'
                        : (synced ? 'Saved on server.' : 'Not saved to the server yet. Tap Save Hierarchy.'),
                    style: const TextStyle(fontSize: 12.5, color: Color(0xFF9A5B0D), fontWeight: FontWeight.w600)),
              ),
            if (pl != null && pl.customer.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('${pl.customer}${pl.bookingNo.isNotEmpty ? '  •  ${pl.bookingNo}' : ''}', style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
            const SizedBox(height: 14),
            Row(children: [
              if (s.level != 'line') ...[
                Expanded(
                    child: _sheetBtn(Icons.link_rounded, s.linkId.isEmpty ? 'Link' : 'Change', _mMaroon, const Color(0xFFF6E9E7),
                        () => Navigator.pop(ctx, 'link'))),
                const SizedBox(width: 8),
                Expanded(
                    child: _sheetBtn(Icons.content_cut_rounded, 'Divide', _mGoldDark, const Color(0xFFFBF3E4), () => Navigator.pop(ctx, 'divide'))),
                const SizedBox(width: 8),
              ],
              Expanded(
                  child: _sheetBtn(Icons.delete_outline_rounded, 'Delete', const Color(0xFFB4232C), const Color(0xFFFBEAEA),
                      () => Navigator.pop(ctx, 'delete'))),
              const SizedBox(width: 8),
              Expanded(child: _sheetBtn(Icons.close_rounded, 'Close', const Color(0xFF3F5E78), const Color(0xFFEEF1F4), () => Navigator.pop(ctx))),
            ]),
          ]),
        ),
      ),
    );
    if (!mounted || action == null) return;
    setState(() => _selShapeId = s.id);
    switch (action) {
      case 'link':
        await _linkShapeDialog(s);
      case 'divide':
        await _divideDialog(s);
      case 'delete':
        await _deleteSelected();
    }
  }

  Widget _credRow(String a, String b) => Row(children: [
        SizedBox(width: 92, child: Text(a, style: const TextStyle(color: Color(0xFFE8D9B5), fontSize: 12.5))),
        Expanded(
          child: Text(b.isEmpty ? '—' : b,
              maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w800)),
        ),
      ]);

  Widget _sheetBtn(IconData i, String t, Color fg, Color bg, VoidCallback f) => Material(
        color: bg,
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: f,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(13), border: Border.all(color: fg.withValues(alpha: 0.3))),
            child: Column(children: [
              Icon(i, size: 18, color: fg),
              const SizedBox(height: 2),
              Text(t, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: fg)),
            ]),
          ),
        ),
      );

  Widget _statusPill(String st) {
    final c = _pdStatusColor[st] ?? _mSlate;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
      child: Text(st, style: TextStyle(color: c, fontSize: 11.5, fontWeight: FontWeight.w800)),
    );
  }

  // ═════════════════════════ small helpers ═════════════════════════
  void _toast(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(m), behavior: SnackBarBehavior.floating));
  }

  Future<bool> _confirm(String title, String msg, {String yes = 'Yes', String no = 'No'}) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title, style: const TextStyle(color: _mMaroon, fontWeight: FontWeight.w900)),
        content: Text(msg),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(no)),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: _mMaroon), onPressed: () => Navigator.pop(ctx, true), child: Text(yes)),
        ],
      ),
    );
    return r ?? false;
  }
}

class _PdPainter extends CustomPainter {
  _PdPainter({
    required this.pins,
    required this.shapes,
    required this.selShapeId,
    required this.shapeLabel,
    required this.shapeStatus,
    required this.covered,
    required this.draftA,
    required this.draftB,
    required this.draftLine,
    required this.poly,
    required this.selKey,
    required this.labelOf,
    required this.statusOf,
    required this.hidden,
    required this.scale,
    required this.imgSize,
  });

  final List<_PdPin> pins;
  final List<_PdShape> shapes;
  final String? selShapeId;
  final String Function(_PdShape) shapeLabel;
  final String Function(_PdShape) shapeStatus;
  final Set<String> covered; // 'type:linkId' of pins that have a drawn shape
  final Offset? draftA;
  final Offset? draftB;
  final bool draftLine;
  final List<Offset> poly;
  final String? selKey;
  final String Function(_PdPin) labelOf;
  final String Function(_PdPin) statusOf;
  final Set<String> hidden;
  final double scale;
  final Size imgSize;

  @override
  void paint(Canvas canvas, Size size) {
    if (imgSize == Size.zero) return;
    final px = 1 / (scale <= 0 ? 1 : scale); // 1 screen pixel in image units
    _paintShapes(canvas, px);
    // sectors first, plots on top, selected last
    final order = [...pins]..sort((a, b) {
        const rank = {'sector': 0, 'block': 1, 'plot': 2};
        final ra = (a.key == selKey ? 9 : 0) + (rank[a.type] ?? 2);
        final rb = (b.key == selKey ? 9 : 0) + (rank[b.type] ?? 2);
        return ra.compareTo(rb);
      });
    for (final p in order) {
      Color c;
      if (p.type == 'plot') {
        final st = statusOf(p);
        if (hidden.contains(st)) continue;
        c = _pdStatusColor[st] ?? _pdStatusColor['Available']!;
      } else {
        c = p.type == 'sector' ? _pdSectorColor : _pdBlockColor;
      }
      final sel = p.key == selKey;
      final o = Offset(p.x / 100 * imgSize.width, p.y / 100 * imgSize.height);
      if (p.type != 'plot' && covered.contains('${p.type}:${p.linkId}')) {
        // sector / block outline already shows this record – small anchor dot only
        canvas.drawCircle(o, 4.5 * px, Paint()..color = Colors.white);
        canvas.drawCircle(o, 3 * px, Paint()..color = sel ? const Color(0xFFC9A24A) : c);
        continue;
      }
      _marker(canvas, o, p.type, c, labelOf(p), sel, px);
    }
  }

  /// Round pin marker with a dark label tag above it (same look for every plot).
  void _marker(Canvas canvas, Offset o, String type, Color c, String label, bool sel, double px) {
    final r = _PlotDetailMapScreenState._radius(type) * px;
    canvas.drawCircle(o + Offset(0, 1.5 * px), r + 1.5 * px, Paint()..color = Colors.black.withValues(alpha: 0.25));
    if (sel) canvas.drawCircle(o, r + 5 * px, Paint()..color = const Color(0xFFC9A24A));
    canvas.drawCircle(o, r + 2 * px, Paint()..color = Colors.white);
    canvas.drawCircle(o, r, Paint()..color = c);
    if (type != 'plot') {
      final tp = TextPainter(
        text: TextSpan(
            text: type == 'sector' ? 'S' : 'B', style: TextStyle(fontSize: r * 1.05, fontWeight: FontWeight.w900, color: Colors.white)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, o - Offset(tp.width / 2, tp.height / 2));
    }
    if (label.isEmpty) return;
    final fs = (type == 'plot' ? 10.5 : 12.0) * px;
    final tp = TextPainter(
      text: TextSpan(text: label, style: TextStyle(fontSize: fs, fontWeight: FontWeight.w800, color: Colors.white)),
      textDirection: TextDirection.ltr,
    )..layout();
    final pad = Offset(5 * px, 2.5 * px);
    final topLeft = o - Offset(tp.width / 2 + pad.dx, r + 6 * px + tp.height + pad.dy * 2);
    final rect =
        RRect.fromRectAndRadius(Rect.fromLTWH(topLeft.dx, topLeft.dy, tp.width + pad.dx * 2, tp.height + pad.dy * 2), Radius.circular(6 * px));
    canvas.drawRRect(rect, Paint()..color = (type == 'plot' ? const Color(0xFF2B1D1F) : c).withValues(alpha: sel ? 1 : 0.85));
    tp.paint(canvas, topLeft + pad);
  }

  void _paintShapes(Canvas canvas, double px) {
    Offset toPx(Offset p) => Offset(p.dx / 100 * imgSize.width, p.dy / 100 * imgSize.height);
    const rank = {'sector': 0, 'block': 1, 'line': 2, 'plot': 3};
    final order = [...shapes]..sort((a, b) {
        final ra = (a.id == selShapeId ? 9 : 0) + (rank[a.level] ?? 3);
        final rb = (b.id == selShapeId ? 9 : 0) + (rank[b.level] ?? 3);
        return ra.compareTo(rb);
      });
    for (final s in order) {
      final st = shapeStatus(s);
      if (s.level == 'plot' && hidden.contains(st)) continue;
      final sel = s.id == selShapeId;
      if (s.level == 'plot') {
        // a plot drawn in the app looks exactly like a server pin
        if (s.linkId.isNotEmpty && pins.any((p) => p.type == 'plot' && p.linkId == s.linkId)) continue;
        final mc = s.linkId.isEmpty ? _pdUnlinked : (_pdStatusColor[st] ?? _pdStatusColor['Available']!);
        final l = shapeLabel(s);
        _marker(canvas, toPx(s.center), 'plot', mc, l == '?' ? 'Link?' : l, sel, px);
        continue;
      }
      final pts = [for (final p in s.pts) toPx(p)];
      Color c;
      double fillA, stroke;
      switch (s.level) {
        case 'sector':
          c = _pdSectorColor;
          fillA = 0.06;
          stroke = 2.6;
        case 'block':
          c = _pdBlockColor;
          fillA = 0.08;
          stroke = 2.2;
        case 'line':
          c = const Color(0xFFB4232C);
          fillA = 0;
          stroke = 2.6;
        default:
          c = s.linkId.isEmpty ? _pdUnlinked : (_pdStatusColor[st] ?? _pdStatusColor['Available']!);
          fillA = 0.38;
          stroke = 1.4;
      }
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (final p in pts.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      if (s.level != 'line') path.close();
      if (fillA > 0) canvas.drawPath(path, Paint()..color = c.withValues(alpha: fillA));
      if (sel) {
        canvas.drawPath(
            path,
            Paint()
              ..color = const Color(0xFFC9A24A)
              ..style = PaintingStyle.stroke
              ..strokeWidth = (stroke + 4) * px);
      }
      canvas.drawPath(
          path,
          Paint()
            ..color = c
            ..style = PaintingStyle.stroke
            ..strokeWidth = stroke * px);
      if (sel) {
        for (final p in pts) {
          canvas.drawCircle(p, 4 * px, Paint()..color = Colors.white);
          canvas.drawCircle(
              p,
              4 * px,
              Paint()
                ..color = _mGoldDark
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.5 * px);
        }
      }
      // label at centre (skip when the shape is too small on screen)
      final label = shapeLabel(s);
      if (label.isEmpty) continue;
      final b = s.bounds;
      final wScreen = b.width / 100 * imgSize.width / px;
      if (wScreen < 16) continue;
      final fs = (s.level == 'plot' ? 10.5 : (s.level == 'block' ? 12.5 : 14.0)) * px;
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            fontSize: fs,
            fontWeight: FontWeight.w900,
            color: s.level == 'plot' ? const Color(0xFF2B1D1F) : c,
            shadows: const [Shadow(color: Colors.white, blurRadius: 3)],
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      final o = toPx(s.center);
      tp.paint(canvas, o - Offset(tp.width / 2, tp.height / 2));
    }

    // drafts
    final draft = Paint()
      ..color = const Color(0xFFC9A24A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2 * px;
    if (draftA != null && draftB != null) {
      if (draftLine) {
        canvas.drawLine(draftA!, draftB!, draft);
      } else {
        final r = Rect.fromPoints(draftA!, draftB!);
        canvas.drawRect(r, Paint()..color = const Color(0xFFC9A24A).withValues(alpha: 0.18));
        canvas.drawRect(r, draft);
      }
    }
    if (poly.isNotEmpty) {
      final path = Path()..moveTo(poly.first.dx, poly.first.dy);
      for (final p in poly.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, draft);
      for (var i = 0; i < poly.length; i++) {
        canvas.drawCircle(poly[i], (i == 0 ? 7 : 4.5) * px, Paint()..color = i == 0 ? _mMaroon : Colors.white);
        canvas.drawCircle(
            poly[i],
            (i == 0 ? 7 : 4.5) * px,
            Paint()
              ..color = const Color(0xFFC9A24A)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.6 * px);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PdPainter old) => true;
}
