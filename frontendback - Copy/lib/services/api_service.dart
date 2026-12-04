import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  // Change this to your internal server IP
  static const String baseUrl = 'http://127.0.0.1:5000'; // e.g. http://192.168.1.100:5000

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
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to load users');
  }

  static Future<List<dynamic>> getAdminUsers() async {
    final token = await getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/api/admin/users'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('بارگذاری کاربران ادمین ناموفق بود');
  }

  static Future<void> markRead(String otherUsername) async {
    final token = await getToken();
    await http.post(
      Uri.parse('$baseUrl/api/messages/read/${Uri.encodeComponent(otherUsername)}'),
      headers: {'Authorization': 'Bearer $token'},
    );
  }

  static Future<void> markGroupRead(String groupId) async {
    final token = await getToken();
    await http.post(
      Uri.parse('$baseUrl/api/messages/read-group/$groupId'),
      headers: {'Authorization': 'Bearer $token'},
    );
  }

  static Future<Map<String, dynamic>> unreadCounts() async {
    final token = await getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/api/messages/unread'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    return {'chats': {}, 'groups': {}};
  }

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

  static Future<Map<String, dynamic>> historyOverview() async {
    final token = await getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/api/admin/history'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('بارگذاری تاریخچه ناموفق بود');
  }

  static Future<Map<String, dynamic>> userHistory(String username) async {
    final token = await getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/api/admin/history/${Uri.encodeComponent(username)}'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('بارگذاری تاریخچه کاربر ناموفق بود');
  }

  static Future<List<dynamic>> livePairs() async {
    final token = await getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/api/admin/live'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('بارگذاری گفتگوهای زنده ناموفق بود');
  }

  static Future<List<dynamic>> liveChat(String a, String b) async {
    final token = await getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/api/admin/live/${Uri.encodeComponent(a)}/${Uri.encodeComponent(b)}'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('بارگذاری چت ناموفق بود');
  }

  static Future<void> setAccess(String username, Map<String, dynamic> patch) async {
    final token = await getToken();
    final response = await http.post(
      Uri.parse('$baseUrl/api/admin/users/${Uri.encodeComponent(username)}/access'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(patch),
    );
    if (response.statusCode != 200) {
      throw Exception(jsonDecode(response.body)['error'] ?? 'تغییر دسترسی ناموفق بود');
    }
  }

  static Future<void> setBadge(String username, {bool? blueTick, String? tag}) async {
    final token = await getToken();
    final response = await http.post(
      Uri.parse('$baseUrl/api/admin/users/${Uri.encodeComponent(username)}/badge'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        if (blueTick != null) 'blueTick': blueTick,
        if (tag != null) 'tag': tag,
      }),
    );
    if (response.statusCode != 200) {
      throw Exception(jsonDecode(response.body)['error'] ?? 'تغییر نشان ناموفق بود');
    }
  }

  static Future<int> broadcast(String content) async {
    final token = await getToken();
    final response = await http.post(
      Uri.parse('$baseUrl/api/admin/broadcast'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'content': content}),
    );
    if (response.statusCode != 200) {
      throw Exception(jsonDecode(response.body)['error'] ?? 'ارسال همگانی ناموفق بود');
    }
    return jsonDecode(response.body)['sent'] ?? 0;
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

  static Future<List<dynamic>> getTickets() async {
    final token = await getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/api/admin/tickets'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('بارگذاری تیکت‌ها ناموفق بود');
  }

  static Future<void> replyTicket(String username, String content, {String? replyTo, String? replyText, String? replyFrom}) async {
    final token = await getToken();
    final response = await http.post(
      Uri.parse('$baseUrl/api/admin/tickets/${Uri.encodeComponent(username)}/reply'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'content': content,
        if (replyTo != null) 'replyTo': replyTo,
        if (replyText != null) 'replyText': replyText,
        if (replyFrom != null) 'replyFrom': replyFrom,
      }),
    );
    if (response.statusCode != 200) {
      throw Exception(jsonDecode(response.body)['error'] ?? 'ارسال جواب ناموفق بود');
    }
  }

  /// Parallel chunk download. Small files use one stream; larger files split into 4 ranges.
  static Future<List<int>> fastDownload(
    String fileUrl, {
    String? fileName,
    void Function(double progress, double bytesPerSec)? onProgress,
  }) async {
    final token = await getToken();
    final stored = fileUrl.split('/').last;
    final encoded = Uri.encodeComponent(stored);
    final headers = {'Authorization': 'Bearer $token'};
    final metaUri = Uri.parse('$baseUrl/api/messages/file/$encoded/meta');
    final metaRes = await http.get(metaUri, headers: headers);
    if (metaRes.statusCode != 200) throw Exception('فایل پیدا نشد');
    final size = (jsonDecode(metaRes.body)['size'] as num).toInt();
    if (size <= 0) return [];

    final fileUri = Uri.parse('$baseUrl/api/messages/file/$encoded').replace(
      queryParameters: fileName == null ? null : {'name': fileName},
    );
    const parts = 4;
    final started = DateTime.now();

    if (size < 1024 * 1024) {
      final res = await http.get(fileUri, headers: headers);
      if (res.statusCode != 200 && res.statusCode != 206) throw Exception('دانلود ناموفق');
      onProgress?.call(1, res.bodyBytes.length / (DateTime.now().difference(started).inMilliseconds / 1000).clamp(0.01, 999));
      return res.bodyBytes;
    }

    final chunk = (size / parts).ceil();
    final received = List<int>.filled(parts, 0);
    final buffers = List<List<int>>.generate(parts, (_) => []);

    Future<void> pull(int i) async {
      final start = i * chunk;
      final end = (start + chunk - 1).clamp(0, size - 1);
      final req = http.Request('GET', fileUri);
      req.headers.addAll({...headers, 'Range': 'bytes=$start-$end'});
      final streamed = await req.send();
      if (streamed.statusCode != 206 && streamed.statusCode != 200) {
        throw Exception('بخش $i دانلود نشد');
      }
      await for (final piece in streamed.stream) {
        buffers[i].addAll(piece);
        received[i] = buffers[i].length;
        final done = received.fold<int>(0, (a, b) => a + b);
        final secs = DateTime.now().difference(started).inMilliseconds / 1000;
        onProgress?.call(done / size, done / (secs < 0.05 ? 0.05 : secs));
      }
    }

    await Future.wait(List.generate(parts, pull));
    return buffers.expand((e) => e).toList();
  }

  static Future<List<int>> downloadFile(String fileUrl, {String? fileName}) async {
    final token = await getToken();
    final stored = fileUrl.split('/').last;
    final uri = Uri.parse('$baseUrl/api/messages/file/${Uri.encodeComponent(stored)}').replace(
      queryParameters: fileName == null ? null : {'name': fileName},
    );
    final response = await http.get(uri, headers: {'Authorization': 'Bearer $token'});
    if (response.statusCode != 200) {
      throw Exception('دانلود ناموفق');
    }
    return response.bodyBytes;
  }

  static Future<void> uploadFile(
    String to,
    String filePath,
    String fileName, {
    void Function(double progress, double bytesPerSec)? onProgress,
  }) async {
    final token = await getToken();
    final file = File(filePath);
    final length = await file.length();
    var sent = 0;
    final started = DateTime.now();
    final stream = file.openRead().transform<List<int>>(
      StreamTransformer.fromHandlers(handleData: (data, sink) {
        sent += data.length;
        final secs = DateTime.now().difference(started).inMilliseconds / 1000;
        onProgress?.call(length == 0 ? 1 : sent / length, sent / (secs < 0.05 ? 0.05 : secs));
        sink.add(data);
      }),
    );
    final request = http.MultipartRequest('POST', Uri.parse('$baseUrl/api/messages/upload'));
    request.headers['Authorization'] = 'Bearer $token';
    request.fields['to'] = to;
    request.files.add(http.MultipartFile('file', stream, length, filename: fileName));
    final response = await request.send();
    if (response.statusCode != 200) throw Exception('آپلود ناموفق');
    onProgress?.call(1, 0);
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
