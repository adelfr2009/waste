import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'role_selection_screen.dart';
import 'photo_viewer.dart';

class CollectorHomeScreen extends StatefulWidget {
  final int userId;
  final String firstName;
  final String lastName;

  const CollectorHomeScreen({
    super.key,
    required this.userId,
    required this.firstName,
    required this.lastName,
  });

  @override
  State<CollectorHomeScreen> createState() => _CollectorHomeScreenState();
}

class _CollectorHomeScreenState extends State<CollectorHomeScreen> {
  int _currentIndex = 0;
  bool _isLoadingPending = true;
  bool _isLoadingMine = true;

  List<Map<String, dynamic>> _pendingRequests = [];
  List<Map<String, dynamic>> _myRequests = [];

  static const _blue = Color(0xFF1E88E5);
  static const _blueLight = Color(0xFFE3F2FD);
  static const _dark = Color(0xFF1A1A2E);

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    await Future.wait([_loadPending(), _loadMyCollections()]);
  }

  Future<void> _loadPending() async {
    setState(() => _isLoadingPending = true);
    try {
      final resp = await http.get(
        Uri.parse('http://192.227.248.68/waste/get_pending_requests.php'),
      ).timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        if (data is List) {
          setState(() => _pendingRequests = data.cast<Map<String, dynamic>>());
        }
      }
    } catch (_) {}
    setState(() => _isLoadingPending = false);
  }

  Future<void> _loadMyCollections() async {
    setState(() => _isLoadingMine = true);
    try {
      final resp = await http.get(
        Uri.parse('http://192.227.248.68/waste/get_collector_requests.php?collector_id=${widget.userId}'),
      ).timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        if (data is List) {
          setState(() {
            _myRequests = data.cast<Map<String, dynamic>>();
          });
        }
      }
    } catch (_) {}
    setState(() => _isLoadingMine = false);
  }

  Future<void> _updateStatus(Map<String, dynamic> request, String status) async {
    try {
      final resp = await http.post(
        Uri.parse('http://192.227.248.68/waste/update_request_status.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'request_id': request['id'],
          'status': status,
          'collector_id': widget.userId,
        }),
      ).timeout(const Duration(seconds: 10));
      final data = jsonDecode(resp.body);
      if (data['status'] == 'success') {
        _showSnack(
          status == 'accepted' ? 'Request accepted!' : 'Request rejected',
          status == 'accepted' ? Icons.check_circle : Icons.cancel_outlined,
          status == 'accepted' ? Colors.green : Colors.red,
        );
        _loadAllData();
      } else {
        _showSnack(data['message'] ?? 'Error', Icons.error_outline, Colors.red);
      }
    } catch (e) {
      _showSnack('Connection error', Icons.wifi_off_rounded, Colors.red);
    }
  }

  void _showSnack(String msg, IconData icon, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [Icon(icon, color: Colors.white, size: 20), const SizedBox(width: 8), Expanded(child: Text(msg))]),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  // ═══════════════════ BUILD ═══════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: SafeArea(
        child: IndexedStack(
          index: _currentIndex,
          children: [
            _buildHomeTab(),
            _buildPendingTab(),
            _buildMyCollectionsTab(),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, -4))],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (i) => setState(() => _currentIndex = i),
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: _blue,
          unselectedItemColor: Colors.grey.shade400,
          selectedFontSize: 12,
          unselectedFontSize: 12,
          elevation: 0,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Home'),
            BottomNavigationBarItem(icon: Icon(Icons.pending_actions_rounded), label: 'Pending'),
            BottomNavigationBarItem(icon: Icon(Icons.assignment_turned_in_rounded), label: 'My Jobs'),
          ],
        ),
      ),
    );
  }

  // ─────────────────── HOME TAB ───────────────────
  Widget _buildHomeTab() {
    final accepted = _myRequests.where((r) => r['status'] == 'accepted').length;
    final completed = _myRequests.where((r) => r['status'] == 'completed').length;

    return RefreshIndicator(
      color: _blue,
      onRefresh: _loadAllData,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Header
          Row(
            children: [
              Container(
                width: 50, height: 50,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF1E88E5), Color(0xFF42A5F5)]),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Center(
                  child: Text(
                    '${widget.firstName.isNotEmpty ? widget.firstName[0] : ''}${widget.lastName.isNotEmpty ? widget.lastName[0] : ''}'.toUpperCase(),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Hello, ${widget.firstName} 👋', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: _dark)),
                  Text('Collector Dashboard', style: TextStyle(fontSize: 13, color: Colors.grey.shade500)),
                ],
              )),
              _iconBtn(Icons.logout_rounded, () async {
                final prefs = await SharedPreferences.getInstance();
                await prefs.clear();
                if (!context.mounted) return;
                Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const RoleSelectionScreen()), (_) => false);
              }),
            ],
          ),
          const SizedBox(height: 24),

          // Banner
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1E88E5), Color(0xFF1565C0)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: const Color(0xFF1E88E5).withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 6))],
            ),
            child: Row(
              children: [
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('🚛 Ready to Collect?', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
                    const SizedBox(height: 6),
                    Text('Check pending requests and\nhelp citizens recycle!', style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.85), height: 1.4)),
                  ],
                )),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(16)),
                  child: const Icon(Icons.local_shipping_rounded, color: Colors.white, size: 36),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Stats
          Row(
            children: [
              Expanded(child: _miniStat('Pending', '${_pendingRequests.length}', Icons.pending_actions_rounded, Colors.orange)),
              const SizedBox(width: 10),
              Expanded(child: _miniStat('Accepted', '$accepted', Icons.check_circle_outline, _blue)),
              const SizedBox(width: 10),
              Expanded(child: _miniStat('Completed', '$completed', Icons.task_alt_rounded, Colors.green)),
              const SizedBox(width: 10),
              Expanded(child: _miniStat('Total', '${_myRequests.length}', Icons.assignment_rounded, const Color(0xFF7B1FA2))),
            ],
          ),
          const SizedBox(height: 28),

          // Quick actions
          const Text('Quick Actions', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: _dark)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _actionCard('View Pending', Icons.pending_actions_rounded, Colors.orange, () => setState(() => _currentIndex = 1))),
              const SizedBox(width: 12),
              Expanded(child: _actionCard('My Collections', Icons.assignment_turned_in_rounded, _blue, () => setState(() => _currentIndex = 2))),
            ],
          ),
          const SizedBox(height: 28),

          // Recent pending
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('New Requests', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: _dark)),
              if (_pendingRequests.isNotEmpty)
                GestureDetector(
                  onTap: () => setState(() => _currentIndex = 1),
                  child: Text('See all', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _blue)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (_isLoadingPending)
            const Padding(padding: EdgeInsets.only(top: 30), child: Center(child: CircularProgressIndicator(color: _blue)))
          else if (_pendingRequests.isEmpty)
            _emptyState('No pending requests', Icons.inbox_rounded)
          else
            ..._pendingRequests.take(3).map((r) => _pendingCard(r)),
        ],
      ),
    );
  }

  // ─────────────────── PENDING TAB ───────────────────
  Widget _buildPendingTab() {
    return RefreshIndicator(
      color: _blue,
      onRefresh: _loadPending,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Pending Requests', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: _dark)),
          const SizedBox(height: 4),
          Text('${_pendingRequests.length} awaiting collection', style: TextStyle(color: Colors.grey.shade500)),
          const SizedBox(height: 20),
          if (_isLoadingPending)
            const Padding(padding: EdgeInsets.only(top: 40), child: Center(child: CircularProgressIndicator(color: _blue)))
          else if (_pendingRequests.isEmpty)
            _emptyState('No pending requests', Icons.inbox_rounded)
          else
            ..._pendingRequests.map((r) => _pendingCard(r)),
        ],
      ),
    );
  }

  // ─────────────────── MY COLLECTIONS TAB ───────────────────
  Widget _buildMyCollectionsTab() {
    return RefreshIndicator(
      color: _blue,
      onRefresh: _loadMyCollections,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('My Collections', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: _dark)),
          const SizedBox(height: 4),
          Text('${_myRequests.length} total jobs', style: TextStyle(color: Colors.grey.shade500)),
          const SizedBox(height: 20),
          if (_isLoadingMine)
            const Padding(padding: EdgeInsets.only(top: 40), child: Center(child: CircularProgressIndicator(color: _blue)))
          else if (_myRequests.isEmpty)
            _emptyState('No collections yet\nAccept requests to start', Icons.assignment_rounded)
          else
            ..._myRequests.map(_collectionCard),
        ],
      ),
    );
  }

  // ─────────────────── CARDS ───────────────────
  Widget _pendingCard(Map<String, dynamic> r) {
    final citizenName = '${r['citizen_first_name'] ?? r['first_name'] ?? ''} ${r['citizen_last_name'] ?? r['last_name'] ?? ''}'.trim();
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(color: const Color(0xFFFFF3E0), borderRadius: BorderRadius.circular(13)),
              child: const Icon(Icons.recycling, color: Color(0xFFFB8C00), size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r['material_type'] ?? 'Unknown', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _dark)),
                if (citizenName.isNotEmpty) Text('by $citizenName', style: TextStyle(fontSize: 13, color: Colors.grey.shade500)),
              ],
            )),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: const Color(0xFFFFF3E0), borderRadius: BorderRadius.circular(20)),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.schedule_rounded, size: 14, color: Color(0xFFFB8C00)),
                SizedBox(width: 4),
                Text('Pending', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFFFB8C00))),
              ]),
            ),
          ]),
          const SizedBox(height: 12),
          // Info row
          Row(children: [
            _infoChip(Icons.scale_outlined, '${r['estimated_weight'] ?? '?'} kg'),
            const SizedBox(width: 14),
            _infoChip(Icons.location_on_outlined, r['wilaya'] ?? 'N/A'),
            if (r['created_at'] != null) ...[
              const SizedBox(width: 14),
              _infoChip(Icons.calendar_today_outlined, _fmtDate(r['created_at'].toString())),
            ],
          ]),
          if (r['description'] != null && r['description'].toString().isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(10)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.notes_rounded, size: 15, color: Colors.grey.shade400),
                  const SizedBox(width: 6),
                  Expanded(child: Text(r['description'].toString(), style: TextStyle(fontSize: 12, color: Colors.grey.shade600), maxLines: 2, overflow: TextOverflow.ellipsis)),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 38,
            child: OutlinedButton.icon(
              onPressed: () => _showPhotosSheet(
                  int.tryParse(r['id']?.toString() ?? '') ?? 0),
              icon: const Icon(Icons.photo_library_outlined, size: 16),
              label: const Text('View Photos',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              style: OutlinedButton.styleFrom(
                foregroundColor: _blue,
                side: BorderSide(color: _blue.withOpacity(0.4)),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
          const SizedBox(height: 14),
          // Action buttons
          Row(children: [
            Expanded(
              child: SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: () => _updateStatus(r, 'accepted'),
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Accept', style: TextStyle(fontWeight: FontWeight.w600)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF43A047),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SizedBox(
                height: 44,
                child: OutlinedButton.icon(
                  onPressed: () => _updateStatus(r, 'rejected'),
                  icon: Icon(Icons.close_rounded, size: 18, color: Colors.red.shade400),
                  label: Text('Reject', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.red.shade400)),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.red.shade200),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _collectionCard(Map<String, dynamic> r) {
    final status = (r['status'] ?? 'accepted').toString().toLowerCase();
    final Color sc, sb;
    final IconData si;
    switch (status) {
      case 'completed': sc = const Color(0xFF43A047); sb = const Color(0xFFE8F5E9); si = Icons.task_alt_rounded; break;
      case 'rejected': sc = const Color(0xFFE53935); sb = const Color(0xFFFFEBEE); si = Icons.cancel_outlined; break;
      default: sc = _blue; sb = _blueLight; si = Icons.check_circle_outline;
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
          Row(children: [
            Container(
              width: 42, height: 42,
              decoration: BoxDecoration(color: _blueLight, borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.recycling, color: _blue, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r['material_type'] ?? 'Unknown', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _dark)),
                if (citizenName.isNotEmpty) Text(citizenName, style: TextStyle(fontSize: 13, color: Colors.grey.shade500)),
              ],
            )),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: sb, borderRadius: BorderRadius.circular(20)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(si, size: 14, color: sc),
                const SizedBox(width: 4),
                Text(status[0].toUpperCase() + status.substring(1), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: sc)),
              ]),
            ),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            _infoChip(Icons.scale_outlined, '${r['estimated_weight'] ?? '?'} kg'),
            const SizedBox(width: 14),
            _infoChip(Icons.location_on_outlined, r['wilaya'] ?? 'N/A'),
          ]),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 38,
            child: OutlinedButton.icon(
              onPressed: () => _showPhotosSheet(
                  int.tryParse(r['id']?.toString() ?? '') ?? 0),
              icon: const Icon(Icons.photo_library_outlined, size: 16),
              label: const Text('View Photos',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              style: OutlinedButton.styleFrom(
                foregroundColor: _blue,
                side: BorderSide(color: _blue.withOpacity(0.4)),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
          // Complete button for accepted requests
          if (status == 'accepted') ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 42,
              child: ElevatedButton.icon(
                onPressed: () => _updateStatus(r, 'completed'),
                icon: const Icon(Icons.task_alt_rounded, size: 18),
                label: const Text('Mark as Completed', style: TextStyle(fontWeight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF43A047),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ─────────────────── HELPERS ───────────────────
  Widget _miniStat(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 6),
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
      ]),
    );
  }

  Widget _actionCard(String label, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(children: [
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 10),
          Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _dark)),
        ]),
      ),
    );
  }

  Widget _infoChip(IconData icon, String label) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 14, color: Colors.grey.shade400),
      const SizedBox(width: 4),
      Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
    ]);
  }

  Widget _emptyState(String text, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(top: 50),
      child: Column(children: [
        Icon(icon, size: 60, color: Colors.grey.shade300),
        const SizedBox(height: 12),
        Text(text, textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: Colors.grey.shade400, height: 1.4)),
      ]),
    );
  }

  Widget _iconBtn(IconData icon, VoidCallback onTap) {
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

  String _fmtDate(String s) {
    try {
      final d = DateTime.parse(s);
      return '${d.day}/${d.month}/${d.year}';
    } catch (_) {
      return s.length > 10 ? s.substring(0, 10) : s;
    }
  }

  void _showPhotosSheet(int requestId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        List<String> photos = [];
        bool loading = true;
        bool fetched = false;
        return StatefulBuilder(
          builder: (ctx, setS) {
            if (!fetched) {
              fetched = true;
              http
                  .get(Uri.parse(
                      'http://192.227.248.68/waste/get_request_photos.php?request_id=$requestId'))
                  .then((resp) {
                final data = jsonDecode(resp.body);
                if (data['status'] == 'success') {
                  setS(() {
                    photos = List<String>.from((data['photos'] as List)
                        .map((p) => p['photo_url'].toString()));
                    loading = false;
                  });
                } else {
                  setS(() => loading = false);
                }
              }).catchError((_) { setS(() => loading = false); });
            }
            return Container(
              constraints:
                  BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.75),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 12, bottom: 4),
                    child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(2))),
                  ),
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    child: Row(children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                            color: _blueLight,
                            borderRadius: BorderRadius.circular(10)),
                        child: const Icon(Icons.photo_library_rounded,
                            color: _blue, size: 18),
                      ),
                      const SizedBox(width: 12),
                      const Text('Request Photos',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: _dark)),
                      const Spacer(),
                      Text('Request #$requestId',
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey.shade400)),
                    ]),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: loading
                        ? const Center(
                            child: CircularProgressIndicator(color: _blue))
                        : photos.isEmpty
                            ? Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.image_not_supported_outlined,
                                      size: 64, color: Colors.grey.shade300),
                                  const SizedBox(height: 14),
                                  Text('No photos for this request',
                                      style: TextStyle(
                                          fontSize: 15,
                                          color: Colors.grey.shade400)),
                                ])
                            : GridView.builder(
                                padding: const EdgeInsets.all(16),
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: 10,
                                  mainAxisSpacing: 10,
                                ),
                                itemCount: photos.length,
                                itemBuilder: (_, i) => GestureDetector(
                                  onTap: () =>
                                      Navigator.of(context).push(MaterialPageRoute(
                                    fullscreenDialog: true,
                                    builder: (_) => PhotoViewerScreen(
                                        photos: photos, initialIndex: i),
                                  )),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.network(
                                      photos[i],
                                      fit: BoxFit.cover,
                                      loadingBuilder: (_, child, progress) =>
                                          progress == null
                                              ? child
                                              : Container(
                                                  color: Colors.grey.shade100,
                                                  child: Center(
                                                      child:
                                                          CircularProgressIndicator(
                                                    value: progress
                                                                .expectedTotalBytes !=
                                                            null
                                                        ? progress
                                                                .cumulativeBytesLoaded /
                                                            progress
                                                                .expectedTotalBytes!
                                                        : null,
                                                    strokeWidth: 2,
                                                    color: _blue,
                                                  ))),
                                      errorBuilder: (_, __, ___) => Container(
                                          color: Colors.grey.shade100,
                                          child: Icon(
                                              Icons.broken_image_outlined,
                                              color: Colors.grey.shade400,
                                              size: 30)),
                                    ),
                                  ),
                                ),
                              ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}