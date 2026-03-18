import 'dart:convert';
import 'package:http/http.dart' as http;

class AgentApiService {
  static const String baseUrl = 'http://192.168.1.4:8000';

  Future<String> askQuestion(String question, String studentEmail) async {
    final url = Uri.parse('$baseUrl/ask'); // Hoặc /chat, /query tùy vào docs của bạn

    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          "query": question,
          // Dùng email hoặc mã số sinh viên làm thread_id để hệ thống nhớ ngữ cảnh của từng user
          "thread_id": studentEmail
        }),
      );

      if (response.statusCode == 200) {
        // Decode tiếng Việt có dấu
        final data = jsonDecode(utf8.decode(response.bodyBytes));

        // Trả về kết quả (bạn có thể cần print(data) để xem key chính xác chứa câu trả lời là gì)
        return data['response'] ?? data['answer'] ?? "Không có nội dung trả về.";
      } else {
        return "Xin lỗi, hệ thống cố vấn đang gặp sự cố (Lỗi ${response.statusCode}).";
      }
    } catch (e) {
      return "Không thể kết nối đến máy chủ Cố vấn học tập. Vui lòng kiểm tra lại mạng.";
    }
  }
}