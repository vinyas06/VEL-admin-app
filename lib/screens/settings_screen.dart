import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../main.dart';
import 'create_booking_screen.dart';
import 'booking_list_screen.dart';
import 'add_agent_screen.dart';
import 'financial_reports_screen.dart';
import 'dynamic_list_screen.dart';
import 'dynamic_form_screen.dart';
import 'user_approvals_screen.dart';
import 'activity_logs_screen.dart';
import 'document_alerts_screen.dart';
import 'party_ledger_screen.dart';
import 'driver_salary_screen.dart';
import 'driver_finance_screen.dart';
import 'commission_rules_screen.dart';
import 'backup_screen.dart';

class SettingsScreen extends StatefulWidget {
  final Function(int) onNavigate;
  const SettingsScreen({super.key, required this.onNavigate});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final Map<String, bool> _expandedSections = {
    'Overview': true,
    'Bookings': false,
    'Fleet': false,
    'Network': false,
    'Accounts': false,
    'Data Tools': false,
  };
  bool _driverBookingEnabled = true;
  int _salaryPayoutDay = 10;
  bool _loadingSystemSettings = true;
  bool _savingSystemSettings = false;

  @override
  void initState() {
    super.initState();
    _loadSystemSettings();
  }

  Future<void> _loadSystemSettings() async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('settings')
          .doc('company_profile')
          .get();
      final data = snap.data() ?? {};
      if (mounted) {
        setState(() {
          _driverBookingEnabled = data['driverBookingEnabled'] != false;
          _salaryPayoutDay = _parseSalaryDay(data['salaryPayoutDay']);
          _loadingSystemSettings = false;
        });
      }
    } catch (e) {
      debugPrint('System settings load error: $e');
      if (mounted) setState(() => _loadingSystemSettings = false);
    }
  }

  int _parseSalaryDay(dynamic value) {
    final parsed = int.tryParse(value?.toString() ?? '') ?? 10;
    return parsed.clamp(1, 31);
  }

  Future<void> _saveSystemSettings({
    bool? driverBookingEnabled,
    int? salaryPayoutDay,
  }) async {
    final nextDriverBookingEnabled =
        driverBookingEnabled ?? _driverBookingEnabled;
    final nextSalaryPayoutDay = (salaryPayoutDay ?? _salaryPayoutDay).clamp(
      1,
      31,
    );

    setState(() {
      _savingSystemSettings = true;
      _driverBookingEnabled = nextDriverBookingEnabled;
      _salaryPayoutDay = nextSalaryPayoutDay;
    });

    try {
      await FirebaseFirestore.instance
          .collection('settings')
          .doc('company_profile')
          .set({
            'driverBookingEnabled': nextDriverBookingEnabled,
            'salaryPayoutDay': nextSalaryPayoutDay,
            'updatedAt': DateTime.now().toIso8601String(),
          }, SetOptions(merge: true));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('System settings updated.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update settings: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _savingSystemSettings = false);
    }
  }

  Future<void> _editSalaryPayoutDay() async {
    final controller = TextEditingController(text: _salaryPayoutDay.toString());
    final result = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Monthly Salary Date'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Day of month',
            helperText: 'Example: 10 means salary date is the 10th every month.',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context, _parseSalaryDay(controller.text));
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    controller.dispose();
    if (result != null) {
      await _saveSystemSettings(salaryPayoutDay: result);
    }
  }

  void _toggleSection(String key) {
    setState(() {
      _expandedSections[key] = !(_expandedSections[key] ?? false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = themeProvider.isDarkMode;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
      children: [
        // Premium Profile / Summary Card
        Card(
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                colors: isDark
                    ? [const Color(0xFF1E3C72), const Color(0xFF2A5298)]
                    : [const Color(0xFFE0EAFC), const Color(0xFFCFDEF3)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            padding: const EdgeInsets.all(20.0),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: isDark ? Colors.blue.shade800 : Colors.blue.shade200,
                  child: const Icon(Icons.admin_panel_settings, size: 35, color: Colors.white),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Main Admin Dashboard',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Veerashaiva Express Logistics',
                        style: TextStyle(
                          fontSize: 14,
                          color: isDark ? Colors.white70 : Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),

        _buildSystemSettingsCard(isDark),
        const SizedBox(height: 24),

        // 1. OVERVIEW SECTION
        _buildSectionHeader('Overview', Icons.space_dashboard_outlined, 'Overview'),
        if (_expandedSections['Overview'] == true) ...[
          _buildItemTile(
            title: 'Dashboard',
            subtitle: 'Admin central summary',
            icon: Icons.dashboard,
            color: Colors.blue,
            onTap: () => widget.onNavigate(0),
          ),
          _buildItemTile(
            title: 'Live Tracking',
            subtitle: 'Track drivers live on maps',
            icon: Icons.map,
            color: Colors.green,
            onTap: () => widget.onNavigate(1),
          ),
          _buildItemTile(
            title: 'Reports',
            subtitle: 'Financial and booking reports',
            icon: Icons.insert_chart,
            color: Colors.purple,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const FinancialReportsScreen()),
            ),
          ),
          _buildItemTile(
            title: 'User Approvals',
            subtitle: 'Approve new portal users',
            icon: Icons.verified_user,
            color: Colors.orange,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const UserApprovalsScreen()),
            ),
          ),
          _buildItemTile(
            title: 'Activity Tracker',
            subtitle: 'Audit log of actions',
            icon: Icons.history_edu,
            color: Colors.teal,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ActivityLogsScreen()),
            ),
          ),
        ],

        // 2. BOOKINGS SECTION
        _buildSectionHeader('Bookings', Icons.book_online_outlined, 'Bookings'),
        if (_expandedSections['Bookings'] == true) ...[
          _buildItemTile(
            title: 'New Estimate',
            subtitle: 'Generate pricing quotation',
            icon: Icons.calculate_outlined,
            color: Colors.indigo,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DynamicFormScreen.estimate()),
            ),
          ),
          _buildItemTile(
            title: 'Estimate List',
            subtitle: 'Manage all estimations',
            icon: Icons.history,
            color: Colors.deepOrange,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DynamicListScreen.estimates()),
            ),
          ),
          _buildItemTile(
            title: 'New Booking',
            subtitle: 'Create a new dispatch/trip',
            icon: Icons.add_box_outlined,
            color: Colors.blueAccent,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CreateBookingScreen()),
            ),
          ),
          _buildItemTile(
            title: 'Booking List',
            subtitle: 'View and edit active bookings',
            icon: Icons.list_alt,
            color: Colors.blueGrey,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const BookingListScreen()),
            ),
          ),
          _buildItemTile(
            title: 'Live Trips',
            subtitle: 'Show active transit status',
            icon: Icons.route_outlined,
            color: Colors.green,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DynamicListScreen.liveTrips()),
            ),
          ),
          _buildItemTile(
            title: 'Odometer Logs',
            subtitle: 'Check vehicle mileage readings',
            icon: Icons.speed_outlined,
            color: Colors.redAccent,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DynamicListScreen.odoLogs()),
            ),
          ),
        ],

        // 3. FLEET SECTION
        _buildSectionHeader('Fleet', Icons.directions_car_outlined, 'Fleet'),
        if (_expandedSections['Fleet'] == true) ...[
          _buildItemTile(
            title: 'Vehicle List',
            subtitle: 'Manage trucks and permits',
            icon: Icons.local_shipping,
            color: Colors.purple,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DynamicListScreen.vehicles()),
            ),
          ),
          _buildItemTile(
            title: 'Add Vehicle',
            subtitle: 'Register new truck',
            icon: Icons.add_circle_outline,
            color: Colors.pink,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DynamicFormScreen.vehicle()),
            ),
          ),
          _buildItemTile(
            title: 'Driver List',
            subtitle: 'View profiles and contacts',
            icon: Icons.people,
            color: Colors.teal,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DynamicListScreen.drivers()),
            ),
          ),
          _buildItemTile(
            title: 'Add Driver',
            subtitle: 'Hire and sign up new driver',
            icon: Icons.person_add_outlined,
            color: Colors.cyan,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DynamicFormScreen.driver()),
            ),
          ),
          _buildItemTile(
            title: 'Document Alerts',
            subtitle: 'Permit & License expiry track',
            icon: Icons.warning_amber_rounded,
            color: Colors.amber.shade800,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DocumentAlertsScreen()),
            ),
          ),
        ],

        // 4. NETWORK SECTION
        _buildSectionHeader('Network', Icons.hub_outlined, 'Network'),
        if (_expandedSections['Network'] == true) ...[
          _buildItemTile(
            title: 'Party List',
            subtitle: 'Customer directory',
            icon: Icons.business,
            color: Colors.blueAccent,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DynamicListScreen.parties()),
            ),
          ),
          _buildItemTile(
            title: 'Add Party',
            subtitle: 'Register new customer party',
            icon: Icons.add_business_outlined,
            color: Colors.blue,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DynamicFormScreen.party()),
            ),
          ),
          _buildItemTile(
            title: 'Party Ledger',
            subtitle: 'Track debits & billing balances',
            icon: Icons.account_balance_wallet_outlined,
            color: Colors.indigo,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PartyLedgerScreen()),
            ),
          ),
          _buildItemTile(
            title: 'Commission Agents',
            subtitle: 'Broker directory',
            icon: Icons.handshake_outlined,
            color: Colors.teal,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DynamicListScreen.agents()),
            ),
          ),
          _buildItemTile(
            title: 'Add Agent',
            subtitle: 'Sign up a new agent',
            icon: Icons.person_add,
            color: Colors.orange,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddAgentScreen()),
            ),
          ),
        ],

        // 5. ACCOUNTS SECTION
        _buildSectionHeader('Accounts', Icons.account_balance_outlined, 'Accounts'),
        if (_expandedSections['Accounts'] == true) ...[
          _buildItemTile(
            title: 'Financial Overview',
            subtitle: 'Business balances and net profit',
            icon: Icons.pie_chart,
            color: Colors.green,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const FinancialReportsScreen()),
            ),
          ),
          _buildItemTile(
            title: 'Tripwise Receipts',
            subtitle: 'Billing entries on bookings',
            icon: Icons.receipt_long,
            color: Colors.indigo,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DynamicListScreen.tripwiseReceipts()),
            ),
          ),
          _buildItemTile(
            title: 'Transactions',
            subtitle: 'Full double-entry general ledger',
            icon: Icons.compare_arrows,
            color: Colors.purple,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DynamicListScreen.transactions()),
            ),
          ),
          _buildItemTile(
            title: 'Payment In',
            subtitle: 'Voucher for incoming cash/bank',
            icon: Icons.login,
            color: Colors.green,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DynamicFormScreen.paymentIn()),
            ),
          ),
          _buildItemTile(
            title: 'Payment Out',
            subtitle: 'Voucher for payments made',
            icon: Icons.logout,
            color: Colors.red,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DynamicFormScreen.paymentOut()),
            ),
          ),
          _buildItemTile(
            title: 'Self Transfer',
            subtitle: 'Transfer funds between accounts',
            icon: Icons.swap_horiz,
            color: Colors.blue,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DynamicFormScreen.selfTransfer()),
            ),
          ),
          _buildItemTile(
            title: 'Driver Advances',
            subtitle: 'Track active trip cash advances',
            icon: Icons.money,
            color: Colors.orange,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DynamicListScreen.driverAdvances()),
            ),
          ),
          _buildItemTile(
            title: 'Driver Finance & Settlements',
            subtitle: 'Salary, commission, cash, advances, and audited settlements',
            icon: Icons.account_balance_wallet_outlined,
            color: Colors.blue,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DriverFinanceScreen()),
            ),
          ),
          _buildItemTile(
            title: 'Driver Commission Rules',
            subtitle: 'Rates by vehicle, city, service, trip, or driver category',
            icon: Icons.rule,
            color: Colors.indigo,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CommissionRulesScreen()),
            ),
          ),
          _buildItemTile(
            title: 'Driver Salary Ledger',
            subtitle: 'View the existing monthly salary ledger',
            icon: Icons.payments,
            color: Colors.teal,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DriverSalaryScreen()),
            ),
          ),
          _buildItemTile(
            title: 'Add Expense',
            subtitle: 'Log direct office or fleet expense',
            icon: Icons.trending_down,
            color: Colors.redAccent,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DynamicFormScreen.expense()),
            ),
          ),
          _buildItemTile(
            title: 'Loans',
            subtitle: 'EMI trackers and loan accounts',
            icon: Icons.savings_outlined,
            color: Colors.amber.shade800,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DynamicListScreen.loans()),
            ),
          ),
          _buildItemTile(
            title: 'Approve Expenses',
            subtitle: 'Review driver uploaded slips',
            icon: Icons.rate_review_outlined,
            color: Colors.deepPurple,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DynamicListScreen.approveExpenses()),
            ),
          ),
          _buildItemTile(
            title: 'Consolidated Bill',
            subtitle: 'Generate bulk party invoices',
            icon: Icons.inventory_2_outlined,
            color: Colors.blueGrey,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DynamicListScreen.consolidatedBill()),
            ),
          ),
          _buildItemTile(
            title: 'Add Account',
            subtitle: 'Add bank accounts or cash books',
            icon: Icons.account_balance_wallet,
            color: Colors.indigoAccent,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DynamicFormScreen.account()),
            ),
          ),
          _buildItemTile(
            title: 'Family Credit/Debit',
            subtitle: 'Track family loans & deposits',
            icon: Icons.people_alt_outlined,
            color: Colors.pinkAccent,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DynamicListScreen.familyCreditDebit()),
            ),
          ),
        ],

        // 6. DATA TOOLS SECTION
        _buildSectionHeader('Data Tools', Icons.analytics_outlined, 'Data Tools'),
        if (_expandedSections['Data Tools'] == true) ...[
          _buildItemTile(
            title: 'FY & Backup',
            subtitle: 'Backup logs and databases',
            icon: Icons.cloud_upload_outlined,
            color: Colors.blue,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const BackupScreen()),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSystemSettingsCard(bool isDark) {
    return Card(
      color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: _loadingSystemSettings
            ? const Center(child: CircularProgressIndicator())
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.tune, color: Colors.blueAccent),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'System Controls',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                      ),
                      if (_savingSystemSettings)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Driver app booking'),
                    subtitle: const Text(
                      'Allow drivers to create bookings from the driver app.',
                    ),
                    value: _driverBookingEnabled,
                    onChanged: _savingSystemSettings
                        ? null
                        : (value) =>
                              _saveSystemSettings(driverBookingEnabled: value),
                  ),
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.calendar_month_outlined),
                    title: const Text('Monthly salary date'),
                    subtitle: Text(
                      'Salary date is day $_salaryPayoutDay of every month.',
                    ),
                    trailing: const Icon(Icons.edit_outlined),
                    onTap: _savingSystemSettings ? null : _editSalaryPayoutDay,
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon, String key) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = themeProvider.isDarkMode;
    final isExpanded = _expandedSections[key] ?? false;

    return Padding(
      padding: const EdgeInsets.only(top: 8.0, bottom: 8.0),
      child: Card(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 1,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _toggleSection(key),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
            child: Row(
              children: [
                Icon(icon, color: Colors.blueAccent, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                ),
                Icon(
                  isExpanded ? Icons.expand_less : Icons.expand_more,
                  color: Colors.grey,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildItemTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(left: 8.0, right: 8.0, bottom: 8.0),
      elevation: 0,
      color: Colors.transparent,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 2.0),
        leading: Container(
          padding: const EdgeInsets.all(8.0),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8.0),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(color: Colors.grey, fontSize: 12),
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }
}
