import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_theme.dart';
import 'offer_carousel_slider.dart';

/// Data model representing a client in the Customer & Client Directory.
class ClientItem {
  final String id;
  String name;
  String phone;
  String email;
  String plot;
  String status; // 'Active', 'Booked', 'Lead', 'Inactive'

  ClientItem({
    required this.id,
    required this.name,
    required this.phone,
    required this.email,
    required this.plot,
    required this.status,
  });
}

/// A comprehensive, responsive widget for the Customer & Client Directory.
class ClientDirectoryWidget extends StatefulWidget {
  const ClientDirectoryWidget({
    super.key,
    this.embeddedInTab = false,
  });

  final bool embeddedInTab;

  @override
  State<ClientDirectoryWidget> createState() => _ClientDirectoryWidgetState();
}

class _ClientDirectoryWidgetState extends State<ClientDirectoryWidget> {
  final TextEditingController _searchController = TextEditingController();

  final List<ClientItem> _clients = [
    ClientItem(
      id: 'C101',
      name: 'Rajesh Kumar',
      phone: '9876543210',
      email: 'rajesh@example.com',
      plot: 'Plot #102',
      status: 'Active',
    ),
    ClientItem(
      id: 'C102',
      name: 'Sunita Verma',
      phone: '9123456789',
      email: 'sunita@example.com',
      plot: 'Plot #204',
      status: 'Booked',
    ),
    ClientItem(
      id: 'C103',
      name: 'Anil Sharma',
      phone: '9811223344',
      email: 'anil@example.com',
      plot: 'Plot #305',
      status: 'Active',
    ),
    ClientItem(
      id: 'C104',
      name: 'Priya Patel',
      phone: '9765432109',
      email: 'priya@example.com',
      plot: 'Plot #408',
      status: 'Lead',
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // --- Add Client Modal ---
  void _showAddClientDialog() {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final plotCtrl = TextEditingController();
    String selectedStatus = 'Active';

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Row(
                children: [
                  Icon(Icons.person_add_alt_1_rounded, color: AppColors.maroon),
                  SizedBox(width: 10),
                  Text('Add New Client', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Full Name *',
                        hintText: 'e.g. Rajesh Kumar',
                        prefixIcon: Icon(Icons.person_outlined, color: AppColors.maroon),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Mobile Number *',
                        hintText: 'e.g. 9876543210',
                        prefixIcon: Icon(Icons.phone_outlined, color: AppColors.maroon),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email Address',
                        hintText: 'e.g. client@example.com',
                        prefixIcon: Icon(Icons.email_outlined, color: AppColors.maroon),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: plotCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Booking / Plot Number *',
                        hintText: 'e.g. Plot #102',
                        prefixIcon: Icon(Icons.home_work_outlined, color: AppColors.maroon),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedStatus,
                      decoration: const InputDecoration(
                        labelText: 'Client Status',
                        prefixIcon: Icon(Icons.label_outline_rounded, color: AppColors.maroon),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'Active', child: Text('Active')),
                        DropdownMenuItem(value: 'Booked', child: Text('Booked')),
                        DropdownMenuItem(value: 'Lead', child: Text('Lead')),
                        DropdownMenuItem(value: 'Inactive', child: Text('Inactive')),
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
                    final phone = phoneCtrl.text.trim();
                    final email = emailCtrl.text.trim();
                    final plot = plotCtrl.text.trim();

                    if (name.isEmpty) {
                      _showErrorSnackBar('Please enter client name.');
                      return;
                    }

                    final cleanPhone = phone.replaceAll(RegExp(r'\D'), '');
                    if (cleanPhone.length < 10) {
                      _showErrorSnackBar('Please enter a valid 10-digit mobile number.');
                      return;
                    }

                    if (plot.isEmpty) {
                      _showErrorSnackBar('Please enter plot/booking number.');
                      return;
                    }

                    setState(() {
                      _clients.insert(
                        0,
                        ClientItem(
                          id: 'C${DateTime.now().millisecondsSinceEpoch}',
                          name: name,
                          phone: cleanPhone,
                          email: email.isNotEmpty ? email : '$name@example.com'.toLowerCase().replaceAll(' ', ''),
                          plot: plot.contains('Plot') ? plot : 'Plot #$plot',
                          status: selectedStatus,
                        ),
                      );
                    });

                    Navigator.pop(dialogContext);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Client "$name" added successfully!'),
                        backgroundColor: AppColors.maroon,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  child: const Text('Save Client'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // --- Edit Client Modal ---
  void _showEditClientDialog(ClientItem client) {
    final nameCtrl = TextEditingController(text: client.name);
    final phoneCtrl = TextEditingController(text: client.phone);
    final emailCtrl = TextEditingController(text: client.email);
    final plotCtrl = TextEditingController(text: client.plot);
    String selectedStatus = client.status;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Row(
                children: [
                  const Icon(Icons.edit_note_rounded, color: AppColors.maroon, size: 24),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Edit Client - ${client.name}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Client Name *',
                        prefixIcon: Icon(Icons.person_outlined, color: AppColors.maroon),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Mobile Number *',
                        prefixIcon: Icon(Icons.phone_outlined, color: AppColors.maroon),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email Address',
                        prefixIcon: Icon(Icons.email_outlined, color: AppColors.maroon),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: plotCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Booking / Plot Number *',
                        prefixIcon: Icon(Icons.home_work_outlined, color: AppColors.maroon),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedStatus,
                      decoration: const InputDecoration(
                        labelText: 'Client Status',
                        prefixIcon: Icon(Icons.label_outline_rounded, color: AppColors.maroon),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'Active', child: Text('Active')),
                        DropdownMenuItem(value: 'Booked', child: Text('Booked')),
                        DropdownMenuItem(value: 'Lead', child: Text('Lead')),
                        DropdownMenuItem(value: 'Inactive', child: Text('Inactive')),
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
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.maroon,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    final name = nameCtrl.text.trim();
                    final phone = phoneCtrl.text.trim();
                    final email = emailCtrl.text.trim();
                    final plot = plotCtrl.text.trim();

                    // Validation Rules
                    if (name.isEmpty) {
                      _showErrorSnackBar('Client name cannot be empty.');
                      return;
                    }

                    final cleanPhone = phone.replaceAll(RegExp(r'\D'), '');
                    if (cleanPhone.length < 10) {
                      _showErrorSnackBar('Please enter a valid 10-digit mobile number.');
                      return;
                    }

                    if (plot.isEmpty) {
                      _showErrorSnackBar('Booking/plot number cannot be empty.');
                      return;
                    }

                    // Save Changes to State
                    setState(() {
                      client.name = name;
                      client.phone = cleanPhone;
                      client.email = email;
                      client.plot = plot;
                      client.status = selectedStatus;
                    });

                    Navigator.pop(dialogContext);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Client details updated for "$name"!'),
                        backgroundColor: AppColors.maroon,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  icon: const Icon(Icons.check_circle_rounded, size: 18),
                  label: const Text('Save Changes', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // --- Delete Client Confirmation ---
  void _showDeleteClientDialog(ClientItem client) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Color(0xFFB4232C)),
              SizedBox(width: 10),
              Text('Delete Client'),
            ],
          ),
          content: Text('Are you sure you want to delete client "${client.name}" (${client.plot})?'),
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
                  _clients.removeWhere((c) => c.id == client.id);
                });
                Navigator.pop(dialogContext);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Deleted client "${client.name}".'),
                    backgroundColor: const Color(0xFF9B1D25),
                    behavior: SnackBarBehavior.floating,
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

  // --- Customer Contact Dialog ---
  void _showContactDialog(ClientItem client) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const CircleAvatar(
                backgroundColor: AppColors.cream,
                child: Icon(Icons.phone_outlined, color: AppColors.maroon),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Call ${client.name}',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Mobile: +91 ${client.phone}',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.text),
              ),
              if (client.email.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  'Email: ${client.email}',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
              const SizedBox(height: 6),
              Text(
                'Booking: ${client.plot} • Status: ${client.status}',
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: client.phone));
                Navigator.pop(dialogContext);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Mobile number copied to clipboard!'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              child: const Text('Copy Number'),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.maroon,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                Navigator.pop(dialogContext);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Dialing +91 ${client.phone}...'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              icon: const Icon(Icons.call, size: 16),
              label: const Text('Call Client'),
            ),
          ],
        );
      },
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFFB4232C),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Color _getStatusBgColor(String status) {
    switch (status.toLowerCase()) {
      case 'active':
        return const Color(0xFFE6F2EA);
      case 'booked':
        return const Color(0xFFFBF3E4);
      case 'lead':
        return const Color(0xFFE6ECF2);
      default:
        return const Color(0xFFF6F0E8);
    }
  }

  Color _getStatusTextColor(String status) {
    switch (status.toLowerCase()) {
      case 'active':
        return const Color(0xFF2F7D52);
      case 'booked':
        return const Color(0xFFB7832F);
      case 'lead':
        return const Color(0xFF3F5E78);
      default:
        return const Color(0xFF5E4E4A);
    }
  }

  String _getInitials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    } else if (parts.isNotEmpty && parts[0].isNotEmpty) {
      return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
    }
    return 'CL';
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.toLowerCase();
    final filtered = _clients.where((item) =>
      item.name.toLowerCase().contains(query) ||
      item.phone.contains(query) ||
      item.email.toLowerCase().contains(query) ||
      item.plot.toLowerCase().contains(query) ||
      item.status.toLowerCase().contains(query)
    ).toList();

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        // Title & Add Client Header Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text(
                'Customer & Client Directory',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  color: AppColors.text,
                  letterSpacing: -0.3,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.maroon,
                foregroundColor: Colors.white,
                elevation: 2,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _showAddClientDialog,
              icon: const Icon(Icons.person_add_rounded, size: 18),
              label: const Text(
                'Add Client',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Auto-Sliding Offers Banner for Clients
        const OfferCarouselSlider(category: 'clients'),
        const SizedBox(height: 16),

        // Search Input Field
        TextField(
          controller: _searchController,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Search customers by name, mobile or plot...',
            prefixIcon: const Icon(Icons.search_rounded, color: AppColors.maroon),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, size: 18),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {});
                    },
                  )
                : null,
            filled: true,
            fillColor: const Color(0xFFFAF6F0),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFECE3D8)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFECE3D8)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.maroon, width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 18),

        // Clients List
        if (filtered.isEmpty)
          Container(
            padding: const EdgeInsets.all(32),
            alignment: Alignment.center,
            child: const Column(
              children: [
                Icon(Icons.person_search_rounded, size: 48, color: AppColors.muted),
                SizedBox(height: 8),
                Text(
                  'No client records match your search.',
                  style: TextStyle(color: AppColors.muted, fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: filtered.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final client = filtered[index];
              final statusBg = _getStatusBgColor(client.status);
              final statusTextColor = _getStatusTextColor(client.status);

              return Card(
                elevation: 1,
                shadowColor: Colors.black.withValues(alpha: 0.06),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: const BorderSide(color: Color(0xFFECE3D8), width: 1),
                ),
                color: Colors.white,
                child: InkWell(
                  onTap: () => _showContactDialog(client),
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Left Customer Avatar
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: AppColors.cream,
                          child: Text(
                            _getInitials(client.name),
                            style: const TextStyle(
                              color: AppColors.maroon,
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),

                        // Middle Customer Details Column
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      client.name,
                                      style: const TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF2B1D1F),
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  // Status Badge
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                                    decoration: BoxDecoration(
                                      color: statusBg,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      client.status,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: statusTextColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Mobile: +91 ${client.phone}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: Color(0xFF7D6E6A),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Booking: ${client.plot}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.maroon,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),

                        // Right Actions (Call + Three-Dot Popup Menu)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Quick Call Button
                            InkWell(
                              onTap: () => _showContactDialog(client),
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                padding: const EdgeInsets.all(7),
                                decoration: const BoxDecoration(
                                  color: Color(0xFFF6F0E8),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.phone_outlined,
                                  size: 16,
                                  color: AppColors.maroon,
                                ),
                              ),
                            ),
                            const SizedBox(width: 2),

                            // Three-Dot Menu with EDIT Client Functionality
                            PopupMenuButton<String>(
                              padding: EdgeInsets.zero,
                              icon: const Icon(
                                Icons.more_vert_rounded,
                                size: 18,
                                color: Color(0xFF7D6E6A),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              onSelected: (value) {
                                if (value == 'edit') {
                                  _showEditClientDialog(client);
                                } else if (value == 'call') {
                                  _showContactDialog(client);
                                } else if (value == 'delete') {
                                  _showDeleteClientDialog(client);
                                }
                              },
                              itemBuilder: (context) => [
                                const PopupMenuItem(
                                  value: 'edit',
                                  child: Row(
                                    children: [
                                      Icon(Icons.edit_note_rounded, size: 18, color: AppColors.maroon),
                                      SizedBox(width: 8),
                                      Text('Edit Client', style: TextStyle(fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                ),
                                const PopupMenuItem(
                                  value: 'call',
                                  child: Row(
                                    children: [
                                      Icon(Icons.phone_outlined, size: 18, color: AppColors.maroon),
                                      SizedBox(width: 8),
                                      Text('Call Client'),
                                    ],
                                  ),
                                ),
                                const PopupMenuItem(
                                  value: 'delete',
                                  child: Row(
                                    children: [
                                      Icon(Icons.delete_outline_rounded, size: 18, color: Color(0xFFB4232C)),
                                      SizedBox(width: 8),
                                      Text('Delete Client', style: TextStyle(color: Color(0xFFB4232C))),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}
