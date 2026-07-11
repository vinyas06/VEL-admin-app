import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PartyLedgerScreen extends StatefulWidget {
  const PartyLedgerScreen({super.key});

  @override
  State<PartyLedgerScreen> createState() => _PartyLedgerScreenState();
}

class _PartyLedgerScreenState extends State<PartyLedgerScreen> {
  String? _selectedParty;
  List<String> _parties = [];
  bool _isLoadingParties = true;

  @override
  void initState() {
    super.initState();
    _loadParties();
  }

  Future<void> _loadParties() async {
    try {
      final snap = await FirebaseFirestore.instance.collection('parties').get();
      setState(() {
        _parties = snap.docs
            .map((d) => d.data()['name']?.toString() ?? '')
            .where((s) => s.isNotEmpty)
            .toList();
        if (_parties.isNotEmpty) _selectedParty = _parties[0];
        _isLoadingParties = false;
      });
    } catch (e) {
      debugPrint("Parties load error: $e");
      setState(() {
        _isLoadingParties = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Customer Party Ledger')),
      body: _isLoadingParties
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Party Selector
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedParty,
                          isExpanded: true,
                          hint: const Text('Select Customer Party'),
                          items: _parties.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                          onChanged: (val) {
                            setState(() {
                              _selectedParty = val;
                            });
                          },
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: _selectedParty == null
                      ? const Center(child: Text('No parties available. Add a party first.'))
                      : _buildLedgerView(),
                ),
              ],
            ),
    );
  }

  Widget _buildLedgerView() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return FutureBuilder<Map<String, dynamic>>(
      future: _calculateLedger(_selectedParty!),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Error loading ledger records.'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final ledger = snapshot.data!;
        final double totalDebit = ledger['totalDebit'];
        final double totalCredit = ledger['totalCredit'];
        final double balance = totalDebit - totalCredit;
        final List<Map<String, dynamic>> items = ledger['items'];

        return Column(
          children: [
            // Ledger summary panel
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                children: [
                  Expanded(
                    child: _buildSummaryCard('Total Sales (Dr)', totalDebit, Colors.blue),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildSummaryCard('Payments (Cr)', totalCredit, Colors.green),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Card(
                color: balance >= 0 ? Colors.orange.shade100 : Colors.green.shade100,
                child: ListTile(
                  title: const Text('Pending Outstanding Balance', style: TextStyle(fontWeight: FontWeight.w600)),
                  trailing: Text(
                    'Rs ${balance.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                      color: balance >= 0 ? Colors.orange.shade900 : Colors.green.shade900,
                    ),
                  ),
                ),
              ),
            ),
            // Ledger Transactions Timeline
            Expanded(
              child: items.isEmpty
                  ? const Center(child: Text('No transaction logs for this customer.'))
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final item = items[index];
                        final isDebit = item['type'] == 'debit';
                        final double amount = item['amount'];

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12.0),
                          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: isDebit ? Colors.blue.shade50 : Colors.green.shade50,
                              child: Icon(
                                isDebit ? Icons.arrow_upward : Icons.arrow_downward,
                                color: isDebit ? Colors.blue : Colors.green,
                              ),
                            ),
                            title: Text(item['title'], style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Text('Date: ${item['date']} | ${item['ref']}'),
                            trailing: Text(
                              'Rs ${amount.toStringAsFixed(0)}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isDebit ? Colors.blue : Colors.green,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSummaryCard(String title, double value, Color color) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(color: Colors.grey, fontSize: 13)),
            const SizedBox(height: 6),
            Text(
              'Rs ${value.toStringAsFixed(0)}',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: color),
            ),
          ],
        ),
      ),
    );
  }

  Future<Map<String, dynamic>> _calculateLedger(String partyName) async {
    double totalDebit = 0.0;
    double totalCredit = 0.0;
    final List<Map<String, dynamic>> items = [];

    // 1. Fetch Bookings (Debits - Sale invoice)
    final bSnap = await FirebaseFirestore.instance
        .collection('bookings')
        .where('party', isEqualTo: partyName)
        .get();

    for (var doc in bSnap.docs) {
      final data = doc.data();
      final freightVal = data['freight'];
      double freight = 0.0;
      if (freightVal is num) {
        freight = freightVal.toDouble();
      } else {
        freight = double.tryParse(freightVal?.toString() ?? '') ?? 0.0;
      }

      totalDebit += freight;
      items.add({
        'title': 'Trip Dispatch Invoice',
        'type': 'debit',
        'amount': freight,
        'date': (data['loadingDate'] ?? '').toString(),
        'ref': 'Trip ID: ${data['trackingId'] ?? 'N/A'}',
        'rawDate': data['loadingDate'] ?? data['createdAt'] ?? '',
      });
    }

    // 2. Fetch Transactions (Credits - Receipt in)
    final tSnap = await FirebaseFirestore.instance
        .collection('transactions')
        .where('partyName', isEqualTo: partyName)
        .where('type', isEqualTo: 'IN')
        .get();

    for (var doc in tSnap.docs) {
      final data = doc.data();
      final amountVal = data['amount'];
      double amount = 0.0;
      if (amountVal is num) {
        amount = amountVal.toDouble();
      } else {
        amount = double.tryParse(amountVal?.toString() ?? '') ?? 0.0;
      }

      totalCredit += amount;
      items.add({
        'title': 'Payment Received',
        'type': 'credit',
        'amount': amount,
        'date': (data['date'] ?? '').toString(),
        'ref': 'Voucher: ${data['voucherNo'] ?? 'N/A'}',
        'rawDate': data['date'] ?? data['createdAt'] ?? '',
      });
    }

    // Sort items by date
    items.sort((a, b) => b['rawDate'].toString().compareTo(a['rawDate'].toString()));

    return {
      'totalDebit': totalDebit,
      'totalCredit': totalCredit,
      'items': items,
    };
  }
}
