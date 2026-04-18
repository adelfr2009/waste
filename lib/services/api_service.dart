import 'dart:convert';
import 'package:http/http.dart' as http;

// ملاحظة: استعمل الـ IP تاع البي سي تاعك (مثلا 192.168.1.5) 
// ما تستعملش localhost لأن التيليفون ما يعرفهاش
const String baseUrl = "http://192.227.248.68/waste/"; 

// دالة عالمية (Global Function) باش يستعملوها كاع الشاشات
Future<Map<String, dynamic>> postData(String endpoint, Map<String, dynamic> data) async {
  try {
    final response = await http.post(
      Uri.parse(baseUrl + endpoint),
      body: json.encode(data),
      headers: {"Content-Type": "application/json"},
    ).timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      return {"status": "error", "message": "Server Error: ${response.statusCode}"};
    }
  } catch (e) {
    return {"status": "error", "message": "Connection Failed: $e"};
  }
}


// دالة لجلب البيانات (GET)
Future<List<dynamic>> fetchData(String endpoint) async {
  try {
    final response = await http.get(
      Uri.parse(baseUrl + endpoint),
      headers: {"Content-Type": "application/json"},
    ).timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception("Server error: ${response.statusCode}");
    }
  } catch (e) {
    throw Exception("Connection failed: $e");
  }
}