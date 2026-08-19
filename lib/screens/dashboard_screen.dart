import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../main.dart';
import 'login_screen.dart';
import 'create_booking_screen.dart';
import 'map_screen.dart';
import 'booking_list_screen.dart';
import 'add_agent_screen.dart';
import 'financial_reports_screen.dart';
import 'settings_screen.dart';
import '../services/api_client.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;

  Future<void> _logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    await ApiClient.instance.logout();
    if (context.mounted) {
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: (_) => const LoginScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    // We will build the body based on the selected index
    Widget bodyContent;
    switch (_currentIndex) {
      case 0:
        bodyContent = _buildHomeTab(context);
        break;
      case 1:
        bodyContent = const MapScreen();
        break;
      case 2:
        bodyContent = _buildAgentsTab();
        break;
      case 3:
        bodyContent = SettingsScreen(
          onNavigate: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
        );
        break;
      default:
        bodyContent = _buildHomeTab(context);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'VEL-Admin app',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(
              themeProvider.isDarkMode ? Icons.light_mode : Icons.dark_mode,
            ),
            onPressed: () {
              themeProvider.toggleTheme();
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _logout(context),
          ),
        ],
      ),
      body: bodyContent,

      // Floating Action Button for Create Booking
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const CreateBookingScreen(),
            ),
          );
        },
        backgroundColor: Colors.blueAccent,
        elevation: 4,
        child: const Icon(Icons.add, size: 28, color: Colors.white),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,

      // Instagram-style Bottom Navigation Bar
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 8.0,
        clipBehavior: Clip.antiAlias,
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          type: BottomNavigationBarType.fixed,
          showSelectedLabels: true,
          showUnselectedLabels: false,
          selectedItemColor: Colors.blueAccent,
          unselectedItemColor: Colors.grey,
          elevation: 0,
          backgroundColor: Colors.transparent,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.map_outlined),
              activeIcon: Icon(Icons.map),
              label: 'Map',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.people_outline),
              activeIcon: Icon(Icons.people),
              label: 'Agents',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeTab(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'VEL Command Center',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),

          // Real-time Stats Grid using StreamBuilders
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1.5,
            children: [
              _buildStreamStatCard(
                'Active Bookings',
                'bookings',
                Icons.local_shipping,
                Colors.blue,
              ),
              _buildStreamStatCard(
                'Total Drivers',
                'drivers',
                Icons.people,
                Colors.green,
              ),
              _buildStreamStatCard(
                'Agents',
                'portal_users',
                Icons.admin_panel_settings,
                Colors.orange,
              ),
              _buildStreamStatCard(
                'Vehicles',
                'vehicles',
                Icons.directions_car,
                Colors.purple,
              ),
            ],
          ),

          const SizedBox(height: 30),
          const Text(
            'Quick Actions',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),

          _buildActionTile('Create Booking', Icons.add_road, Colors.blue, () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CreateBookingScreen()),
            );
          }),
          _buildActionTile(
            'View All Bookings',
            Icons.list_alt,
            Colors.indigo,
            () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const BookingListScreen()),
              );
            },
          ),
          _buildActionTile('Driver Tracking', Icons.route, Colors.green, () {
            setState(() => _currentIndex = 1);
          }),
          _buildActionTile('Add Agent', Icons.person_add, Colors.teal, () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddAgentScreen()),
            );
          }),
          _buildActionTile(
            'Financial Reports',
            Icons.insert_chart_outlined,
            Colors.deepOrange,
            () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const FinancialReportsScreen(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStreamStatCard(
    String title,
    String collectionName,
    IconData icon,
    Color color,
  ) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection(collectionName).snapshots(),
      builder: (context, snapshot) {
        String value = '...';
        if (snapshot.hasData) {
          value = snapshot.data!.docs.length.toString();
        } else if (snapshot.hasError) {
          value = 'Err';
        }

        return _buildStaticStatCard(title, value, icon, color);
      },
    );
  }

  Widget _buildStaticStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              value,
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionTile(
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        ),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }

  Widget _buildAgentsTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('portal_users').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Error loading agents'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final agents = snapshot.data!.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final role = (data['role'] ?? data['requestedRole'] ?? '')
              .toString()
              .toLowerCase();
          return role.contains('agent') ||
              role.contains('admin') ||
              role.isEmpty;
        }).toList();
        if (agents.isEmpty) {
          return const Center(child: Text('No agents found.'));
        }

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AddAgentScreen()),
                    );
                  },
                  icon: const Icon(Icons.person_add_alt_1),
                  label: const Text('Add Agent'),
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: agents.length,
                itemBuilder: (context, index) {
                  final data = agents[index].data() as Map<String, dynamic>;
                  final username =
                      (data['username'] ?? data['name'] ?? 'Unknown')
                          .toString();
                  final role =
                      (data['role'] ?? data['requestedRole'] ?? 'Agent')
                          .toString();
                  final phone = (data['phone'] ?? data['mobile'] ?? '')
                      .toString();
                  final initial = username.isNotEmpty
                      ? username[0].toUpperCase()
                      : 'A';

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.teal.shade100,
                        child: Text(
                          initial,
                          style: const TextStyle(color: Colors.teal),
                        ),
                      ),
                      title: Text(
                        username,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(phone.isEmpty ? role : '$role - $phone'),
                      trailing: const Icon(Icons.verified_user_outlined),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
