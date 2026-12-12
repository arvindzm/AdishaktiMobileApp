import 'package:material_ui/material_ui.dart';

import '../../admin_reports_models/reports_model.dart';
import 'payout_report_screen.dart' show ReportShell;

/// 4. Club Income Statement
class ClubIncomeScreen extends StatelessWidget {
  const ClubIncomeScreen({super.key});

  @override
  Widget build(BuildContext context) => ReportShell(definition: ReportRegistry.clubIncome);
}
