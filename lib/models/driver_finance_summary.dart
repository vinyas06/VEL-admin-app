class DriverFinanceSummary {
  const DriverFinanceSummary({
    required this.driverId,
    required this.driverName,
    required this.grossEarnings,
    required this.companyCommission,
    required this.bonuses,
    required this.incentives,
    required this.penalties,
    required this.deductions,
    required this.advancesGiven,
    required this.advanceRecovery,
    required this.advanceRemaining,
    required this.cashCollected,
    required this.cashDeposited,
    required this.pendingCash,
    required this.excessCashDeposited,
    required this.approvedAdjustments,
    required this.settlementPaid,
    required this.finalBalance,
    required this.balanceDirection,
    required this.pendingApprovalAmount,
    required this.pendingApprovalCount,
    required this.tripDetails,
    required this.version,
  });

  final String driverId;
  final String driverName;
  final double grossEarnings;
  final double companyCommission;
  final double bonuses;
  final double incentives;
  final double penalties;
  final double deductions;
  final double advancesGiven;
  final double advanceRecovery;
  final double advanceRemaining;
  final double cashCollected;
  final double cashDeposited;
  final double pendingCash;
  final double excessCashDeposited;
  final double approvedAdjustments;
  final double settlementPaid;
  final double finalBalance;
  final String balanceDirection;
  final double pendingApprovalAmount;
  final int pendingApprovalCount;
  final List<Map<String, dynamic>> tripDetails;
  final int version;

  bool get isPayable => finalBalance > 0;
  bool get isRecoverable => finalBalance < 0;

  static double _money(dynamic value) =>
      value is num ? value.toDouble() : double.tryParse('$value') ?? 0;

  factory DriverFinanceSummary.fromJson(Map<String, dynamic> json) {
    final trips = json['tripDetails'];
    return DriverFinanceSummary(
      driverId: json['driverId']?.toString() ?? '',
      driverName: json['driverName']?.toString() ?? '',
      grossEarnings: _money(json['grossEarnings']),
      companyCommission: _money(json['companyCommission']),
      bonuses: _money(json['bonuses']),
      incentives: _money(json['incentives']),
      penalties: _money(json['penalties']),
      deductions: _money(json['deductions']),
      advancesGiven: _money(json['advancesGiven']),
      advanceRecovery: _money(json['advanceRecovery']),
      advanceRemaining: _money(json['advanceRemaining']),
      cashCollected: _money(json['cashCollected']),
      cashDeposited: _money(json['cashDeposited']),
      pendingCash: _money(json['pendingCash']),
      excessCashDeposited: _money(json['excessCashDeposited']),
      approvedAdjustments: _money(json['approvedAdjustments']),
      settlementPaid: _money(json['settlementPaid']),
      finalBalance: _money(json['finalBalance']),
      balanceDirection: json['balanceDirection']?.toString() ?? 'settled',
      pendingApprovalAmount: _money(json['pendingApprovalAmount']),
      pendingApprovalCount:
          int.tryParse(json['pendingApprovalCount']?.toString() ?? '') ?? 0,
      tripDetails: trips is List
          ? trips.map((item) => Map<String, dynamic>.from(item as Map)).toList()
          : const [],
      version: int.tryParse(json['version']?.toString() ?? '') ?? 0,
    );
  }
}
