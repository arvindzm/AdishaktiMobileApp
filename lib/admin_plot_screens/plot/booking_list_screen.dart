import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/theme/app_theme.dart';
import '../../../features/admin/common/widgets/admin_drawer.dart';

class BookingListScreen extends StatefulWidget {
  const BookingListScreen({super.key});

  @override
  State<BookingListScreen> createState() => _BookingListScreenState();
}

class _BookingListScreenState extends State<BookingListScreen> {
  final int _currentNavIndex = 1;

  final _searchController = TextEditingController();

  final List<Map<String, String>> _bookings = [
    {
      'bookingId': 'BK-1001',
      'customerName': 'Albert Yoga',
      'propertyName': 'Green Valley - Plot 102',
      'bookingDate': '12/02/2025',
      'amount': '₹ 50,000',
      'status': 'Confirmed',
    },
    {
      'bookingId': 'BK-1002',
      'customerName': 'Dicky Carlo',
      'propertyName': 'Sunrise Residency - Flat A-204',
      'bookingDate': '14/02/2025',
      'amount': '₹ 1,20,000',
      'status': 'Pending',
    },
    {
      'bookingId': 'BK-1003',
      'customerName': 'Neha Sharma',
      'propertyName': 'Royal Palms - Villa 12',
      'bookingDate': '15/02/2025',
      'amount': '₹ 75,000',
      'status': 'Confirmed',
    },
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = _bookings.where((b) {
      if (query.isEmpty) return true;
      return b['customerName']!.toLowerCase().contains(query) ||
          b['bookingId']!.toLowerCase().contains(query) ||
          b['propertyName']!.toLowerCase().contains(query);
    }).toList();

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
                'Booking Directory',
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
            const Text(
              'Booking Directory',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text),
            ),
            const SizedBox(height: 4),
            const Text(
              'View and manage property plot booking records',
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Search Bookings...',
                prefixIcon: const Icon(Icons.search, color: AppColors.maroon),
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
              ),
            ),
            const SizedBox(height: 16),
            if (filtered.isEmpty)
              Container(
                padding: const EdgeInsets.all(32),
                alignment: Alignment.center,
                child: const Text('No booking records found.', style: TextStyle(color: AppColors.muted)),
              )
            else
              ...filtered.map((b) => Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: AppColors.cream,
                        child: Icon(Icons.bookmark_outline, color: AppColors.maroon),
                      ),
                      title: Text(b['customerName']!, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('${b['propertyName']} • ${b['bookingDate']}'),
                      trailing: Text(b['amount']!, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon)),
                    ),
                  )),
          ],
        ),
      ),
      bottomNavigationBar: _buildCustomBottomNavBar(context),
    );
  }

  Widget _buildCustomBottomNavBar(BuildContext context) {
    return AdminBottomNavBar(currentIndex: _currentNavIndex);
  }
}
