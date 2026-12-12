import 'package:material_ui/material_ui.dart';

import '../../admin_reports_models/reports_model.dart';
import 'payout_report_screen.dart' show ReportShell;

/// 9. Self & Team Business Report
class SelfTeamBusinessReportScreen extends StatelessWidget {
  const SelfTeamBusinessReportScreen({super.key});

  @override
  Widget build(BuildContext context) => ReportShell(definition: ReportRegistry.selfTeam);
}
