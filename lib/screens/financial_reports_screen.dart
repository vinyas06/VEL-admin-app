import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AccountSummary {
  final String id;
  final String name;
  final String type;
  double liveBalance;

  AccountSummary({
    required this.id,
    required this.name,
    required this.type,
    required this.liveBalance,
  });
}

class FinancialSummary {
  final List<AccountSummary> cashAccounts;
  final List<AccountSummary> bankAccounts;
  final double totalCash;
  final double totalBank;
  final double outstandingMarket;

  FinancialSummary({
    required this.cashAccounts,
    required this.bankAccounts,
    required this.totalCash,
    required this.totalBank,
    required this.outstandingMarket,
  });
}

class FinancialReportsScreen extends StatefulWidget {
  const FinancialReportsScreen({super.key});

  @override
  State<FinancialReportsScreen> createState() => _FinancialReportsScreenState();
}

class _FinancialReportsScreenState extends State<FinancialReportsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  FinancialSummary? _summary;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fetchFinancialData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  bool _isMoneyInTransaction(Map<String, dynamic> trx) {
    final type = trx['type']?.toString().toUpperCase();
    return type == 'IN' || type == 'TRANSFER_IN';
  }

  String _getPartyReceiptName(Map<String, dynamic> trx) {
    return (trx['partyName'] ?? trx['party'] ?? '').toString();
  }

  String _getPayeeName(Map<String, dynamic> trx) {
    return (trx['payeeName'] ?? trx['payee'] ?? '').toString();
  }

  Future<void> _fetchFinancialData() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        FirebaseFirestore.instance.collection('accounts').get(),
        FirebaseFirestore.instance.collection('transactions').get(),
        FirebaseFirestore.instance.collection('bookings').get(),
        FirebaseFirestore.instance.collection('parties').get(),
      ]);

      final accounts = results[0].docs.map((d) => {'id': d.id, ...d.data()}).toList();
      final transactions = results[1].docs.map((d) => {'id': d.id, ...d.data()}).toList();
      final bookings = results[2].docs.map((d) => {'id': d.id, ...d.data()}).toList();
      final parties = results[3].docs.map((d) => {'id': d.id, ...d.data()}).toList();

      // Calculate Account Balances
      final accountSummaries = accounts.map((acc) {
        return AccountSummary(
          id: acc['id'] ?? '',
          name: (acc['accountName'] ?? '').toString(),
          type: (acc['accountType'] ?? '').toString(),
          liveBalance: _toDouble(acc['openingBalance']),
        );
      }).toList();

      for (final trx in transactions) {
        final accName = (trx['paymentAccount'] ?? trx['accountName'] ?? '').toString();
        if (accName.isEmpty) continue;

        final accIndex = accountSummaries.indexWhere((a) => a.name == accName);
        if (accIndex == -1) continue;

        final amount = _toDouble(trx['amount']);
        if (_isMoneyInTransaction(trx)) {
          accountSummaries[accIndex].liveBalance += amount;
        } else {
          accountSummaries[accIndex].liveBalance -= amount;
        }
      }

      final cashAccounts = accountSummaries.where((a) => a.type.contains('Cash')).toList();
      final bankAccounts = accountSummaries.where((a) => a.type.contains('Bank')).toList();

      final totalCash = cashAccounts.fold<double>(0, (acc, a) => acc + a.liveBalance);
      final totalBank = bankAccounts.fold<double>(0, (acc, a) => acc + a.liveBalance);

      // Calculate Party Balances for Outstanding Market
      double outstandingMarket = 0;
      for (final party in parties) {
        final partyName = (party['name'] ?? '').toString();
        if (partyName.isEmpty) continue;

        final partyBookings = bookings.where((b) => b['party'] == partyName).toList();
        final partyReceipts = transactions.where((t) =>
            t['type'] == 'IN' &&
            _getPartyReceiptName(t) == partyName &&
            t['category'] != 'Trip Advance').toList();
        final partyPayouts = transactions.where((t) =>
            t['type'] != 'IN' &&
            _getPayeeName(t) == partyName).toList();

        final openingBalance = _toDouble(party['balance']);
        final bookingCharges = partyBookings.fold<double>(
            0, (acc, b) => acc + (_toDouble(b['freight']) - _toDouble(b['advance'])));
        final totalReceived = partyReceipts.fold<double>(0, (acc, t) => acc + _toDouble(t['amount']));
        final totalPaidOut = partyPayouts.fold<double>(0, (acc, t) => acc + _toDouble(t['amount']));

        final currentBalance = openingBalance + bookingCharges + totalPaidOut - totalReceived;
        if (currentBalance > 0) {
          outstandingMarket += currentBalance;
        }
      }

      setState(() {
        _summary = FinancialSummary(
          cashAccounts: cashAccounts,
          bankAccounts: bankAccounts,
          totalCash: totalCash,
          totalBank: totalBank,
          outstandingMarket: outstandingMarket,
        );
      });
    } catch (e) {
      debugPrint("Error fetching financial data: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  String _money(double value) => 'Rs ${value.toStringAsFixed(0)}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Financial Overview'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchFinancialData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _summary == null
              ? const Center(child: Text('Failed to load financial records.'))
              : RefreshIndicator(
                  onRefresh: _fetchFinancialData,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: [
                      // Master Balance Cards Grid
                      _BalanceCard(
                        title: 'Total Cash in Hand',
                        value: _money(_summary!.totalCash),
                        icon: Icons.monetization_on_outlined,
                        color: Colors.orange.shade700,
                      ),
                      const SizedBox(height: 12),
                      _BalanceCard(
                        title: 'Total Bank Balance',
                        value: _money(_summary!.totalBank),
                        icon: Icons.account_balance,
                        color: Colors.blue.shade700,
                      ),
                      const SizedBox(height: 12),
                      _BalanceCard(
                        title: 'Market Receivables',
                        value: _money(_summary!.outstandingMarket),
                        icon: Icons.wallet_outlined,
                        color: Colors.deepPurple.shade700,
                        subtitle: 'Pending dues from trips',
                      ),
                      const SizedBox(height: 24),

                      // Tabs selector for Cash vs Bank Accounts
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: TabBar(
                          controller: _tabController,
                          indicator: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              )
                            ],
                          ),
                          labelColor: Colors.black,
                          unselectedLabelColor: Colors.grey.shade600,
                          indicatorSize: TabBarIndicatorSize.tab,
                          tabs: const [
                            Tab(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.money),
                                  SizedBox(width: 8),
                                  Text('Cash Accounts'),
                                ],
                              ),
                            ),
                            Tab(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.business),
                                  SizedBox(width: 8),
                                  Text('Bank Accounts'),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Accounts content list
                      SizedBox(
                        height: 350,
                        child: TabBarView(
                          controller: _tabController,
                          children: [
                            _buildAccountList(_summary!.cashAccounts, Colors.orange),
                            _buildAccountList(_summary!.bankAccounts, Colors.blue),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _buildAccountList(List<AccountSummary> accounts, Color color) {
    if (accounts.isEmpty) {
      return Center(
        child: Text(
          'No accounts registered of this type.',
          style: TextStyle(color: Colors.grey.shade500),
        ),
      );
    }

    return ListView.builder(
      itemCount: accounts.length,
      itemBuilder: (context, index) {
        final account = accounts[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          elevation: 1,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.1),
              child: Icon(
                color == Colors.blue ? Icons.account_balance : Icons.money_outlined,
                color: color,
              ),
            ),
            title: Text(
              account.name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(account.type),
            trailing: Text(
              _money(account.liveBalance),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: account.liveBalance >= 0 ? Colors.green.shade800 : Colors.red.shade800,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.subtitle,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border(
          top: BorderSide(color: color, width: 4),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            spreadRadius: 2,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.1),
            radius: 24,
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade800,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      color: Colors.grey.shade400,
                      fontSize: 12,
                    ),
                  ),
                ]
              ],
            ),
          ),
        ],
      ),
    );
  }
}
