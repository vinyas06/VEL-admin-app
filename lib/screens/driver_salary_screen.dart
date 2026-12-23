import 'package:flutter/material.dart';
import '../services/api_client.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DriverSalaryScreen extends StatefulWidget {
  const DriverSalaryScreen({super.key});

  @override
  State<DriverSalaryScreen> createState() => _DriverSalaryScreenState();
}

class _DriverSalaryScreenState extends State<DriverSalaryScreen> {
  String? _selectedDriver;
  List<String> _drivers = [];
  bool _isLoadingDrivers = true;
  String _selectedMonth = DateTime.now().toIso8601String().substring(0, 7); // e.g. "2026-07"

  // Dropdown list for last 12 months
  final List<String> _months = [];

  @override
  void initState() {
    super.initState();
    _generateMonths();
    _loadDrivers();
  }

  void _generateMonths() {
    final now = DateTime.now();
    for (int i = 0; i < 12; i++) {
      final date = DateTime(now.year, now.month - i, 1);
      _months.add(date.toIso8601String().substring(0, 7));
    }
  }

  Future<void> _loadDrivers() async {
    try {
      final snap = await FirebaseFirestore.instance.collection('drivers').get();
      setState(() {
        _drivers = snap.docs
            .map((d) => d.data()['name']?.toString() ?? '')
            .where((s) => s.isNotEmpty)
            .toList();
        if (_drivers.isNotEmpty) _selectedDriver = _drivers[0];
        _isLoadingDrivers = false;
      });
    } catch (e) {
      debugPrint("Drivers load error: $e");
      setState(() {
        _isLoadingDrivers = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Driver Salary Ledger')),
      body: _isLoadingDrivers
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Driver & Month Selectors
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _selectedDriver,
                              isExpanded: true,
                              hint: const Text('Select Driver'),
                              items: _drivers.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                              onChanged: (val) {
                                setState(() {
                                  _selectedDriver = val;
                                });
                              },
                            ),
                          ),
                          const Divider(),
                          DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _selectedMonth,
                              isExpanded: true,
                              hint: const Text('Select Calculation Month'),
                              items: _months.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() {
                                    _selectedMonth = val;
                                  });
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: _selectedDriver == null
                      ? const Center(child: Text('No drivers found.'))
                      : _buildSalaryLedgerView(),
                ),
              ],
            ),
    );
  }

  bool _saving = false;
  Future<void> _markDuty(String id, num rate) async {
    final first = DateTime.parse('$_selectedMonth-01');
    final now = DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));
    final today = DateTime(now.year, now.month, now.day);
    if (first.isAfter(today)) return;
    final end = DateTime(first.year, first.month + 1, 0);
    final day = await showDatePicker(context: context, firstDate: first,
      initialDate: end.isAfter(today) ? today : end, lastDate: end.isAfter(today) ? today : end);
    if (day == null || !mounted) return;
    final date = day.toIso8601String().substring(0,10);
    final confirm = await showDialog<bool>(context: context,builder: (ctx)=>AlertDialog(
      title: const Text('Mark duty day?'),
      content: Text('$_selectedDriver on $date earns Rs $rate batte.'),
      actions: [TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Mark duty'))]));
    if(confirm != true || !mounted) return;
    setState(()=>_saving=true);
    try {
      await ApiClient.instance.postJson('/api/finance/drivers/$id/batte', {'action':'mark','date':date,'rate':rate});
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Duty recorded')));
    } catch(e) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));
    } finally {
      if(mounted) setState(()=>_saving=false);
    }
  }

  Widget _buildSalaryLedgerView() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return FutureBuilder<Map<String, dynamic>>(
      future: _calculateDriverSalary(_selectedDriver!, _selectedMonth),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Error calculating salary ledger.'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final summary = snapshot.data!;
        final double baseSalary = summary['baseSalary'];
        final double tripCommissions = summary['commissions'];
        final double totalAdvances = summary['advances'];
        final double totalPaid = summary['paid'];
        final batte = summary['batte'] as Map;
        final earned = (batte['batteEarned'] as num).toDouble();
        final paidBatte = (batte['battePaid'] as num).toDouble();
        final double netPayable = baseSalary + tripCommissions + earned - totalAdvances - totalPaid - paidBatte;
        final List<Map<String, dynamic>> trips = summary['trips'];
        final List<Map<String, dynamic>> transactions = summary['transactions'];

        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          children: [
            if (batte['salaryType'] == 'fixed_batte' || earned > 0 || paidBatte > 0)
              Card(child: Padding(padding: const EdgeInsets.all(14),child:Column(children:[
                Text('Daily batte · ${batte['dutyDays']} duty days'),
                _buildRowItem('Earned this month', earned),
                _buildRowItem('Paid this month', paidBatte),
                _buildRowItem('Paid through month', (batte['battePaidToDate'] as num).toDouble()),
                _buildRowItem('Due through month', (batte['batteDueToDate'] as num).toDouble()),
                Text((batte['dutyDates'] as List).join(', ')),
                if(batte['salaryType']=='fixed_batte') FilledButton(onPressed:_saving ? null : ()=>_markDuty(summary['driverId'],batte['batteRate']),child:const Text('Mark duty day')),
                const Text('Record batte payments in the web salary ledger.'),
              ]))),
            // Net Payout Highlight
            Card(
              color: netPayable >= 0 ? Colors.teal.shade100 : Colors.red.shade100,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                title: const Text('Net Payable / (Due)', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('Month: $_selectedMonth'),
                trailing: Text(
                  'Rs ${netPayable.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 22,
                    color: netPayable >= 0 ? Colors.teal.shade900 : Colors.red.shade900,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Calculation Breakdown Card
            Card(
              color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Salary Calculation Breakdown', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 12),
                    _buildRowItem('Base Fixed Salary', baseSalary),
                    _buildRowItem('Trip Commissions Earned', tripCommissions),
                    _buildRowItem('Advances Deducted (Dr)', totalAdvances, isNegative: true),
                    _buildRowItem('Salary Paid Out (Dr)', totalPaid, isNegative: true),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total Net Earnings', style: TextStyle(fontWeight: FontWeight.bold)),
                        Text('Rs ${(baseSalary + tripCommissions + earned).toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Month Trips
            const Text('Bookings & Trips Driven', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            trips.isEmpty
                ? const Card(child: ListTile(title: Text('No trips driven in this month.')))
                : Column(
                    children: trips.map((trip) {
                      final isDriver2 = trip['isDriver2'] as bool;
                      final double freight = trip['freight'];
                      return Card(
                        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                        child: ListTile(
                          leading: Icon(Icons.local_shipping, color: isDriver2 ? Colors.purple : Colors.blue),
                          title: Text('#${trip['trackingId']} - ${trip['party']}'),
                          subtitle: Text('Route: ${trip['from']} → ${trip['to']}\nType: ${isDriver2 ? 'Co-Driver (2nd)' : 'Primary Driver'}'),
                          trailing: Text('Rs ${freight.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      );
                    }).toList(),
                  ),
            const SizedBox(height: 20),

            // Month Payments
            const Text('Payment Vouchers', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            transactions.isEmpty
                ? const Card(child: ListTile(title: Text('No payouts logged for this month.')))
                : Column(
                    children: transactions.map((t) {
                      final double amt = t['amount'];
                      return Card(
                        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                        child: ListTile(
                          leading: const Icon(Icons.payment, color: Colors.green),
                          title: Text('${t['category']} (${t['voucher']})'),
                          subtitle: Text('Date: ${t['date']} | Account: ${t['account']}'),
                          trailing: Text('Rs ${amt.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                        ),
                      );
                    }).toList(),
                  ),
            const SizedBox(height: 24),
          ],
        );
      },
    );
  }

  Widget _buildRowItem(String label, double value, {bool isNegative = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          Text(
            '${isNegative ? "-" : ""} Rs ${value.toStringAsFixed(2)}',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: isNegative ? Colors.red : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Future<Map<String, dynamic>> _calculateDriverSalary(String driverName, String monthKey) async {
    double baseSalary = 0.0;
    double commissions = 0.0;
    double advances = 0.0;
    double paid = 0.0;

    final List<Map<String, dynamic>> trips = [];
    final List<Map<String, dynamic>> payoutLogs = [];

    // 1. Get Driver Base Salary Rate & Scheme
    final dSnap = await FirebaseFirestore.instance
        .collection('drivers')
        .where('name', isEqualTo: driverName)
        .limit(1)
        .get();

    if (dSnap.docs.isNotEmpty) {
      final data = dSnap.docs.first.data();
      final baseVal = data['salary'];
      if (baseVal is num) {
        baseSalary = baseVal.toDouble();
      } else {
        baseSalary = double.tryParse(baseVal?.toString() ?? '') ?? 0.0;
      }
    }

    // 2. Fetch bookings where the driver is primary driver OR secondary driver (driver2)
    final bSnap = await FirebaseFirestore.instance.collection('bookings').get();
    for (var doc in bSnap.docs) {
      final data = doc.data();
      final date = data['loadingDate'] ?? data['createdAt'] ?? '';
      if (date.toString().startsWith(monthKey)) {
        final d1 = data['driver']?.toString();
        final d2 = data['driver2']?.toString();

        if (d1 == driverName || d2 == driverName) {
          final isDriver2 = d2 == driverName;
          final freightVal = data['freight'];
          double freight = 0.0;
          if (freightVal is num) {
            freight = freightVal.toDouble();
          } else {
            freight = double.tryParse(freightVal?.toString() ?? '') ?? 0.0;
          }

          // If co-driver, calculate 50% commission or a standard rate.
          // In React, standard commissionRate is applied to total booking freight if they match.
          // Let's matching React: gross commissions from bookings driven
          double commRate = 0.0;
          if (dSnap.docs.isNotEmpty) {
            final rateVal = dSnap.docs.first.data()['commissionRate'];
            if (rateVal is num) {
              commRate = rateVal.toDouble();
            } else {
              commRate = double.tryParse(rateVal?.toString() ?? '') ?? 0.0;
            }
          }

          final tripComm = freight * (commRate / 100);
          commissions += tripComm;

          trips.add({
            'trackingId': data['trackingId'] ?? 'N/A',
            'party': data['party'] ?? 'Direct',
            'from': data['from'] ?? '',
            'to': data['to'] ?? '',
            'freight': freight,
            'isDriver2': isDriver2,
          });
        }
      }
    }

    // 3. Fetch Transactions/Vouchers for the driver (Advances and salary payouts)
    final tSnap = await FirebaseFirestore.instance.collection('transactions').get();
    for (var doc in tSnap.docs) {
      final data = doc.data();
      final date = data['date'] ?? data['createdAt'] ?? '';
      if (date.toString().startsWith(monthKey)) {
        final payee = (data['payeeName'] ?? data['partyName'] ?? '').toString();

        if (payee == driverName) {
          final category = (data['category'] ?? '').toString();
          final amountVal = data['amount'];
          double amount = 0.0;
          if (amountVal is num) {
            amount = amountVal.toDouble();
          } else {
            amount = double.tryParse(amountVal?.toString() ?? '') ?? 0.0;
          }

          if (category == 'Trip Advance') {
            advances += amount;
          } else if (category == 'Driver Salary' || data['deductionSource'] == 'driver_salary') {
            paid += amount;
          }

          payoutLogs.add({
            'voucher': data['voucherNo'] ?? 'N/A',
            'date': (data['date'] ?? '').toString(),
            'amount': amount,
            'category': category,
            'account': data['paymentAccount'] ?? 'Cash Account',
          });
        }
      }
    }

    final id = dSnap.docs.single.id;
    final start = DateTime.parse('$monthKey-01');
    final end = DateTime(start.year,start.month+1,0).toIso8601String().substring(0,10);
    final result = await ApiClient.instance.getJson('/api/finance/drivers/$id/summary',query:{'from':'$monthKey-01','to':end});
    final batte = result['salaryBreakdown'] as Map;
    if (batte['salaryType']=='fixed_batte') {
      baseSalary=(batte['fixedSalary'] as num).toDouble();
      commissions=0;
    }
    return {
      'driverId':id,
      'batte':batte,
      'baseSalary': baseSalary,
      'commissions': commissions,
      'advances': advances,
      'paid': paid,
      'trips': trips,
      'transactions': payoutLogs,
    };
  }
}
