import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'role_selection_screen.dart';
import 'photo_viewer.dart';

class CitizenHomeScreen extends StatefulWidget {
  final int userId;
  final String firstName;
  final String lastName;

  const CitizenHomeScreen({
    super.key,
    required this.userId,
    required this.firstName,
    required this.lastName,
  });

  @override
  State<CitizenHomeScreen> createState() => _CitizenHomeScreenState();
}

class _CitizenHomeScreenState extends State<CitizenHomeScreen> {
  // ─────── State ───────
  int _currentIndex = 0;
  bool _isLoadingRequests = true;
  bool _isSubmitting = false;
  List<Map<String, dynamic>> _myRequests = [];

  // ─────── Form ───────
  String? selectedWasteType;
  String? selectedWilaya;
  final _weightCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  List<XFile> selectedImages = [];
  final ImagePicker _picker = ImagePicker();

  static const _green = Color(0xFF43A047);
  static const _greenLight = Color(0xFFE8F5E9);
  static const _dark = Color(0xFF1A1A2E);

  final List<String> wasteTypes = [
    'Plastic',
    'Paper / Cardboard',
    'Glass',
    'Metal',
    'Organic Waste',
    'Electronic Waste',
    'Other',
  ];

  final Map<String, IconData> wasteIcons = {
    'Plastic': Icons.local_drink_outlined,
    'Paper / Cardboard': Icons.description_outlined,
    'Glass': Icons.wine_bar_outlined,
    'Metal': Icons.settings_outlined,
    'Organic Waste': Icons.eco_outlined,
    'Electronic Waste': Icons.devices_outlined,
    'Other': Icons.category_outlined,
  };

  final List<String> wilayas = [
    'Adrar', 'Chlef', 'Laghouat', 'Oum El Bouaghi', 'Batna', 'Béjaïa', 'Biskra', 'Béchar',
    'Blida', 'Bouira', 'Tamanrasset', 'Tébessa', 'Tlemcen', 'Tiaret', 'Tizi Ouzou', 'Algiers',
    'Djelfa', 'Jijel', 'Sétif', 'Saïda', 'Skikda', 'Sidi Bel Abbès', 'Annaba', 'Guelma',
    'Constantine', 'Médéa', 'Mostaganem', "M'Sila", 'Mascara', 'Ouargla', 'Oran', 'El Oued',
    'Khenchela', 'Souk Ahras', 'Tipaza', 'Mila', 'Aïn Defla', 'Naâma', 'Aïn Témouchent',
    'Ghardaïa', 'Relizane', 'Timimoun', 'Bordj Badji Mokhtar', 'Ouled Djellal', 'Béni Abbès',
    'In Salah', 'In Guezzam', 'Touggourt', 'Djanet', "El M'Ghair", 'El Meniaa',
  ];

  @override
  void initState() {
    super.initState();
    _loadMyRequests();
  }

  @override
  void dispose() {
    _weightCtrl.dispose();
    _descCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  // ─────── API ───────
  Future<void> _loadMyRequests() async {
    setState(() => _isLoadingRequests = true);
    try {
      final resp = await http.get(
        Uri.parse('http://192.227.248.68/waste/get_all_requests.php'),
      ).timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        if (data is List) {
          setState(() {
            _myRequests = data
                .cast<Map<String, dynamic>>()
                .where((r) => r['user_id']?.toString() == widget.userId.toString())
                .toList();
          });
        }
      }
    } catch (_) {}
    setState(() => _isLoadingRequests = false);
  }

  Future<void> _submitRequest() async {
    if (selectedWasteType == null || selectedWilaya == null || _weightCtrl.text.trim().isEmpty || _addressCtrl.text.trim().isEmpty) {
      _showSnack('Please fill all required fields', Icons.warning_amber_rounded, Colors.orange);
      return;
    }
    setState(() => _isSubmitting = true);
    try {
      final resp = await http.post(
        Uri.parse('http://192.227.248.68/waste/create_request.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': widget.userId,
          'material_type': selectedWasteType,
          'estimated_weight': double.tryParse(_weightCtrl.text.trim()) ?? 0,
          'description': _descCtrl.text.trim(),
          'wilaya': selectedWilaya,
          'address': _addressCtrl.text.trim(),
        }),
      ).timeout(const Duration(seconds: 10));
      final data = jsonDecode(resp.body);
      if (data['status'] == 'success') {
        final int newId = int.tryParse(data['request_id']?.toString() ?? '') ?? 0;
        if (mounted) Navigator.pop(context);
        _showSnack('Request sent successfully!', Icons.check_circle, _green);
        if (selectedImages.isNotEmpty && newId > 0) {
          await _uploadPhotos(newId);
        }
        _resetForm();
        _loadMyRequests();
      } else {
        _showSnack(data['message'] ?? 'Error', Icons.error_outline, Colors.red);
      }
    } catch (e) {
      _showSnack('Connection error', Icons.wifi_off_rounded, Colors.red);
    }
    setState(() => _isSubmitting = false);
  }

  void _resetForm() {
    selectedWasteType = null;
    selectedWilaya = null;
    _weightCtrl.clear();
    _descCtrl.clear();
    _addressCtrl.clear();
    selectedImages.clear();
  }

  Future<void> _uploadPhotos(int requestId) async {
    try {
      final uri = Uri.parse('http://192.227.248.68/waste/upload_photos.php');
      final request = http.MultipartRequest('POST', uri);
      request.fields['request_id'] = requestId.toString();
      for (int i = 0; i < selectedImages.length; i++) {
        request.files.add(
            await http.MultipartFile.fromPath('photo_$i', selectedImages[i].path));
      }
      await request.send().timeout(const Duration(seconds: 30));
    } catch (e) {
      debugPrint('Photo upload error: $e');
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

  // ─────── Image Picker ───────
  Future<void> _takePhoto() async {
    try {
      final photo = await _picker.pickImage(source: ImageSource.camera);
      if (photo != null) setState(() => selectedImages.add(photo));
    } catch (e) {
      _showSnack('Camera error: $e', Icons.error_outline, Colors.red);
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final images = await _picker.pickMultiImage();
      if (images.isNotEmpty) setState(() => selectedImages.addAll(images));
    } catch (e) {
      _showSnack('Gallery error: $e', Icons.error_outline, Colors.red);
    }
  }

  // ═══════════════════ BUILD ═══════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8F5),
      body: SafeArea(
        child: IndexedStack(
          index: _currentIndex,
          children: [
            _buildHomeTab(),
            _buildMyRequestsTab(),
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
          backgroundColor: Colors.white,
          selectedItemColor: _green,
          unselectedItemColor: Colors.grey.shade400,
          selectedFontSize: 12,
          unselectedFontSize: 12,
          elevation: 0,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Home'),
            BottomNavigationBarItem(icon: Icon(Icons.receipt_long_rounded), label: 'My Requests'),
          ],
        ),
      ),
      floatingActionButton: _currentIndex == 0
          ? FloatingActionButton.extended(
              onPressed: _showNewRequestSheet,
              backgroundColor: _green,
              icon: const Icon(Icons.add_rounded, color: Colors.white),
              label: const Text('New Request', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            )
          : null,
    );
  }

  // ─────────────────── HOME TAB ───────────────────
  Widget _buildHomeTab() {
    final pending = _myRequests.where((r) => r['status'] == 'pending').length;
    final accepted = _myRequests.where((r) => r['status'] == 'accepted').length;
    final completed = _myRequests.where((r) => r['status'] == 'completed').length;

    return RefreshIndicator(
      color: _green,
      onRefresh: _loadMyRequests,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Header
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF43A047), Color(0xFF66BB6A)]),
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Hello, ${widget.firstName} 👋', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: _dark)),
                    Text('Citizen Dashboard', style: TextStyle(fontSize: 13, color: Colors.grey.shade500)),
                  ],
                ),
              ),
              _iconBtn(Icons.logout_rounded, () async {
                final prefs = await SharedPreferences.getInstance();
                await prefs.clear();
                if (!context.mounted) return;
                Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const RoleSelectionScreen()), (_) => false);
              }),
            ],
          ),
          const SizedBox(height: 24),

          // Welcome card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF43A047), Color(0xFF2E7D32)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: const Color(0xFF43A047).withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 6))],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('♻️ Recycle Today', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
                      const SizedBox(height: 6),
                      Text('Help keep your city clean.\nCreate a collection request!', style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.85), height: 1.4)),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.recycling, color: Colors.white, size: 36),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Stats
          Row(
            children: [
              Expanded(child: _miniStat('Total', '${_myRequests.length}', Icons.receipt_long_rounded, _green)),
              const SizedBox(width: 10),
              Expanded(child: _miniStat('Pending', '$pending', Icons.schedule_rounded, Colors.orange)),
              const SizedBox(width: 10),
              Expanded(child: _miniStat('Accepted', '$accepted', Icons.check_circle_outline, Colors.blue)),
              const SizedBox(width: 10),
              Expanded(child: _miniStat('Done', '$completed', Icons.task_alt_rounded, const Color(0xFF43A047))),
            ],
          ),
          const SizedBox(height: 28),

          // Quick actions
          const Text('Quick Actions', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: _dark)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _actionCard('New Request', Icons.add_circle_outline_rounded, _green, _showNewRequestSheet)),
              const SizedBox(width: 12),
              Expanded(child: _actionCard('My Requests', Icons.history_rounded, Colors.blue, () => setState(() => _currentIndex = 1))),
            ],
          ),
          const SizedBox(height: 28),

          // Recent
          const Text('Recent Requests', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: _dark)),
          const SizedBox(height: 12),
          if (_isLoadingRequests)
            const Padding(padding: EdgeInsets.only(top: 30), child: Center(child: CircularProgressIndicator(color: _green)))
          else if (_myRequests.isEmpty)
            _emptyState('No requests yet\nTap + to create one', Icons.recycling)
          else
            ..._myRequests.take(3).map(_requestCard),
        ],
      ),
    );
  }

  // ─────────────────── MY REQUESTS TAB ───────────────────
  Widget _buildMyRequestsTab() {
    return RefreshIndicator(
      color: _green,
      onRefresh: _loadMyRequests,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('My Requests', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: _dark)),
          const SizedBox(height: 4),
          Text('${_myRequests.length} total', style: TextStyle(color: Colors.grey.shade500)),
          const SizedBox(height: 20),
          if (_isLoadingRequests)
            const Padding(padding: EdgeInsets.only(top: 40), child: Center(child: CircularProgressIndicator(color: _green)))
          else if (_myRequests.isEmpty)
            _emptyState('No requests yet', Icons.receipt_long_rounded)
          else
            ..._myRequests.map(_requestCard),
        ],
      ),
    );
  }

  // ─────────────────── NEW REQUEST SHEET ───────────────────
  void _showNewRequestSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Container(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.9),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Handle
                    Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)))),
                    const SizedBox(height: 20),
                    const Text('New Collection Request', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: _dark)),
                    const SizedBox(height: 4),
                    Text('Fill in the details below', style: TextStyle(color: Colors.grey.shade500)),
                    const SizedBox(height: 24),

                    // Photos
                    Row(
                      children: [
                        Expanded(child: _photoBtn(Icons.camera_alt_rounded, 'Camera', () async { await _takePhoto(); setSheetState(() {}); })),
                        const SizedBox(width: 12),
                        Expanded(child: _photoBtn(Icons.photo_library_rounded, 'Gallery', () async { await _pickFromGallery(); setSheetState(() {}); })),
                      ],
                    ),
                    if (selectedImages.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 90,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: selectedImages.length,
                          itemBuilder: (_, i) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Stack(children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.file(File(selectedImages[i].path), width: 90, height: 90, fit: BoxFit.cover),
                              ),
                              Positioned(top: 2, right: 2, child: GestureDetector(
                                onTap: () => setSheetState(() => selectedImages.removeAt(i)),
                                child: Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                                  child: const Icon(Icons.close, color: Colors.white, size: 14),
                                ),
                              )),
                            ]),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),

                    // Waste type
                    _sheetLabel('Waste Type *'),
                    const SizedBox(height: 8),
                    _dropdown(selectedWasteType, 'Select waste type', wasteTypes, (v) => setSheetState(() => selectedWasteType = v)),
                    const SizedBox(height: 16),

                    // Wilaya
                    _sheetLabel('Province (Wilaya) *'),
                    const SizedBox(height: 8),
                    _dropdown(selectedWilaya, 'Select province', wilayas, (v) => setSheetState(() => selectedWilaya = v)),
                    const SizedBox(height: 16),

                    // Weight
                    _sheetLabel('Weight (kg) *'),
                    const SizedBox(height: 8),
                    _sheetInput(_weightCtrl, 'e.g. 2.5', TextInputType.number, Icons.scale_outlined),
                    const SizedBox(height: 16),

                    // Address full row
                    _sheetLabel('Address *'),
                    const SizedBox(height: 8),
                    _sheetInput(_addressCtrl, 'Enter your address', TextInputType.text, Icons.location_on_outlined),
                    const SizedBox(height: 16),

                    // Description
                    _sheetLabel('Description'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _descCtrl,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'Describe waste or location details...',
                        hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                        filled: true,
                        fillColor: const Color(0xFFF5F5F5),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.all(14),
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Submit
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: _isSubmitting ? null : _submitRequest,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _green,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 0,
                        ),
                        child: _isSubmitting
                            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                            : const Text('Send Request', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ─────────────────── WIDGETS ───────────────────
  Widget _requestCard(Map<String, dynamic> r) {
    final status = (r['status'] ?? 'pending').toString().toLowerCase();
    final Color sc, sb;
    final IconData si;
    switch (status) {
      case 'accepted': sc = const Color(0xFF1E88E5); sb = const Color(0xFFE3F2FD); si = Icons.check_circle_outline; break;
      case 'completed': sc = const Color(0xFF43A047); sb = const Color(0xFFE8F5E9); si = Icons.task_alt_rounded; break;
      case 'rejected': sc = const Color(0xFFE53935); sb = const Color(0xFFFFEBEE); si = Icons.cancel_outlined; break;
      default: sc = const Color(0xFFFB8C00); sb = const Color(0xFFFFF3E0); si = Icons.schedule_rounded;
    }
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
              decoration: BoxDecoration(color: _greenLight, borderRadius: BorderRadius.circular(12)),
              child: Icon(wasteIcons[r['material_type']] ?? Icons.recycling, color: _green, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r['material_type'] ?? 'Unknown', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _dark)),
                Text('${r['estimated_weight'] ?? '?'} kg', style: TextStyle(fontSize: 13, color: Colors.grey.shade500)),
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
            Icon(Icons.location_on_outlined, size: 14, color: Colors.grey.shade400),
            const SizedBox(width: 4),
            Text(r['wilaya'] ?? 'N/A', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            if (r['created_at'] != null) ...[
              const SizedBox(width: 14),
              Icon(Icons.calendar_today_outlined, size: 14, color: Colors.grey.shade400),
              const SizedBox(width: 4),
              Text(_fmtDate(r['created_at'].toString()), style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            ],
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
                foregroundColor: _green,
                side: BorderSide(color: _green.withOpacity(0.4)),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
        ],
      ),
    );
  }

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

  Widget _photoBtn(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: _greenLight,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _green.withOpacity(0.3)),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: _green, size: 20),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(color: _green, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }

  Widget _sheetLabel(String text) => Text(text, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _dark));

  Widget _sheetInput(TextEditingController ctrl, String hint, TextInputType type, IconData icon) {
    return TextField(
      controller: ctrl,
      keyboardType: type,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
        prefixIcon: Icon(icon, color: Colors.grey.shade400, size: 20),
        filled: true,
        fillColor: const Color(0xFFF5F5F5),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
    );
  }

  Widget _dropdown(String? value, String hint, List<String> items, ValueChanged<String?> onChanged) {
    return Container(
      decoration: BoxDecoration(color: const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(14)),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: DropdownButtonFormField<String>(
        value: value,
        hint: Text(hint, style: TextStyle(color: Colors.grey.shade400, fontSize: 14)),
        isExpanded: true,
        decoration: const InputDecoration(border: InputBorder.none),
        borderRadius: BorderRadius.circular(14),
        items: items.map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 14)))).toList(),
        onChanged: onChanged,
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
                            color: _greenLight,
                            borderRadius: BorderRadius.circular(10)),
                        child: const Icon(Icons.photo_library_rounded,
                            color: _green, size: 18),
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
                            child: CircularProgressIndicator(color: _green))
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
                                                    color: _green,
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