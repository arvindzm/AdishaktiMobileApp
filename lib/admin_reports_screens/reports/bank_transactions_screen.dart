import 'package:material_ui/material_ui.dart';

import '../../admin_reports_models/reports_model.dart';
import 'payout_report_screen.dart' show ReportShell;

/// 8. Bank Statement
class BankTransactionsScreen extends StatelessWidget {
  const BankTransactionsScreen({super.key});

  @override
  Widget build(BuildContext context) => ReportShell(definition: ReportRegistry.bankStatement);
}
