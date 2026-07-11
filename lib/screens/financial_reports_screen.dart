import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class FinancialReportsScreen extends StatelessWidget {
  const FinancialReportsScreen({super.key});

  double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _money(double value) => 'Rs ${value.toStringAsFixed(0)}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Financial Reports')),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('bookings').snapshots(),
        builder: (context, bookingsSnapshot) {
          if (bookingsSnapshot.hasError) {
            return const Center(child: Text('Error loading reports'));
          }
          if (!bookingsSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final bookings = bookingsSnapshot.data!.docs
              .map((doc) => doc.data() as Map<String, dynamic>)
              .toList();

          final totalFreight = bookings.fold<double>(
            0,
            (total, booking) => total + _toDouble(booking['freight']),
          );
          final collected = bookings.fold<double>(
            0,
            (total, booking) => total + _toDouble(booking['collectedAmount']),
          );
          final activeTrips = bookings
              .where(
                (booking) => (booking['status'] ?? '') != 'Booking Completed',
              )
              .length;
          final completedTrips = bookings
              .where(
                (booking) => (booking['status'] ?? '') == 'Booking Completed',
              )
              .length;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _ReportCard(
                title: 'Total Freight',
                value: _money(totalFreight),
                icon: Icons.payments_outlined,
                color: Colors.green,
              ),
              _ReportCard(
                title: 'Payment Collected',
                value: _money(collected),
                icon: Icons.account_balance_wallet_outlined,
                color: Colors.indigo,
              ),
              _ReportCard(
                title: 'Active Trips',
                value: activeTrips.toString(),
                icon: Icons.local_shipping_outlined,
                color: Colors.orange,
              ),
              _ReportCard(
                title: 'Completed Trips',
                value: completedTrips.toString(),
                icon: Icons.task_alt,
                color: Colors.teal,
              ),
              const SizedBox(height: 12),
              const Text(
                'Recent Collections',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...bookings
                  .where((booking) => _toDouble(booking['collectedAmount']) > 0)
                  .take(10)
                  .map(
                    (booking) => Card(
                      child: ListTile(
                        leading: const Icon(Icons.receipt_long),
                        title: Text('#${booking['trackingId'] ?? 'Trip'}'),
                        subtitle: Text(
                          '${booking['driver'] ?? 'Driver'} - ${booking['paymentMode'] ?? 'Payment'}',
                        ),
                        trailing: Text(
                          _money(_toDouble(booking['collectedAmount'])),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.12),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: Colors.grey)),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
