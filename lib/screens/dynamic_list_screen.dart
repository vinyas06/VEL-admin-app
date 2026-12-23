import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dynamic_form_screen.dart';
import 'create_booking_screen.dart';
import 'add_agent_screen.dart';

class DynamicListScreen extends StatefulWidget {
  final String collection;
  final String title;
  final String listType; // 'estimates', 'odoLogs', 'vehicles', 'drivers', 'parties', 'agents', 'liveTrips', 'tripwiseReceipts', 'transactions', 'loans', 'approveExpenses', 'consolidatedBill', 'familyCreditDebit', 'driverAdvances'

  const DynamicListScreen({
    super.key,
    required this.collection,
    required this.title,
    required this.listType,
  });

  factory DynamicListScreen.estimates() => const DynamicListScreen(
        collection: 'estimates',
        title: 'Estimates List',
        listType: 'estimates',
      );

  factory DynamicListScreen.odoLogs() => const DynamicListScreen(
        collection: 'truck_odo_logs',
        title: 'Odometer Logs',
        listType: 'odoLogs',
      );

  factory DynamicListScreen.vehicles() => const DynamicListScreen(
        collection: 'vehicles',
        title: 'Vehicle Fleet',
        listType: 'vehicles',
      );

  factory DynamicListScreen.drivers() => const DynamicListScreen(
        collection: 'drivers',
        title: 'Driver Accounts',
        listType: 'drivers',
      );

  factory DynamicListScreen.parties() => const DynamicListScreen(
        collection: 'parties',
        title: 'Customer Parties',
        listType: 'parties',
      );

  factory DynamicListScreen.agents() => const DynamicListScreen(
        collection: 'portal_users',
        title: 'Commission Agents',
        listType: 'agents',
      );

  factory DynamicListScreen.liveTrips() => const DynamicListScreen(
        collection: 'bookings',
        title: 'Live Trips (Transit)',
        listType: 'liveTrips',
      );

  factory DynamicListScreen.tripwiseReceipts() => const DynamicListScreen(
        collection: 'bookings',
        title: 'Tripwise Receipts',
        listType: 'tripwiseReceipts',
      );

  factory DynamicListScreen.transactions() => const DynamicListScreen(
        collection: 'transactions',
        title: 'Transactions Ledger',
        listType: 'transactions',
      );

  factory DynamicListScreen.loans() => const DynamicListScreen(
        collection: 'loans',
        title: 'Loans & EMI Trackers',
        listType: 'loans',
      );

  factory DynamicListScreen.approveExpenses() => const DynamicListScreen(
        collection: 'driver_submissions',
        title: 'Approve Driver Expenses',
        listType: 'approveExpenses',
      );

  factory DynamicListScreen.consolidatedBill() => const DynamicListScreen(
        collection: 'bookings',
        title: 'Consolidated Billing',
        listType: 'consolidatedBill',
      );

  factory DynamicListScreen.familyCreditDebit() => const DynamicListScreen(
        collection: 'transactions',
        title: 'Family Credit / Debit',
        listType: 'familyCreditDebit',
      );

  factory DynamicListScreen.driverAdvances() => const DynamicListScreen(
        collection: 'transactions',
        title: 'Driver Trip Advances',
        listType: 'driverAdvances',
      );

  @override
  State<DynamicListScreen> createState() => _DynamicListScreenState();
}

class _SettingsDeleteDialog extends StatelessWidget {
  final String title;
  final VoidCallback onDelete;
  final bool softDelete;
  const _SettingsDeleteDialog({
    required this.title,
    required this.onDelete,
    this.softDelete = false,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(softDelete ? 'Cancel entry?' : 'Delete entry?'),
      content: Text(
        softDelete
            ? 'Cancel "$title"? The record remains in the audit trail.'
            : 'Are you sure you want to permanently delete "$title"?',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () {
            onDelete();
            Navigator.pop(context);
          },
          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
          child: Text(
            softDelete ? 'Cancel entry' : 'Delete',
            style: const TextStyle(color: Colors.white),
          ),
        ),
      ],
    );
  }
}

class _DynamicListScreenState extends State<DynamicListScreen> {
  String _searchQuery = "";
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Widget? _getAddFAB(BuildContext context) {
    switch (widget.listType) {
      case 'estimates':
        return FloatingActionButton(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DynamicFormScreen.estimate())),
          child: const Icon(Icons.add),
        );
      case 'odoLogs':
        return FloatingActionButton(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DynamicFormScreen.odoLog())),
          child: const Icon(Icons.add),
        );
      case 'vehicles':
        return FloatingActionButton(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DynamicFormScreen.vehicle())),
          child: const Icon(Icons.add),
        );
      case 'drivers':
        return FloatingActionButton(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DynamicFormScreen.driver())),
          child: const Icon(Icons.add),
        );
      case 'parties':
        return FloatingActionButton(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DynamicFormScreen.party())),
          child: const Icon(Icons.add),
        );
      case 'agents':
        return FloatingActionButton(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddAgentScreen())),
          child: const Icon(Icons.add),
        );
      case 'liveTrips':
        return FloatingActionButton(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateBookingScreen())),
          child: const Icon(Icons.add),
        );
      case 'loans':
        return FloatingActionButton(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DynamicFormScreen.loan())),
          child: const Icon(Icons.add),
        );
      case 'familyCreditDebit':
        return FloatingActionButton(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DynamicFormScreen.familyCreditDebit())),
          child: const Icon(Icons.add),
        );
      default:
        return null;
    }
  }

  Stream<QuerySnapshot> _getFirestoreStream() {
    final firestore = FirebaseFirestore.instance;
    switch (widget.listType) {
      case 'liveTrips':
        return firestore
            .collection('bookings')
            .where('status', isNotEqualTo: 'Booking Completed')
            .snapshots();
      case 'approveExpenses':
        return firestore.collection('driver_submissions').snapshots();
      case 'familyCreditDebit':
        return firestore
            .collection('transactions')
            .where('category', isEqualTo: 'Family Credit/Debit')
            .snapshots();
      case 'driverAdvances':
        return firestore
            .collection('transactions')
            .where('category', isEqualTo: 'Trip Advance')
            .snapshots();
      case 'agents':
        return firestore.collection('portal_users').snapshots();
      default:
        return firestore.collection(widget.collection).snapshots();
    }
  }

  // Study: Standard dynamic matching and logic from web erp pages
  bool _filterItem(Map<String, dynamic> data) {
    if (widget.listType == 'approveExpenses') {
      final status = (data['status'] ?? 'pending').toString().toLowerCase();
      if (status != 'pending' && status != 'pending approval') return false;
    }
    if (_searchQuery.isEmpty) return true;
    final query = _searchQuery.toLowerCase();

    // Check generic fields commonly searchable
    final name = (data['name'] ?? '').toString().toLowerCase();
    final number = (data['number'] ?? '').toString().toLowerCase();
    final partyName = (data['party'] ?? data['partyName'] ?? data['customerName'] ?? '').toString().toLowerCase();
    final driver = (data['driver'] ?? '').toString().toLowerCase();
    final driver2 = (data['driver2'] ?? '').toString().toLowerCase(); // 🔥 Second Driver Use Case
    final trackingId = (data['trackingId'] ?? data['estimateId'] ?? data['voucherNo'] ?? '').toString().toLowerCase();
    final category = (data['category'] ?? '').toString().toLowerCase();

    return name.contains(query) ||
        number.contains(query) ||
        partyName.contains(query) ||
        driver.contains(query) ||
        driver2.contains(query) || // Search matches second driver as well!
        trackingId.contains(query) ||
        category.contains(query);
  }

  Future<void> _deleteDoc(String docId) async {
    try {
      final isFinancial = const {
        'transactions',
        'driver_submissions',
        'loans',
      }.contains(widget.collection);
      if (isFinancial) {
        await FirebaseFirestore.instance
            .collection(widget.collection)
            .doc(docId)
            .update({
              'status': 'cancelled',
              'isDeleted': true,
              'cancelledAt': DateTime.now().toUtc().toIso8601String(),
              'cancellationReason': 'Cancelled from Admin app',
            });
      } else {
        await FirebaseFirestore.instance
            .collection(widget.collection)
            .doc(docId)
            .delete();
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isFinancial
                  ? 'Entry cancelled and retained for audit.'
                  : 'Item deleted successfully',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Delete failed: $e')));
      }
    }
  }

  void _handleApproveExpense(String docId, Map<String, dynamic> data) async {
    try {
      final firestore = FirebaseFirestore.instance;
      final submissionRef = firestore.collection('driver_submissions').doc(docId);
      final transactionRef = firestore.collection('transactions').doc();
      await firestore.runTransaction((transaction) async {
        final current = await transaction.get(submissionRef);
        if (!current.exists) throw Exception('Submission no longer exists.');
        final currentData = current.data()!;
        if (!const ['pending', 'pending approval'].contains((currentData['status'] ?? 'pending').toString().toLowerCase())) {
          throw Exception('This submission has already been decided.');
        }
        final now = DateTime.now().toUtc().toIso8601String();
        transaction.update(submissionRef, {
          'status': 'approved',
          'updatedAt': now,
          'approvedAt': now,
          'approvedTransactionId': transactionRef.id,
        });
        transaction.set(transactionRef, {
          'voucherNo':
              'DRV-${currentData['driverName'] ?? 'EXP'}-${DateTime.now().millisecondsSinceEpoch}',
          'date': currentData['date'] ?? now.substring(0, 10),
          'bookingId': currentData['bookingId'] ?? '',
          'attachments': currentData['attachments'] ?? [],
          'payeeName': currentData['driverName'] ?? 'Driver',
          'driverName': currentData['driverName'] ?? 'Driver',
          'amount': currentData['amount'] ?? 0,
          'category': currentData['category'] ?? 'Driver Expense',
          'notes':
              currentData['notes'] ?? 'Driver submitted expense approved',
          'paymentAccount': currentData['paymentAccount'] ?? 'Cash Account',
          'deductionSource': currentData['deductionSource'],
          'sourceSubmissionId': docId,
          'type': 'OUT',
          'status': 'approved',
          'createdAt': now,
        });
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Expense Approved & Ledger updated!')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Operation failed: $e')));
      }
    }
  }

  void _handleRejectExpense(String docId) async {
    try {
      final db = FirebaseFirestore.instance;
      final ref = db.collection('driver_submissions').doc(docId);
      await db.runTransaction((tx) async {
        final current = await tx.get(ref);
        if (!current.exists || !const ['pending', 'pending approval'].contains((current.data()?['status'] ?? 'pending').toString().toLowerCase())) {
          throw Exception('This submission has already been decided.');
        }
        tx.update(ref, {'status':'rejected','updatedAt':DateTime.now().toUtc().toIso8601String()});
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Expense Rejected')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Operation failed: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60.0),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search items...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() {
                            _searchQuery = "";
                            _searchCtrl.clear();
                          });
                        },
                      )
                    : null,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                filled: true,
                fillColor: Theme.of(context).brightness == Brightness.dark
                    ? Colors.grey.shade900
                    : Colors.grey.shade200,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
              onChanged: (val) {
                setState(() {
                  _searchQuery = val;
                });
              },
            ),
          ),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _getFirestoreStream(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Error loading database records.'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          var docs = snapshot.data!.docs;

          // Filter for Agents if listType == 'agents'
          if (widget.listType == 'agents') {
            docs = docs.where((doc) {
              final data = doc.data() as Map<String, dynamic>;
              final role = (data['role'] ?? data['requestedRole'] ?? '').toString().toLowerCase();
              return role.contains('agent');
            }).toList();
          }

          final filteredDocs = docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return _filterItem(data);
          }).toList();

          if (filteredDocs.isEmpty) {
            return const Center(child: Text('No matching records found.'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: filteredDocs.length,
            itemBuilder: (context, index) {
              final doc = filteredDocs[index];
              final data = doc.data() as Map<String, dynamic>;
              final docId = doc.id;

              return _buildListCard(data, docId);
            },
          );
        },
      ),
      floatingActionButton: _getAddFAB(context),
    );
  }

  Widget _buildListCard(Map<String, dynamic> data, String docId) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Helper functions
    String getField(String key, {String def = 'N/A'}) =>
        (data[key] ?? def).toString();
    double getDouble(String key) {
      final val = data[key];
      if (val is num) return val.toDouble();
      return double.tryParse(val?.toString() ?? '') ?? 0;
    }

    Widget cardBody;

    switch (widget.listType) {
      case 'estimates':
        cardBody = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(getField('estimateId'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: Colors.purple.shade100, borderRadius: BorderRadius.circular(8)),
                  child: Text(getField('status'), style: TextStyle(color: Colors.purple.shade900, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Party: ${getField('party')}', style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.arrow_forward_outlined, size: 16, color: Colors.blue),
                const SizedBox(width: 4),
                Expanded(child: Text('${getField('from')} → ${getField('to')}', maxLines: 1, overflow: TextOverflow.ellipsis)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Date: ${getField('dateRequested')}'),
                Text(
                  'Rs ${getDouble('freight').toStringAsFixed(0)}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.green),
                ),
              ],
            ),
          ],
        );
        break;

      case 'odoLogs':
        cardBody = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(getField('vehicleNumber'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Text(getField('date'), style: const TextStyle(color: Colors.grey)),
              ],
            ),
            const SizedBox(height: 8),
            Text('Driver Name: ${getField('driverName')}', style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(
              'Odometer Reading: ${getField('odometerReading')} KM',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.indigo),
            ),
            if (data['notes'] != null && data['notes'].toString().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('Notes: ${getField('notes')}', style: const TextStyle(fontStyle: FontStyle.italic)),
            ]
          ],
        );
        break;

      case 'vehicles':
        final insurance = getField('insuranceExpiry');
        final permit = getField('permitExpiry');
        cardBody = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(getField('number'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: getField('status') == 'active' ? Colors.green.shade100 : Colors.red.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    getField('status').toUpperCase(),
                    style: TextStyle(
                      color: getField('status') == 'active' ? Colors.green.shade900 : Colors.red.shade900,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Model: ${getField('makeModel')} - Type: ${getField('type')}'),
            const SizedBox(height: 4),
            Text('Capacity: ${getField('capacity')} Tons - Owner: ${getField('owner')}'),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Insurance: ${insurance.length > 10 ? insurance.substring(0, 10) : insurance}'),
                Text('Permit: ${permit.length > 10 ? permit.substring(0, 10) : permit}'),
              ],
            ),
          ],
        );
        break;

      case 'drivers':
        cardBody = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(getField('name'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: getField('status') == 'active' ? Colors.green.shade100 : Colors.red.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    getField('status').toUpperCase(),
                    style: TextStyle(
                      color: getField('status') == 'active' ? Colors.green.shade900 : Colors.red.shade900,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Phone: ${getField('phone')}'),
            const SizedBox(height: 4),
            Text('DL No: ${getField('licenseNumber')}'),
            const SizedBox(height: 4),
            Text('Salary: Rs ${getDouble('salary').toStringAsFixed(0)}'),
          ],
        );
        break;

      case 'parties':
        cardBody = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(getField('name'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 6),
            Text('Phone: ${getField('phone')}'),
            const SizedBox(height: 4),
            Text('Email: ${getField('email')}'),
            const SizedBox(height: 4),
            Text('GSTIN: ${getField('gstNumber')}'),
          ],
        );
        break;

      case 'agents':
        cardBody = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(getField('username'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: Colors.teal.shade100, borderRadius: BorderRadius.circular(8)),
                  child: Text(getField('role').toUpperCase(), style: TextStyle(color: Colors.teal.shade900, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Name: ${getField('name')}'),
            const SizedBox(height: 4),
            Text('Phone: ${getField('phone')}'),
            const SizedBox(height: 4),
            Text('Email: ${getField('email')}'),
          ],
        );
        break;

      case 'liveTrips':
        cardBody = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('#${getField('trackingId')}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: Colors.orange.shade100, borderRadius: BorderRadius.circular(8)),
                  child: Text(
                    getField('status').toUpperCase(),
                    style: TextStyle(color: Colors.orange.shade900, fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Vehicle: ${getField('vehicleNumber')} (${getField('vehicle')})'),
            const SizedBox(height: 4),
            // 🔥 Studies of second driver co-driver matching
            Text('Driver: ${getField('driver')} ${getField('driver2') == 'None' || getField('driver2').isEmpty ? '' : '(Co-Driver: ${getField('driver2')})'}'),
            const SizedBox(height: 6),
            Text('From: ${getField('from')}'),
            Text('To: ${getField('to')}'),
          ],
        );
        break;

      case 'tripwiseReceipts':
        cardBody = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('#${getField('trackingId')}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Text(getField('loadingDate'), style: const TextStyle(color: Colors.grey)),
              ],
            ),
            const SizedBox(height: 8),
            Text('Customer: ${getField('party')}', style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Freight: Rs ${getDouble('freight').toStringAsFixed(0)}'),
                Text('Advance: Rs ${getDouble('advance').toStringAsFixed(0)}', style: const TextStyle(color: Colors.orange)),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Payment: ${getField('paymentMode')}'),
                Text('Status: ${getField('status')}', style: const TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
          ],
        );
        break;

      case 'transactions':
        final type = getField('type').toUpperCase();
        final isExpense = type == 'EXPENSE' || type == 'OUT';
        cardBody = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(getField('voucherNo'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Text(
                  isExpense ? '- Rs ${getDouble('amount').toStringAsFixed(0)}' : '+ Rs ${getDouble('amount').toStringAsFixed(0)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: isExpense ? Colors.red : Colors.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Category: ${getField('category')}'),
                Text(getField('date')),
              ],
            ),
            const SizedBox(height: 4),
            Text('Party/Payee: ${getField('partyName') == 'N/A' ? getField('payeeName') : getField('partyName')}'),
            const SizedBox(height: 4),
            Text('Account: ${getField('paymentAccount')}'),
            if (data['notes'] != null && data['notes'].toString().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('Notes: ${getField('notes')}', style: const TextStyle(fontStyle: FontStyle.italic)),
            ]
          ],
        );
        break;

      case 'loans':
        cardBody = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(getField('loanName'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: Colors.amber.shade100, borderRadius: BorderRadius.circular(8)),
                  child: Text(getField('status'), style: TextStyle(color: Colors.amber.shade900, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Lender: ${getField('lender')}'),
            const SizedBox(height: 4),
            Text('Loan Amount: Rs ${getDouble('loanAmount').toStringAsFixed(0)}'),
            const SizedBox(height: 4),
            Text('Monthly EMI: Rs ${getDouble('emiAmount').toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        );
        break;

      case 'approveExpenses':
        cardBody = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(getField('driverName'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Text(
                  'Rs ${getDouble('amount').toStringAsFixed(0)}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.blueAccent),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Category: ${getField('category')}'),
            const SizedBox(height: 4),
            Text('Notes: ${getField('notes')}'),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _handleRejectExpense(docId),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade100, elevation: 0),
                    child: const Text('Reject', style: TextStyle(color: Colors.red)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _handleApproveExpense(docId, data),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.green.shade100, elevation: 0),
                    child: const Text('Approve', style: TextStyle(color: Colors.green)),
                  ),
                ),
              ],
            ),
          ],
        );
        break;

      case 'consolidatedBill':
        cardBody = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(getField('party'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Text('#${getField('trackingId')}', style: const TextStyle(color: Colors.grey)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Vehicle: ${getField('vehicleNumber')}'),
                Text('Route: ${getField('from')} → ${getField('to')}'),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Distance: ${getField('billingDistance')} KM'),
                Text(
                  'Freight: Rs ${getDouble('freight').toStringAsFixed(0)}',
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
                ),
              ],
            ),
          ],
        );
        break;

      case 'familyCreditDebit':
        final isCredit = getField('type') == 'IN' || getField('type') == 'CREDIT';
        cardBody = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(getField('familyName', def: 'Family Member'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Text(
                  isCredit ? '+ Rs ${getDouble('amount').toStringAsFixed(0)}' : '- Rs ${getDouble('amount').toStringAsFixed(0)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: isCredit ? Colors.green : Colors.red,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Type: ${isCredit ? 'Credit (Deposit)' : 'Debit (Paid)'}'),
                Text(getField('date')),
              ],
            ),
            const SizedBox(height: 4),
            Text('Account: ${getField('paymentAccount')}'),
            if (data['notes'] != null && data['notes'].toString().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('Notes: ${getField('notes')}', style: const TextStyle(fontStyle: FontStyle.italic)),
            ]
          ],
        );
        break;

      case 'driverAdvances':
        cardBody = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(getField('payeeName', def: 'Driver'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Text(
                  'Rs ${getDouble('amount').toStringAsFixed(0)}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.orange),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Voucher: ${getField('voucherNo')}'),
                Text(getField('date')),
              ],
            ),
            const SizedBox(height: 4),
            Text('Reference: ${getField('referenceNo')}'),
          ],
        );
        break;

      default:
        cardBody = Text(data.toString());
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.only(bottom: 16),
      color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: cardBody,
          ),
          // Delete option for admin (available for list types that have add options)
          if (widget.listType != 'approveExpenses' && widget.listType != 'consolidatedBill')
            Positioned(
              top: 4,
              right: 4,
              child: IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.grey, size: 20),
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (context) => _SettingsDeleteDialog(
                      title: getField('name', def: getField('number', def: getField('estimateId', def: getField('voucherNo', def: docId)))),
                      onDelete: () => _deleteDoc(docId),
                      softDelete: const {
                        'transactions',
                        'driver_submissions',
                        'loans',
                      }.contains(widget.collection),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
