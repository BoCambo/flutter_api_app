import 'dart:io';
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Import Firebase
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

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
        useMaterial3: false,
        primaryColor: const Color(0xFF0054A6),
        scaffoldBackgroundColor: const Color(0xFFD9D9D9),
        fontFamily: 'Roboto',
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0054A6),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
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
  String studentCode;
  String fullName;
  final String email;
  double gpa;
  String phone;
  String dob;
  String role;
  String? avatarPath;

  Student({
    required this.id,
    required this.studentCode,
    required this.fullName,
    required this.email,
    required this.gpa,
    this.phone = 'Chưa có',
    this.dob = 'Chưa có',
    this.role = 'Sinh viên',
    this.avatarPath,
  });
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
}

// Model cho Bài đăng Diễn đàn (Forum)
class ForumPost {
  final String id;
  final String authorName;
  final String authorEmail; // ĐỂ LỌC TAB MY POSTS
  final String? authorAvatar;
  final String title;
  final String snippet;
  final String content; // NỘI DUNG CHI TIẾT BÀI VIẾT
  final String timeAgo;
  final List<String> tags;
  final int upvotes;
  final int comments;

  ForumPost({
    required this.id, required this.authorName, required this.authorEmail, this.authorAvatar,
    required this.title, required this.snippet, required this.content, required this.timeAgo,
    required this.tags, required this.upvotes, required this.comments
  });
}

// ==========================================
// PROVIDER (FIREBASE AUTH + BE SYNC)
// ==========================================
class AuthProvider with ChangeNotifier {
  Student? _student;
  bool _isLoading = false;

  Student? get student => _student;
  bool get isLoading => _isLoading;

  bool get isAuthenticated => FirebaseAuth.instance.currentUser != null;

  AuthProvider() {
    FirebaseAuth.instance.authStateChanges().listen((User? user) {
      if (user != null) {
        fetchPersonalInfo();
      } else {
        _student = null;
        notifyListeners();
      }
    });
  }

  Future<void> fetchPersonalInfo() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    String email = user.email ?? "Chưa có";
    String autoStudentCode = (email != "Chưa có" && email.contains('@')) ? email.split('@')[0] : "Chưa có";

    final prefs = await SharedPreferences.getInstance();
    String localPhone = prefs.getString('phone_$email') ?? "Chưa có";
    String localDob = prefs.getString('dob_$email') ?? "Chưa có";
    String localName = prefs.getString('name_$email') ?? ((user.displayName == null || user.displayName!.isEmpty) ? "Chưa có" : user.displayName!);

    _student = Student(
      id: 1,
      studentCode: autoStudentCode,
      fullName: localName,
      email: email,
      gpa: 0.0,
      phone: localPhone,
      dob: localDob,
      avatarPath: user.photoURL,
    );
    notifyListeners();

    try {
      String? token = await user.getIdToken();
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/students/profile'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes))['data'];
        if (data != null) {
          if (data['fullName'] != null && data['fullName'].toString().isNotEmpty) _student!.fullName = data['fullName'];
          if (data['phone'] != null && data['phone'].toString().isNotEmpty) _student!.phone = data['phone'];
          if (data['dob'] != null && data['dob'].toString().isNotEmpty) _student!.dob = data['dob'];
          _student!.gpa = (data['gpa'] ?? 0.0).toDouble();
        }
        notifyListeners();
      }
    } catch (e) {
      print("Chưa đồng bộ được Backend: $e");
    }
  }

  Future<void> updateStudentInfo(String name, String phone, String dob, String? avatarPath) async {
    if (_student == null) return;

    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    _student!.fullName = name;
    _student!.phone = phone;
    _student!.dob = dob;
    _student!.avatarPath = avatarPath;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('name_${user.email}', name);
    await prefs.setString('phone_${user.email}', phone);
    await prefs.setString('dob_${user.email}', dob);

    if (name != 'Chưa có' && name.isNotEmpty) await user.updateDisplayName(name);
    if (avatarPath != null && avatarPath.isNotEmpty) await user.updatePhotoURL(avatarPath);

    try {
      String? token = await user.getIdToken();
      await http.put(
          Uri.parse('${ApiConfig.baseUrl}/students/profile'),
          headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
          body: jsonEncode({'fullName': name, 'phone': phone, 'dob': dob, 'studentCode': _student!.studentCode})
      );
    } catch (e) {
      print("Lỗi lưu Database: $e");
    }

    notifyListeners();
  }

  Future<String?> login(String email, String password) async {
    _isLoading = true;
    notifyListeners();
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(email: email.trim(), password: password.trim());
      _isLoading = false;
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      notifyListeners();
      if (e.code == 'user-not-found') return 'Không tìm thấy email này.';
      if (e.code == 'wrong-password') return 'Sai mật khẩu.';
      if (e.code == 'invalid-email') return 'Định dạng email không hợp lệ.';
      if (e.code == 'invalid-credential') return 'Thông tin đăng nhập không chính xác.';
      return 'Lỗi đăng nhập: ${e.message}';
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return 'Có lỗi xảy ra. Vui lòng thử lại.';
    }
  }

  Future<String?> register(String fullName, String email, String password) async {
    _isLoading = true;
    notifyListeners();
    try {
      UserCredential userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email.trim(), password: password.trim());
      await userCredential.user?.updateDisplayName(fullName);

      _isLoading = false;
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      notifyListeners();
      if (e.code == 'weak-password') return 'Mật khẩu quá yếu (cần tối thiểu 6 ký tự).';
      if (e.code == 'email-already-in-use') return 'Email này đã được sử dụng.';
      return 'Lỗi đăng ký: ${e.message}';
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return 'Lỗi không xác định.';
    }
  }

  Future<void> logout() async {
    await FirebaseAuth.instance.signOut();
  }

  Future<String?> forgotPassword(String email) async {
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim());
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') return 'Không tìm thấy tài khoản với email này.';
      if (e.code == 'invalid-email') return 'Định dạng email không hợp lệ.';
      return 'Lỗi: ${e.message}';
    } catch (e) {
      return 'Đã xảy ra lỗi. Vui lòng thử lại.';
    }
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

    // YÊU CẦU: LUÔN ÉP ĐĂNG XUẤT ĐỂ BẮT ĐẦU TỪ MÀN HÌNH LOGIN ĐỂ TEST
    await auth.logout();

    await Future.delayed(const Duration(milliseconds: 1000));
    if (!mounted) return;

    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(backgroundColor: Colors.white, body: Center(child: CircularProgressIndicator(color: Color(0xFF0054A6))));
  }
}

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
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(4), borderSide: const BorderSide(color: Colors.black38, width: 1)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(4), borderSide: const BorderSide(color: Colors.black38, width: 1)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(4), borderSide: const BorderSide(color: Color(0xFF0054A6), width: 1.5)),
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
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vui lòng nhập Email và Mật khẩu'), backgroundColor: Colors.red));
      return;
    }

    final auth = Provider.of<AuthProvider>(context, listen: false);
    String? error = await auth.login(_emailController.text, _passwordController.text);

    if (!mounted) return;
    if (error == null) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MainNavScreen()));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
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
                Container(width: 80, height: 80, decoration: const BoxDecoration(color: Color(0xFF0054A6), shape: BoxShape.circle), child: const Icon(Icons.school, color: Colors.white, size: 40)),
                const SizedBox(height: 30),
                const Text('Login', style: TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: Color(0xFF0054A6), letterSpacing: -0.02)),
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
                        SizedBox(width: 20, height: 20, child: Checkbox(value: _rememberMe, activeColor: const Color(0xFF0054A6), onChanged: (val) => setState(() => _rememberMe = val!))),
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
                    : SizedBox(width: double.infinity, height: 48, child: ElevatedButton(onPressed: _handleLogin, child: const Text('Login', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w400)))),
                const SizedBox(height: 20),
                GestureDetector(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen())),
                  child: RichText(text: const TextSpan(text: 'Don’t you have an account? ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w300, color: Colors.black87), children: [TextSpan(text: 'Register', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF0054A6)))])),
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
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  void _handleRegister() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty || _fullNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vui lòng điền đủ thông tin!'), backgroundColor: Colors.red));
      return;
    }

    final auth = Provider.of<AuthProvider>(context, listen: false);
    String? error = await auth.register(_fullNameController.text, _emailController.text, _passwordController.text);

    if (!mounted) return;
    if (error == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đăng ký thành công! Đang đăng nhập...'), backgroundColor: Colors.green));
      Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const MainNavScreen()), (route) => false);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
    }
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
              figmaTextField('Họ và tên', _fullNameController),
              const SizedBox(height: 20),
              figmaTextField('Email', _emailController),
              const SizedBox(height: 20),
              figmaTextField('Mật khẩu', _passwordController, isPassword: true),
              const SizedBox(height: 40),
              auth.isLoading
                  ? const CircularProgressIndicator(color: Color(0xFF0054A6))
                  : SizedBox(width: double.infinity, height: 48, child: ElevatedButton(onPressed: _handleRegister, child: const Text('Sign up', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w400)))),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: RichText(text: const TextSpan(text: 'Already have an account? ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w300, color: Colors.black87), children: [TextSpan(text: 'Login', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF0054A6)))])),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// 4. Forgot Password Screen
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailController = TextEditingController();
  bool _isLoading = false;

  void _handleReset() async {
    if (_emailController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vui lòng nhập Email!'), backgroundColor: Colors.red));
      return;
    }

    setState(() => _isLoading = true);
    String? error = await Provider.of<AuthProvider>(context, listen: false).forgotPassword(_emailController.text);
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (error == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã gửi email khôi phục mật khẩu! Vui lòng kiểm tra hộp thư của bạn.'), backgroundColor: Colors.green));
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
    }
  }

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
            figmaTextField('Email Address', _emailController),
            const SizedBox(height: 40),
            _isLoading
                ? const CircularProgressIndicator(color: Color(0xFF0054A6))
                : SizedBox(width: double.infinity, height: 48, child: ElevatedButton(onPressed: _handleReset, child: const Text('Send Reset Link', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w400)))),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// THIẾT KẾ APPBAR CHUẨN DÙNG CHUNG
// ==========================================
class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  const CustomAppBar({super.key});

  void _handleLogout(BuildContext context) async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    await auth.logout();
    if (context.mounted) Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginScreen()), (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 1,
      centerTitle: true,
      toolbarHeight: 65,
      leading: IconButton(
          icon: const Icon(Icons.person_outline, size: 28, color: Colors.black87),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PersonalInfoScreen()))
      ),
      title: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
              padding: const EdgeInsets.all(5),
              decoration: const BoxDecoration(color: Color(0xFF0054A6), shape: BoxShape.circle),
              child: const Icon(Icons.school, color: Colors.white, size: 16)
          ),
          const SizedBox(width: 8),
          const Text('LearningPath', style: TextStyle(fontSize: 20, color: Colors.black, fontWeight: FontWeight.bold)),
        ],
      ),
      actions: [
        IconButton(
            icon: const Icon(Icons.notifications_none, size: 28, color: Colors.black87),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationScreen()))
        ),
        IconButton(
            icon: const Icon(Icons.logout, size: 26, color: Colors.redAccent),
            onPressed: () => _handleLogout(context)
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(65);
}

// 5. Main Navigation
class MainNavScreen extends StatefulWidget {
  const MainNavScreen({super.key});

  @override
  _MainNavScreenState createState() => _MainNavScreenState();
}

class _MainNavScreenState extends State<MainNavScreen> {
  int _currentIndex = 0;
  final List<Widget> _pages = [
    const HomeScreen(),
    const ForumScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFD9D9D9),
      body: _pages[_currentIndex],
      bottomNavigationBar: Container(
        height: 70,
        color: Colors.white,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildNavItem(Icons.home, 'Home', 0),
            _buildNavItem(Icons.forum_outlined, 'Forum', 1),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index) {
    final isSelected = _currentIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _currentIndex = index),
      child: Container(
        color: Colors.transparent,
        width: 100,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: isSelected ? const Color(0xFF0054A6) : Colors.black87, size: 28),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: isSelected ? const Color(0xFF0054A6) : Colors.black87)),
          ],
        ),
      ),
    );
  }
}

// 6. Home Screen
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
    try {
      User? user = FirebaseAuth.instance.currentUser;
      String? token = await user?.getIdToken();
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/academic/dashboard'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        if (mounted) setState(() { _stats = DashboardStats.fromJson(data['data']); _isLoading = false; });
      } else {
        _loadFakeDashboard();
      }
    } catch (e) {
      _loadFakeDashboard();
    }
  }

  void _loadFakeDashboard() async {
    await Future.delayed(const Duration(milliseconds: 500));
    if (mounted) setState(() { _stats = DashboardStats(totalCredits: 80, completedCourses: 80, academicStanding: "Khá"); _isLoading = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFD9D9D9),
      appBar: const CustomAppBar(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChatbotScreen())),
        backgroundColor: const Color(0xFF0054A6),
        icon: const Icon(Icons.auto_awesome, color: Colors.white),
        label: const Text('Hỏi AI', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF0054A6)))
          : ListView(
        padding: const EdgeInsets.all(24),
        children: [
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildStatNumber('${_stats?.totalCredits ?? 80}', 'Total Credits', const Color(0xFF0054A6)),
                    _buildStatNumber('138', 'Required Credits', Colors.black),
                    _buildStatNumber('${_stats?.completedCourses ?? 80}', 'Completed', const Color(0xFF10B981)),
                  ],
                ),
                const SizedBox(height: 30),
                const Text('Process to Graduation', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w300)),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: LinearProgressIndicator(value: (_stats?.totalCredits ?? 80) / 138, minHeight: 10, backgroundColor: const Color(0xFFE0E0E0), color: const Color(0xFF0054A6)),
                ),
                const SizedBox(height: 8),
                const Align(alignment: Alignment.centerRight, child: Text('On track to graduate in 3 semesters', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w300)))
              ],
            ),
          ),
          const SizedBox(height: 20),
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
                _buildAiCard('Explore Advanced Data Science Courses', 'Based on your ML foundation, consider taking Advanced Statistics and Deep Learning courses.', Icons.school, const Color(0xFF0054A6)),
                const SizedBox(height: 16),
                _buildAiCard('Connect with Industry Mentors', 'Join discussion forums to network with AI professionals.', Icons.people, const Color(0xFF10B981)),
              ],
            ),
          ),
          const SizedBox(height: 80),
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
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.black12), borderRadius: BorderRadius.circular(10)),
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
          ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: color, minimumSize: const Size(120, 36)), onPressed: () {}, child: const Text('View details', style: TextStyle(fontSize: 12)))
        ],
      ),
    );
  }
}

// ==========================================
// 6.5. MÀN HÌNH DIỄN ĐÀN (FORUM SCREEN)
// ==========================================
class ForumScreen extends StatefulWidget {
  const ForumScreen({super.key});

  @override
  State<ForumScreen> createState() => _ForumScreenState();
}

class _ForumScreenState extends State<ForumScreen> {
  // Dữ liệu ảo cho diễn đàn
  final List<ForumPost> _posts = [
    ForumPost(id: '1', authorName: 'Trần B', authorEmail: 'tranb@student.hcmus.edu.vn', title: 'Kinh nghiệm học Cấu trúc dữ liệu và Giải thuật?', snippet: 'Mình đang gặp khó khăn khi học phần Cây nhị phân và Đồ thị, mọi người có tài liệu hay tip học nào hiệu quả chia sẻ giúp mình với ạ!', content: 'Chào mọi người, hiện tại mình đang học môn Cấu trúc dữ liệu và Giải thuật. Phần Danh sách liên kết và Stack/Queue mình nắm khá ổn, nhưng đến Cây nhị phân và Đồ thị thì bị ngợp thực sự. Cả nhà có kênh YouTube, blog hay khóa học nào giảng dễ hiểu phần này không ạ? Cảm ơn cả nhà nhiều!', timeAgo: '2 giờ trước', tags: ['Hỏi đáp', 'CTDL'], upvotes: 24, comments: 5),
    ForumPost(id: '2', authorName: 'Nguyễn A', authorEmail: 'nguyena@student.hcmus.edu.vn', title: 'Tài liệu ôn thi cuối kỳ Mạng Máy Tính', snippet: 'Gửi các bạn bộ đề cương và một số câu hỏi trắc nghiệm ôn tập môn Mạng Máy Tính mình vừa tổng hợp được nhé.', content: 'Gửi các bạn bộ đề cương và một số câu hỏi trắc nghiệm ôn tập môn Mạng Máy Tính mình vừa tổng hợp được nhé. Tài liệu này bám sát đề thi năm ngoái và có đáp án chi tiết ở cuối trang. Link tải: [Google Drive Link]. Chúc mọi người thi tốt!', timeAgo: '5 giờ trước', tags: ['Tài liệu', 'Chia sẻ'], upvotes: 112, comments: 15),
    ForumPost(id: '3', authorName: 'Lê C', authorEmail: 'lec@student.hcmus.edu.vn', title: 'Xin review giảng viên dạy Hệ điều hành', snippet: 'Kỳ tới mình định đăng ký lớp của thầy X, có bạn nào học thầy rồi cho mình xin chút review về cách cho điểm và bài tập lớn với ạ.', content: 'Kỳ tới mình định đăng ký lớp của thầy X, có bạn nào học thầy rồi cho mình xin chút review về cách cho điểm và bài tập lớn với ạ. Nghe đồn thầy cho Project rất khó và chấm điểm gắt, không biết thực hư thế nào. Mong cao nhân đi trước chỉ giáo!', timeAgo: '1 ngày trước', tags: ['Review', 'HĐH'], upvotes: 8, comments: 22),
  ];

  int _selectedTabIndex = 0;
  final List<String> _tabs = ["All Discussions", "My Posts", "Trending", "Q&A"];
  String _searchQuery = "";

  List<ForumPost> get _filteredPosts {
    List<ForumPost> result = List.from(_posts);

    // Lọc theo tìm kiếm
    if (_searchQuery.isNotEmpty) {
      result = result.where((p) => p.title.toLowerCase().contains(_searchQuery.toLowerCase()) || p.snippet.toLowerCase().contains(_searchQuery.toLowerCase())).toList();
    }

    // Lọc theo Tab
    if (_selectedTabIndex == 1) {
      // Tab My Posts: Lọc theo email đang đăng nhập
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final myEmail = auth.student?.email ?? "";
      result = result.where((p) => p.authorEmail == myEmail).toList();
    } else if (_selectedTabIndex == 2) {
      // Tab Trending: Sắp xếp theo lượng tương tác (upvote + cmt) và lấy Top 5
      result.sort((a, b) => (b.upvotes + b.comments).compareTo(a.upvotes + a.comments));
      if (result.length > 5) result = result.sublist(0, 5);
    } else if (_selectedTabIndex == 3) {
      // Tab Q&A: Lọc theo tag Hỏi đáp
      result = result.where((p) => p.tags.contains('Hỏi đáp') || p.tags.contains('Q&A')).toList();
    }

    return result;
  }

  // Chuyển sang màn hình Đăng bài mới
  void _createNewPost() async {
    final newPost = await Navigator.push(context, MaterialPageRoute(builder: (_) => const CreatePostScreen()));
    if (newPost != null && newPost is ForumPost) {
      setState(() {
        _posts.insert(0, newPost); // Thêm bài viết mới lên đầu
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đăng bài thành công!'), backgroundColor: Colors.green));
    }
  }

  // Chuyển sang màn hình Chi tiết bài viết
  void _viewPostDetail(ForumPost post) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => PostDetailScreen(post: post)));
  }

  @override
  Widget build(BuildContext context) {
    final displayPosts = _filteredPosts;

    return Scaffold(
      backgroundColor: const Color(0xFFD9D9D9),
      appBar: const CustomAppBar(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChatbotScreen())),
        backgroundColor: const Color(0xFF0054A6),
        icon: const Icon(Icons.auto_awesome, color: Colors.white),
        label: const Text('Hỏi AI', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text('Community Forum', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black)),
          const SizedBox(height: 4),
          const Text('Kết nối, đặt câu hỏi và chia sẻ tài liệu cùng bạn bè.', style: TextStyle(fontSize: 14, color: Colors.black54)),
          const SizedBox(height: 24),

          // Thanh Tìm kiếm & Nút Đăng bài mới
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 44,
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.black26)),
                  child: TextField(
                    onChanged: (val) => setState(() => _searchQuery = val),
                    decoration: const InputDecoration(
                      hintText: 'Search topics...',
                      prefixIcon: Icon(Icons.search, color: Colors.black54),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.only(top: 8),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: _createNewPost,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('New Post'),
                style: ElevatedButton.styleFrom(minimumSize: const Size(100, 44)),
              )
            ],
          ),
          const SizedBox(height: 24),

          // Tabs Phân loại
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(_tabs.length, (index) {
                bool isSelected = _selectedTabIndex == index;
                return GestureDetector(
                  onTap: () => setState(() => _selectedTabIndex = index),
                  child: Container(
                    margin: const EdgeInsets.only(right: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFF0054A6) : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: isSelected ? null : Border.all(color: Colors.black26),
                    ),
                    child: Text(
                      _tabs[index],
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.black87,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 24),

          // Hiển thị thông báo nếu không có bài nào
          if (displayPosts.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 40),
              child: Center(child: Text('Không tìm thấy bài đăng nào.', style: TextStyle(color: Colors.black54, fontSize: 16))),
            )
          else
            ...displayPosts.map((post) => _buildPostCard(post)),

          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildPostCard(ForumPost post) {
    return GestureDetector(
      onTap: () => _viewPostDetail(post),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0,2))]),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(radius: 14, backgroundColor: Color(0xFFE0E0E0), child: Icon(Icons.person, size: 16, color: Colors.black38)),
                const SizedBox(width: 8),
                Text(post.authorName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const Spacer(),
                Text(post.timeAgo, style: const TextStyle(fontSize: 12, color: Colors.black45)),
              ],
            ),
            const SizedBox(height: 12),
            Text(post.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF0054A6))),
            const SizedBox(height: 8),
            Text(post.snippet, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, color: Colors.black87, height: 1.4)),
            const SizedBox(height: 16),
            Row(
              children: [
                ...post.tags.map((tag) => Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: const Color(0xFFE6F0FA), borderRadius: BorderRadius.circular(4)),
                  child: Text(tag, style: const TextStyle(fontSize: 11, color: Color(0xFF0054A6), fontWeight: FontWeight.bold)),
                )),
                const Spacer(),
                const Icon(Icons.thumb_up_alt_outlined, size: 16, color: Colors.black54),
                const SizedBox(width: 4),
                Text('${post.upvotes}', style: const TextStyle(color: Colors.black54, fontSize: 13, fontWeight: FontWeight.bold)),
                const SizedBox(width: 16),
                const Icon(Icons.chat_bubble_outline, size: 16, color: Colors.black54),
                const SizedBox(width: 4),
                Text('${post.comments}', style: const TextStyle(color: Colors.black54, fontSize: 13, fontWeight: FontWeight.bold)),
              ],
            )
          ],
        ),
      ),
    );
  }
}

// MÀN HÌNH TẠO BÀI VIẾT MỚI
class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final _titleCtrl = TextEditingController();
  final _contentCtrl = TextEditingController();
  final _tagsCtrl = TextEditingController();

  void _submitPost() {
    if (_titleCtrl.text.trim().isEmpty || _contentCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vui lòng nhập đủ Tiêu đề và Nội dung!'), backgroundColor: Colors.red));
      return;
    }

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final user = auth.student;

    // Xử lý chuỗi Tags (Cắt bằng dấu phẩy)
    List<String> parsedTags = _tagsCtrl.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    if (parsedTags.isEmpty) parsedTags = ['Thảo luận'];

    // Tạo object ForumPost mới
    ForumPost newPost = ForumPost(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      authorName: user?.fullName ?? 'Ẩn danh',
      authorEmail: user?.email ?? '',
      authorAvatar: user?.avatarPath,
      title: _titleCtrl.text.trim(),
      snippet: _contentCtrl.text.length > 60 ? '${_contentCtrl.text.substring(0, 60)}...' : _contentCtrl.text,
      content: _contentCtrl.text.trim(),
      timeAgo: 'Vừa xong',
      tags: parsedTags,
      upvotes: 0,
      comments: 0,
    );

    // Trả kết quả về màn hình trước
    Navigator.pop(context, newPost);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        leading: const BackButton(color: Colors.black),
        title: const Text('Tạo Bài Viết', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        actions: [
          TextButton(
            onPressed: _submitPost,
            child: const Text('Đăng', style: TextStyle(color: Color(0xFF0054A6), fontWeight: FontWeight.bold, fontSize: 16)),
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            TextField(
              controller: _titleCtrl,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              decoration: const InputDecoration(hintText: 'Tiêu đề bài viết...', border: InputBorder.none),
            ),
            const Divider(),
            Expanded(
              child: TextField(
                controller: _contentCtrl,
                maxLines: null,
                keyboardType: TextInputType.multiline,
                decoration: const InputDecoration(hintText: 'Bạn muốn chia sẻ điều gì?', border: InputBorder.none),
              ),
            ),
            const Divider(),
            TextField(
              controller: _tagsCtrl,
              decoration: const InputDecoration(
                hintText: 'Thêm thẻ (cách nhau bởi dấu phẩy, VD: Tài liệu, HĐH)',
                prefixIcon: Icon(Icons.local_offer_outlined, color: Colors.black54),
                border: InputBorder.none,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// MÀN HÌNH CHI TIẾT BÀI VIẾT
class PostDetailScreen extends StatelessWidget {
  final ForumPost post;
  const PostDetailScreen({super.key, required this.post});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white, elevation: 1, leading: const BackButton(color: Colors.black),
        title: const Text('Chi Tiết Bài Viết', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Tác giả & Thời gian
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: const Color(0xFFE0E0E0),
                  backgroundImage: post.authorAvatar != null ? NetworkImage(post.authorAvatar!) : null,
                  child: post.authorAvatar == null ? const Icon(Icons.person, size: 24, color: Colors.black38) : null,
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(post.authorName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 2),
                    Text(post.timeAgo, style: const TextStyle(fontSize: 12, color: Colors.black45)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Tiêu đề
            Text(post.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: Color(0xFF0054A6))),
            const SizedBox(height: 16),

            // Nội dung chi tiết
            Text(post.content, style: const TextStyle(fontSize: 16, color: Colors.black87, height: 1.6)),
            const SizedBox(height: 24),

            // Tags
            Row(
              children: post.tags.map((tag) => Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: const Color(0xFFE6F0FA), borderRadius: BorderRadius.circular(4)),
                child: Text(tag, style: const TextStyle(fontSize: 12, color: Color(0xFF0054A6), fontWeight: FontWeight.bold)),
              )).toList(),
            ),
            const SizedBox(height: 24),
            const Divider(),

            // Tương tác
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                TextButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.thumb_up_alt_outlined, color: Colors.black54),
                  label: Text('${post.upvotes} Thích', style: const TextStyle(color: Colors.black54)),
                ),
                TextButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.chat_bubble_outline, color: Colors.black54),
                  label: Text('${post.comments} Bình luận', style: const TextStyle(color: Colors.black54)),
                ),
                TextButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.share_outlined, color: Colors.black54),
                  label: const Text('Chia sẻ', style: TextStyle(color: Colors.black54)),
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 16),
            const Text('Bình luận', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            // Khung nhập bình luận
            Row(
              children: [
                const CircleAvatar(radius: 16, backgroundColor: Color(0xFFE0E0E0), child: Icon(Icons.person, size: 20, color: Colors.black38)),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Thêm bình luận...',
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      filled: true, fillColor: const Color(0xFFF4F6F9),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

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

// 8. Notification Screen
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
  }

  void _showNotificationDetail(AppNotification notif) {
    setState(() => notif.isRead = true);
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
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Đóng', style: TextStyle(color: Color(0xFF0054A6), fontWeight: FontWeight.bold)))],
        );
      },
    );
  }

  Future<void> _fetchNotifications() async {
    await Future.delayed(const Duration(milliseconds: 500));
    if (mounted) {
      setState(() {
        _notifications = [
          AppNotification(id: 1, title: "Course Update", message: "New assignment posted in Advanced ML Course", type: "UPDATE", isRead: false, createdAt: "2h ago"),
          AppNotification(id: 2, title: "Forum activity", message: "3 new replies to your ML discussion post", type: "FORUM", isRead: false, createdAt: "2h ago"),
          AppNotification(id: 3, title: "Course Update", message: "New document posted in Deep Learning", type: "UPDATE", isRead: true, createdAt: "1d ago"),
        ];
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFD9D9D9),
      appBar: AppBar(backgroundColor: const Color(0xFFD9D9D9), elevation: 0, leading: const BackButton(color: Colors.black)),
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
                      TextButton(onPressed: _markAllAsRead, child: const Text('Mark all as read', style: TextStyle(color: Color(0xFF0054A6), fontWeight: FontWeight.w600))),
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
                                    Text(notif.message, style: TextStyle(fontSize: 14, color: notif.isRead ? Colors.black54 : Colors.black), maxLines: 1, overflow: TextOverflow.ellipsis),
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

// 9. Personal Info Screen
class PersonalInfoScreen extends StatefulWidget {
  const PersonalInfoScreen({super.key});

  @override
  State<PersonalInfoScreen> createState() => _PersonalInfoScreenState();
}

class _PersonalInfoScreenState extends State<PersonalInfoScreen> {
  bool _isEditing = false;

  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _dobCtrl = TextEditingController();

  String? _tempAvatarPath;
  final ImagePicker _picker = ImagePicker();

  void _startEditing(Student student) {
    _nameCtrl.text = student.fullName == 'Chưa có' ? '' : student.fullName;
    _phoneCtrl.text = student.phone == 'Chưa có' ? '' : student.phone;
    _dobCtrl.text = student.dob == 'Chưa có' ? '' : student.dob;
    _tempAvatarPath = student.avatarPath;

    setState(() {
      _isEditing = true;
    });
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        setState(() {
          _tempAvatarPath = image.path;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lỗi khi chọn ảnh.'), backgroundColor: Colors.red));
      }
    }
  }

  Future<void> _selectDate() async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2000),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: Color(0xFF0054A6), onPrimary: Colors.white, onSurface: Colors.black),
            textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: const Color(0xFF0054A6))),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _dobCtrl.text = "${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}";
      });
    }
  }

  void _saveEditing() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);

    await auth.updateStudentInfo(
      _nameCtrl.text.trim().isEmpty ? 'Chưa có' : _nameCtrl.text.trim(),
      _phoneCtrl.text.trim().isEmpty ? 'Chưa có' : _phoneCtrl.text.trim(),
      _dobCtrl.text.trim().isEmpty ? 'Chưa có' : _dobCtrl.text.trim(),
      _tempAvatarPath,
    );

    setState(() {
      _isEditing = false;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cập nhật thông tin thành công!'), backgroundColor: Colors.green));
    }
  }

  ImageProvider? _getAvatarProvider(String? path) {
    if (path == null || path.isEmpty) return null;
    if (path.startsWith('http')) return NetworkImage(path);
    return FileImage(File(path));
  }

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
        actions: [
          if (!_isEditing && student != null)
            IconButton(icon: const Icon(Icons.edit, color: Color(0xFF0054A6)), onPressed: () => _startEditing(student)),
        ],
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
                  const Text('Personal Info', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 24),

                  Container(
                    width: double.infinity, height: 200,
                    decoration: BoxDecoration(color: const Color(0xFFD9D9D9), borderRadius: BorderRadius.circular(8)),
                    child: Center(
                      child: Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          CircleAvatar(
                            radius: 50,
                            backgroundColor: Colors.white,
                            backgroundImage: _getAvatarProvider(_isEditing ? _tempAvatarPath : student.avatarPath),
                            child: (_isEditing ? _tempAvatarPath : student.avatarPath) == null
                                ? const Icon(Icons.person, size: 50, color: Colors.black38)
                                : null,
                          ),
                          if (_isEditing)
                            GestureDetector(
                              onTap: _pickImage,
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(color: const Color(0xFF0054A6), shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
                                child: const Icon(Icons.camera_alt, color: Colors.white, size: 20),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  Center(
                      child: _isEditing
                          ? TextField(
                        controller: _nameCtrl,
                        textAlign: TextAlign.center,
                        decoration: const InputDecoration(hintText: 'Họ và Tên'),
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                      )
                          : Text(student.fullName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold))
                  ),
                  const SizedBox(height: 40),

                  Row(
                    children: [
                      Expanded(child: _buildInfoRow(Icons.phone_outlined, 'Phone', student.phone, _phoneCtrl)),
                      Expanded(child: _buildInfoRow(Icons.email_outlined, 'Email', student.email, null, isReadOnly: true)),
                    ],
                  ),
                  const SizedBox(height: 30),
                  Row(
                    children: [
                      Expanded(child: _buildInfoRow(Icons.calendar_today_outlined, 'Date of Birth', student.dob, _dobCtrl, isDate: true)),
                      Expanded(child: _buildInfoRow(Icons.work_outline, 'Role', student.role, null, isReadOnly: true)),
                    ],
                  ),
                  const SizedBox(height: 30),
                  Row(
                    children: [
                      Expanded(child: _buildInfoRow(Icons.star_outline, 'GPA', '${student.gpa}', null, isReadOnly: true)),
                      Expanded(child: _buildInfoRow(Icons.badge_outlined, 'Student Code', student.studentCode, null, isReadOnly: true)),
                    ],
                  ),

                  if (_isEditing) ...[
                    const SizedBox(height: 40),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => setState(() => _isEditing = false),
                            style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.red), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)), padding: const EdgeInsets.symmetric(vertical: 14)),
                            child: const Text('Hủy', style: TextStyle(color: Colors.red, fontSize: 16)),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _saveEditing,
                            style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                            child: const Text('Cập nhật', style: TextStyle(fontSize: 16)),
                          ),
                        ),
                      ],
                    )
                  ]
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String title, String value, TextEditingController? controller, {bool isReadOnly = false, bool isDate = false}) {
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
              if (_isEditing && !isReadOnly && controller != null)
                Padding(
                  padding: const EdgeInsets.only(right: 16.0),
                  child: SizedBox(
                    height: 35,
                    child: TextField(
                      controller: controller,
                      keyboardType: isDate ? TextInputType.datetime : TextInputType.text,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black),
                      decoration: InputDecoration(
                        hintText: isDate ? 'dd/mm/yyyy' : '',
                        contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 8),
                        border: const OutlineInputBorder(),
                        suffixIcon: isDate ? IconButton(padding: EdgeInsets.zero, icon: const Icon(Icons.calendar_month, color: Color(0xFF0054A6), size: 18), onPressed: _selectDate) : null,
                      ),
                    ),
                  ),
                )
              else
                Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: value == 'Chưa có' ? Colors.grey : Colors.black)),
            ],
          ),
        )
      ],
    );
  }
}