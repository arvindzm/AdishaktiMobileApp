import 'package:flutter/widgets.dart';
import '../../core/storage/session_storage.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/splash_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/admin/dashboard/admin_dashboard_screen.dart';
import '../../features/employee/employee_dashboard_screen.dart';
import '../../features/employee/employee_attendance_screen.dart';
import '../../features/employee/employee_leaves_screen.dart';
import '../../features/admin/common/widgets/admin_drawer.dart' show AdminSidebarAccess;
import '../../features/admin/customers/customers_screen.dart';
import '../../features/admin/plots/plots_screen.dart';
import '../../admin_masters_screens/masters/masters_workflow_screen.dart';
import '../../admin_permissions_screens/permissions/permissions_workflow_screen.dart';
import '../../admin_team_screens/team/tree_screen.dart';
import '../../admin_team_screens/team/downline_associates_screen.dart';
import '../../admin_associate_screens/level_registration_screen.dart';
import '../../admin_associate_screens/level_associate_list_screen.dart';
import '../../admin_associate_screens/direct_registration_screen.dart';
import '../../admin_associate_screens/direct_associate_list_screen.dart';
import '../../admin_customer_screens/customer_registration_screen.dart';
import '../../admin_hr_screens/hr/employee_salary_screen.dart';
import '../../admin_hr_screens/hr/employee_salary_slip_screen.dart';
import '../../admin_hr_screens/hr/apply_attendance_screen.dart';
import '../../admin_hr_screens/hr/attendance_report_screen.dart';
import '../../features/admin/hrms/hrms_dashboard_screen.dart';
import '../../features/admin/hrms/hrms_people_screens.dart';
import '../../features/admin/hrms/hrms_attendance_screen.dart';
import '../../features/admin/hrms/hrms_leave_screens.dart';
import '../../features/admin/hrms/hrms_payroll_screens.dart';
import '../../admin_kisan_screens/kisan/kisan_registration_screen.dart';
import '../../admin_kisan_screens/kisan/kisan_list_screen.dart';
import '../../admin_kisan_screens/kisan/kisan_ledger_screen.dart';
import '../../admin_investor_screens/investor/investor_registration_screen.dart';
import '../../admin_investor_screens/investor/investor_list_screen.dart';
import '../../admin_investor_screens/investor/investor_ledger_screen.dart';
import '../../admin_ledger_screens/ledger/associate_ledger_screen.dart';
import '../../admin_ledger_screens/ledger/employee_ledger_screen.dart';
import '../../admin_ledger_screens/ledger/customer_ledger_screen.dart';
import '../../admin_reports_screens/reports/payout_report_screen.dart';
import '../../admin_reports_screens/reports/direct_payout_report_screen.dart';
import '../../admin_reports_screens/reports/club_income_screen.dart';
import '../../admin_reports_screens/reports/collection_report_screen.dart';
import '../../admin_reports_screens/reports/due_installment_report_screen.dart';
import '../../admin_reports_screens/reports/cheque_bounce_report_screen.dart';
import '../../admin_reports_screens/reports/bank_transactions_screen.dart';
import '../../admin_reports_screens/reports/self_team_business_report_screen.dart';
import '../../admin_reports_screens/reports/plot_count_report_screen.dart';
import '../../admin_reports_screens/reports/monthly_payout_report_screen.dart';
import '../../admin_accounts_screens/accounts/approve_payment_screen.dart';
import '../../admin_accounts_screens/accounts/pay_payout_screen.dart';
import '../../admin_accounts_screens/accounts/trial_balance_screen.dart';
import '../../admin_accounts_screens/accounts/advance_payment_screen.dart';
import '../../admin_accounts_screens/accounts/advance_payment_list_screen.dart';
import '../../admin_accounts_screens/accounts/day_book_screen.dart';
import '../../admin_accounts_screens/accounts/expense_entry_screen.dart';
import '../../admin_accounts_screens/accounts/credit_other_income_screen.dart';
import '../../admin_accounts_screens/accounts/balance_sheet_screen.dart';
import '../../admin_plot_screens/plot/booking_screen.dart';
import '../../admin_plot_screens/plot/booking_list_screen.dart';
import '../../admin_plot_screens/plot/pay_plot_amount_screen.dart';
import '../../admin_plot_screens/plot/pay_emi_screen.dart';
import '../../admin_plot_screens/plot/cancel_plot_screen.dart';
import '../../admin_plot_screens/plot/cancel_plot_list_screen.dart';
import '../../admin_plot_screens/plot/hold_plot_screen.dart';
import '../../admin_plot_screens/plot/plot_hold_list_screen.dart';
import '../../admin_plot_screens/plot/plot_registry_screen.dart';
import '../../admin_plot_screens/plot/plot_registry_list_screen.dart';
import '../../admin_plot_screens/plot/print_receipt_screen.dart';
import '../../admin_plot_screens/plot/plot_status_screen.dart';
import '../../features/customer/home/customer_home_screen.dart';
import '../../features/customer/profile/customer_profile_screen.dart';

import '../../features/customer/presentation/customer_module_screen.dart';
import '../../features/associate/dashboard/associate_dashboard_screen.dart';
import '../../features/associate/presentation/associate_module_screen.dart';
import '../../features/shared/presentation/module_screen.dart';
import '../../features/shared/presentation/notifications_screen.dart';
import '../../features/shared/presentation/settings_screen.dart';

class AppRouter {
  /// Login + role guard.
  /// - Not logged in  -> only Login ('/') and Splash can open.
  /// - Logged in      -> only own dashboard area (+ Settings / Notifications).
  static Future<String?> _roleGuard(BuildContext context, GoRouterState state) async {
    final role = (await SessionStorage.getRole())?.trim().toLowerCase() ?? '';
    final loc = state.uri.path;
    // Employee: admin screens only if that option is allowed in Set Permission
    if (role == 'employee' && (loc.startsWith('/admin') || loc.startsWith('/module'))) {
      if (loc == '/admin') return '/employee';
      return await AdminSidebarAccess.employeeMayOpen(loc) ? null : '/employee';
    }
    return guardTarget(loc, role);
  }

  static String? guardTarget(String loc, String role) {
    if (loc == '/splash') return null;

    final String? home = switch (role) {
      'admin' => '/admin',
      'associate' => '/associate',
      'customer' => '/customer',
      'employee' => '/employee',
      _ => null,
    };

    // Not logged in: everything goes to Login
    if (home == null) return loc == '/' ? null : '/';

    // Logged in: Login page -> own dashboard
    if (loc == '/') return home;

    // Shared pages for every logged-in role
    if (loc.startsWith('/settings') || loc.startsWith('/notifications')) return null;

    final String? area = (loc.startsWith('/admin') || loc.startsWith('/module'))
        ? 'admin'
        : loc.startsWith('/associate')
        ? 'associate'
        : loc.startsWith('/customer')
        ? 'customer'
        : loc.startsWith('/employee')
        ? 'employee'
        : null;

    if (area == null || area == role) return null;

    // Wrong dashboard area -> send to own area
    if (role == 'customer') {
      if (loc.startsWith('/admin/plot')) return '/customer/module/Reports/Plot%20Availability';
      return '/customer';
    }
    if (role == 'associate') {
      if (loc.startsWith('/admin/plot')) return '/associate/properties';
      if (loc.startsWith('/admin/customer')) return '/associate/clients';
      return '/associate';
    }
    return home;
  }

  static final GoRouter router = GoRouter(
    initialLocation: '/splash',
    redirect: _roleGuard,
    routes: [
      GoRoute(
          path: '/splash', builder: (context, state) => const SplashScreen()),
      GoRoute(path: '/', builder: (context, state) => const LoginScreen()),
      GoRoute(
          path: '/settings',
          builder: (context, state) => const SettingsScreen()),
      GoRoute(
          path: '/notifications',
          builder: (context, state) => const NotificationsScreen()),
      GoRoute(
          path: '/admin',
          pageBuilder: (context, state) => _tabPage(state, const AdminDashboardScreen())),
      GoRoute(path: '/employee', builder: (context, state) => const EmployeeDashboardScreen()),
      GoRoute(path: '/employee/attendance', builder: (context, state) => const EmployeeAttendanceScreen()),
      GoRoute(path: '/employee/leaves', builder: (context, state) => const EmployeeLeavesScreen()),
      GoRoute(
          path: '/admin/customers',
          pageBuilder: (context, state) => _tabPage(state, const CustomersScreen())),
      GoRoute(
          path: '/admin/plots',
          pageBuilder: (context, state) => _tabPage(state, const PlotsScreen())),
      GoRoute(
        path: '/admin/masters',
        builder: (context, state) {
          final stepStr = state.uri.queryParameters['step'];
          final step = int.tryParse(stepStr ?? '0') ?? 0;
          return MastersWorkflowScreen(initialStep: step);
        },
      ),
      GoRoute(
        path: '/admin/permissions',
        builder: (context, state) {
          final tabStr = state.uri.queryParameters['tab'];
          final tab = int.tryParse(tabStr ?? '0') ?? 0;
          return PermissionsWorkflowScreen(initialTab: tab);
        },
      ),
      GoRoute(
          path: '/admin/team/tree',
          builder: (context, state) => const TreeScreen()),
      GoRoute(
          path: '/admin/team/direct',
          // Team > Direct shows the same live Direct Associate list as Associates > Direct Associate List
          builder: (context, state) => const DirectAssociateListScreen(hidePassword: true)),
      GoRoute(
          path: '/admin/team/downline',
          builder: (context, state) => const DownlineAssociatesScreen()),
      GoRoute(
          path: '/admin/associate/level-registration',
          builder: (context, state) => const LevelRegistrationScreen()),
      GoRoute(
          path: '/admin/associate/level-associate-list',
          pageBuilder: (context, state) => _tabPage(state, const LevelAssociateListScreen())),
      GoRoute(
          path: '/admin/associate/direct-registration',
          builder: (context, state) => const DirectRegistrationScreen()),
      GoRoute(
          path: '/admin/associate/direct-associate-list',
          builder: (context, state) => const DirectAssociateListScreen()),
      GoRoute(
          path: '/admin/customer/registration',
          builder: (context, state) => const CustomerRegistrationScreen()),
      // ── HR Management (HRMS) ──
      GoRoute(path: '/admin/hrms', builder: (context, state) => const HrmsDashboardScreen()),
      GoRoute(path: '/admin/hrms/employees', builder: (context, state) => const HrmsEmployeesScreen()),
      GoRoute(path: '/admin/hrms/departments', builder: (context, state) => const HrmsDepartmentsScreen()),
      GoRoute(
          path: '/admin/hrms/attendance',
          builder: (context, state) => HrmsAttendanceScreen(
              key: ValueKey(state.uri.toString()), initialTab: int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0)),
      GoRoute(path: '/admin/hrms/leaves', builder: (context, state) => HrmsLeavesScreen(key: ValueKey(state.uri.toString()), focusId: state.uri.queryParameters['id'] ?? '')),
      GoRoute(path: '/admin/hrms/holidays', builder: (context, state) => const HrmsHolidaysScreen()),
      GoRoute(path: '/admin/hrms/overtime', builder: (context, state) => const HrmsOvertimeScreen()),
      GoRoute(path: '/admin/hrms/salary-structures', builder: (context, state) => const HrmsSalaryStructuresScreen()),
      GoRoute(path: '/admin/hrms/payroll', builder: (context, state) => const HrmsPayrollScreen()),
      GoRoute(path: '/admin/hrms/payslips', builder: (context, state) => const HrmsPayrollScreen(key: ValueKey('payslips'), payslipsOnly: true)),
      GoRoute(path: '/admin/hrms/payroll-history', builder: (context, state) => const HrmsPayrollHistoryScreen()),
      GoRoute(
          path: '/admin/hr/salary',
          builder: (context, state) => const EmployeeSalaryScreen()),
      GoRoute(
          path: '/admin/hr/salary-slip',
          builder: (context, state) => const EmployeeSalarySlipScreen()),
      GoRoute(
          path: '/admin/hr/apply-attendance',
          builder: (context, state) => const ApplyAttendanceScreen()),
      GoRoute(
          path: '/admin/hr/attendance-report',
          builder: (context, state) => const AttendanceReportScreen()),
      GoRoute(
          path: '/admin/kisan/registration',
          builder: (context, state) => const KisanRegistrationScreen()),
      GoRoute(
          path: '/admin/kisan/list',
          builder: (context, state) => const KisanListScreen()),
      GoRoute(
        path: '/admin/kisan/ledger',
        builder: (context, state) {
          final code = state.uri.queryParameters['code'];
          return KisanLedgerScreen(initialKisanCode: code);
        },
      ),
      GoRoute(
          path: '/admin/investor/registration',
          builder: (context, state) => const InvestorRegistrationScreen()),
      GoRoute(
          path: '/admin/investor/list',
          builder: (context, state) => const InvestorListScreen()),
      GoRoute(
        path: '/admin/investor/ledger',
        builder: (context, state) {
          final code = state.uri.queryParameters['code'];
          return InvestorLedgerScreen(initialInvestorCode: code);
        },
      ),
      GoRoute(
        path: '/admin/ledger/associate',
        builder: (context, state) {
          final query = state.uri.queryParameters['query'];
          return AssociateLedgerScreen(initialQuery: query);
        },
      ),
      GoRoute(
        path: '/admin/ledger/employee',
        builder: (context, state) {
          final code = state.uri.queryParameters['code'];
          return EmployeeLedgerScreen(initialEmpCode: code);
        },
      ),
      GoRoute(
        path: '/admin/ledger/customer',
        builder: (context, state) {
          final id = state.uri.queryParameters['id'];
          return CustomerLedgerScreen(initialCustomerId: id);
        },
      ),
      GoRoute(
          path: '/admin/reports/payout',
          builder: (context, state) => const PayoutReportScreen()),
      GoRoute(
          path: '/admin/reports/direct-payout',
          builder: (context, state) => const DirectPayoutReportScreen()),
      GoRoute(
          path: '/admin/reports/club-income',
          builder: (context, state) => const ClubIncomeScreen()),
      GoRoute(
          path: '/admin/reports/collection',
          builder: (context, state) => const CollectionReportScreen()),
      GoRoute(
          path: '/admin/reports/due-installment',
          builder: (context, state) => const DueInstallmentReportScreen()),
      GoRoute(
          path: '/admin/reports/cheque-bounce',
          builder: (context, state) => const ChequeBounceReportScreen()),
      GoRoute(
          path: '/admin/reports/bank-transactions',
          builder: (context, state) => const BankTransactionsScreen()),
      GoRoute(
          path: '/admin/reports/self-team-business',
          builder: (context, state) => const SelfTeamBusinessReportScreen()),
      GoRoute(
          path: '/admin/reports/plot-count',
          builder: (context, state) => const PlotCountReportScreen()),
      GoRoute(
          path: '/admin/reports/monthly-payout',
          builder: (context, state) => const MonthlyPayoutReportScreen()),
      GoRoute(
          path: '/admin/accounts/approve-payment',
          builder: (context, state) => const ApprovePaymentScreen()),
      GoRoute(
          path: '/admin/accounts/pay-payout',
          builder: (context, state) => const PayPayoutScreen()),
      GoRoute(
          path: '/admin/accounts/trial-balance',
          builder: (context, state) => const TrialBalanceScreen()),
      GoRoute(
          path: '/admin/accounts/advance-payment',
          builder: (context, state) => const AdvancePaymentScreen()),
      GoRoute(
          path: '/admin/accounts/advance-payment-list',
          builder: (context, state) => const AdvancePaymentListScreen()),
      GoRoute(
          path: '/admin/accounts/day-book',
          builder: (context, state) => const DayBookScreen()),
      GoRoute(
          path: '/admin/accounts/expense-entry',
          builder: (context, state) => const ExpenseEntryScreen()),
      GoRoute(
          path: '/admin/accounts/credit-other-income',
          builder: (context, state) => const CreditOtherIncomeScreen()),
      GoRoute(
          path: '/admin/accounts/balance-sheet',
          builder: (context, state) => const BalanceSheetScreen()),
      GoRoute(
          path: '/admin/plot/booking',
          builder: (context, state) => const BookingScreen()),
      GoRoute(
          path: '/admin/plot/booking-list',
          builder: (context, state) => const BookingListScreen()),
      GoRoute(
          path: '/admin/plot/pay-amount',
          builder: (context, state) => const PayPlotAmountScreen()),
      GoRoute(
          path: '/admin/plot/pay-emi',
          builder: (context, state) => const PayEmiScreen()),
      GoRoute(
          path: '/admin/plot/cancel',
          builder: (context, state) => const CancelPlotScreen()),
      GoRoute(
          path: '/admin/plot/cancel-list',
          builder: (context, state) => const CancelPlotListScreen()),
      GoRoute(
          path: '/admin/plot/hold',
          builder: (context, state) => const HoldPlotScreen()),
      GoRoute(
          path: '/admin/plot/hold-list',
          builder: (context, state) => const PlotHoldListScreen()),
      GoRoute(
          path: '/admin/plot/registry',
          builder: (context, state) => const PlotRegistryScreen()),
      GoRoute(
          path: '/admin/plot/registry-list',
          builder: (context, state) => const PlotRegistryListScreen()),
      GoRoute(
          path: '/admin/plot/print-receipt',
          builder: (context, state) => const PrintReceiptScreen()),
      GoRoute(
          path: '/admin/plot/status',
          builder: (context, state) => const PlotStatusScreen()),
      GoRoute(
          path: '/customer',
          builder: (context, state) => const CustomerHomeScreen()),
      GoRoute(
          path: '/customer/profile',
          builder: (context, state) => const CustomerProfileScreen()),
      GoRoute(
          path: '/customer/profile/update',
          builder: (context, state) => const CustomerModuleScreen(
            category: 'My Profile',
            title: 'Update Profile',
          )),
      GoRoute(
          path: '/customer/profile/change-password',
          builder: (context, state) => const CustomerModuleScreen(
            category: 'My Profile',
            title: 'Change Password',
          )),
      GoRoute(
        path: '/customer/module/:category/:title',
        builder: (context, state) => CustomerModuleScreen(
          category: state.pathParameters['category'] ?? 'General',
          title: state.pathParameters['title'] ?? 'Module',
        ),
      ),
      GoRoute(
          path: '/associate',
          pageBuilder: (context, state) => _tabPage(state, const AssociateDashboardScreen())),
      GoRoute(
          path: '/associate/properties',
          pageBuilder: (context, state) => _tabPage(state, const AssociateModuleScreen(
            category: 'Business & Bookings',
            title: 'Plot Availability',
          ))),
      GoRoute(
          path: '/associate/bookings',
          pageBuilder: (context, state) => _tabPage(state, const AssociateModuleScreen(
            category: 'Business & Bookings',
            title: 'Booking List',
          ))),
      GoRoute(
          path: '/associate/clients',
          pageBuilder: (context, state) => _tabPage(state, const AssociateModuleScreen(
            category: 'My Team',
            title: 'Direct List',
          ))),
      GoRoute(
          path: '/associate/profile/update',
          builder: (context, state) => const AssociateModuleScreen(
            category: 'My Profile',
            title: 'Update Profile',
          )),
      GoRoute(
          path: '/associate/profile/kyc',
          builder: (context, state) => const AssociateModuleScreen(
            category: 'My Profile',
            title: 'KYC Documents',
          )),
      GoRoute(
          path: '/associate/profile/change-password',
          builder: (context, state) => const AssociateModuleScreen(
            category: 'My Profile',
            title: 'Change Password',
          )),
      GoRoute(
          path: '/associate/team/registration',
          builder: (context, state) => const AssociateModuleScreen(
            category: 'My Team',
            title: 'Associate Registration',
          )),
      GoRoute(
          path: '/associate/team/direct',
          builder: (context, state) => const AssociateModuleScreen(
            category: 'My Team',
            title: 'Direct List',
          )),
      GoRoute(
          path: '/associate/team/downline',
          builder: (context, state) => const AssociateModuleScreen(
            category: 'My Team',
            title: 'Downline List',
          )),
      GoRoute(
          path: '/associate/team/tree',
          builder: (context, state) => const AssociateModuleScreen(
            category: 'My Team',
            title: 'Tree View',
          )),
      GoRoute(
          path: '/associate/team/binary-tree',
          builder: (context, state) => const AssociateModuleScreen(
            category: 'My Team',
            title: 'Binary Tree View',
          )),
      GoRoute(
          path: '/associate/business/booking-list',
          builder: (context, state) => const AssociateModuleScreen(
            category: 'Business & Bookings',
            title: 'Booking List',
          )),
      GoRoute(
          path: '/associate/business/business-report',
          builder: (context, state) => const AssociateModuleScreen(
            category: 'Business & Bookings',
            title: 'Business Report',
          )),
      GoRoute(
          path: '/associate/business/plot-availability',
          builder: (context, state) => const AssociateModuleScreen(
            category: 'Business & Bookings',
            title: 'Plot Availability',
          )),
      GoRoute(
          path: '/associate/payout/request',
          builder: (context, state) => const AssociateModuleScreen(
            category: 'Account & Payout',
            title: 'Payout Request',
          )),
      GoRoute(
          path: '/associate/payout/ledger',
          builder: (context, state) => const AssociateModuleScreen(
            category: 'Account & Payout',
            title: 'Payout Ledger',
          )),
      GoRoute(
          path: '/associate/payout/report',
          builder: (context, state) => const AssociateModuleScreen(
            category: 'Account & Payout',
            title: 'Payout Report',
          )),
      GoRoute(
          path: '/associate/payout/advance-list',
          builder: (context, state) => const AssociateModuleScreen(
            category: 'Account & Payout',
            title: 'Advance Payment List',
          )),
      GoRoute(
        path: '/associate/module/:category/:title',
        builder: (context, state) => AssociateModuleScreen(
          category: state.pathParameters['category'] ?? 'General',
          title: state.pathParameters['title'] ?? 'Module',
        ),
      ),
      GoRoute(
        path: '/module/:title',
        builder: (context, state) => ModuleScreen(
          title: state.pathParameters['title'] ?? 'Module',
        ),
      ),
    ],
  );
}

/// Bottom-bar tab pages: quick cross-fade instead of the full page slide,
/// so the bottom bar stays in place and its gold pill glides smoothly
/// (same feel as the Customer dashboard).
Page<void> _tabPage(GoRouterState state, Widget child) => CustomTransitionPage<void>(
  key: state.pageKey,
  child: child,
  transitionDuration: const Duration(milliseconds: 260),
  reverseTransitionDuration: const Duration(milliseconds: 200),
  transitionsBuilder: (context, animation, secondaryAnimation, child) => FadeTransition(
    opacity: CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
    child: child,
  ),
);
