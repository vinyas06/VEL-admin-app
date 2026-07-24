import 'package:flutter/material.dart';
import '../services/api_client.dart';

class CommissionRulesScreen extends StatefulWidget {
  const CommissionRulesScreen({super.key});

  @override
  State<CommissionRulesScreen> createState() => _CommissionRulesScreenState();
}

class _CommissionRulesScreenState extends State<CommissionRulesScreen> {
  List<Map<String, dynamic>> _rules = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = Map<String, dynamic>.from(
        await ApiClient.instance.getJson('/api/finance/commission-rules')
            as Map,
      );
      if (!mounted) return;
      setState(() {
        _rules = (response['items'] as List? ?? const [])
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _edit([Map<String, dynamic>? existing]) async {
    final name = TextEditingController(text: existing?['name']?.toString());
    final value = TextEditingController(
      text: existing?['commissionValue']?.toString(),
    );
    final category = TextEditingController(
      text: existing?['driverCategory']?.toString(),
    );
    final vehicle = TextEditingController(
      text: existing?['vehicleType']?.toString(),
    );
    final city = TextEditingController(text: existing?['city']?.toString());
    final service = TextEditingController(
      text: existing?['serviceType']?.toString(),
    );
    final trip = TextEditingController(
      text: existing?['tripType']?.toString(),
    );
    final from = TextEditingController(
      text: existing?['effectiveFrom']?.toString(),
    );
    final to = TextEditingController(
      text: existing?['effectiveTo']?.toString(),
    );
    final priority = TextEditingController(
      text: existing?['priority']?.toString() ?? '0',
    );
    var type = existing?['commissionType']?.toString() ?? 'percentage';
    var status = existing?['status']?.toString() ?? 'active';
    final formKey = GlobalKey<FormState>();

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'New commission rule' : 'Edit rule'),
          content: SizedBox(
            width: 520,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: name,
                      decoration: const InputDecoration(
                        labelText: 'Rule name',
                        border: OutlineInputBorder(),
                      ),
                      validator: (text) =>
                          text == null || text.trim().isEmpty
                          ? 'Rule name is required.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: type,
                            decoration: const InputDecoration(
                              labelText: 'Commission type',
                              border: OutlineInputBorder(),
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'percentage',
                                child: Text('Percentage'),
                              ),
                              DropdownMenuItem(
                                value: 'fixed',
                                child: Text('Fixed per trip'),
                              ),
                            ],
                            onChanged: (newValue) => setDialogState(
                              () => type = newValue ?? 'percentage',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: value,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: type == 'percentage'
                                  ? 'Percentage'
                                  : 'Fixed amount',
                              suffixText: type == 'percentage' ? '%' : '₹',
                              border: const OutlineInputBorder(),
                            ),
                            validator: (text) {
                              final number = double.tryParse(text ?? '');
                              if (number == null || number <= 0) {
                                return 'Enter a value above zero.';
                              }
                              if (type == 'percentage' && number > 100) {
                                return 'Cannot exceed 100%.';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Optional scope — blank means all',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...[
                      (category, 'Driver category'),
                      (vehicle, 'Vehicle type'),
                      (city, 'City (origin or destination)'),
                      (service, 'Service type'),
                      (trip, 'Trip type'),
                    ].map(
                      (field) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: TextFormField(
                          controller: field.$1,
                          decoration: InputDecoration(
                            labelText: field.$2,
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: from,
                            decoration: const InputDecoration(
                              labelText: 'Effective from (YYYY-MM-DD)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: to,
                            decoration: const InputDecoration(
                              labelText: 'Effective to (optional)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: priority,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Priority',
                              helperText: 'Higher wins when scope is equally specific.',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: status,
                            decoration: const InputDecoration(
                              labelText: 'Status',
                              border: OutlineInputBorder(),
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'active',
                                child: Text('Active'),
                              ),
                              DropdownMenuItem(
                                value: 'inactive',
                                child: Text('Inactive'),
                              ),
                            ],
                            onChanged: (newValue) =>
                                status = newValue ?? 'active',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                Navigator.pop(dialogContext, {
                  if (existing != null) 'id': existing['id'],
                  'name': name.text.trim(),
                  'commissionType': type,
                  'commissionValue': double.parse(value.text),
                  'driverCategory': category.text.trim(),
                  'vehicleType': vehicle.text.trim(),
                  'city': city.text.trim(),
                  'serviceType': service.text.trim(),
                  'tripType': trip.text.trim(),
                  'effectiveFrom': from.text.trim(),
                  'effectiveTo': to.text.trim(),
                  'priority': int.tryParse(priority.text) ?? 0,
                  'status': status,
                });
              },
              child: const Text('Save rule'),
            ),
          ],
        ),
      ),
    );
    for (final controller in [
      name,
      value,
      category,
      vehicle,
      city,
      service,
      trip,
      from,
      to,
      priority,
    ]) {
      controller.dispose();
    }
    if (result == null) return;
    setState(() => _loading = true);
    try {
      await ApiClient.instance.postJson(
        '/api/finance/commission-rules',
        result,
        idempotencyKey:
            'admin-rule-${DateTime.now().microsecondsSinceEpoch}-${result['id'] ?? 'new'}',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Commission rule saved.')));
      await _load();
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Driver Commission Rules')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _loading ? null : () => _edit(),
        icon: const Icon(Icons.add),
        label: const Text('New rule'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Card(
              child: ListTile(
                leading: Icon(Icons.rule),
                title: Text('Most-specific active rule wins'),
                subtitle: Text(
                  'Scope by driver category, vehicle, city, service, or trip type. '
                  'Priority breaks ties. Unmatched trips use the driver default rate.',
                ),
              ),
            ),
            if (_loading) const LinearProgressIndicator(),
            if (_error != null)
              Card(
                color: Theme.of(context).colorScheme.errorContainer,
                child: ListTile(title: Text(_error!)),
              ),
            if (!_loading && _rules.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text('No commission rules configured.')),
              ),
            ..._rules.map((rule) {
              final scopes = [
                rule['driverCategory'],
                rule['vehicleType'],
                rule['city'],
                rule['serviceType'],
                rule['tripType'],
              ].where((value) => value?.toString().isNotEmpty == true).join(' · ');
              final percentage = rule['commissionType'] == 'percentage';
              return Card(
                child: ListTile(
                  onTap: () => _edit(rule),
                  leading: CircleAvatar(
                    child: Icon(
                      percentage ? Icons.percent : Icons.currency_rupee,
                    ),
                  ),
                  title: Text(rule['name']?.toString() ?? 'Commission rule'),
                  subtitle: Text(
                    '${scopes.isEmpty ? 'All matching trips' : scopes}\n'
                    'Priority ${rule['priority'] ?? 0} · ${rule['status']}',
                  ),
                  isThreeLine: true,
                  trailing: Text(
                    percentage
                        ? '${rule['commissionValue']}%'
                        : '₹${rule['commissionValue']} / trip',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 72),
          ],
        ),
      ),
    );
  }
}
