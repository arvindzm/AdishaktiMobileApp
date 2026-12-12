import 'package:material_ui/material_ui.dart';

import '../../admin_reports_models/reports_model.dart';
import 'payout_report_screen.dart' show ReportShell;

/// 10. Project-wise Plot Count & Area Details
class PlotCountReportScreen extends StatelessWidget {
  const PlotCountReportScreen({super.key});

  @override
  Widget build(BuildContext context) => ReportShell(definition: ReportRegistry.plotCount);
}
