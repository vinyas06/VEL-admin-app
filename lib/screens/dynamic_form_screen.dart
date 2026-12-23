import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DynamicFormScreen extends StatefulWidget {
  final String collection;
  final String title;
  final String
  formType; // 'estimate', 'odoLog', 'vehicle', 'driver', 'party', 'loan', 'account', 'paymentIn', 'paymentOut', 'selfTransfer', 'expense', 'familyCreditDebit'

  const DynamicFormScreen({
    super.key,
    required this.collection,
    required this.title,
    required this.formType,
  });

  factory DynamicFormScreen.estimate() => const DynamicFormScreen(
    collection: 'estimates',
    title: 'New Freight Estimate',
    formType: 'estimate',
  );

  factory DynamicFormScreen.odoLog() => const DynamicFormScreen(
    collection: 'truck_odo_logs',
    title: 'Log Truck Odometer',
    formType: 'odoLog',
  );

  factory DynamicFormScreen.vehicle() => const DynamicFormScreen(
    collection: 'vehicles',
    title: 'Add Fleet Vehicle',
    formType: 'vehicle',
  );

  factory DynamicFormScreen.driver() => const DynamicFormScreen(
    collection: 'drivers',
    title: 'Register Driver',
    formType: 'driver',
  );

  factory DynamicFormScreen.party() => const DynamicFormScreen(
    collection: 'parties',
    title: 'Add Customer Party',
    formType: 'party',
  );

  factory DynamicFormScreen.loan() => const DynamicFormScreen(
    collection: 'loans',
    title: 'Add EMI Loan Account',
    formType: 'loan',
  );

  factory DynamicFormScreen.account() => const DynamicFormScreen(
    collection: 'accounts',
    title: 'Add Cash/Bank Account',
    formType: 'account',
  );

  factory DynamicFormScreen.paymentIn() => const DynamicFormScreen(
    collection: 'transactions',
    title: 'Add Payment In (Voucher)',
    formType: 'paymentIn',
  );

  factory DynamicFormScreen.paymentOut() => const DynamicFormScreen(
    collection: 'transactions',
    title: 'Add Payment Out (Voucher)',
    formType: 'paymentOut',
  );

  factory DynamicFormScreen.selfTransfer() => const DynamicFormScreen(
    collection: 'transactions',
    title: 'Self Fund Transfer',
    formType: 'selfTransfer',
  );

  factory DynamicFormScreen.expense() => const DynamicFormScreen(
    collection: 'transactions',
    title: 'Add Direct Expense',
    formType: 'expense',
  );

  factory DynamicFormScreen.familyCreditDebit() => const DynamicFormScreen(
    collection: 'transactions',
    title: 'Family Credit / Debit Entry',
    formType: 'familyCreditDebit',
  );

  @override
  State<DynamicFormScreen> createState() => _DynamicFormScreenState();
}

class _DynamicFormScreenState extends State<DynamicFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, dynamic> _formData = {};
  bool _isLoadingDropdowns = true;
  bool _isSaving = false;

  // Dropdown options loaded from Firestore
  List<String> _parties = [];
  List<String> _vehicles = [];
  List<String> _drivers = [];
  List<String> _accounts = [];

  @override
  void initState() {
    super.initState();
    _initializeFormDefaults();
    _loadDropdownData();
  }

  void _initializeFormDefaults() {
    final rand = Random();
    final today = DateTime.now().toIso8601String().substring(0, 10);

    switch (widget.formType) {
      case 'estimate':
        _formData['estimateId'] = 'EST-${10000 + rand.nextInt(90000)}';
        _formData['dateRequested'] = today;
        _formData['validUntil'] = DateTime.now()
            .add(const Duration(days: 7))
            .toIso8601String()
            .substring(0, 10);
        _formData['freightType'] = 'fixed';
        _formData['rate'] = 0.0;
        _formData['exactDistance'] = 0.0;
        _formData['freight'] = 0.0;
        break;
      case 'odoLog':
        _formData['date'] = today;
        break;
      case 'vehicle':
        _formData['status'] = 'active';
        _formData['type'] = 'Open';
        _formData['insuranceExpiry'] = today;
        _formData['permitExpiry'] = today;
        _formData['fitnessExpiry'] = today;
        _formData['pucExpiry'] = today;
        break;
      case 'driver':
        _formData['salaryType'] = 'fixed';
        _formData['licenseExpiry'] = today;
        _formData['status'] = 'active';
        break;
      case 'loan':
        _formData['status'] = 'active';
        break;
      case 'paymentIn':
        _formData['voucherNo'] = 'VIN-${10000 + rand.nextInt(90000)}';
        _formData['date'] = today;
        _formData['paymentMode'] = 'Cash';
        _formData['type'] = 'IN';
        _formData['category'] = 'Payment In';
        break;
      case 'paymentOut':
        _formData['voucherNo'] = 'VOT-${10000 + rand.nextInt(90000)}';
        _formData['date'] = today;
        _formData['paymentMode'] = 'Cash';
        _formData['type'] = 'OUT';
        _formData['category'] = 'Payment Out';
        break;
      case 'selfTransfer':
        _formData['voucherNo'] = 'TXF-${10000 + rand.nextInt(90000)}';
        _formData['date'] = today;
        _formData['type'] = 'TRANSFER';
        _formData['category'] = 'Self Transfer';
        break;
      case 'expense':
        _formData['voucherNo'] = 'EXP-${10000 + rand.nextInt(90000)}';
        _formData['date'] = today;
        _formData['category'] = 'Petrol';
        _formData['type'] = 'EXPENSE';
        break;
      case 'familyCreditDebit':
        _formData['voucherNo'] = 'FAM-${10000 + rand.nextInt(90000)}';
        _formData['date'] = today;
        _formData['type'] = 'IN';
        _formData['category'] = 'Family Credit/Debit';
        break;
    }
  }

  Future<void> _loadDropdownData() async {
    try {
      final pSnap = await FirebaseFirestore.instance
          .collection('parties')
          .get();
      final vSnap = await FirebaseFirestore.instance
          .collection('vehicles')
          .get();
      final dSnap = await FirebaseFirestore.instance
          .collection('drivers')
          .get();
      final aSnap = await FirebaseFirestore.instance
          .collection('accounts')
          .get();

      setState(() {
        _parties = pSnap.docs
            .map((d) => d.data()['name']?.toString() ?? '')
            .where((s) => s.isNotEmpty)
            .toList();
        _vehicles = vSnap.docs
            .map((d) => d.data()['number']?.toString() ?? '')
            .where((s) => s.isNotEmpty)
            .toList();
        _drivers = dSnap.docs
            .map((d) => d.data()['name']?.toString() ?? '')
            .where((s) => s.isNotEmpty)
            .toList();
        _accounts = aSnap.docs
            .map((d) => d.data()['accountName']?.toString() ?? '')
            .where((s) => s.isNotEmpty)
            .toList();
        _isLoadingDropdowns = false;
      });
    } catch (e) {
      debugPrint("Dropdown loading error: $e");
      setState(() {
        _isLoadingDropdowns = false;
      });
    }
  }

  void _calculateFreight() {
    if (widget.formType == 'estimate') {
      final type = _formData['freightType'] ?? 'fixed';
      final rate = _formData['rate'] ?? 0.0;
      final dist = _formData['exactDistance'] ?? 0.0;
      setState(() {
        if (type == 'perKm') {
          _formData['freight'] = rate * dist;
        } else {
          _formData['freight'] = rate;
        }
      });
    }
  }

  Future<void> _saveForm() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    setState(() => _isSaving = true);

    try {
      if (widget.collection == 'drivers') {
        _formData['email'] = _formData['email'].toString().trim().toLowerCase();
      }
      _formData['createdAt'] = DateTime.now().toIso8601String();
      _formData['updatedAt'] = DateTime.now().toIso8601String();

      // Log action helper
      await FirebaseFirestore.instance
          .collection(widget.collection)
          .add(_formData);

      // Log admin activity
      await FirebaseFirestore.instance.collection('activity_logs').add({
        'action': '${widget.formType}_created',
        'module': widget.collection,
        'summary': 'Created a new entry in ${widget.title}',
        'createdAt': DateTime.now().toIso8601String(),
        'user': 'Admin App',
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Entry saved successfully!')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save to database: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: _isLoadingDropdowns
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      ..._buildFormFields(),
                      const SizedBox(height: 32),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _isSaving ? null : _saveForm,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blueAccent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: _isSaving
                              ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                              : const Text(
                                  'Save Entry',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  List<Widget> _buildFormFields() {
    switch (widget.formType) {
      case 'estimate':
        return [
          _buildReadOnlyField('Estimate ID', _formData['estimateId']),
          const SizedBox(height: 16),
          _buildDropdown('Party Name', 'party', _parties),
          const SizedBox(height: 16),
          _buildTextField('From Location', 'from'),
          const SizedBox(height: 16),
          _buildTextField('To Location', 'to'),
          const SizedBox(height: 16),
          _buildDatePicker('Date Requested', 'dateRequested'),
          const SizedBox(height: 16),
          _buildDatePicker('Valid Until', 'validUntil'),
          const SizedBox(height: 16),
          _buildDropdown(
            'Freight Type',
            'freightType',
            ['fixed', 'perKm'],
            onChanged: (val) {
              _formData['freightType'] = val;
              _calculateFreight();
            },
          ),
          const SizedBox(height: 16),
          _buildNumberField(
            'Rate (Rs)',
            'rate',
            onChanged: (val) {
              _formData['rate'] = double.tryParse(val) ?? 0.0;
              _calculateFreight();
            },
          ),
          const SizedBox(height: 16),
          _buildNumberField(
            'Distance (KM)',
            'exactDistance',
            onChanged: (val) {
              _formData['exactDistance'] = double.tryParse(val) ?? 0.0;
              _calculateFreight();
            },
          ),
          const SizedBox(height: 16),
          _buildReadOnlyField(
            'Total Freight (Rs)',
            _formData['freight']?.toStringAsFixed(2) ?? '0.00',
          ),
          const SizedBox(height: 16),
          _buildTextField('Notes / Remarks', 'notes', isMultiline: true),
        ];

      case 'odoLog':
        return [
          _buildDropdown('Vehicle Number', 'vehicleNumber', _vehicles),
          const SizedBox(height: 16),
          _buildDatePicker('Log Date', 'date'),
          const SizedBox(height: 16),
          _buildDropdown('Driver Name', 'driverName', _drivers),
          const SizedBox(height: 16),
          _buildNumberField('Odometer Reading (KM)', 'odometerReading'),
          const SizedBox(height: 16),
          _buildTextField('Notes', 'notes', isMultiline: true),
        ];

      case 'vehicle':
        return [
          _buildTextField(
            'Vehicle Number',
            'number',
            validator: (val) {
              if (val == null || val.trim().isEmpty) {
                return 'Vehicle plate number is mandatory';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          _buildTextField('Make & Model', 'makeModel'),
          const SizedBox(height: 16),
          _buildDropdown('Vehicle Type', 'type', [
            'Open',
            'Container',
            'Trailer',
            'Tanker',
            'Other',
          ]),
          const SizedBox(height: 16),
          _buildNumberField('Capacity (Tons)', 'capacity'),
          const SizedBox(height: 16),
          _buildTextField('Owner Name', 'owner'),
          const SizedBox(height: 16),
          _buildDatePicker('Insurance Expiry', 'insuranceExpiry'),
          const SizedBox(height: 16),
          _buildDatePicker('Permit Expiry', 'permitExpiry'),
          const SizedBox(height: 16),
          _buildDatePicker('Fitness Expiry', 'fitnessExpiry'),
          const SizedBox(height: 16),
          _buildDatePicker('PUC Expiry', 'pucExpiry'),
          const SizedBox(height: 16),
          _buildTextField('Chassis Number', 'chassisNumber'),
          const SizedBox(height: 16),
          _buildTextField('Engine Number', 'engineNumber'),
          const SizedBox(height: 16),
          _buildDropdown('Status', 'status', ['active', 'inactive']),
        ];

      case 'driver':
        return [
          _buildTextField(
            'Driver Full Name',
            'name',
            validator: (val) => val!.isEmpty ? 'Name required' : null,
          ),
          const SizedBox(height: 16),
          _buildTextField(
            'Phone Number',
            'phone',
            isNumber: true,
            validator: (val) => val!.length < 10 ? 'Enter valid phone' : null,
          ),
          const SizedBox(height: 16),
          _buildTextField(
            'Google Email',
            'email',
            validator: (val) => val != null && val.contains('@')
                ? null
                : 'Enter the driver\'s Google email',
          ),
          const SizedBox(height: 16),
          _buildTextField('License Number', 'licenseNumber'),
          const SizedBox(height: 16),
          _buildDatePicker('License Expiry', 'licenseExpiry'),
          const SizedBox(height: 16),
          _buildDropdown('Salary Payout Type', 'salaryType', [
            'fixed',
            'perKm',
            'fixed_batte',
          ]),
          const SizedBox(height: 16),
          _buildNumberField('Salary Amount (Rs)', 'salary'),
          if (_formData['salaryType'] == 'fixed_batte') ...[
            const SizedBox(height: 16),
            _buildNumberField('Daily batte per marked day (Rs)', 'batteRate'),
          ],
          const SizedBox(height: 16),
          _buildDropdown('Driver Status', 'status', ['active', 'inactive']),
        ];

      case 'party':
        return [
          _buildTextField(
            'Customer/Party Name',
            'name',
            validator: (val) => val!.isEmpty ? 'Name required' : null,
          ),
          const SizedBox(height: 16),
          _buildTextField('Contact Phone', 'phone'),
          const SizedBox(height: 16),
          _buildTextField('Email Address', 'email'),
          const SizedBox(height: 16),
          _buildTextField('Office Address', 'address', isMultiline: true),
          const SizedBox(height: 16),
          _buildTextField('GSTIN Number', 'gstNumber'),
        ];

      case 'loan':
        return [
          _buildTextField(
            'Loan Account Name',
            'loanName',
            validator: (val) => val!.isEmpty ? 'Name required' : null,
          ),
          const SizedBox(height: 16),
          _buildTextField('Lender Bank', 'lender'),
          const SizedBox(height: 16),
          _buildNumberField('Loan Total Principal (Rs)', 'loanAmount'),
          const SizedBox(height: 16),
          _buildNumberField('Monthly EMI Payout (Rs)', 'emiAmount'),
          const SizedBox(height: 16),
          _buildNumberField('Interest Rate (%)', 'interestRate'),
          const SizedBox(height: 16),
          _buildDropdown('Loan Status', 'status', ['active', 'completed']),
        ];

      case 'account':
        return [
          _buildTextField(
            'Account/Cash Book Name',
            'accountName',
            validator: (val) => val!.isEmpty ? 'Name required' : null,
          ),
          const SizedBox(height: 16),
          _buildTextField('Account Number (Bank Only)', 'accountNumber'),
          const SizedBox(height: 16),
          _buildTextField('Bank Name', 'bankName'),
          const SizedBox(height: 16),
          _buildTextField('Branch Address', 'branch'),
          const SizedBox(height: 16),
          _buildNumberField('Opening Balance (Rs)', 'balance'),
        ];

      case 'paymentIn':
        return [
          _buildReadOnlyField('Voucher Number', _formData['voucherNo']),
          const SizedBox(height: 16),
          _buildDatePicker('Voucher Date', 'date'),
          const SizedBox(height: 16),
          _buildDropdown('Customer Party', 'partyName', _parties),
          const SizedBox(height: 16),
          _buildNumberField('Amount Received (Rs)', 'amount'),
          const SizedBox(height: 16),
          _buildDropdown('Credit To Account', 'paymentAccount', _accounts),
          const SizedBox(height: 16),
          _buildDropdown('Payment Mode', 'paymentMode', [
            'Cash',
            'Bank',
            'UPI',
          ]),
          const SizedBox(height: 16),
          _buildTextField('Voucher Notes', 'notes', isMultiline: true),
        ];

      case 'paymentOut':
        return [
          _buildReadOnlyField('Voucher Number', _formData['voucherNo']),
          const SizedBox(height: 16),
          _buildDatePicker('Voucher Date', 'date'),
          const SizedBox(height: 16),
          _buildDropdown('Payee Party / Driver', 'payeeName', [
            ..._parties,
            ..._drivers,
          ]),
          const SizedBox(height: 16),
          _buildNumberField('Amount Paid (Rs)', 'amount'),
          const SizedBox(height: 16),
          _buildDropdown('Debit From Account', 'paymentAccount', _accounts),
          const SizedBox(height: 16),
          _buildDropdown('Payment Mode', 'paymentMode', [
            'Cash',
            'Bank',
            'UPI',
          ]),
          const SizedBox(height: 16),
          _buildTextField('Voucher Notes', 'notes', isMultiline: true),
        ];

      case 'selfTransfer':
        return [
          _buildReadOnlyField('Transfer Voucher', _formData['voucherNo']),
          const SizedBox(height: 16),
          _buildDatePicker('Date', 'date'),
          const SizedBox(height: 16),
          _buildDropdown('Source Account (From)', 'fromAccount', _accounts),
          const SizedBox(height: 16),
          _buildDropdown('Destination Account (To)', 'toAccount', _accounts),
          const SizedBox(height: 16),
          _buildNumberField('Amount to Transfer (Rs)', 'amount'),
          const SizedBox(height: 16),
          _buildTextField('Remarks', 'notes', isMultiline: true),
        ];

      case 'expense':
        return [
          _buildReadOnlyField('Voucher Number', _formData['voucherNo']),
          const SizedBox(height: 16),
          _buildDatePicker('Date', 'date'),
          const SizedBox(height: 16),
          _buildDropdown('Expense Category', 'category', [
            'Petrol',
            'Fastag',
            'Office Expense',
            'Hamali/Labour Loading Unloading',
            'Police Fine',
            'Check Post Police Tips',
            'Loan EMI',
            'Driver Salary',
            'Driver Batta',
            'Trip Allowance',
            'Vehicle Maintenance',
            'AdBlue',
          ]),
          const SizedBox(height: 16),
          _buildNumberField('Amount Paid (Rs)', 'amount'),
          const SizedBox(height: 16),
          _buildDropdown('Paid From Account', 'paymentAccount', _accounts),
          const SizedBox(height: 16),
          _buildDropdown('Target Vehicle (Optional)', 'vehicleNumber', [
            'None',
            ..._vehicles,
          ]),
          const SizedBox(height: 16),
          _buildTextField('Remarks', 'notes', isMultiline: true),
        ];

      case 'familyCreditDebit':
        return [
          _buildReadOnlyField('Voucher Number', _formData['voucherNo']),
          const SizedBox(height: 16),
          _buildDatePicker('Voucher Date', 'date'),
          const SizedBox(height: 16),
          _buildTextField(
            'Family Member Name',
            'familyName',
            validator: (val) => val!.isEmpty ? 'Name required' : null,
          ),
          const SizedBox(height: 16),
          _buildDropdown('Entry Type', 'type', ['IN', 'OUT']),
          const SizedBox(height: 16),
          _buildNumberField('Amount (Rs)', 'amount'),
          const SizedBox(height: 16),
          _buildDropdown('Account Used', 'paymentAccount', _accounts),
          const SizedBox(height: 16),
          _buildTextField('Voucher Notes', 'notes', isMultiline: true),
        ];

      default:
        return [Text(widget.formType)];
    }
  }

  Widget _buildReadOnlyField(String label, String value) {
    return TextFormField(
      initialValue: value,
      readOnly: true,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        fillColor: Theme.of(context).brightness == Brightness.dark
            ? Colors.grey.shade900
            : Colors.grey.shade100,
      ),
    );
  }

  Widget _buildTextField(
    String label,
    String key, {
    bool isMultiline = false,
    bool isNumber = false,
    FormFieldValidator<String>? validator,
  }) {
    return TextFormField(
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      keyboardType: isMultiline
          ? TextInputType.multiline
          : (isNumber ? TextInputType.number : TextInputType.text),
      maxLines: isMultiline ? 3 : 1,
      validator:
          validator ??
          (val) => (val == null || val.trim().isEmpty) ? 'Required' : null,
      onSaved: (val) {
        if (key == 'number') {
          _formData[key] = val?.trim().toUpperCase();
        } else {
          _formData[key] = val?.trim();
        }
      },
    );
  }

  Widget _buildNumberField(
    String label,
    String key, {
    Function(String)? onChanged,
  }) {
    return TextFormField(
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      validator: (val) {
        if (val == null || val.trim().isEmpty) return 'Required';
        if ((key == 'batteRate' || key == 'salary') && !RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(val)) return 'Enter rupees and up to two decimals';
        if (key == 'batteRate' && (double.tryParse(val) ?? 0) <= 0) return 'Enter a positive daily rate';
        if (double.tryParse(val) == null) return 'Enter valid amount';
        return null;
      },
      onChanged: onChanged,
      onSaved: (val) => _formData[key] = double.tryParse(val ?? '0') ?? 0.0,
    );
  }

  Widget _buildDropdown(
    String label,
    String key,
    List<String> options, {
    Function(dynamic)? onChanged,
  }) {
    final value = _formData[key];
    final defaultVal = options.isNotEmpty
        ? (options.contains(value) ? value : options[0])
        : null;
    if (defaultVal != null) {
      _formData[key] = defaultVal;
    }

    return DropdownButtonFormField<String>(
      initialValue: defaultVal,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      items: options
          .map((opt) => DropdownMenuItem(value: opt, child: Text(opt == 'fixed_batte' ? 'Fixed + daily batte' : opt)))
          .toList(),
      onChanged: onChanged ?? (val) => setState(() => _formData[key] = val),
    );
  }

  Widget _buildDatePicker(String label, String key) {
    return TextFormField(
      controller: TextEditingController(text: _formData[key] ?? ''),
      readOnly: true,
      decoration: InputDecoration(
        labelText: label,
        suffixIcon: const Icon(Icons.calendar_today),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onTap: () async {
        final date = await showDatePicker(
          context: context,
          initialDate:
              DateTime.tryParse(_formData[key] ?? '') ?? DateTime.now(),
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
        );
        if (date != null) {
          setState(() {
            _formData[key] = date.toIso8601String().substring(0, 10);
          });
        }
      },
    );
  }
}
