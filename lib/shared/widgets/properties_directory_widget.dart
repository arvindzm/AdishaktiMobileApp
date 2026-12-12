import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme/app_theme.dart';
import 'offer_carousel_slider.dart';

/// Data model representing a property record in the Properties Directory.
class PropertyItem {
  final String id;
  String name;
  String plotNumber;
  String type; // 'Residential Plot', 'Commercial Plot', 'Villa Plot'
  String size; // e.g. '1200 Sq.ft.'
  String price; // e.g. '₹ 15,00,000'
  String status; // 'Available', 'Booked', 'Sold', 'Under Review'
  List<Uint8List> imageBytesList;
  List<String> imageUrls;

  PropertyItem({
    required this.id,
    required this.name,
    required this.plotNumber,
    required this.type,
    required this.size,
    required this.price,
    required this.status,
    List<Uint8List>? imageBytesList,
    List<String>? imageUrls,
  })  : imageBytesList = imageBytesList ?? [],
        imageUrls = imageUrls ?? [];

  int get totalPhotoCount => imageBytesList.length + imageUrls.length;
}

/// A comprehensive, responsive widget for the Properties Directory.
class PropertiesDirectoryWidget extends StatefulWidget {
  const PropertiesDirectoryWidget({
    super.key,
    this.embeddedInTab = false,
  });

  final bool embeddedInTab;

  @override
  State<PropertiesDirectoryWidget> createState() => _PropertiesDirectoryWidgetState();
}

class _PropertiesDirectoryWidgetState extends State<PropertiesDirectoryWidget> {
  final TextEditingController _searchController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();

  final List<PropertyItem> _properties = [
    PropertyItem(
      id: 'P101',
      name: 'Green Valley Enclave',
      plotNumber: 'Plot #102',
      type: 'Residential Plot',
      size: '1200 Sq.ft.',
      price: '₹ 15,00,000',
      status: 'Available',
    ),
    PropertyItem(
      id: 'P102',
      name: 'Sunrise City Colony',
      plotNumber: 'Plot #204',
      type: 'Commercial Plot',
      size: '1500 Sq.ft.',
      price: '₹ 22,50,000',
      status: 'Booked',
    ),
    PropertyItem(
      id: 'P103',
      name: 'Adi Shakti Residency',
      plotNumber: 'Plot #305',
      type: 'Residential Plot',
      size: '1000 Sq.ft.',
      price: '₹ 18,00,000',
      status: 'Sold',
    ),
    PropertyItem(
      id: 'P104',
      name: 'Golden Heights Enclave',
      plotNumber: 'Plot #408',
      type: 'Villa Plot',
      size: '2000 Sq.ft.',
      price: '₹ 32,00,000',
      status: 'Under Review',
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // --- Add New Property Modal ---
  void _showAddPropertyDialog() {
    final nameCtrl = TextEditingController();
    final plotNumCtrl = TextEditingController();
    final sizeCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    String selectedType = 'Residential Plot';
    String selectedStatus = 'Available';

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Row(
                children: [
                  Icon(Icons.add_home_work_rounded, color: AppColors.maroon),
                  SizedBox(width: 10),
                  Text('Add Property', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Property / Project Name',
                        hintText: 'e.g. Green Valley Enclave',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: plotNumCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Plot Number',
                        hintText: 'e.g. Plot #501',
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedType,
                      decoration: const InputDecoration(labelText: 'Property Type'),
                      items: const [
                        DropdownMenuItem(value: 'Residential Plot', child: Text('Residential Plot')),
                        DropdownMenuItem(value: 'Commercial Plot', child: Text('Commercial Plot')),
                        DropdownMenuItem(value: 'Villa Plot', child: Text('Villa Plot')),
                      ],
                      onChanged: (val) {
                        if (val != null) setDialogState(() => selectedType = val);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: sizeCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Plot Size (Sq.ft.)',
                        hintText: 'e.g. 1200',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: priceCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Price (₹)',
                        hintText: 'e.g. 15,00,000',
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedStatus,
                      decoration: const InputDecoration(labelText: 'Status'),
                      items: const [
                        DropdownMenuItem(value: 'Available', child: Text('Available')),
                        DropdownMenuItem(value: 'Booked', child: Text('Booked')),
                        DropdownMenuItem(value: 'Sold', child: Text('Sold')),
                        DropdownMenuItem(value: 'Under Review', child: Text('Under Review')),
                      ],
                      onChanged: (val) {
                        if (val != null) setDialogState(() => selectedStatus = val);
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.maroon,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    final name = nameCtrl.text.trim();
                    final plotNum = plotNumCtrl.text.trim();
                    final rawSize = sizeCtrl.text.trim();
                    final rawPrice = priceCtrl.text.trim();

                    if (name.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Please enter property name.')),
                      );
                      return;
                    }

                    final formattedSize = rawSize.contains('Sq') ? rawSize : '$rawSize Sq.ft.';
                    final formattedPrice = rawPrice.startsWith('₹') ? rawPrice : '₹ $rawPrice';

                    setState(() {
                      _properties.insert(
                        0,
                        PropertyItem(
                          id: 'P${DateTime.now().millisecondsSinceEpoch}',
                          name: name,
                          plotNumber: plotNum.isNotEmpty ? plotNum : 'Plot #${_properties.length + 101}',
                          type: selectedType,
                          size: formattedSize,
                          price: formattedPrice,
                          status: selectedStatus,
                        ),
                      );
                    });

                    Navigator.pop(dialogContext);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Property "$name" added successfully!'),
                        backgroundColor: AppColors.maroon,
                      ),
                    );
                  },
                  child: const Text('Save Property'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // --- Add Image Feature (Flutter Web Chrome Compatible) ---
  Future<void> _handlePickImage(PropertyItem property) async {
    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1400,
        maxHeight: 1400,
        imageQuality: 85,
      );

      if (pickedFile == null) return;

      // Read image as bytes (Uint8List) - Works on Chrome Web & Mobile safely
      final Uint8List imageBytes = await pickedFile.readAsBytes();

      if (imageBytes.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid image file selection.')),
        );
        return;
      }

      if (!mounted) return;
      _showImagePreviewDialog(property, imageBytes, pickedFile.name);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error selecting image: ${e.toString()}'),
          backgroundColor: const Color(0xFFB4232C),
        ),
      );
    }
  }

  void _showImagePreviewDialog(PropertyItem property, Uint8List bytes, String fileName) {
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
                    Expanded(
                      child: Text(
                        'Upload Image - ${property.name}',
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(modalContext),
                    ),
                  ],
                ),
                Text(
                  'Selected: $fileName (${(bytes.lengthInBytes / 1024).toStringAsFixed(1)} KB)',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    height: 220,
                    width: double.infinity,
                    color: Colors.grey.shade100,
                    child: Image.memory(
                      bytes,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Center(
                        child: Icon(Icons.broken_image_rounded, size: 48, color: Colors.grey),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 46),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          Navigator.pop(modalContext);
                          _handlePickImage(property);
                        },
                        child: const Text('Choose Another'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.maroon,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 46),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          Navigator.pop(modalContext);
                          setState(() {
                            property.imageBytesList.add(bytes);
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Property photo added for ${property.name}! Total photos: ${property.totalPhotoCount}'),
                              backgroundColor: AppColors.maroon,
                            ),
                          );
                        },
                        icon: const Icon(Icons.check_circle_rounded, size: 18),
                        label: const Text('Save Photo', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // --- Edit Property Dialog ---
  void _showEditPropertyDialog(PropertyItem property) {
    final nameCtrl = TextEditingController(text: property.name);
    final plotNumCtrl = TextEditingController(text: property.plotNumber);
    final sizeCtrl = TextEditingController(text: property.size.replaceAll(' Sq.ft.', ''));
    final priceCtrl = TextEditingController(text: property.price.replaceAll('₹ ', ''));
    String selectedType = property.type;
    String selectedStatus = property.status;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Row(
                children: [
                  Icon(Icons.edit_note_rounded, color: AppColors.maroon),
                  SizedBox(width: 10),
                  Text('Edit Property', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'Property / Project Name'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: plotNumCtrl,
                      decoration: const InputDecoration(labelText: 'Plot Number'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedType,
                      decoration: const InputDecoration(labelText: 'Property Type'),
                      items: const [
                        DropdownMenuItem(value: 'Residential Plot', child: Text('Residential Plot')),
                        DropdownMenuItem(value: 'Commercial Plot', child: Text('Commercial Plot')),
                        DropdownMenuItem(value: 'Villa Plot', child: Text('Villa Plot')),
                      ],
                      onChanged: (val) {
                        if (val != null) setDialogState(() => selectedType = val);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: sizeCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Plot Size (Sq.ft.)'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: priceCtrl,
                      decoration: const InputDecoration(labelText: 'Price (₹)'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedStatus,
                      decoration: const InputDecoration(labelText: 'Status'),
                      items: const [
                        DropdownMenuItem(value: 'Available', child: Text('Available')),
                        DropdownMenuItem(value: 'Booked', child: Text('Booked')),
                        DropdownMenuItem(value: 'Sold', child: Text('Sold')),
                        DropdownMenuItem(value: 'Under Review', child: Text('Under Review')),
                      ],
                      onChanged: (val) {
                        if (val != null) setDialogState(() => selectedStatus = val);
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.maroon,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    final name = nameCtrl.text.trim();
                    final plotNum = plotNumCtrl.text.trim();
                    final rawSize = sizeCtrl.text.trim();
                    final rawPrice = priceCtrl.text.trim();

                    if (name.isEmpty) return;

                    setState(() {
                      property.name = name;
                      property.plotNumber = plotNum;
                      property.type = selectedType;
                      property.size = rawSize.contains('Sq') ? rawSize : '$rawSize Sq.ft.';
                      property.price = rawPrice.startsWith('₹') ? rawPrice : '₹ $rawPrice';
                      property.status = selectedStatus;
                    });

                    Navigator.pop(dialogContext);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Updated property "${property.name}"!'),
                        backgroundColor: AppColors.maroon,
                      ),
                    );
                  },
                  child: const Text('Update Property'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // --- Delete Property Confirmation ---
  void _showDeleteConfirmation(PropertyItem property) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Color(0xFFB4232C)),
              SizedBox(width: 10),
              Text('Delete Property'),
            ],
          ),
          content: Text('Are you sure you want to delete "${property.name} (${property.plotNumber})"? This action cannot be undone.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFB4232C),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                setState(() {
                  _properties.removeWhere((p) => p.id == property.id);
                });
                Navigator.pop(dialogContext);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Deleted "${property.name}".'),
                    backgroundColor: const Color(0xFF9B1D25),
                  ),
                );
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  // --- View Details Modal ---
  void _showPropertyDetailsModal(PropertyItem property) {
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            property.name,
                            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: AppColors.maroon),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '${property.plotNumber} • ${property.type}',
                            style: const TextStyle(fontSize: 12, color: AppColors.muted),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(modalContext),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Image Showcase Carousel / Display
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    height: 180,
                    width: double.infinity,
                    color: AppColors.cream,
                    child: property.imageBytesList.isNotEmpty
                        ? Image.memory(
                            property.imageBytesList.last,
                            fit: BoxFit.cover,
                          )
                        : property.imageUrls.isNotEmpty
                            ? Image.network(
                                property.imageUrls.last,
                                fit: BoxFit.cover,
                              )
                            : const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.business_outlined, size: 48, color: AppColors.maroon),
                                  SizedBox(height: 6),
                                  Text(
                                    'No Property Image Uploaded',
                                    style: TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                  ),
                ),
                const SizedBox(height: 16),

                // Specs Summary Grid
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAF6F0),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFECE3D8)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _specTile('Plot Size', property.size, Icons.square_foot_rounded),
                      _specTile('Status', property.status, Icons.label_important_outline_rounded),
                      _specTile('Price', property.price, Icons.payments_outlined),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 44),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          Navigator.pop(modalContext);
                          _handlePickImage(property);
                        },
                        icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                        label: const Text('Add Image'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.maroon,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 44),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          Navigator.pop(modalContext);
                          _showEditPropertyDialog(property);
                        },
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Edit Property'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _specTile(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 18, color: AppColors.maroon),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 10, color: AppColors.muted)),
        Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.text)),
      ],
    );
  }

  String _statusFilter = 'All';

  static const _pMaroon = Color(0xFF6B0F1A);
  static const _pDeep = Color(0xFF3A0A10);
  static const _pGold = Color(0xFFC9A24A);
  static const _pGoldLight = Color(0xFFF3E3B5);
  static const _pInk = Color(0xFF2B1D1F);
  static const _pSlate = Color(0xFF7D6E6A);

  static const _statusOrder = ['All', 'Available', 'Booked', 'Sold', 'Under Review'];

  Color _pStatusColor(String s) {
    switch (s) {
      case 'Available':
        return const Color(0xFF2F7D52);
      case 'Booked':
        return const Color(0xFFB7832F);
      case 'Sold':
        return const Color(0xFFB4232C);
      case 'Under Review':
        return const Color(0xFF3F5E78);
      default:
        return _pMaroon;
    }
  }

  IconData _pTypeIcon(String type) {
    if (type.toLowerCase().contains('commercial')) return Icons.storefront_rounded;
    if (type.toLowerCase().contains('villa')) return Icons.villa_rounded;
    return Icons.home_work_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.toLowerCase();
    final filtered = _properties.where((p) {
      final matchesQuery = p.name.toLowerCase().contains(query) ||
          p.plotNumber.toLowerCase().contains(query) ||
          p.type.toLowerCase().contains(query) ||
          p.size.toLowerCase().contains(query) ||
          p.status.toLowerCase().contains(query) ||
          p.price.toLowerCase().contains(query);
      final matchesStatus = _statusFilter == 'All' || p.status == _statusFilter;
      return matchesQuery && matchesStatus;
    }).toList();

    int countOf(String s) => s == 'All' ? _properties.length : _properties.where((p) => p.status == s).length;

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const OfferCarouselSlider(category: 'properties'),
        const SizedBox(height: 16),

        // ── Premium summary card ──
        Container(
          padding: const EdgeInsets.fromLTRB(18, 18, 14, 16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_pMaroon, _pDeep], begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [BoxShadow(color: _pMaroon.withValues(alpha: 0.28), blurRadius: 20, offset: const Offset(0, 10))],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned(
              right: -60,
              top: -70,
              child: Container(
                width: 170,
                height: 170,
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _pGold.withValues(alpha: 0.16), width: 1.2)),
              ),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [_pGoldLight, _pGold]),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.location_city_rounded, color: _pDeep, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Property Directory',
                        style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 2),
                    Text('${_properties.length} plots registered',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 11.5, fontWeight: FontWeight.w500)),
                  ]),
                ),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: _showAddPropertyDialog,
                    child: Ink(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [_pGoldLight, _pGold]),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [BoxShadow(color: _pGold.withValues(alpha: 0.35), blurRadius: 10)],
                      ),
                      child: const Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.add_rounded, size: 17, color: _pDeep),
                        SizedBox(width: 3),
                        Text('Add', style: TextStyle(color: _pDeep, fontSize: 12.5, fontWeight: FontWeight.w900)),
                      ]),
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 16),
              Row(children: [
                for (final s in const ['Available', 'Booked', 'Sold']) ...[
                  if (s != 'Available') const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                      ),
                      child: Row(children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(color: _pStatusColor(s), shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('${countOf(s)}',
                                style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
                            Text(s,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 10.5, fontWeight: FontWeight.w600)),
                          ]),
                        ),
                      ]),
                    ),
                  ),
                ],
              ]),
            ]),
          ]),
        ),
        const SizedBox(height: 14),

        // ── Search ──
        TextField(
          controller: _searchController,
          onChanged: (_) => setState(() {}),
          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: _pInk),
          decoration: InputDecoration(
            hintText: 'Search plot, colony, type, price...',
            hintStyle: const TextStyle(color: _pSlate, fontWeight: FontWeight.w500, fontSize: 13.5),
            prefixIcon: const Icon(Icons.search_rounded, color: _pMaroon),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18, color: _pSlate),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {});
                    },
                  )
                : null,
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(vertical: 15),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: _pGold.withValues(alpha: 0.35)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: _pMaroon, width: 1.5),
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
        const SizedBox(height: 12),

        // ── Status filter chips ──
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _statusOrder.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final s = _statusOrder[i];
              final selected = _statusFilter == s;
              final c = _pStatusColor(s);
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _statusFilter = s);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    gradient: selected ? const LinearGradient(colors: [_pMaroon, _pDeep]) : null,
                    color: selected ? null : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: selected ? _pMaroon : _pGold.withValues(alpha: 0.3)),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (s != 'All') ...[
                      Container(width: 7, height: 7, decoration: BoxDecoration(color: selected ? _pGoldLight : c, shape: BoxShape.circle)),
                      const SizedBox(width: 6),
                    ],
                    Text(s,
                        style: TextStyle(color: selected ? Colors.white : _pInk, fontSize: 12.5, fontWeight: FontWeight.w800)),
                    const SizedBox(width: 6),
                    Text('${countOf(s)}',
                        style: TextStyle(color: selected ? _pGoldLight : _pMaroon, fontSize: 11.5, fontWeight: FontWeight.w900)),
                  ]),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),

        // ── Property cards ──
        if (filtered.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: _pGold.withValues(alpha: 0.3)),
            ),
            child: Column(children: [
              Container(
                width: 66,
                height: 66,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: [_pGold.withValues(alpha: 0.28), _pGold.withValues(alpha: 0.08)]),
                ),
                child: const Icon(Icons.search_off_rounded, size: 30, color: _pMaroon),
              ),
              const SizedBox(height: 12),
              const Text('No properties found', style: TextStyle(color: _pInk, fontWeight: FontWeight.w900, fontSize: 15)),
              const SizedBox(height: 4),
              const Text('Try another search or status.', style: TextStyle(color: _pSlate, fontSize: 12.5)),
            ]),
          )
        else
          ...filtered.map(_premiumPropertyCard),
      ],
    );
  }

  Widget _premiumPropertyCard(PropertyItem property) {
    final sc = _pStatusColor(property.status);
    final hasImage = property.totalPhotoCount > 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _pGold.withValues(alpha: 0.28)),
        boxShadow: [BoxShadow(color: _pMaroon.withValues(alpha: 0.06), blurRadius: 16, offset: const Offset(0, 7))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => _showPropertyDetailsModal(property),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                GestureDetector(
                  onTap: () => _handlePickImage(property),
                  child: Stack(children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        width: 86,
                        height: 86,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(colors: [Color(0xFFFFFCF7), Color(0xFFF6E7C8)]),
                        ),
                        child: property.imageBytesList.isNotEmpty
                            ? Image.memory(property.imageBytesList.last, fit: BoxFit.cover)
                            : property.imageUrls.isNotEmpty
                                ? Image.network(
                                    property.imageUrls.last,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Icon(_pTypeIcon(property.type), size: 34, color: _pMaroon),
                                  )
                                : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                    Icon(_pTypeIcon(property.type), size: 32, color: _pMaroon),
                                    const SizedBox(height: 4),
                                    const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                                      Icon(Icons.add_a_photo_outlined, size: 11, color: _pSlate),
                                      SizedBox(width: 3),
                                      Text('Add photo', style: TextStyle(fontSize: 9, color: _pSlate, fontWeight: FontWeight.w700)),
                                    ]),
                                  ]),
                      ),
                    ),
                    if (hasImage)
                      Positioned(
                        left: 5,
                        top: 5,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.photo_library_rounded, size: 10, color: Colors.white),
                            const SizedBox(width: 3),
                            Text('${property.totalPhotoCount}',
                                style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w800)),
                          ]),
                        ),
                      ),
                  ]),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(
                        child: Text(property.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: _pInk, height: 1.2)),
                      ),
                      PopupMenuButton<String>(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 170),
                        icon: const Icon(Icons.more_vert_rounded, size: 19, color: _pSlate),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        onSelected: (value) {
                          if (value == 'add_image') {
                            _handlePickImage(property);
                          } else if (value == 'details') {
                            _showPropertyDetailsModal(property);
                          } else if (value == 'edit') {
                            _showEditPropertyDialog(property);
                          } else if (value == 'delete') {
                            _showDeleteConfirmation(property);
                          }
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(value: 'add_image', child: Row(children: [Icon(Icons.add_a_photo_outlined, size: 16, color: _pMaroon), SizedBox(width: 8), Text('Add Image')])),
                          PopupMenuItem(value: 'details', child: Row(children: [Icon(Icons.visibility_outlined, size: 16, color: _pMaroon), SizedBox(width: 8), Text('View Details')])),
                          PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit_outlined, size: 16, color: _pMaroon), SizedBox(width: 8), Text('Edit Property')])),
                          PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete_outline_rounded, size: 16, color: Color(0xFFB4232C)), SizedBox(width: 8), Text('Delete', style: TextStyle(color: Color(0xFFB4232C)))])),
                        ],
                      ),
                    ]),
                    const SizedBox(height: 2),
                    Wrap(spacing: 6, runSpacing: 6, children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(color: _pMaroon.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(8)),
                        child: Text(property.plotNumber,
                            style: const TextStyle(fontSize: 11, color: _pMaroon, fontWeight: FontWeight.w900)),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(color: sc.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(8)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Container(width: 6, height: 6, decoration: BoxDecoration(color: sc, shape: BoxShape.circle)),
                          const SizedBox(width: 4),
                          Text(property.status, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: sc)),
                        ]),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    Row(children: [
                      Icon(_pTypeIcon(property.type), size: 13, color: _pSlate),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(property.type,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11.5, color: _pSlate, fontWeight: FontWeight.w600)),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.straighten_rounded, size: 13, color: _pSlate),
                      const SizedBox(width: 4),
                      Text(property.size, style: const TextStyle(fontSize: 11.5, color: _pSlate, fontWeight: FontWeight.w600)),
                    ]),
                  ]),
                ),
              ]),
              const SizedBox(height: 12),
              Container(height: 1, color: const Color(0xFFECE3D8)),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Price', style: TextStyle(fontSize: 10.5, color: _pSlate, fontWeight: FontWeight.w700)),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(property.price,
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: _pMaroon)),
                    ),
                  ]),
                ),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () {
                      Clipboard.setData(const ClipboardData(text: '9876543210'));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Contact sales for ${property.name} (${property.plotNumber})'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    child: Ink(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF2F7D52).withValues(alpha: 0.10),
                        border: Border.all(color: const Color(0xFF2F7D52).withValues(alpha: 0.25)),
                      ),
                      child: const Icon(Icons.call_rounded, size: 18, color: Color(0xFF2F7D52)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 9, 8, 9),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [_pMaroon, _pDeep]),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('View Details', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                    SizedBox(width: 2),
                    Icon(Icons.chevron_right_rounded, color: _pGoldLight, size: 17),
                  ]),
                ),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}
