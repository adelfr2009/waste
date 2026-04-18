import 'package:flutter/material.dart';

import '../services/api_service.dart';

class RequestsScreen extends StatefulWidget {
  const RequestsScreen({super.key});

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen> {
  List<dynamic> requests = [];
  bool isLoading = true;
  String errorMessage = "";

  @override
  void initState() {
    super.initState();
    loadRequests();
  }

  Future<void> loadRequests() async {
    try {
      final data = await fetchData("get_pending_requests.php");
      setState(() {
        requests = data;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        errorMessage = "Error loading requests: $e";
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Requests")),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage.isNotEmpty
              ? Center(child: Text(errorMessage))
              : requests.isEmpty
                  ? const Center(child: Text("No requests found"))
                  : ListView.builder(
                      itemCount: requests.length,
                      itemBuilder: (context, index) {
                        final req = requests[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          child: ListTile(
                            title: Text("Material: ${req['material_type']}"),
                            subtitle: Text(
                              "Weight: ${req['estimated_weight']} kg\nAddress: ${req['address']}",
                            ),
                            trailing: Text(req['status'] ?? "PENDING"),
                          ),
                        );
                      },
                    ),
    );
  }
}

