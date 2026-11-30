import 'dart:async';
import '../admin_investor_models/investor_model.dart';

/// Service handling data operations and backend service calls for Investor Management.
class InvestorService {
  static final List<InvestorRecord> _investorDatabase = [
    InvestorRecord(
      id: 'INV-101',
      investorId: 'INV-1001',
      firstName: 'Vikramaditya',
      lastName: 'Singhania',
      companyName: 'Singhania Capital Holdings',
      investorType: 'Institutional',
      interestType: 'Fixed Monthly',
      mobile: '9876543210',
      email: 'vikram@singhaniacapital.com',
      investorPercentage: 15.0,
      address: 'Tower A, Financial District, Sector 4',
      joiningDate: '10/01/2024',
      status: 'Active',
    ),
    InvestorRecord(
      id: 'INV-102',
      investorId: 'INV-1002',
      firstName: 'Ananya',
      lastName: 'Deshmukh',
      companyName: '',
      investorType: 'Individual',
      interestType: 'Compound Annual',
      mobile: '9123456789',
      email: 'ananya.deshmukh@gmail.com',
      investorPercentage: 8.5,
      address: 'Villa 14, Royal Palm Residency, Phase 2',
      joiningDate: '25/02/2024',
      status: 'Active',
    ),
    InvestorRecord(
      id: 'INV-103',
      investorId: 'INV-1003',
      firstName: 'Harish',
      lastName: 'Mehta',
      companyName: 'Mehta Real Estate Fund',
      investorType: 'Corporate',
      interestType: 'Profit Sharing',
      mobile: '9811223344',
      email: 'harish@mehtafund.com',
      investorPercentage: 12.0,
      address: 'Suite 502, Commerce Center, Express Way',
      joiningDate: '15/05/2024',
      status: 'Active',
    ),
  ];

  static final Map<String, List<InvestorLedgerTransaction>> _ledgerDatabase = {
    'INV-1001': [
      InvestorLedgerTransaction(id: 'TXN-INV101', investorId: 'INV-1001', transactionDate: '10/01/2024', particular: 'Initial Equity Capital Investment', creditAmount: 5000000.0, debitAmount: 0.0, mode: 'RTGS/NEFT', narration: 'RTGS Ref: 98112233 - SBI Main Branch'),
      InvestorLedgerTransaction(id: 'TXN-INV102', investorId: 'INV-1001', transactionDate: '10/07/2024', particular: 'Quarterly Dividend Payout', creditAmount: 0.0, debitAmount: 375000.0, mode: 'Bank Transfer', narration: 'HDFC Bank - Ref #409128'),
    ],
    'INV-1002': [
      InvestorLedgerTransaction(id: 'TXN-INV201', investorId: 'INV-1002', transactionDate: '25/02/2024', particular: 'Individual Investment Deposit', creditAmount: 2500000.0, debitAmount: 0.0, mode: 'Cheque', narration: 'Cheque No: 501920 - HDFC Bank'),
    ],
    'INV-1003': [
      InvestorLedgerTransaction(id: 'TXN-INV301', investorId: 'INV-1003', transactionDate: '15/05/2024', particular: 'Corporate Project Funding Investment', creditAmount: 4000000.0, debitAmount: 0.0, mode: 'RTGS/NEFT', narration: 'RTGS Ref: 50192833 - ICICI Bank'),
    ],
  };

  /// Registers a new Investor record.
  static Future<bool> registerInvestor(InvestorRecord record) async {
    await Future.delayed(const Duration(milliseconds: 350));
    _investorDatabase.insert(0, record);

    // Create initial ledger entry
    _ledgerDatabase[record.investorId] = [
      InvestorLedgerTransaction(
        id: 'TXN-INV-${DateTime.now().millisecondsSinceEpoch}',
        investorId: record.investorId,
        transactionDate: record.joiningDate,
        particular: 'Initial Capital Investment Deposit',
        creditAmount: record.investorPercentage * 100000.0,
        debitAmount: 0.0,
        mode: 'RTGS/NEFT',
        narration: 'Initial Capital Investment Deposit',
      ),
    ];

    return true;
  }

  /// Fetches all Investor records with optional search query.
  static Future<List<InvestorRecord>> fetchInvestorList({String? query}) async {
    await Future.delayed(const Duration(milliseconds: 300));
    if (query == null || query.trim().isEmpty) {
      return _investorDatabase;
    }
    final clean = query.trim().toLowerCase();
    return _investorDatabase.where((inv) =>
      inv.displayName.toLowerCase().contains(clean) ||
      inv.investorId.toLowerCase().contains(clean) ||
      inv.email.toLowerCase().contains(clean) ||
      inv.mobile.contains(clean) ||
      inv.companyName.toLowerCase().contains(clean)
    ).toList();
  }

  /// Fetches details for a single Investor by ID.
  static Future<InvestorRecord?> fetchInvestorDetails(String investorId) async {
    await Future.delayed(const Duration(milliseconds: 250));
    final clean = investorId.trim().toUpperCase();
    if (clean.isEmpty) return null;

    try {
      return _investorDatabase.firstWhere((inv) => inv.investorId.toUpperCase() == clean);
    } catch (_) {
      if (_investorDatabase.isNotEmpty) {
        return _investorDatabase.first;
      }
      return null;
    }
  }

  /// Fetches ledger transactions for a specific Investor Code/ID.
  static Future<List<InvestorLedgerTransaction>> fetchInvestorLedger(String investorId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final clean = investorId.trim().toUpperCase();
    if (_ledgerDatabase.containsKey(clean)) {
      return _ledgerDatabase[clean]!;
    }
    if (_ledgerDatabase.isNotEmpty) {
      return _ledgerDatabase.values.first;
    }
    return [];
  }
}
