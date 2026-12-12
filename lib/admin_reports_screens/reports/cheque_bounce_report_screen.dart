import 'package:material_ui/material_ui.dart';

import '../../admin_reports_models/reports_model.dart';
import 'payout_report_screen.dart' show ReportShell;

/// 7. Bounced Cheque Records
class ChequeBounceReportScreen extends StatelessWidget {
  const ChequeBounceReportScreen({super.key});

  @override
  Widget build(BuildContext context) => ReportShell(definition: ReportRegistry.chequeBounce);
}
