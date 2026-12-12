import 'package:material_ui/material_ui.dart';

import '../../admin_reports_models/reports_model.dart';
import 'payout_report_screen.dart' show ReportShell;

/// 6. Due Installment Statement
class DueInstallmentReportScreen extends StatelessWidget {
  const DueInstallmentReportScreen({super.key});

  @override
  Widget build(BuildContext context) => ReportShell(definition: ReportRegistry.dueInstallment);
}
