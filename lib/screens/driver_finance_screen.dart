import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/driver_finance_summary.dart';
import '../services/api_client.dart';

class DriverFinanceScreen extends StatefulWidget {
  const DriverFinanceScreen({super.key});

  @override
  State<DriverFinanceScreen> createState() => _DriverFinanceScreenState();
}

class _DriverFinanceScreenState extends State<DriverFinanceScreen> {
  final _api = ApiClient.instance;
  List<Map<String, String>> _drivers = [];
  String? _driverId;
  DriverFinanceSummary? _summary;
  List<Map<String, dynamic>> _ledger = [];
  DateTimeRange _range = DateTimeRange(
    start: DateTime(DateTime.now().year, DateTime.now().month, 1),
    end: DateTime(DateTime.now().year, DateTime.now().month + 1, 0),
  );
  bool _loading = true;
  String? _error;
  int _page = 1;
  int _totalPages = 1;

  @override
  void initState() {
    super.initState();
    _loadDrivers();
  }

  String _date(DateTime value) => value.toIso8601String().substring(0, 10);

  String _money(num value) {
    final fixed = value.toStringAsFixed(2);
    final parts = fixed.split('.');
    final formatted = parts.first.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{2})+\d$)'),
      (match) => '${match[1]},',
    );
    return '₹$formatted.${parts.last}';
  }

  Future<void> _loadDrivers() async {
    try {
      final snap = await FirebaseFirestore.instance.collection('drivers').get();
      final drivers = snap.docs
          .map(
            (doc) => {
              'id': doc.id,
              'name': doc.data()['name']?.toString() ?? 'Unnamed driver',
            },
          )
          .toList()
        ..sort((a, b) => a['name']!.compareTo(b['name']!));
      if (!mounted) return;
      setState(() {
        _drivers = drivers;
        _driverId = drivers.isEmpty ? null : drivers.first['id'];
      });
      await _loadFinance();
    } catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Could not load drivers: $error';
        });
      }
    }
  }

  Future<void> _loadFinance() async {
    if (_driverId == null) {
      setState(() => _loading = false);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    final query = {
      'from': _date(_range.start),
      'to': _date(_range.end),
    };
    try {
      final responses = await Future.wait([
        _api.getJson('/api/finance/drivers/$_driverId/summary', query: query),
        _api.getJson(
          '/api/finance/drivers/$_driverId/ledger',
          query: {...query, 'page': '$_page', 'limit': '50'},
        ),
      ]);
      final summary = DriverFinanceSummary.fromJson(
        Map<String, dynamic>.from(responses.first as Map),
      );
      final ledgerResponse = Map<String, dynamic>.from(responses.last as Map);
      if (!mounted) return;
      setState(() {
        _summary = summary;
        _ledger = (ledgerResponse['items'] as List? ?? const [])
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
        _totalPages =
            int.tryParse(ledgerResponse['totalPages']?.toString() ?? '') ?? 1;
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

  Future<void> _pickRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: _range,
    );
    if (picked == null) return;
    setState(() {
      _range = picked;
      _page = 1;
    });
    await _loadFinance();
  }

  String _idempotencyKey(String action) =>
      'admin-$action-${DateTime.now().microsecondsSinceEpoch}-${_driverId.hashCode.abs()}';

  Future<void> _showEntryDialog(String action) async {
    final amount = TextEditingController();
    final reference = TextEditingController();
    final remarks = TextEditingController();
    final proof = TextEditingController();
    final installments = TextEditingController(text: '2');
    String paymentMode = 'Cash';
    String recoveryMode = 'one_time';
    String adjustmentDirection = 'credit';
    String adjustmentKind = 'adjustment';
    final formKey = GlobalKey<FormState>();
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(_actionTitle(action)),
          content: SizedBox(
            width: 460,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: amount,
                      autofocus: true,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Amount',
                        prefixText: '₹ ',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final parsed = double.tryParse(value ?? '');
                        return parsed == null || parsed <= 0
                            ? 'Enter an amount greater than zero.'
                            : null;
                      },
                    ),
                    const SizedBox(height: 12),
                    if (action == 'advance')
                      DropdownButtonFormField<String>(
                        initialValue: recoveryMode,
                        decoration: const InputDecoration(
                          labelText: 'Recovery plan',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'one_time',
                            child: Text('One-time recovery'),
                          ),
                          DropdownMenuItem(
                            value: 'installments',
                            child: Text('Installments'),
                          ),
                        ],
                        onChanged: (value) => setDialogState(
                          () => recoveryMode = value ?? 'one_time',
                        ),
                      ),
                    if (action == 'advance' &&
                        recoveryMode == 'installments') ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: installments,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Number of installments',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          final parsed = int.tryParse(value ?? '');
                          return parsed == null || parsed < 2
                              ? 'Enter at least two installments.'
                              : null;
                        },
                      ),
                    ],
                    if (action == 'adjustment') ...[
                      DropdownButtonFormField<String>(
                        initialValue: adjustmentKind,
                        decoration: const InputDecoration(
                          labelText: 'Adjustment type',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'adjustment',
                            child: Text('General adjustment'),
                          ),
                          DropdownMenuItem(
                            value: 'bonus',
                            child: Text('Bonus'),
                          ),
                          DropdownMenuItem(
                            value: 'incentive',
                            child: Text('Incentive'),
                          ),
                          DropdownMenuItem(
                            value: 'penalty',
                            child: Text('Penalty'),
                          ),
                        ],
                        onChanged: (value) => setDialogState(
                          () => adjustmentKind = value ?? 'adjustment',
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (adjustmentKind == 'adjustment')
                        DropdownButtonFormField<String>(
                          initialValue: adjustmentDirection,
                          decoration: const InputDecoration(
                            labelText: 'Direction',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'credit',
                              child: Text('Credit / add payable'),
                            ),
                            DropdownMenuItem(
                              value: 'debit',
                              child: Text('Debit / deduct payable'),
                            ),
                          ],
                          onChanged: (value) =>
                              adjustmentDirection = value ?? 'credit',
                        ),
                    ],
                    if (action == 'advance' ||
                        action == 'deposit' ||
                        action == 'settlement') ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: paymentMode,
                        decoration: const InputDecoration(
                          labelText: 'Payment mode',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'Cash', child: Text('Cash')),
                          DropdownMenuItem(
                            value: 'Bank Transfer',
                            child: Text('Bank transfer'),
                          ),
                          DropdownMenuItem(value: 'UPI', child: Text('UPI')),
                          DropdownMenuItem(
                            value: 'Cheque',
                            child: Text('Cheque'),
                          ),
                        ],
                        onChanged: (value) => paymentMode = value ?? 'Cash',
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: reference,
                      maxLength: 120,
                      decoration: const InputDecoration(
                        labelText: 'Reference / UTR number',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    if (action == 'deposit')
                      TextFormField(
                        controller: proof,
                        decoration: const InputDecoration(
                          labelText: 'Proof URL (optional)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: remarks,
                      maxLength: 500,
                      minLines: 2,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Remarks',
                        border: OutlineInputBorder(),
                      ),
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
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, {
                    'amount': double.parse(amount.text),
                    'referenceNumber': reference.text.trim(),
                    'remarks': remarks.text.trim(),
                    'proofUrl': proof.text.trim(),
                    'paymentMode': paymentMode,
                    'recoveryMode': recoveryMode,
                    'installmentCount': recoveryMode == 'installments'
                        ? int.parse(installments.text)
                        : 1,
                    'direction': adjustmentDirection,
                    'kind': adjustmentKind,
                  });
                }
              },
              child: const Text('Confirm'),
            ),
          ],
        ),
      ),
    );
    amount.dispose();
    reference.dispose();
    remarks.dispose();
    proof.dispose();
    installments.dispose();
    if (result == null || !mounted) return;

    final body = {
      ...result,
      'driverId': _driverId,
      'date': _date(DateTime.now()),
      if (action == 'settlement') ...{
        'from': _date(_range.start),
        'to': _date(_range.end),
        'expectedVersion': _summary?.version,
      },
    };
    final path = switch (action) {
      'advance' => '/api/finance/advances',
      'deposit' => '/api/finance/cash-deposits',
      'recovery' => '/api/finance/advance-recoveries',
      'settlement' => '/api/finance/settlements',
      _ => '/api/finance/adjustments',
    };
    await _mutate(
      () => _api.postJson(
        path,
        body,
        idempotencyKey: _idempotencyKey(action),
      ),
      '${_actionTitle(action)} recorded.',
    );
  }

  String _actionTitle(String action) => switch (action) {
    'advance' => 'Give driver advance',
    'deposit' => 'Record cash deposit',
    'recovery' => 'Record advance recovery',
    'settlement' => 'Complete partial or full settlement',
    _ => 'Add bonus, penalty, or adjustment',
  };

  Future<void> _decide(Map<String, dynamic> entry, String decision) async {
    await _mutate(
      () => _api.postJson(
        '/api/finance/requests/${entry['id']}/decision',
        {'decision': decision},
        idempotencyKey: _idempotencyKey('decision-$decision'),
      ),
      'Request ${decision == 'approve' ? 'approved' : 'rejected'}.',
    );
  }

  Future<void> _reverse(Map<String, dynamic> entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reverse transaction?'),
        content: Text(
          'This creates an audited reversal for ${entry['transactionId']}. The original record is retained.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reverse'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _mutate(
      () => _api.postJson(
        '/api/finance/transactions/${entry['id']}/reverse',
        {'remarks': 'Reversed from Admin app'},
        idempotencyKey: _idempotencyKey('reverse'),
      ),
      'Transaction reversed with an audit record.',
    );
  }

  Future<void> _mutate(
    Future<dynamic> Function() operation,
    String successMessage,
  ) async {
    setState(() => _loading = true);
    try {
      await operation();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(successMessage)));
      await _loadFinance();
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString()),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Driver Finance & Settlements'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loading ? null : _loadFinance,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadFinance,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildFilters(),
            if (_loading) const LinearProgressIndicator(),
            if (_error != null) _buildError(),
            if (!_loading && _error == null && _summary == null)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text('No driver financial data found.')),
              ),
            if (_summary != null) ...[
              const SizedBox(height: 16),
              _buildBalanceCard(_summary!),
              const SizedBox(height: 16),
              _buildActions(),
              const SizedBox(height: 20),
              _buildSummaryGrid(_summary!),
              const SizedBox(height: 20),
              _buildTrips(_summary!),
              const SizedBox(height: 20),
              _buildLedger(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 280,
              child: DropdownButtonFormField<String>(
                initialValue: _driverId,
                decoration: const InputDecoration(
                  labelText: 'Driver',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person_outline),
                ),
                items: _drivers
                    .map(
                      (driver) => DropdownMenuItem(
                        value: driver['id'],
                        child: Text(driver['name']!),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  setState(() {
                    _driverId = value;
                    _page = 1;
                  });
                  _loadFinance();
                },
              ),
            ),
            OutlinedButton.icon(
              onPressed: _pickRange,
              icon: const Icon(Icons.date_range),
              label: Text('${_date(_range.start)} — ${_date(_range.end)}'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError() => Card(
    color: Theme.of(context).colorScheme.errorContainer,
    child: ListTile(
      leading: const Icon(Icons.error_outline),
      title: Text(_error!),
      trailing: TextButton(onPressed: _loadFinance, child: const Text('Retry')),
    ),
  );

  Widget _buildBalanceCard(DriverFinanceSummary summary) {
    final color = summary.isPayable
        ? Colors.green
        : summary.isRecoverable
        ? Colors.red
        : Colors.blueGrey;
    final label = summary.isPayable
        ? 'Amount payable to driver'
        : summary.isRecoverable
        ? 'Amount recoverable from driver'
        : 'Fully settled';
    return Card(
      color: color.withValues(alpha: 0.12),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color,
              child: const Icon(Icons.account_balance_wallet, color: Colors.white),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: Theme.of(context).textTheme.titleMedium),
                  Text(
                    _money(summary.finalBalance.abs()),
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: color,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            if (summary.pendingApprovalCount > 0)
              Chip(
                avatar: const Icon(Icons.schedule, size: 18),
                label: Text(
                  '${summary.pendingApprovalCount} pending · ${_money(summary.pendingApprovalAmount)}',
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildActions() => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      FilledButton.tonalIcon(
        onPressed: () => _showEntryDialog('advance'),
        icon: const Icon(Icons.payments_outlined),
        label: const Text('Give advance'),
      ),
      FilledButton.tonalIcon(
        onPressed: () => _showEntryDialog('deposit'),
        icon: const Icon(Icons.account_balance_outlined),
        label: const Text('Cash deposit'),
      ),
      FilledButton.tonalIcon(
        onPressed: () => _showEntryDialog('recovery'),
        icon: const Icon(Icons.replay_circle_filled_outlined),
        label: const Text('Recover advance'),
      ),
      FilledButton.tonalIcon(
        onPressed: () => _showEntryDialog('adjustment'),
        icon: const Icon(Icons.tune),
        label: const Text('Adjustment'),
      ),
      FilledButton.icon(
        onPressed: _summary?.finalBalance == 0
            ? null
            : () => _showEntryDialog('settlement'),
        icon: const Icon(Icons.verified_outlined),
        label: const Text('Settle'),
      ),
    ],
  );

  Widget _buildSummaryGrid(DriverFinanceSummary summary) {
    final values = <(String, double, IconData, Color)>[
      ('Gross earnings', summary.grossEarnings, Icons.trending_up, Colors.green),
      (
        'Company commission',
        summary.companyCommission,
        Icons.percent,
        Colors.deepOrange,
      ),
      (
        'Bonuses & incentives',
        summary.bonuses + summary.incentives,
        Icons.stars_outlined,
        Colors.amber.shade800,
      ),
      (
        'Penalties & deductions',
        summary.penalties + summary.deductions,
        Icons.remove_circle_outline,
        Colors.red,
      ),
      (
        'Advance remaining',
        summary.advanceRemaining,
        Icons.request_quote_outlined,
        Colors.purple,
      ),
      (
        'Advance recovered',
        summary.advanceRecovery,
        Icons.currency_exchange,
        Colors.indigo,
      ),
      (
        'Cash collected',
        summary.cashCollected,
        Icons.payments_outlined,
        Colors.blue,
      ),
      (
        'Cash deposited',
        summary.cashDeposited,
        Icons.account_balance,
        Colors.teal,
      ),
      (
        'Pending cash',
        summary.pendingCash,
        Icons.warning_amber,
        Colors.orange,
      ),
      (
        'Settlements paid',
        summary.settlementPaid,
        Icons.done_all,
        Colors.blueGrey,
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth >= 900
            ? (constraints.maxWidth - 36) / 4
            : constraints.maxWidth >= 560
            ? (constraints.maxWidth - 12) / 2
            : constraints.maxWidth;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: values
              .map(
                (item) => SizedBox(
                  width: width,
                  child: Card(
                    child: ListTile(
                      leading: Icon(item.$3, color: item.$4),
                      title: Text(item.$1),
                      subtitle: Text(
                        _money(item.$2),
                        style: TextStyle(
                          color: item.$4,
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }

  Widget _buildTrips(DriverFinanceSummary summary) => ExpansionTile(
    tilePadding: EdgeInsets.zero,
    title: Text('Trip-wise reconciliation (${summary.tripDetails.length})'),
    children: summary.tripDetails.isEmpty
        ? const [
            ListTile(title: Text('No trips in the selected date range.')),
          ]
        : summary.tripDetails
              .map(
                (trip) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.local_shipping_outlined),
                    title: Text(
                      '${trip['trackingId']?.toString().isNotEmpty == true ? '#${trip['trackingId']}' : 'Trip'} · ${trip['route']}',
                    ),
                    subtitle: Text(
                      '${trip['date']} · ${trip['paymentMode']}\n'
                      'Cash ${_money((trip['cashCollected'] as num?) ?? 0)} · '
                      'Commission ${_money((trip['companyCommission'] as num?) ?? 0)}',
                    ),
                    trailing: Text(
                      _money((trip['freight'] as num?) ?? 0),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              )
              .toList(),
  );

  Widget _buildLedger() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Financial ledger', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        if (_ledger.isEmpty)
          const Card(
            child: ListTile(
              leading: Icon(Icons.receipt_long_outlined),
              title: Text('No ledger entries in this date range.'),
            ),
          )
        else
          ..._ledger.map((entry) {
            final status = entry['status']?.toString().toLowerCase() ?? '';
            final amount =
                double.tryParse(entry['amount']?.toString() ?? '') ?? 0;
            final legacy = entry['id']?.toString().startsWith('legacy:') == true;
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  child: Icon(
                    status == 'pending'
                        ? Icons.schedule
                        : status == 'reversed'
                        ? Icons.undo
                        : Icons.receipt_long,
                  ),
                ),
                title: Text(
                  entry['transactionType']?.toString().replaceAll('_', ' ') ??
                      'Transaction',
                ),
                subtitle: Text(
                  '${entry['date'] ?? ''} · ${entry['referenceNumber'] ?? ''}\n'
                  '${entry['remarks'] ?? ''}',
                ),
                trailing: status == 'pending'
                    ? Wrap(
                        children: [
                          IconButton(
                            tooltip: 'Approve',
                            onPressed: () => _decide(entry, 'approve'),
                            icon: const Icon(Icons.check, color: Colors.green),
                          ),
                          IconButton(
                            tooltip: 'Reject',
                            onPressed: () => _decide(entry, 'reject'),
                            icon: const Icon(Icons.close, color: Colors.red),
                          ),
                        ],
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _money(amount),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          if (status == 'approved' && !legacy)
                            PopupMenuButton<String>(
                              onSelected: (_) => _reverse(entry),
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: 'reverse',
                                  child: Text('Reverse with audit trail'),
                                ),
                              ],
                            ),
                        ],
                      ),
              ),
            );
          }),
        if (_totalPages > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: _page > 1
                    ? () {
                        setState(() => _page--);
                        _loadFinance();
                      }
                    : null,
                icon: const Icon(Icons.chevron_left),
              ),
              Text('Page $_page of $_totalPages'),
              IconButton(
                onPressed: _page < _totalPages
                    ? () {
                        setState(() => _page++);
                        _loadFinance();
                      }
                    : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
      ],
    );
  }
}
