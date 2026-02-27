import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
      ],
      child: const AcademicAdvisorApp(),
    ),
  );
}

class AcademicAdvisorApp extends StatelessWidget {
  const AcademicAdvisorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hỗ Trợ Học Tập',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: false, // Tắt M3 để sát với thiết kế phẳng của Figma hơn
        primaryColor: const Color(0xFF0054A6),
        scaffoldBackgroundColor: const Color(0xFFD9D9D9), // Nền xám theo Figma
        fontFamily: 'Roboto',
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0054A6),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8), // Nút bo góc 8px
            ),
            elevation: 0,
          ),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}

// ==========================================
// CONSTANTS & CONFIG
// ==========================================
class ApiConfig {
  static const String baseUrl = 'https://academic-advisor-backend-j2w8.onrender.com/api/v1';
}

// ==========================================
// MODELS
// ==========================================
class Student {
  final int id;
  final String studentCode;
  final String fullName;
  final String email;
  final double gpa;

  Student({required this.id, required this.studentCode, required this.fullName, required this.email, required this.gpa});

  factory Student.fromJson(Map<String, dynamic> json) {
    return Student(
      id: json['id'] ?? 0,
      studentCode: json['studentCode'] ?? '',
      fullName: json['fullName'] ?? '',
      email: json['email'] ?? '',
      gpa: (json['gpa'] ?? 0.0).toDouble(),
    );
  }
}

class DashboardStats {
  final int totalCredits;
  final int completedCourses;
  final String academicStanding;

  DashboardStats({required this.totalCredits, required this.completedCourses, required this.academicStanding});

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    return DashboardStats(
      totalCredits: json['totalCredits'] ?? 0,
      completedCourses: json['completedCourses'] ?? 0,
      academicStanding: json['academicStanding'] ?? 'N/A',
    );
  }
}

class AppNotification {
  final int id;
  final String title;
  final String message;
  final String type;
  bool isRead;
  final String createdAt;

  AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.isRead,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'] ?? 0,
      title: json['title'] ?? 'Thông báo',
      message: json['message'] ?? '',
      type: json['type'] ?? 'GENERAL',
      isRead: json['isRead'] ?? false,
      createdAt: json['createdAt'] ?? '',
    );
  }
}

// ==========================================
// PROVIDER (Fake API Logic)
// ==========================================
class AuthProvider with ChangeNotifier {
  String? _token;
  Student? _student;
  bool _isLoading = false;

  String? get token => _token;
  Student? get student => _student;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _token != null;

  Future<void> checkAuthStatus() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('auth_token');
    if (_token != null) {
      await fetchPersonalInfo();
    }
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    notifyListeners();

    await Future.delayed(const Duration(seconds: 1)); // Fake load

    _token = "fake_token_123456";
    _student = Student(
      id: 1,
      studentCode: "22120326",
      fullName: "Nguyễn Trường Tân",
      email: email.isNotEmpty ? email : "22120326@student.hcmus.edu.vn",
      gpa: 7.5,
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', _token!);

    _isLoading = false;
    notifyListeners();
    return true;
  }

  Future<void> logout() async {
    _token = null;
    _student = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    notifyListeners();
  }

  Future<void> fetchPersonalInfo() async {
    if (_token == null) return;

    // FIX LỖI PROFILE: Gán thẳng dữ liệu giả nếu đang dùng token giả
    if (_token == "fake_token_123456") {
      _student = Student(
        id: 1,
        studentCode: "22120326",
        fullName: "Nguyễn Trường Tân",
        email: "22120326@student.hcmus.edu.vn",
        gpa: 7.5,
      );
      notifyListeners();
      return;
    }

    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/students/profile'),
        headers: {'Authorization': 'Bearer $_token'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        _student = Student.fromJson(data['data']);
        notifyListeners();
      } else {
        await logout();
      }
    } catch (e) {
      print("Lỗi fetch info: $e");
    }
  }

  Future<bool> forgotPassword(String email) async {
    await Future.delayed(const Duration(seconds: 1));
    return true;
  }

  Future<String?> register(String studentCode, String fullName, String email, String password) async {
    _isLoading = true;
    notifyListeners();
    await Future.delayed(const Duration(seconds: 1));
    _isLoading = false;
    notifyListeners();
    return null;
  }
}

// ==========================================
// SCREENS
// ==========================================

// 1. Splash Screen
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  _SplashScreenState createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkLogin();
  }

  void _checkLogin() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);

    // Xóa session cũ ngay lập tức để luôn bắt đầu từ màn hình Login cho bạn tiện test
    await auth.logout();

    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(backgroundColor: Colors.white, body: Center(child: CircularProgressIndicator(color: Color(0xFF0054A6))));
  }
}

// WIDGET DÙNG CHUNG CHO CÁC FORM NHẬP LIỆU THEO FIGMA
Widget figmaTextField(String label, TextEditingController controller, {bool isPassword = false}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.black, letterSpacing: -0.02)),
      const SizedBox(height: 8),
      SizedBox(
        height: 48,
        child: TextField(
          controller: controller,
          obscureText: isPassword,
          decoration: InputDecoration(
            hintText: 'Enter input',
            hintStyle: const TextStyle(color: Colors.black54, fontSize: 15, fontWeight: FontWeight.w300),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4),
              borderSide: const BorderSide(color: Colors.black38, width: 1),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4),
              borderSide: const BorderSide(color: Colors.black38, width: 1),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4),
              borderSide: const BorderSide(color: Color(0xFF0054A6), width: 1.5),
            ),
          ),
        ),
      ),
    ],
  );
}

// 2. Login Screen
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _rememberMe = false;

  void _handleLogin() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    bool success = await auth.login(_emailController.text, _passwordController.text);
    if (!mounted) return;
    if (success) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 40.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // University Logo
                Container(
                  width: 80, height: 80,
                  decoration: const BoxDecoration(color: Color(0xFF0054A6), shape: BoxShape.circle),
                  child: const Icon(Icons.school, color: Colors.white, size: 40),
                ),
                const SizedBox(height: 30),
                // Title
                const Text(
                  'Login',
                  style: TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: Color(0xFF0054A6), letterSpacing: -0.02),
                ),
                const SizedBox(height: 40),
                figmaTextField('Email', _emailController),
                const SizedBox(height: 24),
                figmaTextField('Password', _passwordController, isPassword: true),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        SizedBox(
                          width: 20, height: 20,
                          child: Checkbox(
                            value: _rememberMe,
                            activeColor: const Color(0xFF0054A6),
                            onChanged: (val) => setState(() => _rememberMe = val!),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text('Remember me', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w300)),
                      ],
                    ),
                    GestureDetector(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ForgotPasswordScreen())),
                      child: const Text('Forgot password?', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF0054A6))),
                    )
                  ],
                ),
                const SizedBox(height: 32),
                auth.isLoading
                    ? const CircularProgressIndicator(color: Color(0xFF0054A6))
                    : SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _handleLogin,
                    child: const Text('Login', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w400)),
                  ),
                ),
                const SizedBox(height: 20),
                GestureDetector(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen())),
                  child: RichText(
                    text: const TextSpan(
                      text: 'Don’t you have an account? ',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w300, color: Colors.black87),
                      children: [
                        TextSpan(
                          text: 'Register',
                          style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF0054A6)),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// 3. Register Screen
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  _RegisterScreenState createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _studentCodeController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  void _handleRegister() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    await auth.register(_studentCodeController.text, _fullNameController.text, _emailController.text, _passwordController.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đăng ký thành công!'), backgroundColor: Colors.green));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(backgroundColor: Colors.white, elevation: 0, iconTheme: const IconThemeData(color: Colors.black)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 40.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Text('Sign up', style: TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: Color(0xFF0054A6), letterSpacing: -0.02)),
              const SizedBox(height: 40),
              figmaTextField('Mã sinh viên', _studentCodeController),
              const SizedBox(height: 20),
              figmaTextField('Họ và tên', _fullNameController),
              const SizedBox(height: 20),
              figmaTextField('Email', _emailController),
              const SizedBox(height: 20),
              figmaTextField('Mật khẩu', _passwordController, isPassword: true),
              const SizedBox(height: 40),
              auth.isLoading
                  ? const CircularProgressIndicator(color: Color(0xFF0054A6))
                  : SizedBox(
                width: double.infinity, height: 48,
                child: ElevatedButton(onPressed: _handleRegister, child: const Text('Sign up', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w400))),
              ),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: RichText(
                  text: const TextSpan(
                    text: 'Already have an account? ',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w300, color: Colors.black87),
                    children: [
                      TextSpan(
                        text: 'Login',
                        style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF0054A6)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// 4. Forgot Password Screen
class ForgotPasswordScreen extends StatelessWidget {
  const ForgotPasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(backgroundColor: Colors.white, elevation: 0, iconTheme: const IconThemeData(color: Colors.black)),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 40),
            const Text('Forgot Password', textAlign: TextAlign.center, style: TextStyle(fontSize: 42, fontWeight: FontWeight.bold, color: Color(0xFF0054A6), letterSpacing: -0.02, height: 1.1)),
            const SizedBox(height: 50),
            figmaTextField('Email Address', TextEditingController()),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity, height: 48,
              child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Send Reset Link', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w400))
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// 5. Home Screen (Trang chính của Ứng dụng)
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DashboardStats? _stats;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchDashboardData();
  }

  void _fetchDashboardData() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);

    if (auth.token == "fake_token_123456") {
      await Future.delayed(const Duration(milliseconds: 500));
      setState(() {
        _stats = DashboardStats(totalCredits: 80, completedCourses: 80, academicStanding: "Khá");
        _isLoading = false;
      });
      return;
    }
  }

  void _handleLogout() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    await auth.logout();
    if (mounted) {
      // Xóa toàn bộ stack và trở về trang Login
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
            (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFD9D9D9),

      // AppBar đã được chỉnh sửa để hoàn toàn cân đối
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        // Icon Cá nhân ở góc trái
        leading: IconButton(
          icon: const Icon(Icons.person_outline, size: 30, color: Colors.black87),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PersonalInfoScreen())),
        ),
        // Chữ LearningPath & Logo cân đối ở giữa
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(color: Color(0xFF0054A6), shape: BoxShape.circle),
              child: const Icon(Icons.school, color: Colors.white, size: 16),
            ),
            const SizedBox(width: 8),
            const Text('LearningPath', style: TextStyle(fontSize: 22, color: Colors.black, fontWeight: FontWeight.bold)),
          ],
        ),
        // Icon Thông báo & Logout ở góc phải
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none, size: 28, color: Colors.black87),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.logout, size: 26, color: Colors.redAccent),
            onPressed: _handleLogout,
          ),
          const SizedBox(width: 4),
        ],
      ),

      // NÚT CHATBOT NỔI (AI ADVISOR)
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const ChatbotScreen()));
        },
        backgroundColor: const Color(0xFF0054A6),
        icon: const Icon(Icons.auto_awesome, color: Colors.white),
        label: const Text('Hỏi AI', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF0054A6)))
          : ListView(
        padding: const EdgeInsets.all(24),
        children: [
          // CARD 1: ACADEMIC PROCESS
          Container(
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Academic Process', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black)),
                const SizedBox(height: 20),
                const Text('Credits .vs Required', style: TextStyle(fontSize: 15, color: Colors.black87)),
                const SizedBox(height: 20),
                // Stats Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildStatNumber('80', 'Total Credits', const Color(0xFF0054A6)),
                    _buildStatNumber('138', 'Required Credits', Colors.black),
                    _buildStatNumber('80', 'Completed', const Color(0xFF10B981)),
                  ],
                ),
                const SizedBox(height: 30),
                // Progress Bar
                const Text('Process to Graduation', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w300)),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: const LinearProgressIndicator(
                    value: 80 / 138,
                    minHeight: 10,
                    backgroundColor: Color(0xFFE0E0E0),
                    color: Color(0xFF0054A6),
                  ),
                ),
                const SizedBox(height: 8),
                const Align(
                  alignment: Alignment.centerRight,
                  child: Text('On track to graduate in 3 semesters', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w300)),
                )
              ],
            ),
          ),
          const SizedBox(height: 20),

          // CARD 2: RECOMMENDED
          Container(
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Recommended Next Steps', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black)),
                const SizedBox(height: 8),
                const Text('AI-powered suggestions based on your progress and goals', style: TextStyle(fontSize: 14, color: Colors.black54)),
                const SizedBox(height: 24),
                _buildAiCard(
                    'Explore Advanced Data Science Courses',
                    'Based on your ML foundation, consider taking Advanced Statistics and Deep Learning courses to strengthen your analytical skills.',
                    Icons.school,
                    const Color(0xFF0054A6)
                ),
                const SizedBox(height: 16),
                _buildAiCard(
                    'Connect with Industry Mentors',
                    'Join discussion forums to network with AI professionals and get insights into industry trends.',
                    Icons.people,
                    const Color(0xFF10B981)
                ),
              ],
            ),
          ),
          const SizedBox(height: 80), // Chừa không gian cho nút FAB
        ],
      ),
    );
  }

  Widget _buildStatNumber(String value, String label, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w300, color: Colors.black87)),
      ],
    );
  }

  Widget _buildAiCard(String title, String desc, IconData icon, Color color) {
    return Container(
      decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: Colors.black12),
          borderRadius: BorderRadius.circular(10)
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(width: 8),
              Expanded(child: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
            ],
          ),
          const SizedBox(height: 12),
          Text(desc, style: const TextStyle(fontSize: 13, color: Colors.black54, height: 1.4)),
          const SizedBox(height: 16),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: color, minimumSize: const Size(120, 36)),
            onPressed: () {},
            child: const Text('View details', style: TextStyle(fontSize: 12)),
          )
        ],
      ),
    );
  }
}

// ==========================================
// MÀN HÌNH CHATBOT AI
// ==========================================
class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final TextEditingController _chatController = TextEditingController();
  final List<Map<String, dynamic>> _messages = [
    {"isUser": false, "text": "Xin chào! Mình là AI Advisor. Mình có thể giúp gì cho quá trình chọn môn học của bạn?"}
  ];

  void _sendMessage() async {
    if (_chatController.text.trim().isEmpty) return;

    final userText = _chatController.text;
    setState(() {
      _messages.insert(0, {"isUser": true, "text": userText});
      _chatController.clear();
      _messages.insert(0, {"isUser": false, "text": "...", "isTyping": true});
    });

    await Future.delayed(const Duration(milliseconds: 1500));

    setState(() {
      _messages.removeAt(0);
      _messages.insert(0, {"isUser": false, "text": "Hệ thống ghi nhận bạn đã hoàn thành môn Nhập môn Lập trình. Lựa chọn tuyệt vời tiếp theo là Cấu trúc Dữ liệu & Giải thuật. Bạn có muốn xem đề cương môn này không?"});
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        iconTheme: const IconThemeData(color: Color(0xFF0054A6)),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.auto_awesome, color: Color(0xFF0054A6)),
            SizedBox(width: 8),
            Text('AI Advisor', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              reverse: true,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isUser = msg["isUser"];
                final isTyping = msg["isTyping"] == true;

                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                    decoration: BoxDecoration(
                      color: isUser ? const Color(0xFF0054A6) : Colors.white,
                      border: isUser ? null : Border.all(color: Colors.black12),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: isTyping
                        ? const SizedBox(width: 24, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF0054A6)))
                        : Text(
                      msg["text"],
                      style: TextStyle(color: isUser ? Colors.white : Colors.black87, fontSize: 15, height: 1.4),
                    ),
                  ),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.white,
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _chatController,
                      decoration: InputDecoration(
                        hintText: 'Nhập câu hỏi...',
                        filled: true,
                        fillColor: const Color(0xFFF4F6F9),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: const Color(0xFF0054A6),
                    child: IconButton(icon: const Icon(Icons.send, color: Colors.white), onPressed: _sendMessage),
                  ),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }
}

// ==========================================
// 6. MÀN HÌNH THÔNG BÁO
// ==========================================
class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});
  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  List<AppNotification> _notifications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchNotifications();
  }

  void _markAllAsRead() {
    setState(() {
      for (var notif in _notifications) {
        notif.isRead = true;
      }
    });
    // Khi tích hợp API thật, bạn có thể gọi endpoint Đánh dấu đã đọc tất cả ở đây
  }

  void _showNotificationDetail(AppNotification notif) {
    setState(() {
      notif.isRead = true; // Chuyển trạng thái sang đã đọc
    });

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          title: Text(notif.title, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0054A6), fontSize: 18)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(notif.createdAt, style: const TextStyle(fontSize: 12, color: Colors.black38)),
              const SizedBox(height: 16),
              Text(notif.message, style: const TextStyle(fontSize: 15, color: Colors.black87, height: 1.4)),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Đóng', style: TextStyle(color: Color(0xFF0054A6), fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _fetchNotifications() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (auth.token == "fake_token_123456") {
      await Future.delayed(const Duration(milliseconds: 500));
      setState(() {
        _notifications = [
          AppNotification(id: 1, title: "Course Update", message: "New assignment posted in Advanced ML Course", type: "UPDATE", isRead: false, createdAt: "2h ago"),
          AppNotification(id: 2, title: "Forum activity", message: "3 new replies to your ML discussion post", type: "FORUM", isRead: false, createdAt: "2h ago"),
          AppNotification(id: 3, title: "Course Update", message: "New document posted in Deep Learning", type: "UPDATE", isRead: true, createdAt: "1d ago"),
        ];
        _isLoading = false;
      });
      return;
    }
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFD9D9D9),
      appBar: AppBar(
        backgroundColor: const Color(0xFFD9D9D9),
        elevation: 0,
        leading: const BackButton(color: Colors.black),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: Color(0xFF0054A6)))
            : ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          children: [
            Container(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Notifications', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black)),
                      TextButton(
                        onPressed: _markAllAsRead,
                        child: const Text('Mark all as read', style: TextStyle(color: Color(0xFF0054A6), fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _notifications.length,
                    itemBuilder: (context, index) {
                      final notif = _notifications[index];
                      return GestureDetector(
                        onTap: () => _showNotificationDetail(notif),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: notif.isRead ? Colors.white : const Color(0xFFF2F6FA),
                            borderRadius: BorderRadius.circular(10),
                            border: Border(left: BorderSide(color: notif.isRead ? Colors.black26 : const Color(0xFF0054A6), width: 3)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(notif.type == 'FORUM' ? Icons.chat_bubble_outline : Icons.book_outlined, size: 20, color: Colors.black87),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(notif.title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: notif.isRead ? Colors.black54 : Colors.black)),
                                    const SizedBox(height: 4),
                                    Text(
                                      notif.message,
                                      style: TextStyle(fontSize: 14, color: notif.isRead ? Colors.black54 : Colors.black),
                                      maxLines: 1, // Tránh thông báo quá dài khi hiển thị list
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(notif.createdAt, style: const TextStyle(fontSize: 11, color: Colors.black38)),
                            ],
                          ),
                        ),
                      );
                    },
                  )
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// 7. MÀN HÌNH CÁ NHÂN
class PersonalInfoScreen extends StatelessWidget {
  const PersonalInfoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final student = auth.student;

    return Scaffold(
      backgroundColor: const Color(0xFFD9D9D9),
      appBar: AppBar(
        backgroundColor: const Color(0xFFD9D9D9),
        elevation: 0,
        leading: const BackButton(color: Colors.black),
      ),
      body: SafeArea(
        child: student == null ? const Center(child: CircularProgressIndicator(color: Color(0xFF0054A6))) : ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          children: [
            Container(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Personal Info', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                      IconButton(
                          icon: const Icon(Icons.logout, color: Colors.redAccent),
                          onPressed: () async {
                            await auth.logout();
                            if (context.mounted) {
                              Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginScreen()), (route) => false);
                            }
                          }
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Khung ảnh nền + Avatar ở giữa
                  Container(
                    width: double.infinity,
                    height: 200,
                    decoration: BoxDecoration(color: const Color(0xFFD9D9D9), borderRadius: BorderRadius.circular(8)),
                    child: const Center(
                      child: CircleAvatar(radius: 50, backgroundColor: Colors.white, child: Icon(Icons.person, size: 50, color: Colors.black38)),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Center(child: Text(student.fullName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
                  const SizedBox(height: 40),

                  // Danh sách thông tin dạng lưới (2 cột)
                  Row(
                    children: [
                      Expanded(child: _buildInfoRow(Icons.phone_outlined, 'Phone', '0123 456 789')),
                      Expanded(child: _buildInfoRow(Icons.email_outlined, 'Email', student.email)),
                    ],
                  ),
                  const SizedBox(height: 30),
                  Row(
                    children: [
                      Expanded(child: _buildInfoRow(Icons.calendar_today_outlined, 'Date of Birth', '11/12/2004')),
                      Expanded(child: _buildInfoRow(Icons.work_outline, 'Role', 'Student')),
                    ],
                  ),
                  const SizedBox(height: 30),
                  Row(
                    children: [
                      Expanded(child: _buildInfoRow(Icons.star_outline, 'GPA', '${student.gpa}')),
                      Expanded(child: _buildInfoRow(Icons.badge_outlined, 'Student Code', student.studentCode)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String title, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Colors.black87),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(color: Colors.black87, fontSize: 13, fontWeight: FontWeight.w300)),
              const SizedBox(height: 4),
              Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black)),
            ],
          ),
        )
      ],
    );
  }
}