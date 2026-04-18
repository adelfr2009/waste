import 'package:flutter/material.dart';
import 'dart:convert';                    
import 'package:http/http.dart' as http; 
import 'package:shared_preferences/shared_preferences.dart';

import 'citizen_home_screen.dart';
import 'collector_home_screen.dart';
import 'admin_home_screen.dart';

class AuthScreen extends StatefulWidget {
  final String role;
  const AuthScreen({super.key, required this.role});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> with SingleTickerProviderStateMixin {
  bool isSignUp = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();

  String? firstNameError;
  String? lastNameError;
  String? phoneError;
  String? emailError;
  String? passError;
  String? confirmPassError;
  String? addressError; 

  // Role color mapping
  Color get _roleColor {
    switch (widget.role) {
      case 'collector': return const Color(0xFF1E88E5);
      case 'admin': return const Color(0xFF7B1FA2);
      default: return const Color(0xFF43A047);
    }
  }

  Color get _roleLightColor {
    switch (widget.role) {
      case 'collector': return const Color(0xFFE3F2FD);
      case 'admin': return const Color(0xFFF3E5F5);
      default: return const Color(0xFFE8F5E9);
    }
  }

  IconData get _roleIcon {
    switch (widget.role) {
      case 'collector': return Icons.local_shipping_outlined;
      case 'admin': return Icons.shield_outlined;
      default: return Icons.person_outline_rounded;
    }
  }

  String get _roleLabel {
    return widget.role[0].toUpperCase() + widget.role.substring(1);
  }

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmPassCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  bool _validateFields() {
    bool valid = true;

    setState(() {
      firstNameError = lastNameError = phoneError = emailError = passError = confirmPassError = addressError = null;
    });

    if (isSignUp) {
      final nameRegex = RegExp(r'^[\u0600-\u06FFa-zA-Z\s]+$');
      if (_firstNameCtrl.text.trim().isEmpty) {
        firstNameError = 'First name is required';
        valid = false;
      } else if (!nameRegex.hasMatch(_firstNameCtrl.text.trim())) {
        firstNameError = 'First name must contain letters only';
        valid = false;
      }

      if (_lastNameCtrl.text.trim().isEmpty) {
        lastNameError = 'Last name is required';
        valid = false;
      } else if (!nameRegex.hasMatch(_lastNameCtrl.text.trim())) {
        lastNameError = 'Last name must contain letters only';
        valid = false;
      }

      final phoneRegex = RegExp(r'^0[5-7][0-9]{8}$');
      if (_phoneCtrl.text.trim().isEmpty) {
        phoneError = 'Phone number is required';
        valid = false;
      } else if (!phoneRegex.hasMatch(_phoneCtrl.text.trim())) {
        phoneError = 'Phone must be 10 digits starting with 05, 06 or 07';
        valid = false;
      }

      if (_addressCtrl.text.trim().isEmpty) {
        addressError = 'Address is required';
        valid = false;
      }
    }

    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (_emailCtrl.text.trim().isEmpty) {
      emailError = 'Email is required';
      valid = false;
    } else if (!emailRegex.hasMatch(_emailCtrl.text.trim())) {
      emailError = 'Invalid email format';
      valid = false;
    }

    final passRegex = RegExp(r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[^A-Za-z\d\s]).{8,}$');
    if (_passCtrl.text.isEmpty) {
      passError = 'Password is required';
      valid = false;
    } else if (!passRegex.hasMatch(_passCtrl.text)) {
      passError = "Min 8 chars, uppercase, lowercase, number & special char";
      valid = false;
    }

    if (isSignUp) {
      if (_confirmPassCtrl.text.isEmpty) {
        confirmPassError = 'Confirm password is required';
        valid = false;
      } else if (_confirmPassCtrl.text != _passCtrl.text) {
        confirmPassError = 'Passwords do not match';
        valid = false;
      }
    }

    return valid;
  }

  void _submit() async {
    if (!_validateFields()) return;
    setState(() => _isLoading = true);

    final endpoint = isSignUp ? 'register.php' : 'login.php';
    final url = Uri.parse('http://192.227.248.68/waste/$endpoint');

    Map<String, dynamic> body;
    if (isSignUp) {
      body = {
        'first_name': _firstNameCtrl.text.trim(),
        'last_name': _lastNameCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'address': _addressCtrl.text.trim(),
        'password': _passCtrl.text,
        'role': widget.role,
      };
    } else {
      body = {
        'email': _emailCtrl.text.trim(),
        'password': _passCtrl.text,
        'role': widget.role,
      };
    }

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      final data = jsonDecode(response.body);
      if (!mounted) return;
      setState(() => _isLoading = false);

      if (data['status'] == 'success') {
        // If collector just signed up, show pending approval message and go back to login
        if (isSignUp && widget.role == 'collector') {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Row(
                children: [
                  Icon(Icons.hourglass_top_rounded, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Expanded(child: Text('Account created! Waiting for admin approval.')),
                ],
              ),
              backgroundColor: Colors.orange.shade700,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 4),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          );
          setState(() {
            isSignUp = false;
            _firstNameCtrl.clear();
            _lastNameCtrl.clear();
            _phoneCtrl.clear();
            _emailCtrl.clear();
            _passCtrl.clear();
            _confirmPassCtrl.clear();
            _addressCtrl.clear();
          });
          _animController.reset();
          _animController.forward();
          return;
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(isSignUp ? 'Account created!' : 'Welcome back!'),
              ],
            ),
            backgroundColor: _roleColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );

        Widget destination;
        final int userId = int.tryParse(data['user_id']?.toString() ?? '') ??
            int.tryParse(data['user']?['id_user']?.toString() ?? '') ?? 0;
        final String firstName = data['user']?['first_name']?.toString() ?? _firstNameCtrl.text.trim();
        final String lastName = data['user']?['last_name']?.toString() ?? _lastNameCtrl.text.trim();

        // Save session
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('role', widget.role);
        await prefs.setInt('userId', userId);
        await prefs.setString('firstName', firstName);
        await prefs.setString('lastName', lastName);

        if (widget.role == 'citizen') {
          destination = CitizenHomeScreen(userId: userId, firstName: firstName, lastName: lastName);
        } else if (widget.role == 'collector') {
          destination = CollectorHomeScreen(userId: userId, firstName: firstName, lastName: lastName);
        } else {
          destination = const AdminHomeScreen();
        }

        Navigator.pushAndRemoveUntil(
          context,
          PageRouteBuilder(
            pageBuilder: (_, __, ___) => destination,
            transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
            transitionDuration: const Duration(milliseconds: 300),
          ),
          (_) => false,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text(data['message'] ?? 'Operation failed')),
              ],
            ),
            backgroundColor: Colors.red.shade600,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);

      debugPrint('Auth error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: const [
              Icon(Icons.wifi_off, color: Colors.white, size: 20),
              SizedBox(width: 8),
              Expanded(child: Text('Connection failed. Check your internet.')),
            ],
          ),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    String? error,
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      errorText: error,
      prefixIcon: Icon(icon, color: _roleColor.withOpacity(0.7), size: 22),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.grey.shade50,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: _roleColor, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.red.shade300),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.red.shade400, width: 1.5),
      ),
      labelStyle: TextStyle(color: Colors.grey.shade600),
      errorStyle: const TextStyle(fontSize: 12),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnim,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 12),

                // Back button
                Align(
                  alignment: Alignment.centerLeft,
                  child: InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Header icon + title
                Center(
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: _roleLightColor,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(_roleIcon, size: 36, color: _roleColor),
                  ),
                ),
                const SizedBox(height: 20),

                // Title
                Center(
                  child: Text(
                    isSignUp ? 'Create Account' : 'Welcome Back',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1A1A2E),
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                    decoration: BoxDecoration(
                      color: _roleLightColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _roleLabel,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _roleColor,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    isSignUp ? 'Fill in your details to get started' : 'Sign in to continue',
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
                  ),
                ),

                const SizedBox(height: 28),

                // Sign Up fields
                if (isSignUp) ...[
                  // Name row
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _firstNameCtrl,
                          textCapitalization: TextCapitalization.words,
                          decoration: _inputDecoration(
                            label: 'First Name',
                            icon: Icons.person_outline,
                            error: firstNameError,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _lastNameCtrl,
                          textCapitalization: TextCapitalization.words,
                          decoration: _inputDecoration(
                            label: 'Last Name',
                            icon: Icons.person_outline,
                            error: lastNameError,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  TextField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: _inputDecoration(
                      label: 'Phone Number',
                      icon: Icons.phone_outlined,
                      error: phoneError,
                    ),
                  ),
                  const SizedBox(height: 14),

                  TextField(
                    controller: _addressCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: _inputDecoration(
                      label: 'Address',
                      icon: Icons.location_on_outlined,
                      error: addressError,
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Email
                TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: _inputDecoration(
                    label: 'Email',
                    icon: Icons.email_outlined,
                    error: emailError,
                  ),
                ),
                const SizedBox(height: 14),

                // Password
                TextField(
                  controller: _passCtrl,
                  obscureText: _obscurePassword,
                  decoration: _inputDecoration(
                    label: 'Password',
                    icon: Icons.lock_outline,
                    error: passError,
                    suffix: IconButton(
                      icon: Icon(
                        _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                        color: Colors.grey.shade500,
                        size: 22,
                      ),
                      onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                ),

                // Confirm Password
                if (isSignUp) ...[
                  const SizedBox(height: 14),
                  TextField(
                    controller: _confirmPassCtrl,
                    obscureText: _obscureConfirm,
                    decoration: _inputDecoration(
                      label: 'Confirm Password',
                      icon: Icons.lock_outline,
                      error: confirmPassError,
                      suffix: IconButton(
                        icon: Icon(
                          _obscureConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                          color: Colors.grey.shade500,
                          size: 22,
                        ),
                        onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 28),

                // Submit button
                SizedBox(
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _roleColor,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: _roleColor.withOpacity(0.6),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : Text(
                            isSignUp ? 'Create Account' : 'Sign In',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.3,
                            ),
                          ),
                  ),
                ),

                if (widget.role != 'admin') ...[
                  const SizedBox(height: 20),

                  // Divider
                  Row(
                    children: [
                      Expanded(child: Divider(color: Colors.grey.shade200)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          'OR',
                          style: TextStyle(
                            color: Colors.grey.shade400,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Expanded(child: Divider(color: Colors.grey.shade200)),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Toggle button
                  SizedBox(
                    height: 50,
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() {
                          isSignUp = !isSignUp;
                          firstNameError = lastNameError = phoneError = emailError =
                              passError = confirmPassError = addressError = null;
                        });
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _roleColor,
                        side: BorderSide(color: _roleColor.withOpacity(0.3)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        isSignUp ? 'Already have an account? Sign In' : 'Don\'t have an account? Sign Up',
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }
}