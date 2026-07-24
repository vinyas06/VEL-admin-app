import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DocumentAlertsScreen extends StatelessWidget {
  const DocumentAlertsScreen({super.key});

  int _daysLeft(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return 999;
    try {
      final expiry = DateTime.parse(dateStr);
      final today = DateTime.now();
      return expiry.difference(today).inDays;
    } catch (e) {
      return 999;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Document Expiry Alerts')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _fetchAlerts(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Error analyzing documents'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final alerts = snapshot.data!;

          if (alerts.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_circle_outline, color: Colors.green, size: 64),
                    SizedBox(height: 16),
                    Text(
                      'All Fleet & Driver Documents are Valid!',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 8),
                    Text('No documents are expiring within the next 30 days.', style: TextStyle(color: Colors.grey), textAlign: TextAlign.center),
                  ],
                ),
              ),
            );
          }

          // Sort alerts by days left (most urgent first)
          alerts.sort((a, b) => (a['daysLeft'] as int).compareTo(b['daysLeft'] as int));

          return ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: alerts.length,
            itemBuilder: (context, index) {
              final alert = alerts[index];
              final String title = alert['title'];
              final String docType = alert['docType'];
              final String expiryDate = alert['expiryDate'];
              final int days = alert['daysLeft'];
              final bool expired = days < 0;

              final Color tagColor = expired
                  ? Colors.red
                  : (days <= 7 ? Colors.deepOrange : Colors.orange);

              return Card(
                margin: const EdgeInsets.only(bottom: 12.0),
                color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: tagColor.withValues(alpha: 0.12),
                    child: Icon(expired ? Icons.error_outline : Icons.warning_amber_rounded, color: tagColor),
                  ),
                  title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  subtitle: Text('Document: $docType | Expiring: $expiryDate', style: const TextStyle(fontSize: 12)),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: tagColor, borderRadius: BorderRadius.circular(8)),
                    child: Text(
                      expired ? 'EXPIRED' : '$days Days Left',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<List<Map<String, dynamic>>> _fetchAlerts() async {
    final List<Map<String, dynamic>> alerts = [];

    // 1. Scan Vehicles for Expiries
    final vSnap = await FirebaseFirestore.instance.collection('vehicles').get();
    for (var doc in vSnap.docs) {
      final data = doc.data();
      final String vNum = data['number'] ?? 'Vehicle';

      // Insurance
      final insDays = _daysLeft(data['insuranceExpiry']);
      if (insDays <= 30) {
        alerts.add({
          'title': 'Vehicle $vNum',
          'docType': 'Insurance Policy',
          'expiryDate': data['insuranceExpiry'] ?? 'N/A',
          'daysLeft': insDays,
        });
      }

      // Permit
      final permitDays = _daysLeft(data['permitExpiry']);
      if (permitDays <= 30) {
        alerts.add({
          'title': 'Vehicle $vNum',
          'docType': 'Road Permit',
          'expiryDate': data['permitExpiry'] ?? 'N/A',
          'daysLeft': permitDays,
        });
      }

      // Fitness Certificate
      final fitDays = _daysLeft(data['fitnessExpiry']);
      if (fitDays <= 30) {
        alerts.add({
          'title': 'Vehicle $vNum',
          'docType': 'Fitness Certificate',
          'expiryDate': data['fitnessExpiry'] ?? 'N/A',
          'daysLeft': fitDays,
        });
      }

      // PUC
      final pucDays = _daysLeft(data['pucExpiry']);
      if (pucDays <= 30) {
        alerts.add({
          'title': 'Vehicle $vNum',
          'docType': 'PUC Certificate',
          'expiryDate': data['pucExpiry'] ?? 'N/A',
          'daysLeft': pucDays,
        });
      }
    }

    // 2. Scan Drivers for DL Expiries
    final dSnap = await FirebaseFirestore.instance.collection('drivers').get();
    for (var doc in dSnap.docs) {
      final data = doc.data();
      final String dName = data['name'] ?? 'Driver';

      final dlDays = _daysLeft(data['licenseExpiry']);
      if (dlDays <= 30) {
        alerts.add({
          'title': 'Driver $dName',
          'docType': 'Driving License',
          'expiryDate': data['licenseExpiry'] ?? 'N/A',
          'daysLeft': dlDays,
        });
      }
    }

    return alerts;
  }
}
