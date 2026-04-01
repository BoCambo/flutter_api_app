// ==========================================
// 7. CHATBOT SCREEN (NATIVE UI GỌI API)
// ==========================================

// Service gọi API Multi-Agent
class AgentApiService {
  static const String baseUrl = 'http://192.168.1.4:8000';

  Future<String> askQuestion(String question, String studentEmail) async {
    final url = Uri.parse('$baseUrl/ask'); // Tên endpoint có thể là /ask hoặc /chat tùy vào API của bạn
    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          "query": question,
          "thread_id": studentEmail // Dùng email để AI nhớ lịch sử chat của từng sinh viên
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        // Trả về dữ liệu (Thử 'response' hoặc 'answer' tùy theo backend trả về key nào)
        return data['response'] ?? data['answer'] ?? "Hệ thống đã nhận yêu cầu nhưng không có nội dung trả về.";
      } else {
        return "Xin lỗi, hệ thống cố vấn đang gặp sự cố (Lỗi ${response.statusCode}).";
      }
    } catch (e) {
      return "Không thể kết nối đến máy chủ Cố vấn. Vui lòng kiểm tra lại mạng hoặc IP backend.";
    }
  }
}

// Model cấu trúc tin nhắn
class ChatMessage {
  final String text;
  final bool isUser;
  ChatMessage({required this.text, required this.isUser});
}

// Giao diện màn hình Chat
class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final TextEditingController _textController = TextEditingController();
  final List<ChatMessage> _messages = [];
  bool _isTyping = false;
  final AgentApiService _apiService = AgentApiService();

  @override
  void initState() {
    super.initState();
    // Lời chào mở màn của AI khi sinh viên vừa vào giao diện
    _messages.add(ChatMessage(
        text: "Chào bạn! Mình là AI Cố vấn Học tập. Mình có thể giúp gì cho bạn hôm nay?",
        isUser: false
    ));
  }

  void _sendMessage() async {
    if (_textController.text.trim().isEmpty) return;

    String userText = _textController.text.trim();
    _textController.clear();

    setState(() {
      _messages.add(ChatMessage(text: userText, isUser: true));
      _isTyping = true; // Hiện vòng xoay "Đang suy nghĩ..."
    });

    // Lấy email sinh viên từ AuthProvider để làm thread_id
    final auth = Provider.of<AuthProvider>(context, listen: false);
    String email = auth.student?.email ?? "guest_user";

    // Gọi API
    String aiResponse = await _apiService.askQuestion(userText, email);

    if (mounted) {
      setState(() {
        _messages.add(ChatMessage(text: aiResponse, isUser: false));
        _isTyping = false; // Tắt vòng xoay
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFD9D9D9),
      appBar: const CustomAppBar(), // Tái sử dụng lại AppBar của app bạn
      body: Column(
        children: [
          // Khu vực hiển thị bong bóng chat
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                return Align(
                  alignment: msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.75,
                    ),
                    decoration: BoxDecoration(
                      color: msg.isUser ? const Color(0xFF0054A6) : Colors.white,
                      borderRadius: BorderRadius.circular(16).copyWith(
                        bottomRight: msg.isUser ? const Radius.circular(0) : null,
                        bottomLeft: !msg.isUser ? const Radius.circular(0) : null,
                      ),
                    ),
                    child: Text(
                      msg.text,
                      style: TextStyle(
                        color: msg.isUser ? Colors.white : Colors.black87,
                        fontSize: 15,
                        height: 1.4,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Dòng chữ hiển thị khi AI đang xử lý câu trả lời
          if (_isTyping)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                    "Cố vấn AI đang suy nghĩ...",
                    style: TextStyle(color: Colors.black54, fontStyle: FontStyle.italic, fontSize: 13)
                ),
              ),
            ),

          // Thanh nhập tin nhắn và nút gửi
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _textController,
                    textInputAction: TextInputAction.send,
                    decoration: InputDecoration(
                      hintText: 'Nhập câu hỏi của bạn...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF4F6F9),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                    onSubmitted: (_) => _isTyping ? null : _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: _isTyping ? Colors.grey : const Color(0xFF0054A6),
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.white, size: 20),
                    onPressed: _isTyping ? null : _sendMessage,
                  ),
                )
              ],
            ),
          ),
        ],
      ),
    );
  }
}
