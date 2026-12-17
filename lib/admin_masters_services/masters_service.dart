import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import '../admin_masters_models/masters_model.dart';
import '../admin_plot_services/booking_service.dart';
import '../core/storage/session_storage.dart';

/// Masters service – LIVE backend APIs.
///
/// Backend APIs used:
///   Project Master : GET/POST /projects , PUT/DELETE /projects/:id , GET /projects/:id/blocks
///   Plot Size      : GET/POST /masters/plot-sizes , PUT/DELETE /masters/plot-sizes/:id
///   PLC Master     : GET/POST /masters/plcs , PUT/DELETE /masters/plcs/:id
///   Plot Master    : GET/POST /masters/plots , PUT/DELETE /masters/plots/:id
///
/// Sector, Block (save), Bank and Account Head have no backend API yet,
/// so they are kept in app memory until their APIs are provided.
class MastersService {
  // ───────────────────────── HTTP setup ─────────────────────────
  // Web (Chrome) -> backend laptop IP first. Android emulator -> 10.0.2.2 first.
  /// Same backend IP as BookingService (change it there: BookingService.serverIp)
  static List<String> get _baseUrls => kIsWeb
      ? ['http://${BookingService.serverIp}:5001/api', 'http://192.168.1.21:5001/api']
      : ['http://${BookingService.serverIp}:5001/api', 'http://10.0.2.2:5001/api'];
  static String? _workingBaseUrl;

  static final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 5),
    receiveTimeout: const Duration(seconds: 20),
    sendTimeout: const Duration(seconds: 20),
    headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
  ));

  static Future<Options> _options() async {
    final token = (await SessionStorage.getToken()) ?? '';
    return Options(headers: {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token.isNotEmpty) 'Authorization': 'Bearer $token',
    });
  }

  /// Tries the remembered working server first, then the others.
  static Future<dynamic> _request(String method, String path, {Object? data}) async {
    final urls = <String>[
      if (_workingBaseUrl != null) _workingBaseUrl!,
      ..._baseUrls.where((u) => u != _workingBaseUrl),
    ];
    final opts = await _options();
    Object? lastError;

    for (final base in urls) {
      try {
        final res = await _dio.request(
          '$base$path',
          data: data,
          options: opts.copyWith(method: method),
        );
        _workingBaseUrl = base;
        return res.data;
      } on DioException catch (e) {
        lastError = e;
        // Server answered (400/401/404/500...) -> do not try the other server, show its message.
        if (e.response != null) {
          _workingBaseUrl = base;
          final d = e.response?.data;
          final m = d is Map ? (d['message'] ?? d['error'] ?? d['msg']) : null;
          debugPrint(
              '[MASTERS] $method $base$path -> ${e.response?.statusCode} ${d is Map ? d : d.toString().replaceAll(RegExp(r'<[^>]*>'), ' ').trim()}');
          // JSON 404 with a message = the route EXISTS and the server said something real
          if (e.response?.statusCode == 404 && m != null && m.toString().trim().isNotEmpty) {
            throw _ServerSaid('${m.toString().trim()} (404 on /api$path)');
          }
          throw Exception(_errorMessage(e));
        }
      }
    }
    throw Exception(lastError is DioException ? 'Server not reachable. Please check backend is running.' : 'Something went wrong. Please try again.');
  }

  static String _errorMessage(DioException e) {
    if (e.response?.statusCode == 404) return 'API not found (404)';
    final d = e.response?.data;
    if (d is Map) {
      final m = d['message'] ?? d['error'] ?? d['msg'];
      if (m != null && m.toString().trim().isNotEmpty) return m.toString();
    }
    final code = e.response?.statusCode;
    return code == 404 ? 'API not found (404)' : 'Server error ${code ?? ''}'.trim();
  }

  // ───────────────────────── JSON helpers ─────────────────────────
  static List<dynamic> _findList(dynamic d, [int depth = 0]) {
    if (d is List) return d;
    if (d is! Map || depth > 3) return const [];
    for (final k in [
      'data',
      'projects',
      'sectors',
      'plotSizes',
      'sizes',
      'plcs',
      'plots',
      'blocks',
      'records',
      'docs',
      'items',
      'rows',
      'result',
      'results',
      'list'
    ]) {
      final v = d[k];
      if (v is List) return v;
    }
    for (final k in ['data', 'result', 'payload']) {
      final v = d[k];
      if (v is Map) {
        final inner = _findList(v, depth + 1);
        if (inner.isNotEmpty) return inner;
      }
    }
    // any other key that holds a list of records (e.g. { success, count, sectorList: [...] })
    for (final v in d.values) {
      if (v is List && (v.isEmpty || v.first is Map)) return v;
    }
    for (final v in d.values) {
      if (v is Map) {
        final inner = _findList(v, depth + 1);
        if (inner.isNotEmpty) return inner;
      }
    }
    return const [];
  }

  static final _objId = RegExp(r'^[a-f0-9]{24}$');

  /// Like _pick but skips Mongo ids (so a 'sector' field holding an id is not used as a name).
  static String _pickName(Map<String, dynamic> j, List<String> keys) {
    for (final k in keys) {
      final v = _pick(j, [k]);
      if (v.isNotEmpty && !_objId.hasMatch(v)) return v;
    }
    return '';
  }

  static Map<String, dynamic> _map(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

  /// First non-empty value among [keys] (also looks one level inside nested maps like project: {name}).
  static String _pick(Map<String, dynamic> j, List<String> keys) {
    for (final k in keys) {
      final v = j[k];
      if (v == null) continue;
      if (v is Map) {
        final n = v['name'] ?? v['projectName'] ?? v['title'] ?? v['_id'] ?? v['id'];
        if (n != null && n.toString().trim().isNotEmpty) return n.toString().trim();
        continue;
      }
      final s = v.toString().trim();
      if (s.isNotEmpty && s != 'null') return s;
    }
    return '';
  }

  static double _num(Map<String, dynamic> j, List<String> keys) {
    for (final k in keys) {
      final v = j[k];
      if (v is num) return v.toDouble();
      if (v != null) {
        final d = double.tryParse(v.toString().replaceAll(RegExp(r'[^0-9.]'), ''));
        if (d != null) return d;
      }
    }
    return 0;
  }

  static String _id(Map<String, dynamic> j) => _pick(j, ['_id', 'id', 'projectId', 'code']);

  // ───────────────────────── Parsers ─────────────────────────
  static ProjectMaster _project(dynamic raw) {
    final j = _map(raw);
    return ProjectMaster(
      id: _id(j),
      name: _pick(j, ['name', 'projectName', 'siteName', 'title']),
      address: _pick(j, ['address', 'location', 'siteAddress', 'city']),
    );
  }

  static final Map<String, String> _sizeUnits = {};

  /// 'Sq/Ft' or 'Sq/M' for a plot size id (default Sq/Ft).
  static String sizeUnit(String id) => _sizeUnits[id] ?? 'Sq/Ft';

  static PlotSizeMaster _plotSize(dynamic raw) {
    final j = _map(raw);
    var w = _num(j, ['widthFt', 'width', 'breadth']);
    var h = _num(j, ['heightFt', 'lengthFt', 'length', 'height', 'depth']);
    // size like "30x40" / "30 X 40"
    if ((w == 0 || h == 0)) {
      final txt = _pick(j, ['size', 'name', 'dimension', 'plotSize', 'title']);
      final m = RegExp(r'(\d+(?:\.\d+)?)\s*[xX×*]\s*(\d+(?:\.\d+)?)').firstMatch(txt);
      if (m != null) {
        w = double.parse(m.group(1)!);
        h = double.parse(m.group(2)!);
      }
    }
    var area = _num(j, ['areaSqFt', 'area', 'plotArea', 'sqft', 'squareFeet', 'totalArea']);
    if (area == 0) area = w * h;
    // remember the measurement unit of this size (Sq/Ft or Sq/M)
    final u = _pick(j, ['unit', 'measurementUnit', 'areaUnit']).toLowerCase();
    _sizeUnits[_id(j)] = (u.contains('m') && !u.contains('ft')) ? 'Sq/M' : 'Sq/Ft';
    return PlotSizeMaster(id: _id(j), widthFt: w, heightFt: h, areaSqFt: area);
  }

  static PlcMaster _plc(dynamic raw) {
    final j = _map(raw);
    return PlcMaster(
      id: _id(j),
      name: _pick(j, ['name', 'plcName', 'title', 'type']),
      chargePercent: _num(j, ['chargePercent', 'plcCharge', 'plc_charge', 'percentage', 'percent', 'charge', 'value', 'rate']),
    );
  }

  static PlotMasterItem _plot(dynamic raw) {
    final j = _map(raw);
    var priceNum = _num(j, ['totalCost', 'totalAmount', 'netAmount', 'plotAmount', 'price', 'totalPrice', 'amount']);
    if (priceNum == 0) priceNum = _num(j, ['areaSqFt', 'plotArea', 'area']) * _num(j, ['plotRate', 'rate']);
    final priceTxt = priceNum > 0 ? priceNum.toStringAsFixed(0) : _pick(j, ['price', 'totalPrice', 'amount']);
    var sizeTxt = _pick(j, ['plotSize', 'plotSizeLabel', 'sizeDisplayName', 'size', 'sizeName']);
    if (sizeTxt.isEmpty || RegExp(r'^[a-f0-9]{24}$').hasMatch(sizeTxt)) {
      final a = _num(j, ['areaSqFt', 'plotArea', 'area']);
      sizeTxt = a > 0 ? '${a.toStringAsFixed(0)} Sq/Ft' : '';
    }
    final no = _pick(j, ['plotNumber', 'plotNo', 'number', 'name']);
    return PlotMasterItem(
      id: _id(j),
      projectName: _pick(j, ['siteName', 'projectName', 'project', 'site']),
      sectorName: _pick(j, ['sectorName', 'sector']),
      blockName: _pick(j, ['blockName', 'block']),
      sizeDisplayName: sizeTxt,
      plcName: _plcNamesOf(j),
      plotNumber: no.isEmpty ? '' : (no.toLowerCase().contains('plot') ? no : 'Plot #$no'),
      price: priceTxt.isEmpty ? '' : (priceTxt.startsWith('₹') ? priceTxt : '₹ ${priceNum.toStringAsFixed(0)}'),
    );
  }

  /// applicablePlcs can be ["Corner", ...] or [{name: ...}, ...]
  static String _plcNamesOf(Map<String, dynamic> j) {
    final l = j['applicablePlcs'] ?? j['plcs'];
    if (l is List && l.isNotEmpty) {
      return l
          .map((e) => e is Map ? _pick(_map(e), ['name', 'plcName', 'title']) : '$e')
          .where((x) => x.isNotEmpty && !RegExp(r'^[a-f0-9]{24}$').hasMatch(x))
          .join(', ');
    }
    return _pick(j, ['plcNames', 'plcName', 'plc']);
  }

  static BlockMaster _block(dynamic raw, ProjectMaster p) {
    final j = _map(raw);
    return BlockMaster(
      id: _id(j),
      projectId: p.id,
      projectName: p.name,
      sectorId: _pick(j, ['sectorId', 'sector']),
      sectorName: _pick(j, ['sectorName', 'sector']),
      name: _pick(j, ['name', 'blockName', 'title']),
    );
  }

  // ═════════════════════ 1. PROJECT MASTER (API) ═════════════════════
  static Future<List<ProjectMaster>> fetchProjects() async {
    final res = await _auto('GET', _projectPaths, () => _projectPath, (p) => _projectPath = p);
    return _findList(res).map(_project).where((p) => p.name.isNotEmpty).toList();
  }

  static Future<bool> saveProject(ProjectMaster project) async {
    await _auto('POST', _projectPaths, () => _projectPath, (p) => _projectPath = p, data: {
      'name': project.name,
      'location': project.address,
    });
    return true;
  }

  static Future<bool> updateProject(String id, ProjectMaster project) async {
    await _auto('PUT', _projectPaths, () => _projectPath, (p) => _projectPath = p, suffix: '/${Uri.encodeComponent(id)}', data: {
      'name': project.name,
      'location': project.address,
    });
    return true;
  }

  static Future<bool> deleteProject(String id) async {
    await _auto('DELETE', _projectPaths, () => _projectPath, (p) => _projectPath = p, suffix: '/${Uri.encodeComponent(id)}');
    return true;
  }

  /// Blocks of one project (GET /projects/:id/blocks)
  static Future<List<BlockMaster>> fetchProjectBlocks(ProjectMaster project) async {
    final res = await _request('GET', '/projects/${project.id}/blocks');
    return _findList(res).map((b) => _block(b, project)).where((b) => b.name.isNotEmpty).toList();
  }

  // ═════════════════════ 2. PLOT SIZE MASTER (API) ═════════════════════
  static Future<List<PlotSizeMaster>> fetchPlotSizes() async {
    final res = await _auto('GET', _sizePaths, () => _sizePath, (p) => _sizePath = p);
    return _findList(res).map(_plotSize).toList();
  }

  /// POST/PUT /plot-sizes  {width, widthInch, height, heightInch, totalArea, unit, measurementUnit}
  static Map<String, dynamic> _plotSizeBody(PlotSizeMaster s, String unit) => {
    'width': s.widthFt,
    'widthInch': 0,
    'height': s.heightFt,
    'heightInch': 0,
    'totalArea': s.areaSqFt,
    'unit': unit,
    'measurementUnit': unit,
  };

  static Future<bool> savePlotSize(PlotSizeMaster size, {String unit = 'Sq/Ft'}) async {
    await _auto('POST', _sizePaths, () => _sizePath, (p) => _sizePath = p, data: _plotSizeBody(size, unit));
    return true;
  }

  static Future<bool> updatePlotSize(String id, PlotSizeMaster size, {String unit = 'Sq/Ft'}) async {
    await _auto('PUT', _sizePaths, () => _sizePath, (p) => _sizePath = p, suffix: '/${Uri.encodeComponent(id)}', data: _plotSizeBody(size, unit));
    return true;
  }

  static Future<bool> deletePlotSize(String id) async {
    await _auto('DELETE', _sizePaths, () => _sizePath, (p) => _sizePath = p, suffix: '/${Uri.encodeComponent(id)}');
    return true;
  }

  // ═════════════════════ 3. PLC MASTER (API) ═════════════════════
  static Future<List<PlcMaster>> fetchPlcs() async {
    final res = await _auto('GET', _plcPaths, () => _plcPath, (p) => _plcPath = p);
    return _findList(res).map(_plc).where((p) => p.name.isNotEmpty).toList();
  }

  /// POST/PUT /plc  {name, chargePercent, description}
  static Map<String, dynamic> _plcBody(PlcMaster p) => {
    'name': p.name,
    'chargePercent': p.chargePercent,
    'description': '',
  };

  static Future<bool> savePlc(PlcMaster plc) async {
    await _auto('POST', _plcPaths, () => _plcPath, (p) => _plcPath = p, data: _plcBody(plc));
    return true;
  }

  static Future<bool> updatePlc(String id, PlcMaster plc) async {
    await _auto('PUT', _plcPaths, () => _plcPath, (p) => _plcPath = p, suffix: '/${Uri.encodeComponent(id)}', data: _plcBody(plc));
    return true;
  }

  static Future<bool> deletePlc(String id) async {
    await _auto('DELETE', _plcPaths, () => _plcPath, (p) => _plcPath = p, suffix: '/${Uri.encodeComponent(id)}');
    return true;
  }

  // ═════════════════════ 4. PLOT MASTER (API) ═════════════════════
  /// GET /plots/inventory?status=all
  static Future<List<PlotMasterItem>> fetchPlots() async {
    final res = await _request('GET', '/plots/inventory?status=all');
    return _findList(res).map(_plot).toList();
  }

  /// GET /plots/filters-meta?site=&sector=   (dropdown options)
  static Future<dynamic> fetchPlotFiltersMeta({String site = '', String sector = ''}) =>
      _request('GET', '/plots/filters-meta?site=${Uri.encodeComponent(site)}&sector=${Uri.encodeComponent(sector)}');

  /// GET /plots/prefixes
  static Future<List<String>> fetchPlotPrefixes() async {
    final res = await _request('GET', '/plots/prefixes');
    return _findList(res).map((e) => e is Map ? _pick(_map(e), ['prefix', 'name', 'value']) : '$e').where((x) => x.isNotEmpty).toList();
  }

  /// PATCH /plots/:id/status  {status, customerName, associateCode, bookingNo, remarks}
  static Future<bool> updatePlotStatus(String id, String status,
      {String customerName = '', String associateCode = '', String bookingNo = '', String remarks = ''}) async {
    await _request('PATCH', '/plots/${Uri.encodeComponent(id)}/status', data: {
      'status': status,
      'customerName': customerName,
      'associateCode': associateCode,
      'bookingNo': bookingNo,
      'remarks': remarks,
    });
    return true;
  }

  static Map<String, dynamic> _plotBody(PlotMasterItem p) {
    final no = p.plotNumber.replaceAll(RegExp(r'^plot\s*#?\s*', caseSensitive: false), '').trim();
    final price = double.tryParse(p.price.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0;
    return {
      'plotNumber': no,
      'plotNo': no,
      'projectName': p.projectName,
      'siteName': p.projectName,
      'project': p.projectName,
      'sectorName': p.sectorName,
      'sector': p.sectorName,
      'blockName': p.blockName,
      'block': p.blockName,
      'size': p.sizeDisplayName,
      'plotSize': p.sizeDisplayName,
      'plcName': p.plcName,
      'plc': p.plcName,
      'price': price,
    };
  }

  static Future<bool> savePlot(PlotMasterItem plot) async {
    await _auto('POST', _plotPaths, () => _plotPath, (p) => _plotPath = p, data: _plotBody(plot));
    return true;
  }

  static Future<bool> updatePlot(String id, PlotMasterItem plot) async {
    await _auto('PUT', _plotPaths, () => _plotPath, (p) => _plotPath = p, suffix: '/${Uri.encodeComponent(id)}', data: _plotBody(plot));
    return true;
  }

  static Future<bool> deletePlot(String id) async {
    await _auto('DELETE', _plotPaths, () => _plotPath, (p) => _plotPath = p, suffix: '/${Uri.encodeComponent(id)}');
    return true;
  }

  // ═════════════════ SECTOR & BLOCK MASTER (API, path auto-detected) ═════════════════
  // NEW Master API (API\\Login backend) – one route per master
  static const _projectPaths = ['/projects'];
  static String? _projectPath;
  static const _sectorPaths = ['/sectors'];
  static const _blockPaths = ['/blocks'];
  static const _sizePaths = ['/plot-sizes'];
  static const _plcPaths = ['/plc'];
  static const _plotPaths = ['/plots'];
  static String? _sizePath;
  static String? _plcPath;
  static String? _plotPath;
  static String? _sectorPath;
  static String? _blockPath;

  /// Tries the candidate paths until the backend answers (not 404) and remembers it.
  static Future<dynamic> _auto(String method, List<String> paths, String? Function() get, void Function(String) set,
      {String suffix = '', Object? data}) async {
    final known = get();
    final order = [if (known != null) known, ...paths.where((p) => p != known)];
    Object? last;
    dynamic emptyAnswer;
    String? emptyPath;
    for (final p in order) {
      try {
        final r = await _request(method, '$p$suffix', data: data);
        // A list API that answers with an EMPTY list may be the wrong route
        // (e.g. /sectors empty but /masters/sectors has the data) -> try the others too.
        if (method == 'GET' && suffix.isEmpty && _findList(r).isEmpty) {
          if (emptyPath == null) {
            emptyAnswer = r;
            emptyPath = p;
          }
          continue;
        }
        debugPrint('[MASTERS] $method $p$suffix OK');
        set(p);
        return r;
      } catch (e) {
        if (e is _ServerSaid) rethrow; // real answer from an existing route
        last = e;
        final msg = e.toString();
        // 404 / not found -> try next path; anything else is a real error
        if (!(msg.contains('404') || msg.toLowerCase().contains('not found') || msg.toLowerCase().contains('cannot'))) {
          rethrow;
        }
      }
    }
    if (emptyPath != null) {
      set(emptyPath);
      return emptyAnswer;
    }
    debugPrint('[MASTERS] $method $suffix -> 404 on all of: ${order.join(', ')}');
    if (last != null && last.toString().contains('404')) {
      throw Exception('API not found (404) – tried ${order.map((p) => '/api$p$suffix').join(', ')}');
    }
    throw last ?? Exception('API not found');
  }

  static String _projectNameOf(Map<String, dynamic> j, List<ProjectMaster> projects) {
    var n = _pick(j, ['projectName', 'siteName', 'project', 'site']);
    final pid = _pick(j, ['projectId', 'siteId']);
    final idLike = RegExp(r'^[a-f0-9]{24}$').hasMatch(n);
    if (n.isEmpty || idLike) {
      final match = projects.where((p) => p.id == (idLike ? n : pid));
      if (match.isNotEmpty) n = match.first.name;
    }
    return n;
  }

  static String _idOf(Map<String, dynamic> j, List<String> keys) {
    for (final k in keys) {
      final v = j[k];
      if (v is Map) {
        final id = v['_id'] ?? v['id'];
        if (id != null) return id.toString();
      } else if (v != null && v.toString().trim().isNotEmpty) {
        return v.toString();
      }
    }
    return '';
  }

  static Future<List<SectorMaster>> fetchAllSectors([List<ProjectMaster> projects = const []]) async {
    final res = await _auto('GET', _sectorPaths, () => _sectorPath, (p) => _sectorPath = p);
    debugPrint('[MASTERS] sectors from $_sectorPath -> $res');
    return _findList(res)
        .map((raw) {
      final j = _map(raw);
      final pName = _projectNameOf(j, projects);
      final pId = _idOf(j, ['projectId', 'siteId', 'project', 'site']);
      return SectorMaster(
        id: _id(j),
        projectId: pId.isNotEmpty ? pId : _projectIdByName(pName, projects),
        projectName: pName,
        name: _pickName(j, ['sectorName', 'sector_name', 'name', 'sector', 'title']),
      );
    })
        .where((s) => s.name.isNotEmpty)
        .toList();
  }

  /// POST/PUT /sectors  {siteName, name}
  static Map<String, dynamic> _sectorBody(SectorMaster s) => {
    'siteName': s.projectName,
    'name': s.name,
  };

  /// project id from a site name (new API sends only siteName)
  static String _projectIdByName(String name, List<ProjectMaster> projects) {
    final m = projects.where((p) => p.name.trim().toLowerCase() == name.trim().toLowerCase());
    return m.isEmpty ? '' : m.first.id;
  }

  static Future<bool> createSector(SectorMaster s) async {
    await _auto('POST', _sectorPaths, () => _sectorPath, (p) => _sectorPath = p, data: _sectorBody(s));
    return true;
  }

  static Future<bool> updateSector(String id, SectorMaster s) async {
    await _auto('PUT', _sectorPaths, () => _sectorPath, (p) => _sectorPath = p, suffix: '/${Uri.encodeComponent(id)}', data: _sectorBody(s));
    return true;
  }

  static Future<bool> deleteSector(String id) async {
    await _auto('DELETE', _sectorPaths, () => _sectorPath, (p) => _sectorPath = p, suffix: '/${Uri.encodeComponent(id)}');
    return true;
  }

  static Future<List<BlockMaster>> fetchAllBlocks([List<ProjectMaster> projects = const [], List<SectorMaster> sectors = const []]) async {
    final res = await _auto('GET', _blockPaths, () => _blockPath, (p) => _blockPath = p);
    debugPrint('[MASTERS] blocks from $_blockPath -> $res');
    final rawList = _findList(res);
    return rawList
        .map((raw) {
      final j = _map(raw);
      var sectorId = _idOf(j, ['sectorId', 'sector']);
      var sectorName = _pickName(j, ['sectorName', 'sector']);
      if (sectorName.isEmpty || RegExp(r'^[a-f0-9]{24}$').hasMatch(sectorName)) {
        final m = sectors.where((x) => x.id == sectorId);
        sectorName = m.isNotEmpty ? m.first.name : '';
      }
      final pName = _projectNameOf(j, projects);
      var pId = _idOf(j, ['projectId', 'siteId', 'project', 'site']);
      if (pId.isEmpty) pId = _projectIdByName(pName, projects);
      if (sectorId.isEmpty || !sectors.any((x) => x.id == sectorId)) {
        final m = sectors.where((x) =>
        x.name.trim().toLowerCase() == sectorName.trim().toLowerCase() &&
            (x.projectName.isEmpty || x.projectName.trim().toLowerCase() == pName.trim().toLowerCase()));
        if (m.isNotEmpty) sectorId = m.first.id;
      }
      return BlockMaster(
        id: _id(j),
        projectId: pId,
        projectName: pName,
        sectorId: sectorId,
        sectorName: sectorName,
        name: _pickName(j, ['blockName', 'block_name', 'name', 'block', 'title']),
      );
    })
        .where((b) => b.name.isNotEmpty)
        .toList();
  }

  /// POST/PUT /blocks  {siteName, sectorName, name}
  static Map<String, dynamic> _blockBody(BlockMaster b) => {
    'siteName': b.projectName,
    'sectorName': b.sectorName,
    'name': b.name,
  };

  static Future<bool> createBlock(BlockMaster b) async {
    await _auto('POST', _blockPaths, () => _blockPath, (p) => _blockPath = p, data: _blockBody(b));
    return true;
  }

  static Future<bool> updateBlock(String id, BlockMaster b) async {
    await _auto('PUT', _blockPaths, () => _blockPath, (p) => _blockPath = p, suffix: '/${Uri.encodeComponent(id)}', data: _blockBody(b));
    return true;
  }

  static Future<bool> deleteBlock(String id) async {
    await _auto('DELETE', _blockPaths, () => _blockPath, (p) => _blockPath = p, suffix: '/${Uri.encodeComponent(id)}');
    return true;
  }

  // ═════════════ No backend API yet → kept in app memory ═════════════
  static final List<SectorMaster> _sectorsDatabase = [];
  static final List<BlockMaster> _blocksDatabase = [];
  static final List<BankMaster> _banksDatabase = [];
  static final List<AccountHeadMaster> _accountHeadsDatabase = [];

  static Future<List<SectorMaster>> fetchSectors(String projectId) async => _sectorsDatabase.where((s) => s.projectId == projectId).toList();

  static Future<bool> saveSector(SectorMaster sector) async {
    _sectorsDatabase.add(sector);
    return true;
  }

  static Future<List<BlockMaster>> fetchBlocks(String sectorId) async => _blocksDatabase.where((b) => b.sectorId == sectorId).toList();

  static Future<bool> saveBlock(BlockMaster block) async {
    _blocksDatabase.add(block);
    return true;
  }

  // ───── BANK MASTER: tries the backend (/banks …); if it has no bank API, keeps them in app memory ─────
  static const _bankPaths = ['/banks'];
  static String? _bankPath;
  static bool _bankApiMissing = false;

  static Future<List<BankMaster>> fetchBanks() async {
    if (_bankApiMissing) return List.of(_banksDatabase);
    try {
      final res = await _auto('GET', _bankPaths, () => _bankPath, (p) => _bankPath = p);
      return _findList(res)
          .map((raw) {
        final j = _map(raw);
        final assoc = _pickName(j, ['accountHolder', 'accountHolderName', 'associateName', 'holderName']);
        final aid = _pickName(j, ['associateId', 'loginId', 'associateCode', 'userId']);
        return BankMaster(
          id: _id(j),
          bankName: _pick(j, ['bankName', 'bank']),
          branchName: [
            _pick(j, ['siteName', 'projectName']),
            _pick(j, ['branch', 'branchName', 'address', 'bankAddress'])
          ].where((x) => x.isNotEmpty).join(' • ') +
              ([assoc, aid].where((x) => x.isNotEmpty).isEmpty ? '' : '  •  ${[assoc, aid].where((x) => x.isNotEmpty).join(' – ')}'),
          accountNumber: _pick(j, ['accountNo', 'accountNumber', 'account']),
          ifscCode: _pick(j, ['ifsc', 'ifscCode', 'IFSC']),
        );
      })
          .where((b) => b.bankName.isNotEmpty)
          .toList();
    } on Exception catch (e) {
      if (e.toString().toLowerCase().contains('404') || e.toString().toLowerCase().contains('not found')) {
        _bankApiMissing = true;
        return List.of(_banksDatabase);
      }
      rethrow;
    }
  }

  /// PUT /masters/banks/:id
  static Future<bool> updateBank(String id, Map<String, dynamic> updates) async {
    if (id.trim().isEmpty) throw Exception('Bank ID is required.');
    await _auto('PUT', _bankPaths, () => _bankPath, (p) => _bankPath = p, suffix: '/${Uri.encodeComponent(id)}', data: updates);
    return true;
  }

  /// DELETE /masters/banks/:id
  static Future<bool> deleteBank(String id) async {
    if (id.trim().isEmpty) throw Exception('Bank ID is required.');
    if (_bankApiMissing) {
      _banksDatabase.removeWhere((b) => b.id == id);
      return true;
    }
    await _auto('DELETE', _bankPaths, () => _bankPath, (p) => _bankPath = p, suffix: '/${Uri.encodeComponent(id)}');
    return true;
  }

  /// Save an associate's bank details (website: Create Bank Master).
  static Future<bool> createBank(Map<String, dynamic> body) async {
    if (!_bankApiMissing) {
      try {
        await _auto('POST', _bankPaths, () => _bankPath, (p) => _bankPath = p, data: body);
        return true;
      } catch (e) {
        final m = e.toString().toLowerCase();
        if (!(m.contains('404') || m.contains('not found'))) rethrow;
        _bankApiMissing = true;
      }
    }
    _banksDatabase.add(BankMaster(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      bankName: '${body['bankName'] ?? ''}',
      branchName: '${body['branch'] ?? ''}  •  ${body['associateName'] ?? ''}',
      accountNumber: '${body['accountNo'] ?? ''}',
      ifscCode: '${body['ifsc'] ?? ''}',
    ));
    return true;
  }

  static Future<bool> saveBank(BankMaster bank) async {
    _banksDatabase.add(bank);
    return true;
  }

  /// POST /plots – one plot, or a range (prefix + fromPlot..toPlot) in ONE call.
  static Future<bool> createPlotRange(Map<String, dynamic> body) async {
    await _request('POST', '/plots', data: body);
    return true;
  }

  /// POST /plots/bulk – many ready plot objects
  static Future<int> createPlotsBulk(List<Map<String, dynamic>> plots) async {
    if (plots.isEmpty || plots.length > 1000) throw Exception('Submit between 1 and 1000 plots.');
    await _request('POST', '/plots/bulk', data: {'plots': plots});
    return plots.length;
  }

  /// PUT /plots/:id
  static Future<bool> updatePlotRaw(String id, Map<String, dynamic> updates) async {
    if (id.trim().isEmpty) throw Exception('Plot ID is required.');
    await _auto('PUT', _plotPaths, () => _plotPath, (p) => _plotPath = p, suffix: '/${Uri.encodeComponent(id)}', data: updates);
    return true;
  }

  /// POST /plots (one plot)
  static Future<bool> createPlotRaw(Map<String, dynamic> body) => createPlotRange(body);

  /// GET /account-heads
  static Future<List<AccountHeadMaster>> fetchAccountHeads() async {
    try {
      final res = await _request('GET', '/account-heads');
      return _findList(res)
          .map((raw) {
        final j = _map(raw);
        return AccountHeadMaster(id: _id(j), headName: _pick(j, ['name', 'headName']), headType: _pick(j, ['headType', 'type']));
      })
          .where((h) => h.headName.isNotEmpty)
          .toList();
    } catch (e) {
      debugPrint('[MASTERS] account heads: $e');
      return List.of(_accountHeadsDatabase);
    }
  }

  /// POST /account-heads  {name, headType, description}
  static Future<bool> saveAccountHead(AccountHeadMaster head) async {
    await _request('POST', '/account-heads', data: {'name': head.headName, 'headType': head.headType, 'description': ''});
    return true;
  }

  /// PUT /account-heads/:id
  static Future<bool> updateAccountHead(String id, AccountHeadMaster head) async {
    await _request('PUT', '/account-heads/${Uri.encodeComponent(id)}', data: {'name': head.headName, 'headType': head.headType, 'description': ''});
    return true;
  }

  /// DELETE /account-heads/:id
  static Future<bool> deleteAccountHead(String id) async {
    await _request('DELETE', '/account-heads/${Uri.encodeComponent(id)}');
    return true;
  }

  /// GET /banks/associates/search?q=
  static Future<List<Map<String, dynamic>>> searchBankAssociates(String q) async {
    final res = await _request('GET', '/banks/associates/search?q=${Uri.encodeComponent(q)}');
    return _findList(res).map(_map).toList();
  }

  // ═════════════════ SET CHARGES (TDS % + Admin Charge %) ═════════════════
  static const _chargePaths = ['/charges'];
  static String? _chargePath;

  static ChargesSettings _charges(dynamic raw) {
    final j = _map(raw);
    return ChargesSettings(
      tds: _num(j, ['tds', 'tdsPercent', 'tdsPercentage', 'tdsRate']),
      adminCharge: _num(j, ['adminCharge', 'adminChargePercent', 'adminChargePercentage', 'admin', 'adminRate']),
      updatedBy: _pickName(j, ['updatedByName', 'updatedBy', 'adminName', 'modifiedBy', 'createdBy']),
      updatedAt: _pick(j, ['updatedAt', 'createdAt', 'date', 'effectiveFrom']),
      active: (j['isActive'] ?? j['active'] ?? j['status']).toString().toLowerCase().contains('true') ||
          (j['status'] ?? '').toString().toLowerCase().contains('active'),
    );
  }

  /// Current TDS / Admin charge + update history (newest first).
  static Future<(ChargesSettings?, List<ChargesSettings>)> fetchCharges() async {
    final res = await _auto('GET', _chargePaths, () => _chargePath, (p) => _chargePath = p);
    debugPrint('[MASTERS] charges from $_chargePath -> $res');
    List<ChargesSettings> extraHistory = [];
    try {
      final h = await _request('GET', '/charges/history');
      extraHistory = _findList(h).map(_charges).toList();
    } catch (e) {
      debugPrint('[MASTERS] /charges/history: $e');
    }
    ChargesSettings? current;
    var history = <ChargesSettings>[];
    if (res is Map) {
      final m = Map<String, dynamic>.from(res);
      final d = m['data'] is Map ? Map<String, dynamic>.from(m['data']) : m;
      for (final k in ['current', 'active', 'settings', 'charges']) {
        if (d[k] is Map) current = _charges(d[k]);
      }
      final h = d['history'] ?? d['auditTrail'] ?? d['versions'] ?? m['history'];
      if (h is List) history = h.map(_charges).toList();
      if (current == null && (d.containsKey('tds') || d.containsKey('tdsPercent'))) current = _charges(d);
      if (current == null && history.isEmpty) {
        history = _findList(res).map(_charges).toList();
      }
    } else if (res is List) {
      history = res.map(_charges).toList();
    }
    if (extraHistory.isNotEmpty) history = extraHistory;
    current ??= history.where((x) => x.active).isNotEmpty ? history.firstWhere((x) => x.active) : (history.isNotEmpty ? history.first : null);
    return (current, history);
  }

  static Future<bool> saveCharges(double tds, double adminCharge) async {
    // PUT /charges  {tds, adminCharge}
    await _request('PUT', '/charges', data: {'tds': tds, 'adminCharge': adminCharge});
    return true;
  }
}

/// TDS % and Admin Charge % (Set Charges).
class ChargesSettings {
  const ChargesSettings({
    required this.tds,
    required this.adminCharge,
    required this.updatedBy,
    required this.updatedAt,
    required this.active,
  });
  final double tds;
  final double adminCharge;
  final String updatedBy;
  final String updatedAt;
  final bool active;
}

/// The server answered on an existing route (JSON message) – do not try other routes.
class _ServerSaid implements Exception {
  _ServerSaid(this.message);
  final String message;
  @override
  String toString() => message;
}
