import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../../profile/widgets/customer_profile_form_field.dart';
import '../models/customer_reports_model.dart';
import '../services/customer_reports_service.dart';

class CustomerPlotAvailabilityScreen extends StatefulWidget {
  const CustomerPlotAvailabilityScreen({super.key});

  @override
  State<CustomerPlotAvailabilityScreen> createState() => _CustomerPlotAvailabilityScreenState();
}

class _CustomerPlotAvailabilityScreenState extends State<CustomerPlotAvailabilityScreen> {
  List<CustomerPlotRecord> _plotRecords = [];
  bool _isLoading = true;

  String _selectedSite = 'All Sites';
  String _selectedSector = 'All Sectors';
  String _selectedBlock = 'All Blocks';
  String _selectedStatus = 'All Statuses';

  final _plotNoController = TextEditingController();
  Timer? _debounce;

  // Dropdown options – live plot inventory se banenge
  List<String> _sites = const ['All Sites'];
  List<String> _sectors = const ['All Sectors'];
  List<String> _blocks = const ['All Blocks'];
  bool _loadFailed = false;

  static List<String> _options(String all, Iterable<String> values) {
    final set = values.map((v) => v.trim()).where((v) => v.isNotEmpty && v != '-').toSet().toList()..sort();
    return [all, ...set];
  }

  final List<String> _statuses = const ['All Statuses', 'Available', 'On Hold', 'Booked', 'Allotted'];

  static const _statusIcons = {
    'Available': Icons.check_circle_rounded,
    'On Hold': Icons.schedule_rounded,
    'Booked': Icons.bookmark_rounded,
    'Allotted': Icons.verified_rounded,
  };

  @override
  void initState() {
    super.initState();
    _loadPlotAvailability();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _plotNoController.dispose();
    super.dispose();
  }

  void _loadPlotAvailability() async {
    setState(() => _isLoading = true);
    final plots = await CustomerReportsService.fetchPlotAvailability(
      site: _selectedSite,
      sector: _selectedSector,
      block: _selectedBlock,
      plotNo: _plotNoController.text,
      status: _selectedStatus,
    );

    if (!mounted) return;
    final all = CustomerReportsService.lastAllPlots;
    setState(() {
      _plotRecords = plots;
      _loadFailed = CustomerReportsService.lastPlotsFailed;
      _sites = _options('All Sites', all.map((p) => p.siteName));
      _sectors = _options('All Sectors', all.map((p) => p.sector));
      _blocks = _options('All Blocks', all.map((p) => p.block));
      if (!_sites.contains(_selectedSite)) _selectedSite = 'All Sites';
      if (!_sectors.contains(_selectedSector)) _selectedSector = 'All Sectors';
      if (!_blocks.contains(_selectedBlock)) _selectedBlock = 'All Blocks';
      _isLoading = false;
    });
  }

  void _resetFilters() {
    setState(() {
      _selectedSite = 'All Sites';
      _selectedSector = 'All Sectors';
      _selectedBlock = 'All Blocks';
      _selectedStatus = 'All Statuses';
      _plotNoController.clear();
    });
    _loadPlotAvailability();
  }

  void _setStatus(String s) {
    setState(() => _selectedStatus = (_selectedStatus == s && s != 'All Statuses') ? 'All Statuses' : s);
    _loadPlotAvailability();
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'available':
        return const Color(0xFF2F7D52); // Green
      case 'on hold':
        return const Color(0xFFB7832F); // Yellow/Gold
      case 'booked':
        return const Color(0xFF6B0F1A); // Red/Maroon
      case 'allotted':
        return const Color(0xFF7A4A7E); // Purple
      default:
        return CustUi.slate;
    }
  }

  /// Site/Sector/Block filter ke hisaab se (status chhod ke) – tiles ke count ke liye
  List<CustomerPlotRecord> get _scope {
    bool like(String v, String f, String all) => f == all || v.toLowerCase().contains(f.toLowerCase());
    final q = _plotNoController.text.trim().toLowerCase();
    return CustomerReportsService.lastAllPlots
        .where((p) =>
            like(p.siteName, _selectedSite, 'All Sites') &&
            like(p.sector, _selectedSector, 'All Sectors') &&
            like(p.block, _selectedBlock, 'All Blocks') &&
            (q.isEmpty || p.plotNo.toLowerCase().contains(q)))
        .toList();
  }

  int get _activeFilters =>
      [_selectedSite != 'All Sites', _selectedSector != 'All Sectors', _selectedBlock != 'All Blocks'].where((x) => x).length;

  @override
  Widget build(BuildContext context) {
    final scope = _scope;
    int count(String s) => scope.where((p) => p.status == s).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _hero(scope.length, count('Available')),
        const SizedBox(height: 14),
        CustUi.tileGrid([
          for (final s in _statuses.skip(1))
            CustUi.statTile(_statusIcons[s] ?? Icons.circle, '${count(s)}', s.toUpperCase(), _getStatusColor(s),
                selected: _selectedStatus == s, onTap: () => _setStatus(s)),
        ]),
        const SizedBox(height: 14),
        CustUi.searchBar(
          controller: _plotNoController,
          hint: 'Plot number se search karein...',
          onChanged: (_) {
            setState(() {});
            _debounce?.cancel();
            _debounce = Timer(const Duration(milliseconds: 450), () {
              if (mounted) _loadPlotAvailability();
            });
          },
          onFilter: _openFilters,
          activeFilters: _activeFilters,
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            CustUi.pill('All', _selectedStatus == 'All Statuses', () => _setStatus('All Statuses'), count: scope.length),
            for (final s in _statuses.skip(1))
              CustUi.pill(s, _selectedStatus == s, () => _setStatus(s), dot: _getStatusColor(s), count: count(s)),
          ]),
        ),
        if (_activeFilters > 0) ...[
          const SizedBox(height: 10),
          Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
            for (final f in [
              if (_selectedSite != 'All Sites') _selectedSite,
              if (_selectedSector != 'All Sectors') _selectedSector,
              if (_selectedBlock != 'All Blocks') _selectedBlock,
            ])
              Chip(
                label: Text(f, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: CustUi.maroon)),
                backgroundColor: const Color(0xFFF7EDE6),
                side: BorderSide(color: CustUi.maroon.withValues(alpha: 0.25)),
                visualDensity: VisualDensity.compact,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            TextButton(onPressed: _resetFilters, child: const Text('Clear all', style: TextStyle(fontWeight: FontWeight.w800))),
          ]),
        ],
        const SizedBox(height: 14),
        if (_isLoading)
          CustUi.loader()
        else if (_plotRecords.isEmpty)
          CustUi.emptyState(
            icon: Icons.grid_off_rounded,
            title: 'Koi plot nahi mila',
            message: _loadFailed
                ? 'Server se connect nahi ho paya. Connection check karke dobara try karein.'
                : 'Chune gaye site, sector, block ya status me koi plot nahi hai.',
            onRetry: _loadPlotAvailability,
          )
        else ...[
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 10),
            child: Row(children: [
              Text('${_plotRecords.length} plots',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: CustUi.ink)),
              const SizedBox(width: 6),
              Text(_selectedStatus == 'All Statuses' ? '• sabhi status' : '• $_selectedStatus',
                  style: const TextStyle(fontSize: 12.5, color: CustUi.slate, fontWeight: FontWeight.w700)),
              const Spacer(),
              const Text('Tap for details', style: TextStyle(fontSize: 11.5, color: CustUi.slate)),
            ]),
          ),
          LayoutBuilder(builder: (context, constraints) {
            final w = constraints.maxWidth;
            final columns = w > 1000 ? 6 : (w > 760 ? 5 : (w > 520 ? 4 : 3));
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.92,
              ),
              itemCount: _plotRecords.length,
              itemBuilder: (context, index) => _plotTile(_plotRecords[index]),
            );
          }),
        ],
        const SizedBox(height: 90),
      ],
    );
  }

  Widget _hero(int total, int available) {
    final pct = total == 0 ? 0.0 : available / total;
    return CustUi.hero(
      tag: 'REPORTS • PLOT AVAILABILITY',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(
            child: Text('Plot Availability', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
          ),
          Material(
            color: Colors.white.withValues(alpha: 0.1),
            shape: const CircleBorder(),
            child: IconButton(
              tooltip: 'Refresh',
              onPressed: _isLoading ? null : _loadPlotAvailability,
              icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            ),
          ),
        ]),
        Text.rich(
          TextSpan(style: TextStyle(color: CustUi.goldLight.withValues(alpha: 0.9), fontSize: 12, height: 1.35), children: [
            TextSpan(text: '$available', style: const TextStyle(color: Color(0xFFF3C553), fontWeight: FontWeight.w800)),
            TextSpan(text: ' of $total plots abhi available hain. Rang plot ka status batata hai.'),
          ]),
        ),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          CustUi.heroChip(Icons.location_city_rounded, _selectedSite == 'All Sites' ? 'All sites' : _selectedSite),
          if (_selectedSector != 'All Sectors') CustUi.heroChip(Icons.grid_view_rounded, _selectedSector),
          if (_selectedBlock != 'All Blocks') CustUi.heroChip(Icons.view_module_rounded, _selectedBlock),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Text('Availability', style: TextStyle(color: CustUi.goldLight.withValues(alpha: 0.9), fontSize: 12, fontWeight: FontWeight.w700)),
          const Spacer(),
          Text('${(pct * 100).round()}%', style: const TextStyle(color: Color(0xFFF3C553), fontSize: 12.5, fontWeight: FontWeight.w900)),
        ]),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: pct,
            minHeight: 8,
            backgroundColor: Colors.white.withValues(alpha: 0.15),
            valueColor: const AlwaysStoppedAnimation(Color(0xFF8FD6AE)),
          ),
        ),
      ]),
    );
  }

  Widget _plotTile(CustomerPlotRecord p) {
    final color = _getStatusColor(p.status);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _showPlotDetails(p),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.withValues(alpha: 0.45), width: 1.4),
            gradient: LinearGradient(
              colors: [color.withValues(alpha: 0.13), Colors.white],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            boxShadow: [BoxShadow(color: color.withValues(alpha: 0.10), blurRadius: 10, offset: const Offset(0, 4))],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(9, 9, 9, 9),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(8)),
                  child: Icon(_statusIcons[p.status] ?? Icons.home_work_rounded, size: 12, color: Colors.white),
                ),
                const Spacer(),
                Flexible(
                  child: Text(p.block.isEmpty ? '' : p.block,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color)),
                ),
              ]),
              const Spacer(),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(p.plotNo, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: color)),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(p.areaSqFt, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: CustUi.slate)),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 4),
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(9)),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(p.status, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900)),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  void _showPlotDetails(CustomerPlotRecord plot) {
    final color = _getStatusColor(plot.status);
    CustUi.sheet<void>(context, (ctx) {
      return ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
        Row(children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(14), border: Border.all(color: color)),
            child: Icon(_statusIcons[plot.status] ?? Icons.home_work_rounded, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Plot ${plot.plotNo}', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: CustUi.maroon)),
              Text([plot.siteName, plot.sector].where((x) => x.trim().isNotEmpty).join(' • '),
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: CustUi.slate)),
            ]),
          ),
          CustUi.statusPill(plot.status, color),
        ]),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF8B1A2B), Color(0xFF5A0E17)], begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('TOTAL PLOT PRICE',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: CustUi.goldLight.withValues(alpha: 0.75), letterSpacing: 0.6)),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(plot.totalAmount, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFFF3C553))),
                ),
              ]),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('RATE / SQ.FT.',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: CustUi.goldLight.withValues(alpha: 0.75), letterSpacing: 0.6)),
              const SizedBox(height: 3),
              Text(plot.ratePerSqFt, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Colors.white)),
            ]),
          ]),
        ),
        const SizedBox(height: 12),
        CustUi.twoCol([
          CustUi.infoBox('Site Location', plot.siteName, icon: Icons.location_city_rounded),
          CustUi.infoBox('Sector & Block', [plot.sector, plot.block].where((x) => x.trim().isNotEmpty).join(', '), icon: Icons.grid_view_rounded),
          CustUi.infoBox('Plot Size', plot.areaSqFt, icon: Icons.square_foot_rounded),
          CustUi.infoBox('Facing', plot.facing, icon: Icons.explore_rounded),
        ]),
        if (plot.status == 'Available') ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFE9F6EE),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF9ED4B3)),
            ),
            child: const Row(children: [
              Icon(Icons.info_outline_rounded, size: 18, color: Color(0xFF2F7D52)),
              SizedBox(width: 8),
              Expanded(
                child: Text('Yeh plot available hai. Booking ke liye apne associate ya office se sampark karein.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF2F7D52), fontWeight: FontWeight.w700, height: 1.35)),
              ),
            ]),
          ),
        ],
        const SizedBox(height: 16),
        CustUi.primaryButton(label: 'Close', icon: Icons.check_rounded, onTap: () => Navigator.pop(ctx)),
      ]);
    });
  }

  /// Site / Sector / Block / Status – bottom sheet
  void _openFilters() {
    CustUi.sheet<void>(context, (ctx) {
      return StatefulBuilder(builder: (ctx, setSheet) {
        Widget dd(String label, IconData icon, String value, List<String> items, ValueChanged<String> onChanged) =>
            DropdownButtonFormField<String>(
              initialValue: items.contains(value) ? value : items.first,
              isExpanded: true,
              decoration: CustUi.input(label, icon),
              items: items.map((i) => DropdownMenuItem(value: i, child: Text(i, overflow: TextOverflow.ellipsis))).toList(),
              onChanged: (v) {
                setSheet(() => onChanged(v ?? items.first));
                setState(() {});
              },
            );

        return ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
          CustUi.sheetTitle(Icons.tune_rounded, 'Plot Filters', subtitle: 'Site, sector, block aur status chuniye'),
          const SizedBox(height: 16),
          dd('Site', Icons.location_city_rounded, _selectedSite, _sites, (v) => _selectedSite = v),
          const SizedBox(height: 10),
          dd('Sector', Icons.grid_view_rounded, _selectedSector, _sectors, (v) => _selectedSector = v),
          const SizedBox(height: 10),
          dd('Block', Icons.view_module_rounded, _selectedBlock, _blocks, (v) => _selectedBlock = v),
          const SizedBox(height: 16),
          const Padding(
            padding: EdgeInsets.only(left: 2, bottom: 8),
            child: Text('STATUS', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: CustUi.goldDark, letterSpacing: 1.2)),
          ),
          Wrap(runSpacing: 8, children: [
            for (final s in _statuses)
              CustUi.pill(s == 'All Statuses' ? 'All' : s, _selectedStatus == s, () {
                setSheet(() => _selectedStatus = s);
                setState(() {});
              }, dot: s == 'All Statuses' ? null : _getStatusColor(s)),
          ]),
          const SizedBox(height: 20),
          Row(children: [
            CustUi.outlineButton(
              label: 'Reset',
              icon: Icons.refresh_rounded,
              onTap: () {
                Navigator.pop(ctx);
                _resetFilters();
              },
            ),
            const SizedBox(width: 10),
            Expanded(
              child: CustUi.primaryButton(
                label: 'Show Plots',
                icon: Icons.search_rounded,
                onTap: () {
                  Navigator.pop(ctx);
                  _loadPlotAvailability();
                },
              ),
            ),
          ]),
        ]);
      });
    });
  }
}
