import 'package:flutter/services.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  final List<String> _collections = [
    'bookings',
    'vehicles',
    'drivers',
    'parties',
    'transactions',
    'estimates',
    'loans',
    'accounts'
  ];

  final Map<String, int> _counts = {};
  bool _isLoadingCounts = true;
  bool _isBackingUp = false;

  @override
  void initState() {
    super.initState();
    _loadCounts();
  }

  Future<void> _loadCounts() async {
    try {
      for (var col in _collections) {
        final snap = await FirebaseFirestore.instance.collection(col).get();
        _counts[col] = snap.docs.length;
      }
      if (!mounted) return;
      setState(() {
        _isLoadingCounts = false;
      });
    } catch (e) {
      debugPrint("Backup count error: $e");
      if (!mounted) return;
      setState(() {
        _isLoadingCounts = false;
      });
    }
  }

  Future<void> _triggerBackup() async {
    setState(() => _isBackingUp = true);
    try {
      final Map<String, dynamic> backupData = {};
      for (var col in _collections) {
        final snap = await FirebaseFirestore.instance.collection(col).get();
        backupData[col] = snap.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList();
      }

      // Convert backupData to JSON string
      final jsonString = jsonEncode(backupData, toEncodable: (value) {
        if (value is Timestamp) return value.toDate().toUtc().toIso8601String();
        if (value is GeoPoint) return {'latitude': value.latitude, 'longitude': value.longitude};
        if (value is DocumentReference) return value.path;
        throw FormatException('Unsupported value in export.');
      });
      final saved = await const MethodChannel('vel/export').invokeMethod<bool>('save', jsonString);
      if (saved != true) return;
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Export saved'),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('The listed collections were saved as unencrypted JSON. Keep the file private.'),
                  const SizedBox(height: 12),
                  Text('Export size: ${(utf8.encode(jsonString).length / 1024).toStringAsFixed(1)} KB'),
                  const SizedBox(height: 6),
                  const Text('Files and attachments are not included.'),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Backup failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _isBackingUp = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Data export')),
      body: _isLoadingCounts
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Record counts · Exports contain private data', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView.builder(
                      itemCount: _collections.length,
                      itemBuilder: (context, index) {
                        final col = _collections[index];
                        final count = _counts[col] ?? 0;
                        return Card(
                          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                          child: ListTile(
                            leading: const Icon(Icons.table_chart, color: Colors.blueAccent),
                            title: Text(col.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w600)),
                            trailing: Chip(label: Text('$count records')),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _isBackingUp ? null : _triggerBackup,
                      icon: _isBackingUp
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.cloud_download, color: Colors.white),
                      label: const Text('Export listed records (Android)', style: TextStyle(fontSize: 16, color: Colors.white)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
    );
  }
}
