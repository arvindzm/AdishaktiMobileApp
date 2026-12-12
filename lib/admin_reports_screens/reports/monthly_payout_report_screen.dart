import 'package:material_ui/material_ui.dart';

import '../../admin_reports_models/reports_model.dart';
import 'payout_report_screen.dart' show ReportShell;

/// 3. Monthly Payout Report
class MonthlyPayoutReportScreen extends StatelessWidget {
  const MonthlyPayoutReportScreen({super.key});

  @override
  Widget build(BuildContext context) => ReportShell(definition: ReportRegistry.monthlyPayout);
}
