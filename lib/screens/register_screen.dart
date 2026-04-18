import 'package:flutter/material.dart';
import '../services/api_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final firstNameController = TextEditingController();
  final lastNameController = TextEditingController();
  final phoneController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  String role = "citizen";
  String message = "";

  bool isValidEmail(String email) {
    final regex = RegExp(r'^[^@]+@[^@]+\.[^@]+');
    return regex.hasMatch(email);
  }

  Future<void> handleRegister() async {
    
    if (!isValidEmail(emailController.text.trim())) {
      setState(() {
        message = "Invalid email format";
      });
      return;
    }

    try {
      final result = await postData("register.php", {
        "first_name": firstNameController.text.trim(),
        "last_name": lastNameController.text.trim(),
        "phone": phoneController.text.trim(),
        "email": emailController.text.trim(),
        "password": passwordController.text.trim(),
        "role": role,
      });

      setState(() {
        message = result["message"];
      });
    } catch (e) {
      setState(() {
        message = "Error: $e";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Register")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            children: [
              TextField(controller: firstNameController, decoration: const InputDecoration(labelText: "First Name")),
              TextField(controller: lastNameController, decoration: const InputDecoration(labelText: "Last Name")),
              TextField(controller: phoneController, decoration: const InputDecoration(labelText: "Phone")),
              TextField(controller: emailController, decoration: const InputDecoration(labelText: "Email")),
              TextField(controller: passwordController, decoration: const InputDecoration(labelText: "Password"), obscureText: true),
              DropdownButton<String>(
                value: role,
                items: const [
                  DropdownMenuItem(value: "citizen", child: Text("Citizen")),
                  DropdownMenuItem(value: "collector", child: Text("Collector")),
                ],
                onChanged: (value) => setState(() => role = value!),
              ),
              const SizedBox(height: 20),
              ElevatedButton(onPressed: handleRegister, child: const Text("Register")),
              const SizedBox(height: 20),
              Text(message, style: const TextStyle(color: Colors.red)),
            ],
          ),
        ),
      ),
    );
  }
}

