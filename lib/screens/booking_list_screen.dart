import '../firebase_keys.local.dart' as local;
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:http/http.dart' as http;

class BookingListScreen extends StatefulWidget {
  const BookingListScreen({super.key});

  @override
  State<BookingListScreen> createState() => _BookingListScreenState();
}

class _BookingListScreenState extends State<BookingListScreen> {
  final _searchController = TextEditingController();
  String _statusFilter = 'All';

  static const List<String> _statuses = [
    'All',
    'Pending',
    'Moving Towards Load',
    'Loading',
    'In Transit',
    'Reached Destination',
    'Unloading',
    'Delivered',
    'Booking Completed',
    'Delay',
    'Cancelled',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _text(
    Map<String, dynamic> data,
    List<String> keys, [
    String fallback = '',
  ]) {
    for (final key in keys) {
      final value = data[key];
      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString();
      }
    }
    return fallback;
  }

  int _createdSortValue(Map<String, dynamic> data) {
    final value = data['createdAt'];
    if (value is Timestamp) return value.millisecondsSinceEpoch;
    final parsed = DateTime.tryParse(value?.toString() ?? '');
    return parsed?.millisecondsSinceEpoch ?? 0;
  }

  List<QueryDocumentSnapshot> _filterBookings(
    List<QueryDocumentSnapshot> docs,
  ) {
    final search = _searchController.text.trim().toLowerCase();
    final filtered = docs.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final status = _text(data, ['status'], 'Pending');
      final matchesStatus = _statusFilter == 'All' || status == _statusFilter;
      final haystack = [
        doc.id,
        _text(data, ['trackingId']),
        _text(data, ['customerName', 'customer']),
        _text(data, ['driver']),
        _text(data, ['driver2']),
        _text(data, ['vehicle', 'vehicleNumber', 'vehicleType']),
        _text(data, ['from', 'fromLocation']),
        _text(data, ['to', 'toLocation']),
        _text(data, ['agent']),
      ].join(' ').toLowerCase();
      return matchesStatus && (search.isEmpty || haystack.contains(search));
    }).toList();

    filtered.sort((a, b) {
      final aData = a.data() as Map<String, dynamic>;
      final bData = b.data() as Map<String, dynamic>;
      return _createdSortValue(bData).compareTo(_createdSortValue(aData));
    });
    return filtered;
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Booking Completed':
      case 'Delivered':
      case 'Completed':
        return Colors.green;
      case 'Cancelled':
      case 'Delay':
        return Colors.redAccent;
      case 'In Transit':
      case 'Moving Towards Load':
        return Colors.blue;
      case 'Loading':
      case 'Unloading':
        return Colors.orange;
      default:
        return Colors.indigo;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('All Bookings')),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('bookings').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Error loading bookings'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final allBookings = snapshot.data!.docs;
          final bookings = _filterBookings(allBookings);
          final active = allBookings.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return _text(data, ['status'], 'Pending') != 'Booking Completed';
          }).length;
          final completed = allBookings.length - active;

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _SummaryPill(
                            label: 'Total',
                            value: allBookings.length.toString(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _SummaryPill(
                            label: 'Active',
                            value: active.toString(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _SummaryPill(
                            label: 'Completed',
                            value: completed.toString(),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search),
                        hintText: 'Search tracking ID, driver, route, vehicle',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: _statusFilter,
                      decoration: const InputDecoration(
                        labelText: 'Status Filter',
                        border: OutlineInputBorder(),
                      ),
                      items: _statuses
                          .map(
                            (status) => DropdownMenuItem(
                              value: status,
                              child: Text(status),
                            ),
                          )
                          .toList(),
                      onChanged: (value) =>
                          setState(() => _statusFilter = value ?? 'All'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: bookings.isEmpty
                    ? const Center(child: Text('No bookings found.'))
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: bookings.length,
                        itemBuilder: (context, index) {
                          final doc = bookings[index];
                          final data = doc.data() as Map<String, dynamic>;
                          final trackingId = _text(data, [
                            'trackingId',
                          ], doc.id);
                          final customer = _text(data, [
                            'customerName',
                            'customer',
                          ], 'Unknown customer');
                          final status = _text(data, ['status'], 'Pending');
                          final from = _text(data, [
                            'from',
                            'fromLocation',
                          ], 'Pickup');
                          final to = _text(data, ['to', 'toLocation'], 'Drop');
                          final driver = _text(data, ['driver'], 'Unassigned');
                          final vehicle = _text(data, [
                            'vehicle',
                            'vehicleNumber',
                            'vehicleType',
                          ], 'Vehicle pending');

                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => _editBooking(doc),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            '#$trackingId',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16,
                                            ),
                                          ),
                                        ),
                                        Chip(
                                          label: Text(
                                            status,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 11,
                                            ),
                                          ),
                                          backgroundColor: _statusColor(status),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      customer,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.route,
                                          size: 16,
                                          color: Colors.grey,
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(child: Text('$from -> $to')),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.local_shipping_outlined,
                                          size: 16,
                                          color: Colors.grey,
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text('$driver - $vehicle'),
                                        ),
                                        const Icon(
                                          Icons.edit_outlined,
                                          size: 18,
                                        ),
                                      ],
                                    ),
                                  ],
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
      ),
    );
  }

  void _editBooking(DocumentSnapshot doc) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: EditBookingSheet(bookingDoc: doc),
      ),
    );
  }
}

class _SummaryPill extends StatelessWidget {
  const _SummaryPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        ],
      ),
    );
  }
}

class EditBookingSheet extends StatefulWidget {
  final DocumentSnapshot bookingDoc;
  const EditBookingSheet({super.key, required this.bookingDoc});

  @override
  State<EditBookingSheet> createState() => _EditBookingSheetState();
}

class _EditBookingSheetState extends State<EditBookingSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _trackingCtrl;
  late final TextEditingController _lrNumberCtrl;
  late final TextEditingController _customerCtrl;
  late final TextEditingController _fromCtrl;
  late final TextEditingController _toCtrl;
  late final TextEditingController _exactDistanceCtrl;
  late final TextEditingController _loadingDateCtrl;
  late final TextEditingController _driverCtrl;
  late final TextEditingController _driver2Ctrl;
  late final TextEditingController _vehicleCtrl;
  late final TextEditingController _agentCtrl;
  late final TextEditingController _agentNoCtrl;
  late final TextEditingController _pickupPartyNoCtrl;
  late final TextEditingController _deliveryPartyNoCtrl;
  late final TextEditingController _freightCtrl;
  late final TextEditingController _vehicleTypeCtrl;
  String _status = 'Pending';
  bool _isSaving = false;

  Map<String, double>? _fromCoords;
  Map<String, double>? _toCoords;

  static const List<String> _statuses = [
    'Pending',
    'Moving Towards Load',
    'Loading',
    'In Transit',
    'Reached Destination',
    'Unloading',
    'Delivered',
    'Booking Completed',
    'Delay',
    'Cancelled',
  ];

  String _value(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString();
      }
    }
    return '';
  }

  @override
  void initState() {
    super.initState();
    final data = widget.bookingDoc.data() as Map<String, dynamic>;
    _trackingCtrl = TextEditingController(text: _value(data, ['trackingId']));
    _lrNumberCtrl = TextEditingController(text: _value(data, ['lrNumber']));
    _customerCtrl = TextEditingController(text: _value(data, ['customerName', 'customer']));
    _fromCtrl = TextEditingController(text: _value(data, ['from', 'fromLocation']));
    _toCtrl = TextEditingController(text: _value(data, ['to', 'toLocation']));
    _exactDistanceCtrl = TextEditingController(text: _value(data, ['billingDistance', 'exactDistance']));
    _loadingDateCtrl = TextEditingController(text: _value(data, ['loadingDate']));
    _driverCtrl = TextEditingController(text: _value(data, ['driver']));
    _driver2Ctrl = TextEditingController(text: _value(data, ['driver2']));
    _vehicleCtrl = TextEditingController(text: _value(data, ['vehicle', 'vehicleNumber']));
    _agentCtrl = TextEditingController(text: _value(data, ['agent']));
    _agentNoCtrl = TextEditingController(text: _value(data, ['agentNo']));
    _pickupPartyNoCtrl = TextEditingController(text: _value(data, ['pickupPartyNo']));
    _deliveryPartyNoCtrl = TextEditingController(text: _value(data, ['deliveryPartyNo']));
    _freightCtrl = TextEditingController(text: _value(data, ['freight']));
    _vehicleTypeCtrl = TextEditingController(text: _value(data, ['vehicleType']));
    
    _status = _value(data, ['status']).isEmpty ? 'Pending' : _value(data, ['status']);
    if (!_statuses.contains(_status)) _status = 'Pending';
  }

  @override
  void dispose() {
    _trackingCtrl.dispose();
    _lrNumberCtrl.dispose();
    _customerCtrl.dispose();
    _fromCtrl.dispose();
    _toCtrl.dispose();
    _exactDistanceCtrl.dispose();
    _loadingDateCtrl.dispose();
    _driverCtrl.dispose();
    _driver2Ctrl.dispose();
    _vehicleCtrl.dispose();
    _agentCtrl.dispose();
    _agentNoCtrl.dispose();
    _pickupPartyNoCtrl.dispose();
    _deliveryPartyNoCtrl.dispose();
    _freightCtrl.dispose();
    _vehicleTypeCtrl.dispose();
    super.dispose();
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

  Future<List<String>> _searchCollection(String collection, String field, String query) async {
    if (query.isEmpty) return [];
    final snap = await FirebaseFirestore.instance.collection(collection).get();
    return snap.docs
        .map((d) => d.data()[field]?.toString() ?? '')
        .where((s) => s.toLowerCase().contains(query.toLowerCase()) && s.isNotEmpty)
        .toSet()
        .toList();
  }

  Future<void> _updateBooking() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      await widget.bookingDoc.reference.update({
        'trackingId': _trackingCtrl.text.trim(),
        'lrNumber': _lrNumberCtrl.text.trim(),
        'customerName': _customerCtrl.text.trim(),
        'customer': _customerCtrl.text.trim(),
        'party': _customerCtrl.text.trim(),
        'from': _fromCtrl.text.trim(),
        'fromLocation': _fromCtrl.text.trim(),
        'to': _toCtrl.text.trim(),
        'toLocation': _toCtrl.text.trim(),
        'billingDistance': _exactDistanceCtrl.text.trim(),
        'loadingDate': _loadingDateCtrl.text.trim(),
        'driver': _driverCtrl.text.trim(),
        'driver2': _driver2Ctrl.text.trim(),
        'vehicle': _vehicleCtrl.text.trim(),
        'vehicleNumber': _vehicleCtrl.text.trim(),
        'vehicleType': _vehicleTypeCtrl.text.trim(),
        'agent': _agentCtrl.text.trim(),
        'agentNo': _agentNoCtrl.text.trim(),
        'pickupPartyNo': _pickupPartyNoCtrl.text.trim(),
        'deliveryPartyNo': _deliveryPartyNoCtrl.text.trim(),
        'freight': double.tryParse(_freightCtrl.text.trim()) ?? _freightCtrl.text.trim(),
        'status': _status,
        'updatedAt': DateTime.now().toIso8601String(),
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Booking updated')));
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.bookingDoc.data() as Map<String, dynamic>;
    final history = data['statusHistory'];

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.9,
      minChildSize: 0.45,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Form(
          key: _formKey,
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              const Text('Edit Booking', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              
              Row(
                children: [
                  Expanded(child: _field(_trackingCtrl, 'Tracking ID', Icons.confirmation_number_outlined)),
                  const SizedBox(width: 10),
                  Expanded(child: _field(_lrNumberCtrl, 'LR Number', Icons.numbers)),
                ],
              ),
              
              _buildFirestoreTypeAhead(
                controller: _customerCtrl,
                label: 'Customer Name',
                icon: Icons.person_outline,
                collection: 'parties',
                field: 'name',
              ),
              
              Row(
                children: [
                  Expanded(
                    child: _buildLocationTypeAhead(
                      controller: _fromCtrl,
                      label: 'From / Pickup',
                      icon: Icons.location_on_outlined,
                      isFrom: true,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildLocationTypeAhead(
                      controller: _toCtrl,
                      label: 'To / Drop',
                      icon: Icons.flag_outlined,
                      isFrom: false,
                    ),
                  ),
                ],
              ),

              Row(
                children: [
                  Expanded(child: _field(_loadingDateCtrl, 'Loading Date', Icons.calendar_today_outlined)),
                  const SizedBox(width: 10),
                  Expanded(child: _field(_exactDistanceCtrl, 'Distance (KM)', Icons.straighten, TextInputType.number)),
                ],
              ),
              
              Row(
                children: [
                  Expanded(
                    child: _buildFirestoreTypeAhead(
                      controller: _driverCtrl,
                      label: 'Driver 1',
                      icon: Icons.person_pin_circle_outlined,
                      collection: 'drivers',
                      field: 'name',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildFirestoreTypeAhead(
                      controller: _driver2Ctrl,
                      label: 'Driver 2',
                      icon: Icons.person_add_alt,
                      collection: 'drivers',
                      field: 'name',
                    ),
                  ),
                ],
              ),
              
              Row(
                children: [
                  Expanded(
                    child: _buildFirestoreTypeAhead(
                      controller: _vehicleCtrl,
                      label: 'Vehicle Number',
                      icon: Icons.local_shipping_outlined,
                      collection: 'vehicles',
                      field: 'number',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: _field(_vehicleTypeCtrl, 'Vehicle Type', Icons.category_outlined)),
                ],
              ),
              
              Row(
                children: [
                  Expanded(
                    child: _buildFirestoreTypeAhead(
                      controller: _agentCtrl,
                      label: 'Agent',
                      icon: Icons.support_agent_outlined,
                      collection: 'portal_users',
                      field: 'username',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: _field(_agentNoCtrl, 'Agent Phone', Icons.phone_outlined, TextInputType.phone)),
                ],
              ),
              
              Row(
                children: [
                  Expanded(child: _field(_pickupPartyNoCtrl, 'Pickup Party No', Icons.call_outlined, TextInputType.phone)),
                  const SizedBox(width: 10),
                  Expanded(child: _field(_deliveryPartyNoCtrl, 'Delivery Party No', Icons.phone_forwarded_outlined, TextInputType.phone)),
                ],
              ),
              
              _field(_freightCtrl, 'Freight Amount', Icons.payments_outlined, TextInputType.number),
              
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _status,
                decoration: const InputDecoration(labelText: 'Status', border: OutlineInputBorder()),
                items: _statuses.map((status) => DropdownMenuItem(value: status, child: Text(status))).toList(),
                onChanged: (value) => setState(() => _status = value ?? 'Pending'),
              ),
              
              if (history is List && history.isNotEmpty) ...[
                const SizedBox(height: 18),
                const Text('Status History', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ...history.take(8).map((item) {
                  final row = item is Map ? item : {};
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.timeline_outlined),
                    title: Text(row['status']?.toString() ?? 'Status update'),
                    subtitle: Text(row['timestamp']?.toString() ?? ''),
                    trailing: Text(row['odometer']?.toString() ?? ''),
                  );
                }),
              ],
              const SizedBox(height: 22),
              
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _updateBooking,
                  icon: _isSaving
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.save_outlined),
                  label: Text(_isSaving ? 'Saving...' : 'Save Changes'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _field(TextEditingController controller, String label, IconData icon, [TextInputType? keyboardType]) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  Widget _buildFirestoreTypeAhead({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String collection,
    required String field,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TypeAheadField<String>(
        controller: controller,
        builder: (context, controller, focusNode) {
          return TextFormField(
            controller: controller,
            focusNode: focusNode,
            decoration: InputDecoration(
              labelText: label,
              prefixIcon: Icon(icon),
              border: const OutlineInputBorder(),
            ),
          );
        },
        suggestionsCallback: (pattern) => _searchCollection(collection, field, pattern),
        itemBuilder: (context, suggestion) => ListTile(title: Text(suggestion)),
        onSelected: (suggestion) => controller.text = suggestion,
      ),
    );
  }

  Widget _buildLocationTypeAhead({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required bool isFrom,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TypeAheadField<Map<String, dynamic>>(
        controller: controller,
        builder: (context, controller, focusNode) {
          return TextFormField(
            controller: controller,
            focusNode: focusNode,
            decoration: InputDecoration(
              labelText: label,
              prefixIcon: Icon(icon),
              border: const OutlineInputBorder(),
            ),
          );
        },
        suggestionsCallback: (pattern) => _getLocationSuggestions(pattern),
        itemBuilder: (context, suggestion) => ListTile(title: Text(suggestion['formatted'] ?? '')),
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
      ),
    );
  }
}
