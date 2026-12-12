import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_theme.dart';
import '../../common/widgets/admin_drawer.dart';
import '../../models/masters_models.dart';

class MastersWorkflowScreen extends StatefulWidget {
  const MastersWorkflowScreen({
    super.key,
    this.initialStep = 0,
  });

  final int initialStep;

  @override
  State<MastersWorkflowScreen> createState() => _MastersWorkflowScreenState();
}

class _MastersWorkflowScreenState extends State<MastersWorkflowScreen> {
  late int _currentStep;
  final int _currentNavIndex = 0;

  // --- Saved Masters Data Storage in State ---
  final List<ProjectMaster> _projects = [
    ProjectMaster(id: 'P1', name: 'Green Valley Enclave', address: 'Sector 4, Main Highway, City'),
    ProjectMaster(id: 'P2', name: 'Sunrise City Colony', address: 'Phase 2, Ring Road, City'),
    ProjectMaster(id: 'P3', name: 'Adi Shakti Residency', address: 'Block A, Express Way, City'),
  ];

  final List<SectorMaster> _sectors = [
    SectorMaster(id: 'S1', projectId: 'P1', projectName: 'Green Valley Enclave', name: 'Sector A'),
    SectorMaster(id: 'S2', projectId: 'P1', projectName: 'Green Valley Enclave', name: 'Sector B'),
    SectorMaster(id: 'S3', projectId: 'P2', projectName: 'Sunrise City Colony', name: 'Phase 1'),
  ];

  final List<BlockMaster> _blocks = [
    BlockMaster(id: 'B1', projectId: 'P1', projectName: 'Green Valley Enclave', sectorId: 'S1', sectorName: 'Sector A', name: 'Block 1'),
    BlockMaster(id: 'B2', projectId: 'P1', projectName: 'Green Valley Enclave', sectorId: 'S1', sectorName: 'Sector A', name: 'Block 2'),
  ];

  final List<PlotSizeMaster> _sizes = [
    PlotSizeMaster(id: 'SZ1', widthFt: 30, heightFt: 40, areaSqFt: 1200),
    PlotSizeMaster(id: 'SZ2', widthFt: 30, heightFt: 50, areaSqFt: 1500),
    PlotSizeMaster(id: 'SZ3', widthFt: 40, heightFt: 50, areaSqFt: 2000),
  ];

  final List<PlcMaster> _plcs = [
    PlcMaster(id: 'PLC1', name: 'Corner Plot', chargePercent: 10.0),
    PlcMaster(id: 'PLC2', name: 'Park Facing', chargePercent: 5.0),
    PlcMaster(id: 'PLC3', name: 'Main Road Facing', chargePercent: 15.0),
  ];

  final List<PlotMasterItem> _plots = [
    PlotMasterItem(
      id: 'PLT1',
      projectName: 'Green Valley Enclave',
      sectorName: 'Sector A',
      blockName: 'Block 1',
      sizeDisplayName: '30 x 40 (1200 Sq.ft.)',
      plcName: 'Corner Plot',
      plotNumber: 'Plot #102',
      price: '₹ 15,00,000',
    ),
  ];

  final List<BankMaster> _banks = [
    BankMaster(id: 'BNK1', bankName: 'State Bank of India', branchName: 'Main Branch', accountNumber: '30981122334', ifscCode: 'SBIN0001020'),
    BankMaster(id: 'BNK2', bankName: 'HDFC Bank', branchName: 'City Center', accountNumber: '50100293810', ifscCode: 'HDFC0000123'),
  ];

  final List<AccountHeadMaster> _accountHeads = [
    AccountHeadMaster(id: 'AH1', headName: 'Plot Sales Income', headType: 'Income'),
    AccountHeadMaster(id: 'AH2', headName: 'Site Maintenance Expense', headType: 'Expense'),
  ];

  // --- Step 1 Controllers ---
  final _projNameCtrl = TextEditingController();
  final _projAddrCtrl = TextEditingController();

  // --- Step 2 Controllers ---
  ProjectMaster? _secSelectedProject;
  final _secNameCtrl = TextEditingController();

  // --- Step 3 Controllers ---
  ProjectMaster? _blockSelectedProject;
  SectorMaster? _blockSelectedSector;
  final _blockNameCtrl = TextEditingController();

  // --- Step 4 Controllers ---
  final _sizeWidthCtrl = TextEditingController();
  final _sizeHeightCtrl = TextEditingController();
  final _sizeAreaCtrl = TextEditingController();

  // --- Step 5 Controllers ---
  final _plcNameCtrl = TextEditingController();
  final _plcChargeCtrl = TextEditingController();

  // --- Step 6 Controllers ---
  ProjectMaster? _plotSelectedProject;
  SectorMaster? _plotSelectedSector;
  BlockMaster? _plotSelectedBlock;
  PlotSizeMaster? _plotSelectedSize;
  PlcMaster? _plotSelectedPlc;
  final _plotNumCtrl = TextEditingController();
  final _plotPriceCtrl = TextEditingController();

  // --- Step 7 Controllers ---
  final _bankNameCtrl = TextEditingController();
  final _bankBranchCtrl = TextEditingController();
  final _bankAccCtrl = TextEditingController();
  final _bankIfscCtrl = TextEditingController();

  // --- Step 8 Controllers ---
  final _headNameCtrl = TextEditingController();
  String _headType = 'Income';

  @override
  void initState() {
    super.initState();
    _currentStep = widget.initialStep.clamp(0, 7);
  }

  @override
  void dispose() {
    _projNameCtrl.dispose();
    _projAddrCtrl.dispose();
    _secNameCtrl.dispose();
    _blockNameCtrl.dispose();
    _sizeWidthCtrl.dispose();
    _sizeHeightCtrl.dispose();
    _sizeAreaCtrl.dispose();
    _plcNameCtrl.dispose();
    _plcChargeCtrl.dispose();
    _plotNumCtrl.dispose();
    _plotPriceCtrl.dispose();
    _bankNameCtrl.dispose();
    _bankBranchCtrl.dispose();
    _bankAccCtrl.dispose();
    _bankIfscCtrl.dispose();
    _headNameCtrl.dispose();
    super.dispose();
  }

  void _calculateSizeArea() {
    final w = double.tryParse(_sizeWidthCtrl.text.trim()) ?? 0;
    final h = double.tryParse(_sizeHeightCtrl.text.trim()) ?? 0;
    final area = w * h;
    _sizeAreaCtrl.text = area > 0 ? area.toStringAsFixed(0) : '';
  }

  void _saveAndContinue() {
    bool success = false;

    switch (_currentStep) {
      case 0: // Project Master
        final name = _projNameCtrl.text.trim();
        final addr = _projAddrCtrl.text.trim();
        if (name.isEmpty) {
          _showError('Please enter Project Name.');
          return;
        }
        setState(() {
          _projects.add(ProjectMaster(id: 'P${DateTime.now().millisecondsSinceEpoch}', name: name, address: addr.isNotEmpty ? addr : 'Main City'));
          _projNameCtrl.clear();
          _projAddrCtrl.clear();
        });
        _showSuccess('Project "$name" saved!');
        success = true;
        break;

      case 1: // Sector Master
        if (_secSelectedProject == null) {
          _showError('Please select a Project.');
          return;
        }
        final name = _secNameCtrl.text.trim();
        if (name.isEmpty) {
          _showError('Please enter Sector Name.');
          return;
        }
        setState(() {
          _sectors.add(SectorMaster(
            id: 'S${DateTime.now().millisecondsSinceEpoch}',
            projectId: _secSelectedProject!.id,
            projectName: _secSelectedProject!.name,
            name: name,
          ));
          _secNameCtrl.clear();
        });
        _showSuccess('Sector "$name" saved!');
        success = true;
        break;

      case 2: // Block Master
        if (_blockSelectedProject == null || _blockSelectedSector == null) {
          _showError('Please select Project and Sector.');
          return;
        }
        final name = _blockNameCtrl.text.trim();
        if (name.isEmpty) {
          _showError('Please enter Block Name.');
          return;
        }
        setState(() {
          _blocks.add(BlockMaster(
            id: 'B${DateTime.now().millisecondsSinceEpoch}',
            projectId: _blockSelectedProject!.id,
            projectName: _blockSelectedProject!.name,
            sectorId: _blockSelectedSector!.id,
            sectorName: _blockSelectedSector!.name,
            name: name,
          ));
          _blockNameCtrl.clear();
        });
        _showSuccess('Block "$name" saved!');
        success = true;
        break;

      case 3: // Plot Size Master
        final w = double.tryParse(_sizeWidthCtrl.text.trim()) ?? 0;
        final h = double.tryParse(_sizeHeightCtrl.text.trim()) ?? 0;
        if (w <= 0 || h <= 0) {
          _showError('Please enter valid width and height in feet.');
          return;
        }
        final area = w * h;
        setState(() {
          _sizes.add(PlotSizeMaster(id: 'SZ${DateTime.now().millisecondsSinceEpoch}', widthFt: w, heightFt: h, areaSqFt: area));
          _sizeWidthCtrl.clear();
          _sizeHeightCtrl.clear();
          _sizeAreaCtrl.clear();
        });
        _showSuccess('Plot Size (${w.toStringAsFixed(0)}x${h.toStringAsFixed(0)}) saved!');
        success = true;
        break;

      case 4: // PLC Master
        final name = _plcNameCtrl.text.trim();
        final chg = double.tryParse(_plcChargeCtrl.text.trim()) ?? 0;
        if (name.isEmpty) {
          _showError('Please enter PLC Name.');
          return;
        }
        setState(() {
          _plcs.add(PlcMaster(id: 'PLC${DateTime.now().millisecondsSinceEpoch}', name: name, chargePercent: chg));
          _plcNameCtrl.clear();
          _plcChargeCtrl.clear();
        });
        _showSuccess('PLC "$name" saved!');
        success = true;
        break;

      case 5: // Plot Master
        final plotNum = _plotNumCtrl.text.trim();
        final price = _plotPriceCtrl.text.trim();
        if (_plotSelectedProject == null || _plotSelectedSector == null || plotNum.isEmpty) {
          _showError('Please complete required plot fields.');
          return;
        }
        final formattedPrice = price.startsWith('₹') ? price : '₹ ${price.isEmpty ? '15,00,000' : price}';
        setState(() {
          _plots.add(PlotMasterItem(
            id: 'PLT${DateTime.now().millisecondsSinceEpoch}',
            projectName: _plotSelectedProject!.name,
            sectorName: _plotSelectedSector!.name,
            blockName: _plotSelectedBlock?.name ?? 'Block 1',
            sizeDisplayName: _plotSelectedSize?.displayName ?? '1200 Sq.ft.',
            plcName: _plotSelectedPlc?.name ?? 'Standard',
            plotNumber: plotNum.contains('Plot') ? plotNum : 'Plot #$plotNum',
            price: formattedPrice,
          ));
          _plotNumCtrl.clear();
          _plotPriceCtrl.clear();
        });
        _showSuccess('Plot "$plotNum" saved!');
        success = true;
        break;

      case 6: // Add Bank
        final bName = _bankNameCtrl.text.trim();
        if (bName.isEmpty) {
          _showError('Please enter Bank Name.');
          return;
        }
        setState(() {
          _banks.add(BankMaster(
            id: 'BNK${DateTime.now().millisecondsSinceEpoch}',
            bankName: bName,
            branchName: _bankBranchCtrl.text.trim().isNotEmpty ? _bankBranchCtrl.text.trim() : 'Main Branch',
            accountNumber: _bankAccCtrl.text.trim(),
            ifscCode: _bankIfscCtrl.text.trim(),
          ));
          _bankNameCtrl.clear();
          _bankBranchCtrl.clear();
          _bankAccCtrl.clear();
          _bankIfscCtrl.clear();
        });
        _showSuccess('Bank "$bName" saved!');
        success = true;
        break;

      case 7: // Add Account Head
        final hName = _headNameCtrl.text.trim();
        if (hName.isEmpty) {
          _showError('Please enter Head Name.');
          return;
        }
        setState(() {
          _accountHeads.add(AccountHeadMaster(
            id: 'AH${DateTime.now().millisecondsSinceEpoch}',
            headName: hName,
            headType: _headType,
          ));
          _headNameCtrl.clear();
        });
        _showSuccess('Account Head "$hName" saved!');
        success = true;
        break;
    }

    if (success && _currentStep < 7) {
      setState(() => _currentStep++);
    }
  }

  void _showSuccess(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppColors.maroon, behavior: SnackBarBehavior.floating),
    );
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red, behavior: SnackBarBehavior.floating),
    );
  }

  // --- Master Record View List Modals ---
  void _showMasterListModal(String title) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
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
                    Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.maroon)),
                    IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(modalContext)),
                  ],
                ),
                const SizedBox(height: 12),
                _buildListForCurrentStep(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildListForCurrentStep() {
    switch (_currentStep) {
      case 0:
        return Column(
          children: _projects.map((p) => ListTile(
            leading: const CircleAvatar(backgroundColor: AppColors.cream, child: Icon(Icons.domain, color: AppColors.maroon)),
            title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(p.address),
            trailing: IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red), onPressed: () => setState(() => _projects.remove(p))),
          )).toList(),
        );
      case 1:
        return Column(
          children: _sectors.map((s) => ListTile(
            leading: const CircleAvatar(backgroundColor: AppColors.cream, child: Icon(Icons.map_outlined, color: AppColors.maroon)),
            title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('Project: ${s.projectName}'),
            trailing: IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red), onPressed: () => setState(() => _sectors.remove(s))),
          )).toList(),
        );
      case 2:
        return Column(
          children: _blocks.map((b) => ListTile(
            leading: const CircleAvatar(backgroundColor: AppColors.cream, child: Icon(Icons.grid_on, color: AppColors.maroon)),
            title: Text(b.name, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('Sector: ${b.sectorName} (${b.projectName})'),
            trailing: IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red), onPressed: () => setState(() => _blocks.remove(b))),
          )).toList(),
        );
      case 3:
        return Column(
          children: _sizes.map((sz) => ListTile(
            leading: const CircleAvatar(backgroundColor: AppColors.cream, child: Icon(Icons.aspect_ratio, color: AppColors.maroon)),
            title: Text(sz.displayName, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('Width: ${sz.widthFt} ft | Height: ${sz.heightFt} ft'),
            trailing: IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red), onPressed: () => setState(() => _sizes.remove(sz))),
          )).toList(),
        );
      case 4:
        return Column(
          children: _plcs.map((plc) => ListTile(
            leading: const CircleAvatar(backgroundColor: AppColors.cream, child: Icon(Icons.grade_outlined, color: AppColors.maroon)),
            title: Text(plc.name, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('Charge: ${plc.chargePercent}%'),
            trailing: IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red), onPressed: () => setState(() => _plcs.remove(plc))),
          )).toList(),
        );
      case 5:
        return Column(
          children: _plots.map((plt) => ListTile(
            leading: const CircleAvatar(backgroundColor: AppColors.cream, child: Icon(Icons.home_work_outlined, color: AppColors.maroon)),
            title: Text('${plt.projectName} - ${plt.plotNumber}', style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('${plt.sectorName} • ${plt.sizeDisplayName}'),
            trailing: Text(plt.price, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon)),
          )).toList(),
        );
      case 6:
        return Column(
          children: _banks.map((bnk) => ListTile(
            leading: const CircleAvatar(backgroundColor: AppColors.cream, child: Icon(Icons.account_balance, color: AppColors.maroon)),
            title: Text(bnk.bankName, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('Acc: ${bnk.accountNumber} | IFSC: ${bnk.ifscCode}'),
          )).toList(),
        );
      case 7:
        return Column(
          children: _accountHeads.map((ah) => ListTile(
            leading: const CircleAvatar(backgroundColor: AppColors.cream, child: Icon(Icons.account_balance_wallet, color: AppColors.maroon)),
            title: Text(ah.headName, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('Type: ${ah.headType}'),
          )).toList(),
        );
      default:
        return const SizedBox();
    }
  }

  final List<String> _stepTitles = [
    'Project',
    'Sector',
    'Block',
    'Size',
    'PLC',
    'Plot',
    'Bank',
    'Account',
  ];

  @override
  Widget build(BuildContext context) {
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
                'Masters Management',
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
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            // Page Heading
            const Text(
              'Masters Setup Workflow',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text),
            ),
            const SizedBox(height: 4),
            const Text(
              '8-Step sequential setup for projects, plots, banks & accounts',
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
            const SizedBox(height: 16),

            // 8-Step Visual Stepper
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(8, (index) {
                  final isCompleted = index < _currentStep;
                  final isCurrent = index == _currentStep;

                  return GestureDetector(
                    onTap: () => setState(() => _currentStep = index),
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: isCompleted
                            ? const Color(0xFFDCFCE7)
                            : isCurrent
                                ? AppColors.maroon
                                : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isCurrent ? AppColors.maroon : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 10,
                            backgroundColor: isCompleted
                                ? const Color(0xFF15803D)
                                : isCurrent
                                    ? Colors.white
                                    : const Color(0xFF94A3B8),
                            child: isCompleted
                                ? const Icon(Icons.check, size: 12, color: Colors.white)
                                : Text(
                                    '${index + 1}',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: isCurrent ? AppColors.maroon : Colors.white,
                                    ),
                                  ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _stepTitles[index],
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: isCurrent ? FontWeight.w900 : FontWeight.w600,
                              color: isCompleted
                                  ? const Color(0xFF15803D)
                                  : isCurrent
                                      ? Colors.white
                                      : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 20),

            // Main Active Step Form Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Form Header Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Step ${_currentStep + 1}: ${_stepTitles[_currentStep]} Master',
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.maroon),
                        ),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            minimumSize: const Size(0, 32),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          onPressed: () => _showMasterListModal('Saved ${_stepTitles[_currentStep]} List'),
                          icon: const Icon(Icons.list_alt, size: 16),
                          label: const Text('View List', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Active Step Form Content
                    _buildActiveStepForm(),

                    const SizedBox(height: 22),

                    // Workflow Navigation Buttons
                    Row(
                      children: [
                        if (_currentStep > 0) ...[
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 46),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              onPressed: () => setState(() => _currentStep--),
                              child: const Text('Previous'),
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.maroon,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(0, 46),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: _saveAndContinue,
                            icon: const Icon(Icons.check_circle_rounded, size: 18),
                            label: Text(
                              _currentStep == 7 ? 'Save Final Master' : 'Save & Continue →',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildCustomBottomNavBar(context),
    );
  }

  Widget _buildActiveStepForm() {
    switch (_currentStep) {
      case 0: // Project Master
        return Column(
          children: [
            TextField(
              controller: _projNameCtrl,
              decoration: const InputDecoration(
                labelText: 'Project Name *',
                hintText: 'e.g. Green Valley Enclave',
                prefixIcon: Icon(Icons.domain, color: AppColors.maroon),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _projAddrCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Location / Full Address',
                hintText: 'e.g. Sector 4, Main Highway, City',
                prefixIcon: Icon(Icons.location_on_outlined, color: AppColors.maroon),
              ),
            ),
          ],
        );

      case 1: // Sector Master
        return Column(
          children: [
            DropdownButtonFormField<ProjectMaster>(
              initialValue: _secSelectedProject,
              decoration: const InputDecoration(
                labelText: 'Select Project *',
                prefixIcon: Icon(Icons.domain, color: AppColors.maroon),
              ),
              items: _projects.map((p) => DropdownMenuItem(value: p, child: Text(p.name))).toList(),
              onChanged: (val) => setState(() => _secSelectedProject = val),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _secNameCtrl,
              decoration: const InputDecoration(
                labelText: 'Sector Name *',
                hintText: 'e.g. Sector A',
                prefixIcon: Icon(Icons.map_outlined, color: AppColors.maroon),
              ),
            ),
          ],
        );

      case 2: // Block Master
        final availableSectors = _sectors.where((s) => s.projectId == _blockSelectedProject?.id).toList();
        return Column(
          children: [
            DropdownButtonFormField<ProjectMaster>(
              initialValue: _blockSelectedProject,
              decoration: const InputDecoration(
                labelText: 'Select Project *',
                prefixIcon: Icon(Icons.domain, color: AppColors.maroon),
              ),
              items: _projects.map((p) => DropdownMenuItem(value: p, child: Text(p.name))).toList(),
              onChanged: (val) => setState(() {
                _blockSelectedProject = val;
                _blockSelectedSector = null;
              }),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<SectorMaster>(
              initialValue: _blockSelectedSector,
              decoration: const InputDecoration(
                labelText: 'Select Sector *',
                prefixIcon: Icon(Icons.map_outlined, color: AppColors.maroon),
              ),
              items: availableSectors.map((s) => DropdownMenuItem(value: s, child: Text(s.name))).toList(),
              onChanged: (val) => setState(() => _blockSelectedSector = val),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _blockNameCtrl,
              decoration: const InputDecoration(
                labelText: 'Block Name *',
                hintText: 'e.g. Block 1',
                prefixIcon: Icon(Icons.grid_on, color: AppColors.maroon),
              ),
            ),
          ],
        );

      case 3: // Plot Size Master
        return Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _sizeWidthCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(_calculateSizeArea),
                    decoration: const InputDecoration(
                      labelText: 'Width (Feet) *',
                      hintText: '30',
                      prefixIcon: Icon(Icons.straighten, color: AppColors.maroon),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _sizeHeightCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(_calculateSizeArea),
                    decoration: const InputDecoration(
                      labelText: 'Height (Feet) *',
                      hintText: '40',
                      prefixIcon: Icon(Icons.height, color: AppColors.maroon),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _sizeAreaCtrl,
              readOnly: true,
              decoration: const InputDecoration(
                labelText: 'Total Plot Area (Sq.ft.) [Auto-Calculated]',
                hintText: '1200',
                prefixIcon: Icon(Icons.aspect_ratio, color: AppColors.maroon),
              ),
            ),
          ],
        );

      case 4: // PLC Master
        return Column(
          children: [
            TextField(
              controller: _plcNameCtrl,
              decoration: const InputDecoration(
                labelText: 'PLC Name *',
                hintText: 'e.g. Corner Plot / Park Facing',
                prefixIcon: Icon(Icons.grade_outlined, color: AppColors.maroon),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _plcChargeCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'PLC Charge (%)',
                hintText: 'e.g. 10',
                prefixIcon: Icon(Icons.percent, color: AppColors.maroon),
              ),
            ),
          ],
        );

      case 5: // Plot Master
        return Column(
          children: [
            DropdownButtonFormField<ProjectMaster>(
              initialValue: _plotSelectedProject,
              decoration: const InputDecoration(labelText: 'Select Project *', prefixIcon: Icon(Icons.domain, color: AppColors.maroon)),
              items: _projects.map((p) => DropdownMenuItem(value: p, child: Text(p.name))).toList(),
              onChanged: (val) => setState(() {
                _plotSelectedProject = val;
                _plotSelectedSector = null;
              }),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<SectorMaster>(
              initialValue: _plotSelectedSector,
              decoration: const InputDecoration(labelText: 'Select Sector *', prefixIcon: Icon(Icons.map_outlined, color: AppColors.maroon)),
              items: _sectors.where((s) => s.projectId == _plotSelectedProject?.id).map((s) => DropdownMenuItem(value: s, child: Text(s.name))).toList(),
              onChanged: (val) => setState(() => _plotSelectedSector = val),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<PlotSizeMaster>(
              initialValue: _plotSelectedSize,
              decoration: const InputDecoration(labelText: 'Plot Size *', prefixIcon: Icon(Icons.aspect_ratio, color: AppColors.maroon)),
              items: _sizes.map((sz) => DropdownMenuItem(value: sz, child: Text(sz.displayName))).toList(),
              onChanged: (val) => setState(() => _plotSelectedSize = val),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<PlcMaster>(
              initialValue: _plotSelectedPlc,
              decoration: const InputDecoration(labelText: 'PLC Master', prefixIcon: Icon(Icons.grade_outlined, color: AppColors.maroon)),
              items: _plcs.map((plc) => DropdownMenuItem(value: plc, child: Text('${plc.name} (${plc.chargePercent}%)'))).toList(),
              onChanged: (val) => setState(() => _plotSelectedPlc = val),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _plotNumCtrl,
              decoration: const InputDecoration(labelText: 'Plot Number *', hintText: 'Plot #101', prefixIcon: Icon(Icons.numbers, color: AppColors.maroon)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _plotPriceCtrl,
              decoration: const InputDecoration(labelText: 'Plot Price (₹)', hintText: '15,00,000', prefixIcon: Icon(Icons.payments_outlined, color: AppColors.maroon)),
            ),
          ],
        );

      case 6: // Add Bank
        return Column(
          children: [
            TextField(
              controller: _bankNameCtrl,
              decoration: const InputDecoration(labelText: 'Bank Name *', hintText: 'e.g. State Bank of India', prefixIcon: Icon(Icons.account_balance, color: AppColors.maroon)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _bankBranchCtrl,
              decoration: const InputDecoration(labelText: 'Branch Name', hintText: 'e.g. Main Branch', prefixIcon: Icon(Icons.location_city, color: AppColors.maroon)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _bankAccCtrl,
              decoration: const InputDecoration(labelText: 'Account Number', hintText: '30981122334', prefixIcon: Icon(Icons.credit_card, color: AppColors.maroon)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _bankIfscCtrl,
              decoration: const InputDecoration(labelText: 'IFSC Code', hintText: 'SBIN0001020', prefixIcon: Icon(Icons.code, color: AppColors.maroon)),
            ),
          ],
        );

      case 7: // Add Account Head
        return Column(
          children: [
            TextField(
              controller: _headNameCtrl,
              decoration: const InputDecoration(labelText: 'Head Name *', hintText: 'e.g. Plot Sales Income', prefixIcon: Icon(Icons.account_balance_wallet, color: AppColors.maroon)),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _headType,
              decoration: const InputDecoration(labelText: 'Head Type *', prefixIcon: Icon(Icons.category, color: AppColors.maroon)),
              items: const [
                DropdownMenuItem(value: 'Income', child: Text('Income')),
                DropdownMenuItem(value: 'Expense', child: Text('Expense')),
                DropdownMenuItem(value: 'Asset', child: Text('Asset')),
                DropdownMenuItem(value: 'Liability', child: Text('Liability')),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _headType = val);
              },
            ),
          ],
        );

      default:
        return const SizedBox();
    }
  }

  Widget _buildCustomBottomNavBar(BuildContext context) {
    return AdminBottomNavBar(currentIndex: _currentNavIndex);
  }
}
