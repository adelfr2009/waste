import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/role_selection_screen.dart';
import 'screens/citizen_home_screen.dart';
import 'screens/collector_home_screen.dart';
import 'screens/admin_home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ReskalaApp());
}

class ReskalaApp extends StatelessWidget {
  const ReskalaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Reskala',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF4CAF50)),
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.grey[50],
      ),
      home: const SplashCheck(),
    );
  }
}

class SplashCheck extends StatefulWidget {
  const SplashCheck({super.key});

  @override
  State<SplashCheck> createState() => _SplashCheckState();
}

class _SplashCheckState extends State<SplashCheck> {
  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    final prefs = await SharedPreferences.getInstance();
    final role = prefs.getString('role');
    final userId = prefs.getInt('userId');
    final firstName = prefs.getString('firstName') ?? '';
    final lastName = prefs.getString('lastName') ?? '';

    if (!mounted) return;

    Widget destination;
    if (role != null && (role == 'admin' || userId != null)) {
      if (role == 'citizen') {
        destination = CitizenHomeScreen(userId: userId!, firstName: firstName, lastName: lastName);
      } else if (role == 'collector') {
        destination = CollectorHomeScreen(userId: userId!, firstName: firstName, lastName: lastName);
      } else {
        destination = const AdminHomeScreen();
      }
    } else {
      destination = const RoleSelectionScreen();
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => destination),
    );
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(color: Color(0xFF43A047)),
      ),
    );
  }
}


