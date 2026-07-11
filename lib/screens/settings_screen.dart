import 'package:flutter/material.dart';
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
            title: 'Driver Salary Ledger',
            subtitle: 'Calculate salary and payouts',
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
            color: color.withOpacity(0.15),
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
