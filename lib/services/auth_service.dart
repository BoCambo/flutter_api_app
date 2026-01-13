import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../constants.dart';

class AuthService {
  // --- LOGIN ---
  static Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$BASE_URL/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );

      // Decode dữ liệu trả về
      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        SharedPreferences prefs = await SharedPreferences.getInstance();
        // Lưu token (Lưu ý: kiểm tra key 'token' hay 'access_token' tùy backend của bạn)
        await prefs.setString('access_token', data['token'] ?? data['access_token']);
        return {'status': true, 'message': 'Đăng nhập thành công', 'data': data};
      } else {
        return {'status': false, 'message': data['message'] ?? 'Lỗi đăng nhập'};
      }
    } catch (e) {
      return {'status': false, 'message': 'Lỗi kết nối: $e'};
    }
  }

  // --- LOGOUT ---
  static Future<void> logout() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove('access_token');
  }
}