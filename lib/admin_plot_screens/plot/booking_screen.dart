import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../admin_plot_models/booking_model.dart';
import '../../admin_plot_services/booking_service.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_theme.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final int _currentNavIndex = 1;
  final _formKey = GlobalKey<FormState>();

  // Customer & Associate
  final _customerIdCtrl = TextEditingController(text: 'CUST-1001');
  final _customerNameCtrl = TextEditingController(text: 'Rajesh Kumar');
  final _associateIdCtrl = TextEditingController(text: 'AS-10201');
  final _associateNameCtrl = TextEditingController(text: 'Albert Yoga');

  // Site & Plot Selection
  String _selectedSite = 'Green Valley Enclave';
  String _selectedSector = 'Sector A';
  final String _selectedBlock = 'Block 1';
  final _plotNumberCtrl = TextEditingController(text: 'Plot #102');
  final _actualPlotAmountCtrl = TextEditingController(text: '₹ 15,00,000');
  final _actualRateCtrl = TextEditingController(text: '1250');
  final _plotSizeCtrl = TextEditingController(text: '30 x 40 (1200 Sq.ft.)');

  // Pricing & Charges
  final _discountCtrl = TextEditingController(text: '25000');
  final _plcChargeCtrl = TextEditingController(text: '50000');
  final _bookingAmountCtrl = TextEditingController(text: '500000');

  // Payment Details
  final DateTime _bookingDate = DateTime.now();
  final String _selectedPaymentMode = 'RTGS/NEFT';
  final String _selectedPaymentPlan = 'EMI Plan';
  final int _numberOfEmis = 12;
  bool _sendSmsNotification = true;

  bool _isSaving = false;

  @override
  void dispose() {
    _customerIdCtrl.dispose();
    _customerNameCtrl.dispose();
    _associateIdCtrl.dispose();
    _associateNameCtrl.dispose();
    _plotNumberCtrl.dispose();
    _actualPlotAmountCtrl.dispose();
    _actualRateCtrl.dispose();
    _plotSizeCtrl.dispose();
    _discountCtrl.dispose();
    _plcChargeCtrl.dispose();
    _bookingAmountCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitBooking() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final booking = PlotBookingRecord(
      id: 'BK-${DateTime.now().millisecondsSinceEpoch}',
      bookingNumber: 'BK-2025-${100 + DateTime.now().second}',
      customerId: _customerIdCtrl.text.trim(),
      customerName: _customerNameCtrl.text.trim(),
      associateId: _associateIdCtrl.text.trim(),
      associateName: _associateNameCtrl.text.trim(),
      siteName: _selectedSite,
      sectorName: _selectedSector,
      blockName: _selectedBlock,
      plotNumber: _plotNumberCtrl.text.trim(),
      plotRate: double.tryParse(_actualRateCtrl.text.trim()) ?? 1250,
      plotArea: 1200,
      netPlotAmount: 1575000,
      discountAmount: double.tryParse(_discountCtrl.text.trim()) ?? 25000,
      bookingAmount: double.tryParse(_bookingAmountCtrl.text.trim()) ?? 500000,
      bookingDate: '${_bookingDate.day}/${_bookingDate.month}/${_bookingDate.year}',
      paymentMode: _selectedPaymentMode,
      paymentPlan: _selectedPaymentPlan,
      numberOfEmis: _numberOfEmis,
      status: 'Active',
    );

    final success = await BookingService.createBooking(booking);
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Plot "${booking.plotNumber}" booked successfully! Booking #: ${booking.bookingNumber}'), backgroundColor: AppColors.maroon, behavior: SnackBarBehavior.floating),
      );
      context.go('/admin/plot/booking-list');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AdminDrawer(),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        leading: Builder(builder: (ctx) => IconButton(icon: const Icon(Icons.menu_rounded, color: AppColors.text, size: 28), onPressed: () => Scaffold.of(ctx).openDrawer())),
        title: Row(
          children: [
            Image.asset(AppAssets.logo, height: 40, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.home_work_rounded, color: AppColors.maroon, size: 28)),
            const SizedBox(width: 8),
            const Flexible(
              child: Text(
                'Plot Booking',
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
        actions: [IconButton(icon: const Icon(Icons.notifications_none_rounded, color: AppColors.text, size: 26), onPressed: () => context.go('/notifications')), const SizedBox(width: 8)],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              const Text('Plot Booking Entry', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text)),
              const SizedBox(height: 4),
              const Text('Select customer, associate, site, plot details, PLC charges, and booking payment plan', style: TextStyle(fontSize: 12, color: AppColors.muted)),
              const SizedBox(height: 16),

              // Customer & Associate Info Card
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFE2E8F0))),
                child: Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: const BoxDecoration(color: AppColors.maroon, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                      child: const Row(children: [Icon(Icons.person, color: Colors.white, size: 20), SizedBox(width: 8), Text('Customer & Associate Information', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))]),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(child: TextFormField(controller: _customerIdCtrl, decoration: const InputDecoration(labelText: 'Customer ID *', prefixIcon: Icon(Icons.badge_outlined, color: AppColors.maroon)))),
                              const SizedBox(width: 10),
                              Expanded(child: TextFormField(controller: _customerNameCtrl, decoration: const InputDecoration(labelText: 'Customer Name *', prefixIcon: Icon(Icons.person, color: AppColors.maroon)))),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(child: TextFormField(controller: _associateIdCtrl, decoration: const InputDecoration(labelText: 'Associate ID *', prefixIcon: Icon(Icons.person_pin_outlined, color: AppColors.maroon)))),
                              const SizedBox(width: 10),
                              Expanded(child: TextFormField(controller: _associateNameCtrl, decoration: const InputDecoration(labelText: 'Associate Name *', prefixIcon: Icon(Icons.work_outline, color: AppColors.maroon)))),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Site & Plot Selection Card
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFE2E8F0))),
                child: Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: const BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                      child: const Row(children: [Icon(Icons.location_city_outlined, color: Colors.white, size: 20), SizedBox(width: 8), Text('Site & Plot Selection', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))]),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: _selectedSite,
                                  decoration: const InputDecoration(labelText: 'Site / Project *', prefixIcon: Icon(Icons.domain, color: AppColors.maroon)),
                                  items: ['Green Valley Enclave', 'Sunrise City Colony', 'Adi Shakti Residency'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                                  onChanged: (val) {
                                    if (val != null) setState(() => _selectedSite = val);
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: _selectedSector,
                                  decoration: const InputDecoration(labelText: 'Sector *', prefixIcon: Icon(Icons.map_outlined, color: AppColors.maroon)),
                                  items: ['Sector A', 'Sector B', 'Phase 1', 'Phase 2'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                                  onChanged: (val) {
                                    if (val != null) setState(() => _selectedSector = val);
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(child: TextFormField(controller: _plotNumberCtrl, decoration: const InputDecoration(labelText: 'Plot Number *', prefixIcon: Icon(Icons.numbers, color: AppColors.maroon)))),
                              const SizedBox(width: 10),
                              Expanded(child: TextFormField(controller: _plotSizeCtrl, readOnly: true, decoration: const InputDecoration(labelText: 'Plot Dimension / Size', prefixIcon: Icon(Icons.aspect_ratio, color: AppColors.maroon)))),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Pricing & Payment
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFE2E8F0))),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Pricing & Payment Plan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.maroon)),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(child: TextFormField(controller: _bookingAmountCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Booking Pay Amount (₹) *', prefixIcon: Icon(Icons.payments_outlined, color: AppColors.maroon)))),
                          const SizedBox(width: 10),
                          Expanded(child: TextFormField(controller: _discountCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Discount (₹)', prefixIcon: Icon(Icons.discount_outlined, color: AppColors.maroon)))),
                        ],
                      ),
                      const SizedBox(height: 12),
                      CheckboxListTile(
                        title: const Text('Send SMS notification to customer', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                        value: _sendSmsNotification,
                        activeColor: AppColors.maroon,
                        onChanged: (val) => setState(() => _sendSmsNotification = val ?? true),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.maroon, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                        onPressed: _isSaving ? null : _submitBooking,
                        icon: _isSaving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.check_circle_rounded, size: 20),
                        label: Text(_isSaving ? 'Processing...' : 'Book Plot Now', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      ),
                    ],
                  ),
                ),
              ),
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
