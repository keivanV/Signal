import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  // Change this to your internal server IP
  static const String baseUrl = 'http://YOUR_SERVER_IP:5000'; // e.g. http://192.168.1.100:5000

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  static Future<void> saveToken(String token, String username, bool isAdmin) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
    await prefs.setString('username', username);
    await prefs.setBool('isAdmin', isAdmin);
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  static Future<Map<String, dynamic>> login(String username, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'username': username, 'password': password}),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception(jsonDecode(response.body)['error'] ?? 'Login failed');
    }
  }

  static Future<List<dynamic>> getAllUsers() async {
    final response = await http.get(Uri.parse('$baseUrl/api/auth/users'));
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Failed to load users');
  }

  // Add more methods as needed for messages, etc.

  static Future<List<dynamic>> getMessages(String otherUsername) async {
    final token = await getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/api/messages/$otherUsername'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Failed to load messages');
  }

  static Future<void> sendMessage(String to, String content, {String type = 'text'}) async {
    final token = await getToken();
    await http.post(
      Uri.parse('$baseUrl/api/messages/send'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'to': to, 'content': content, 'type': type}),
    );
  }

  static Future<void> createUser(String username, String password) async {
    final token = await getToken();
    final response = await http.post(
      Uri.parse('$baseUrl/api/admin/users'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'username': username, 'password': password}),
    );
    if (response.statusCode != 200) {
      throw Exception(jsonDecode(response.body)['error'] ?? 'Failed');
    }
  }

  static Future<Map<String, dynamic>> exportAll() async {
    final token = await getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/api/admin/export'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Export failed');
  }

  static Future<void> uploadFile(String to, String filePath, String fileName) async {
    final token = await getToken();
    var request = http.MultipartRequest('POST', Uri.parse('$baseUrl/api/messages/upload'));
    request.headers['Authorization'] = 'Bearer $token';
    request.fields['to'] = to;
    request.files.add(await http.MultipartFile.fromPath('file', filePath, filename: fileName));
    final response = await request.send();
    if (response.statusCode != 200) {
      throw Exception('Upload failed');
    }
  }

  static Future<List<dynamic>> getMyGroups() async {
    final token = await getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/api/groups/my'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Failed to load groups');
  }

  static Future<void> createGroup(String name, List<String> members) async {
    final token = await getToken();
    final response = await http.post(
      Uri.parse('$baseUrl/api/groups'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'name': name, 'members': members}),
    );
    if (response.statusCode != 200) {
      throw Exception(jsonDecode(response.body)['error'] ?? 'Failed to create group');
    }
  }

  static Future<List<dynamic>> getGroupMessages(String groupId) async {
    final token = await getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/api/groups/$groupId/messages'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Failed to load group messages');
  }
}
