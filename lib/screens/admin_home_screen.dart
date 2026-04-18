import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'role_selection_screen.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _currentIndex = 0;
  bool _isLoadingRequests = true;
  bool _isLoadingCitizens = true;
  bool _isLoadingCollectors = true;
  bool _isLoadingPendingUsers = true;

  List<Map<String, dynamic>> allRequests = [];
  List<Map<String, dynamic>> citizens = [];
  List<Map<String, dynamic>> collectors = [];
  List<Map<String, dynamic>> pendingCollectors = [];

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    await Future.wait([
      _loadRequests(),
      _loadUsers('citizen'),
      _loadUsers('collector'),
      _loadPendingUsers(),
    ]);
  }

  Future<void> _loadRequests() async {
    try {
      final response = await http.get(
        Uri.parse('http://192.227.248.68/waste/get_all_requests.php'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is List) {
          setState(() {
            allRequests = data.cast<Map<String, dynamic>>();
            _isLoadingRequests = false;
          });
          return;
        }
      }
    } catch (_) {}
    setState(() => _isLoadingRequests = false);
  }

  Future<void> _loadUsers(String role) async {
    try {
      final response = await http.get(
        Uri.parse('http://192.227.248.68/waste/get_users.php?role=$role'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is List) {
          setState(() {
            if (role == 'citizen') {
              citizens = data.cast<Map<String, dynamic>>();
              _isLoadingCitizens = false;
            } else {
              collectors = data.cast<Map<String, dynamic>>();
              _isLoadingCollectors = false;
            }
          });
          return;
        }
      }
    } catch (_) {}
    setState(() {
      if (role == 'citizen') _isLoadingCitizens = false;
      else _isLoadingCollectors = false;
    });
  }

  Future<void> _loadPendingUsers() async {
    try {
      final response = await http.get(
        Uri.parse('http://192.227.248.68/waste/get_pending_users.php'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 'success' && data['users'] is List) {
          setState(() {
            pendingCollectors = (data['users'] as List).cast<Map<String, dynamic>>();
            _isLoadingPendingUsers = false;
          });
          return;
        }
      }
    } catch (_) {}
    setState(() => _isLoadingPendingUsers = false);
  }

  Future<void> _approveUser(int userId, String action) async {
    try {
      final response = await http.post(
        Uri.parse('http://192.227.248.68/waste/approve_user.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'user_id': userId, 'action': action}),
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(data['message'] ?? 'Done'),
              backgroundColor: action == 'approve' ? Colors.green : Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Network error'), backgroundColor: Colors.red),
        );
      }
    }
    // Reload pending users and collectors list
    await Future.wait([_loadPendingUsers(), _loadUsers('collector')]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5FA),
      body: SafeArea(
        child: IndexedStack(
          index: _currentIndex,
          children: [
            _buildOverviewTab(),
            _buildRequestsTab(),
            _buildUsersTab('citizen', citizens, _isLoadingCitizens),
            _buildUsersTab('collector', collectors, _isLoadingCollectors),
            _buildApprovalsTab(),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (i) => setState(() => _currentIndex = i),
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: const Color(0xFF7B1FA2),
          unselectedItemColor: Colors.grey.shade400,
          selectedFontSize: 12,
          unselectedFontSize: 12,
          elevation: 0,
          items: [
            const BottomNavigationBarItem(icon: Icon(Icons.dashboard_rounded), label: 'Overview'),
            const BottomNavigationBarItem(icon: Icon(Icons.receipt_long_rounded), label: 'Requests'),
            const BottomNavigationBarItem(icon: Icon(Icons.people_outline_rounded), label: 'Citizens'),
            const BottomNavigationBarItem(icon: Icon(Icons.local_shipping_outlined), label: 'Collectors'),
            BottomNavigationBarItem(
              icon: Badge(
                isLabelVisible: pendingCollectors.isNotEmpty,
                label: Text('${pendingCollectors.length}', style: const TextStyle(fontSize: 10)),
                child: const Icon(Icons.verified_user_outlined),
              ),
              label: 'Approvals',
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────── OVERVIEW TAB ───────────────────
  Widget _buildOverviewTab() {
    final pending = allRequests.where((r) => r['status'] == 'pending').length;
    final accepted = allRequests.where((r) => r['status'] == 'accepted').length;
    final completed = allRequests.where((r) => r['status'] == 'completed').length;

    return RefreshIndicator(
      color: const Color(0xFF7B1FA2),
      onRefresh: _loadAllData,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Header
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF7B1FA2), Color(0xFFAB47BC)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.shield_outlined, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Admin Panel', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Color(0xFF1A1A2E))),
                    Text('Reskala Dashboard', style: TextStyle(fontSize: 14, color: Colors.grey)),
                  ],
                ),
              ),
              _buildIconBtn(Icons.logout_rounded, () async {
                final prefs = await SharedPreferences.getInstance();
                await prefs.clear();
                if (!context.mounted) return;
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
                  (_) => false,
                );
              }),
            ],
          ),
          const SizedBox(height: 24),

          // Stats cards
          Row(
            children: [
              Expanded(child: _statCard('Requests', '${allRequests.length}', Icons.receipt_long_rounded, const Color(0xFF7B1FA2), const Color(0xFFF3E5F5))),
              const SizedBox(width: 12),
              Expanded(child: _statCard('Citizens', '${citizens.length}', Icons.people_outline_rounded, const Color(0xFF43A047), const Color(0xFFE8F5E9))),
              const SizedBox(width: 12),
              Expanded(child: _statCard('Collectors', '${collectors.length}', Icons.local_shipping_outlined, const Color(0xFF1E88E5), const Color(0xFFE3F2FD))),
            ],
          ),
          const SizedBox(height: 20),

          // Status breakdown
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 2))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Request Status', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Color(0xFF1A1A2E))),
                const SizedBox(height: 16),
                _statusRow('Pending', pending, Colors.orange),
                const SizedBox(height: 10),
                _statusRow('Accepted', accepted, Colors.blue),
                const SizedBox(height: 10),
                _statusRow('Completed', completed, Colors.green),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Recent requests
          const Text('Recent Activity', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Color(0xFF1A1A2E))),
          const SizedBox(height: 12),
          if (_isLoadingRequests)
            const Center(child: CircularProgressIndicator(color: Color(0xFF7B1FA2)))
          else if (allRequests.isEmpty)
            _emptyState('No requests yet', Icons.receipt_long_rounded)
          else
            ...allRequests.take(5).map((r) => _requestCard(r)),
        ],
      ),
    );
  }

  Widget _statusRow(String label, int count, Color color) {
    final total = allRequests.isEmpty ? 1 : allRequests.length;
    return Row(
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: TextStyle(color: Colors.grey.shade700, fontWeight: FontWeight.w500))),
        Text('$count', style: TextStyle(fontWeight: FontWeight.w700, color: Colors.grey.shade800)),
        const SizedBox(width: 12),
        SizedBox(
          width: 80,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: count / total,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation(color),
              minHeight: 6,
            ),
          ),
        ),
      ],
    );
  }

  // ─────────────────── REQUESTS TAB ───────────────────
  Widget _buildRequestsTab() {
    return RefreshIndicator(
      color: const Color(0xFF7B1FA2),
      onRefresh: _loadRequests,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('All Requests', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Color(0xFF1A1A2E))),
          const SizedBox(height: 4),
          Text('${allRequests.length} total requests', style: TextStyle(color: Colors.grey.shade500)),
          const SizedBox(height: 20),
          if (_isLoadingRequests)
            const Padding(
              padding: EdgeInsets.only(top: 40),
              child: Center(child: CircularProgressIndicator(color: Color(0xFF7B1FA2))),
            )
          else if (allRequests.isEmpty)
            _emptyState('No requests found', Icons.receipt_long_rounded)
          else
            ...allRequests.map((r) => _requestCard(r)),
        ],
      ),
    );
  }

  Widget _requestCard(Map<String, dynamic> r) {
    final status = (r['status'] ?? 'pending').toString().toLowerCase();
    final Color statusColor;
    final Color statusBg;
    final IconData statusIcon;

    switch (status) {
      case 'accepted':
        statusColor = const Color(0xFF1E88E5);
        statusBg = const Color(0xFFE3F2FD);
        statusIcon = Icons.check_circle_outline;
        break;
      case 'completed':
        statusColor = const Color(0xFF43A047);
        statusBg = const Color(0xFFE8F5E9);
        statusIcon = Icons.task_alt_rounded;
        break;
      case 'rejected':
        statusColor = const Color(0xFFE53935);
        statusBg = const Color(0xFFFFEBEE);
        statusIcon = Icons.cancel_outlined;
        break;
      default:
        statusColor = const Color(0xFFFB8C00);
        statusBg = const Color(0xFFFFF3E0);
        statusIcon = Icons.schedule_rounded;
    }

    final citizenName = '${r['citizen_first_name'] ?? ''} ${r['citizen_last_name'] ?? ''}'.trim();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFF3E5F5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.recycling, color: Color(0xFF7B1FA2), size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r['material_type'] ?? 'Unknown',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF1A1A2E)),
                    ),
                    if (citizenName.isNotEmpty)
                      Text(citizenName, style: TextStyle(fontSize: 13, color: Colors.grey.shade500)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(20)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, size: 14, color: statusColor),
                    const SizedBox(width: 4),
                    Text(
                      status[0].toUpperCase() + status.substring(1),
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: statusColor),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _infoChip(Icons.scale_outlined, '${r['estimated_weight'] ?? '?'} kg'),
              const SizedBox(width: 12),
              _infoChip(Icons.location_on_outlined, r['wilaya'] ?? 'N/A'),
              const SizedBox(width: 12),
              if (r['created_at'] != null)
                _infoChip(Icons.calendar_today_outlined, _formatDate(r['created_at'].toString())),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoChip(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.grey.shade400),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
      ],
    );
  }

  // ─────────────────── USERS TAB ───────────────────
  Widget _buildUsersTab(String role, List<Map<String, dynamic>> users, bool loading) {
    final isCitizen = role == 'citizen';
    final Color accentColor = isCitizen ? const Color(0xFF43A047) : const Color(0xFF1E88E5);
    final Color lightColor = isCitizen ? const Color(0xFFE8F5E9) : const Color(0xFFE3F2FD);
    final IconData roleIcon = isCitizen ? Icons.person_outline_rounded : Icons.local_shipping_outlined;
    final String title = isCitizen ? 'Citizens' : 'Collectors';

    return RefreshIndicator(
      color: accentColor,
      onRefresh: () => _loadUsers(role),
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Color(0xFF1A1A2E))),
          const SizedBox(height: 4),
          Text('${users.length} registered ${title.toLowerCase()}', style: TextStyle(color: Colors.grey.shade500)),
          const SizedBox(height: 20),
          if (loading)
            const Padding(
              padding: EdgeInsets.only(top: 40),
              child: Center(child: CircularProgressIndicator(color: Color(0xFF7B1FA2))),
            )
          else if (users.isEmpty)
            _emptyState('No ${title.toLowerCase()} found', roleIcon)
          else
            ...users.map((u) => _userCard(u, accentColor, lightColor, roleIcon)),
        ],
      ),
    );
  }

  Widget _userCard(Map<String, dynamic> u, Color accent, Color lightColor, IconData icon) {
    final name = '${u['first_name'] ?? ''} ${u['last_name'] ?? ''}'.trim();
    final initials = name.isNotEmpty
        ? name.split(' ').map((w) => w.isNotEmpty ? w[0].toUpperCase() : '').take(2).join()
        : '?';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          // Avatar with initials
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: lightColor,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                initials,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: accent),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isNotEmpty ? name : 'Unknown',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1A1A2E)),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.email_outlined, size: 13, color: Colors.grey.shade400),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        u['email'] ?? 'N/A',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                if (u['phone'] != null && u['phone'].toString().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(Icons.phone_outlined, size: 13, color: Colors.grey.shade400),
                      const SizedBox(width: 4),
                      Text(u['phone'].toString(), style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
                    ],
                  ),
                ],
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: Colors.grey.shade300),
        ],
      ),
    );
  }

  // ─────────────────── APPROVALS TAB ───────────────────
  Widget _buildApprovalsTab() {
    return RefreshIndicator(
      color: const Color(0xFFFF6F00),
      onRefresh: _loadPendingUsers,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Pending Approvals', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Color(0xFF1A1A2E))),
          const SizedBox(height: 4),
          Text('${pendingCollectors.length} collectors awaiting approval', style: TextStyle(color: Colors.grey.shade500)),
          const SizedBox(height: 20),
          if (_isLoadingPendingUsers)
            const Padding(
              padding: EdgeInsets.only(top: 40),
              child: Center(child: CircularProgressIndicator(color: Color(0xFFFF6F00))),
            )
          else if (pendingCollectors.isEmpty)
            _emptyState('No pending approvals', Icons.verified_user_outlined)
          else
            ...pendingCollectors.map((u) => _pendingUserCard(u)),
        ],
      ),
    );
  }

  Widget _pendingUserCard(Map<String, dynamic> u) {
    final name = '${u['first_name'] ?? ''} ${u['last_name'] ?? ''}'.trim();
    final initials = name.isNotEmpty
        ? name.split(' ').map((w) => w.isNotEmpty ? w[0].toUpperCase() : '').take(2).join()
        : '?';
    final userId = int.tryParse(u['id_user'].toString()) ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3E0),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Text(
                    initials,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFFFF6F00)),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isNotEmpty ? name : 'Unknown',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1A1A2E)),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.email_outlined, size: 13, color: Colors.grey.shade400),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            u['email'] ?? 'N/A',
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    if (u['phone'] != null && u['phone'].toString().isNotEmpty) ...[                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(Icons.phone_outlined, size: 13, color: Colors.grey.shade400),
                          const SizedBox(width: 4),
                          Text(u['phone'].toString(), style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _approveUser(userId, 'reject'),
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: const Text('Reject'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFEBEE),
                    foregroundColor: const Color(0xFFE53935),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _approveUser(userId, 'approve'),
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Approve'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF43A047),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─────────────────── HELPERS ───────────────────
  Widget _statCard(String label, String value, IconData icon, Color color, Color bgColor) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 10),
          Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color)),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
        ],
      ),
    );
  }

  Widget _emptyState(String text, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(top: 60),
      child: Column(
        children: [
          Icon(icon, size: 64, color: Colors.grey.shade300),
          const SizedBox(height: 12),
          Text(text, style: TextStyle(fontSize: 16, color: Colors.grey.shade400)),
        ],
      ),
    );
  }

  Widget _buildIconBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, size: 20, color: Colors.grey.shade600),
      ),
    );
  }

  String _formatDate(String dateStr) {
    try {
      final d = DateTime.parse(dateStr);
      return '${d.day}/${d.month}/${d.year}';
    } catch (_) {
      return dateStr.length > 10 ? dateStr.substring(0, 10) : dateStr;
    }
  }
}


