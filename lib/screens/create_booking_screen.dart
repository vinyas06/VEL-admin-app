import '../firebase_keys.local.dart' as local;
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:http/http.dart' as http;

class CreateBookingScreen extends StatefulWidget {
  const CreateBookingScreen({super.key});

  @override
  State<CreateBookingScreen> createState() => _CreateBookingScreenState();
}

class _CreateBookingScreenState extends State<CreateBookingScreen> {
  final _formKey = GlobalKey<FormState>();
  
  final _trackingIdCtrl = TextEditingController();
  final _lrNumberCtrl = TextEditingController();
  final _fromCtrl = TextEditingController();
  final _toCtrl = TextEditingController();
  final _exactDistanceCtrl = TextEditingController();
  final _loadingDateCtrl = TextEditingController();
  final _vehicleTypeCtrl = TextEditingController();
  final _agentNoCtrl = TextEditingController();
  final _pickupPartyNoCtrl = TextEditingController();
  final _deliveryPartyNoCtrl = TextEditingController();
  final _freightCtrl = TextEditingController();
  
  // NEW FIELDS
  final _materialCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();

  // DROPDOWN VALUES
  String? _selectedParty;
  String? _selectedVehicle;
  String? _selectedDriver;
  String? _selectedDriver2;
  String? _selectedAgent;

  // DROPDOWN LISTS
  List<String> _parties = [];
  List<String> _vehicles = [];
  List<String> _drivers = [];
  List<Map<String, dynamic>> _agents = [];

  bool _isSaving = false;
  bool _isLoadingData = true;
  Map<String, double>? _fromCoords;
  Map<String, double>? _toCoords;

  @override
  void initState() {
    super.initState();
    _initAutoFields();
  }

  Future<void> _initAutoFields() async {
    // Generate Tracking ID (Same as Web App)
    _trackingIdCtrl.text = List.generate(16, (_) => Random.secure().nextInt(16).toRadixString(16)).join().toUpperCase();

    // Generate Default Loading Date
    _loadingDateCtrl.text = DateTime.now().toIso8601String().substring(0, 10);

    try {
      // Fetch Dropdown Data
      final pSnap = await FirebaseFirestore.instance.collection('parties').get();
      final vSnap = await FirebaseFirestore.instance.collection('vehicles').get();
      final dSnap = await FirebaseFirestore.instance.collection('drivers').get();
      final aSnap = await FirebaseFirestore.instance.collection('portal_users').get();
      
      _parties = pSnap.docs.map((d) => d.data()['name']?.toString() ?? '').where((s) => s.isNotEmpty).toList();
      _vehicles = vSnap.docs.map((d) => d.data()['number']?.toString() ?? '').where((s) => s.isNotEmpty).toList();
      _drivers = dSnap.docs.map((d) => d.data()['name']?.toString() ?? '').where((s) => s.isNotEmpty).toList();
      _agents = aSnap.docs.map((d) => {
        'name': d.data()['username']?.toString() ?? '',
        'phone': d.data()['phone']?.toString() ?? ''
      }).where((a) => a['name'].toString().isNotEmpty).toList();

      // Generate Sequential LR Number
      final snap = await FirebaseFirestore.instance.collection('bookings').get();
      int maxLr = 0;
      for (var doc in snap.docs) {
        final data = doc.data();
        final lrString = data['lrNumber']?.toString().replaceAll(RegExp(r'[^0-9]'), '') ?? '';
        if (lrString.isNotEmpty) {
          final val = int.tryParse(lrString);
          if (val != null && val > maxLr) maxLr = val;
        }
      }
      _lrNumberCtrl.text = (maxLr + 1).toString().padLeft(2, '0');
    } catch (e) {
      debugPrint("Error initializing fields: $e");
    } finally {
      if (mounted) setState(() { _isLoadingData = false; });
    }
  }

  // --- API Integrations ---

  Future<List<Map<String, dynamic>>> _getLocationSuggestions(String query) async {
    if (query.length < 3) return [];
    try {
      final res = await http.get(Uri.parse(
          'https://api.geoapify.com/v1/geocode/autocomplete?text=${Uri.encodeQueryComponent(query)}&limit=5&apiKey=${local.geoapify}'), headers: const {'Origin': 'https://vel.veerashaivamart.in'});
      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        final features = data['features'] as List;
        return features.map((f) => f['properties'] as Map<String, dynamic>).toList();
      }
    } catch (e) {
      debugPrint('Location lookup failed');
    }
    return [];
  }

  Future<void> _calculateDistance() async {
    if (_fromCoords == null || _toCoords == null) return;
    try {
      final url = 'https://api.geoapify.com/v1/routing?waypoints=${_fromCoords!['lat']},${_fromCoords!['lon']}|${_toCoords!['lat']},${_toCoords!['lon']}&mode=drive&apiKey=${local.geoapify}';
      final res = await http.get(Uri.parse(url), headers: const {'Origin': 'https://vel.veerashaivamart.in'});
      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        if (data['features'] != null && data['features'].isNotEmpty) {
          final distanceMeters = data['features'][0]['properties']['distance'];
          setState(() {
            _exactDistanceCtrl.text = (distanceMeters / 1000).toStringAsFixed(1);
          });
        }
      }
    } catch (e) {
      debugPrint('Location lookup failed');
    }
  }

  Future<void> _saveBooking() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedParty == null || _selectedVehicle == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select Party and Vehicle')));
      return;
    }

    setState(() => _isSaving = true);
    try {
      await FirebaseFirestore.instance.collection('bookings').add({
        'trackingId': _trackingIdCtrl.text.trim(),
        'lrNumber': _lrNumberCtrl.text.trim(),
        'customerName': _selectedParty,
        'customer': _selectedParty,
        'party': _selectedParty,
        'from': _fromCtrl.text.trim(),
        'fromLocation': _fromCtrl.text.trim(),
        'to': _toCtrl.text.trim(),
        'toLocation': _toCtrl.text.trim(),
        'billingDistance': _exactDistanceCtrl.text.trim(),
        'loadingDate': _loadingDateCtrl.text.trim(),
        'driver': _selectedDriver ?? '',
        'driver2': _selectedDriver2 ?? 'None',
        'vehicle': _selectedVehicle,
        'vehicleNumber': _selectedVehicle,
        'vehicleType': _vehicleTypeCtrl.text.trim(),
        'agent': _selectedAgent ?? 'Direct',
        'agentNo': _agentNoCtrl.text.trim(),
        'pickupPartyNo': _pickupPartyNoCtrl.text.trim(),
        'deliveryPartyNo': _deliveryPartyNoCtrl.text.trim(),
        'material': _materialCtrl.text.trim(),
        'weight': _weightCtrl.text.trim(),
        'freight': double.tryParse(_freightCtrl.text.trim()) ?? 0,
        'advance': 0,
        'commission': 0,
        'paymentMode': 'To Pay',
        'status': 'Pending',
        'statusHistory': [],
        'createdAt': DateTime.now().toIso8601String(),
        'updatedAt': DateTime.now().toIso8601String(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Booking Created Successfully!')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error creating booking: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  void dispose() {
    _trackingIdCtrl.dispose();
    _lrNumberCtrl.dispose();
    _fromCtrl.dispose();
    _toCtrl.dispose();
    _exactDistanceCtrl.dispose();
    _loadingDateCtrl.dispose();
    _vehicleTypeCtrl.dispose();
    _agentNoCtrl.dispose();
    _pickupPartyNoCtrl.dispose();
    _deliveryPartyNoCtrl.dispose();
    _freightCtrl.dispose();
    _materialCtrl.dispose();
    _weightCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create New Booking'), elevation: 0),
      body: SafeArea(
        child: _isLoadingData 
            ? const Center(child: CircularProgressIndicator()) 
            : SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Booking Details', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 24),

                Row(
                  children: [
                    Expanded(
                      child: _buildTextField(
                        controller: _trackingIdCtrl,
                        label: 'Tracking ID',
                        icon: Icons.confirmation_number_outlined,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildTextField(
                        controller: _lrNumberCtrl,
                        label: 'LR Number',
                        icon: Icons.numbers,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                _buildDropdownField(
                  label: 'Customer Name (Billing To)',
                  icon: Icons.person_outline,
                  value: _selectedParty,
                  items: _parties,
                  onChanged: (v) => setState(() => _selectedParty = v),
                  isRequired: true,
                ),
                const SizedBox(height: 16),

                _buildLocationTypeAhead(
                  controller: _fromCtrl,
                  label: 'Pickup Location (From)',
                  icon: Icons.location_on_outlined,
                  isFrom: true,
                  validator: (v) => v!.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 16),

                _buildLocationTypeAhead(
                  controller: _toCtrl,
                  label: 'Drop Location (To)',
                  icon: Icons.flag_outlined,
                  isFrom: false,
                  validator: (v) => v!.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 16),

                _buildTextField(
                  controller: _exactDistanceCtrl,
                  label: 'Distance (KM)',
                  icon: Icons.straighten,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _loadingDateCtrl,
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: 'Loading Date',
                    prefixIcon: const Icon(Icons.calendar_today_outlined),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                    filled: true,
                    fillColor: Theme.of(context).cardColor,
                  ),
                  onTap: () async {
                    DateTime? pickedDate = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2101),
                    );
                    if (pickedDate != null) {
                      setState(() {
                        _loadingDateCtrl.text = pickedDate.toIso8601String().substring(0, 10);
                      });
                    }
                  },
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: _buildDropdownField(
                        label: 'Driver 1',
                        icon: Icons.person_pin_circle_outlined,
                        value: _selectedDriver,
                        items: _drivers,
                        onChanged: (v) => setState(() => _selectedDriver = v),
                        isRequired: false,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildDropdownField(
                        label: 'Driver 2 (Optional)',
                        icon: Icons.person_add_alt,
                        value: _selectedDriver2,
                        items: _drivers,
                        onChanged: (v) => setState(() => _selectedDriver2 = v),
                        isRequired: false,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: _buildDropdownField(
                        label: 'Vehicle Number',
                        icon: Icons.local_shipping_outlined,
                        value: _selectedVehicle,
                        items: _vehicles,
                        onChanged: (v) => setState(() => _selectedVehicle = v),
                        isRequired: true,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildTextField(
                        controller: _vehicleTypeCtrl,
                        label: 'Vehicle Type',
                        icon: Icons.directions_car_outlined,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: _buildDropdownField(
                        label: 'Agent Name',
                        icon: Icons.support_agent_outlined,
                        value: _selectedAgent,
                        items: _agents.map((e) => e['name'].toString()).toList(),
                        onChanged: (v) {
                          setState(() {
                            _selectedAgent = v;
                            final agentData = _agents.firstWhere((a) => a['name'] == v, orElse: () => {});
                            _agentNoCtrl.text = agentData['phone']?.toString() ?? '';
                          });
                        },
                        isRequired: false,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildTextField(
                        controller: _agentNoCtrl,
                        label: 'Agent Phone',
                        icon: Icons.phone_outlined,
                        keyboardType: TextInputType.phone,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: _buildTextField(
                        controller: _pickupPartyNoCtrl,
                        label: 'Pickup Party Phone',
                        icon: Icons.call_outlined,
                        keyboardType: TextInputType.phone,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildTextField(
                        controller: _deliveryPartyNoCtrl,
                        label: 'Delivery Party Phone',
                        icon: Icons.phone_forwarded_outlined,
                        keyboardType: TextInputType.phone,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                _buildTextField(
                  controller: _materialCtrl,
                  label: 'Material / Cargo',
                  icon: Icons.category_outlined,
                ),
                const SizedBox(height: 16),

                _buildTextField(
                  controller: _weightCtrl,
                  label: 'Total Weight (Tons)',
                  icon: Icons.monitor_weight_outlined,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
                const SizedBox(height: 16),

                _buildTextField(
                  controller: _freightCtrl,
                  label: 'Freight Amount',
                  icon: Icons.payments_outlined,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 32),

                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _saveBooking,
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 2,
                    ),
                    child: _isSaving
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text('Create Booking', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        filled: true,
        fillColor: Theme.of(context).cardColor,
      ),
    );
  }

  Widget _buildDropdownField({
    required String label,
    required IconData icon,
    required String? value,
    required List<String> items,
    required Function(String?) onChanged,
    bool isRequired = false,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      items: items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
      onChanged: onChanged,
      validator: isRequired ? (v) => v == null || v.isEmpty ? 'Required' : null : null,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        filled: true,
        fillColor: Theme.of(context).cardColor,
      ),
      isExpanded: true,
    );
  }

  Widget _buildLocationTypeAhead({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required bool isFrom,
    String? Function(String?)? validator,
  }) {
    return TypeAheadField<Map<String, dynamic>>(
      controller: controller,
      builder: (context, controller, focusNode) {
        return TextFormField(
          controller: controller,
          focusNode: focusNode,
          validator: validator,
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: Icon(icon),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
            filled: true,
            fillColor: Theme.of(context).cardColor,
          ),
        );
      },
      suggestionsCallback: (pattern) => _getLocationSuggestions(pattern),
      itemBuilder: (context, suggestion) => ListTile(
        title: Text(suggestion['formatted'] ?? ''),
      ),
      onSelected: (suggestion) {
        controller.text = suggestion['formatted'] ?? '';
        final coords = {'lat': suggestion['lat'] as double, 'lon': suggestion['lon'] as double};
        if (isFrom) {
          _fromCoords = coords;
        } else {
          _toCoords = coords;
        }
        _calculateDistance();
      },
    );
  }
}
