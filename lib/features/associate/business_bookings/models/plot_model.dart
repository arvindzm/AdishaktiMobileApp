class PlotModel {
  final String plotId;
  final String plotNo;
  final String siteName;
  final String sector;
  final String block;
  final String areaSqFt;
  final String ratePerSqFt;
  final String totalAmount;
  final String facing;
  final String status;
  final String customerName;
  final String customerMobile;
  final String bookingDate;

  const PlotModel({
    required this.plotId,
    required this.plotNo,
    required this.siteName,
    required this.sector,
    required this.block,
    required this.areaSqFt,
    required this.ratePerSqFt,
    required this.totalAmount,
    required this.facing,
    required this.status,
    this.customerName = '',
    this.customerMobile = '',
    this.bookingDate = '',
  });

  static List<PlotModel> get samplePlots {
    final sites = ['Royal Palm City', 'Green Paradise Estate', 'Sunrise Enclave'];
    final sectors = ['Sector A', 'Sector B', 'Sector C'];
    final blocks = ['Block 1', 'Block 2', 'Block 3'];

    final list = <PlotModel>[];

    int counter = 1;
    for (int s = 0; s < sites.length; s++) {
      for (int sec = 0; sec < sectors.length; sec++) {
        for (int b = 0; b < blocks.length; b++) {
          for (int p = 1; p <= 3; p++) {
            final statusIndex = counter % 5;
            String status = 'Available';
            String cust = '';
            String mob = '';
            String date = '';

            if (statusIndex == 0) {
              status = 'Booked';
              cust = 'Mahesh Kumar';
              mob = '+91 9876543210';
              date = '12 Jan 2025';
            } else if (statusIndex == 1) {
              status = 'On Hold';
              cust = 'Priya Sen';
              mob = '+91 9812345678';
              date = '20 Jan 2025';
            } else if (statusIndex == 2) {
              status = 'Registered';
              cust = 'Anita Gupta';
              mob = '+91 9711223344';
              date = '05 Feb 2025';
            } else if (statusIndex == 3) {
              status = 'Cancelled';
              cust = 'Rohan Verma';
              mob = '+91 9655443322';
              date = '10 Feb 2025';
            }

            list.add(
              PlotModel(
                plotId: 'P-${counter.toString().padLeft(3, '0')}',
                plotNo: 'Plot #$counter',
                siteName: sites[s],
                sector: sectors[sec],
                block: blocks[b],
                areaSqFt: '${1000 + (counter % 5) * 250} Sq.Ft.',
                ratePerSqFt: '₹ ${1200 + (counter % 3) * 150}',
                totalAmount: '₹ ${(15 + (counter % 4) * 3).toStringAsFixed(2)},00,000',
                facing: counter % 2 == 0 ? 'East Facing (Corner)' : 'North-East Facing',
                status: status,
                customerName: cust,
                customerMobile: mob,
                bookingDate: date,
              ),
            );
            counter++;
          }
        }
      }
    }
    return list;
  }
}
