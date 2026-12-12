import 'package:material_ui/material_ui.dart';

import '../../admin_reports_models/reports_model.dart';
import 'payout_report_screen.dart' show ReportShell;

/// 2. Direct Payout Report
class DirectPayoutReportScreen extends StatelessWidget {
  const DirectPayoutReportScreen({super.key});

  @override
  Widget build(BuildContext context) => ReportShell(definition: ReportRegistry.directPayout);
}
