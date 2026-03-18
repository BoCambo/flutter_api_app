import 'dart:io';
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart'; // Thêm thư viện lưu trữ cục bộ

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

    // 1. Kéo dữ liệu từ Bộ Nhớ Đệm Cục Bộ (Đảm bảo không bị mất khi thoát app)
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

    // 2. Thử cập nhật thêm từ Database Backend nếu có
    try {
      String? token = await user.getIdToken();
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/students/profile'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes))['data'];
        if (data != null) {
          // Chỉ đè dữ liệu BE lên nếu nó khác rỗng
          if (data['fullName'] != null && data['fullName'].toString().isNotEmpty) _student!.fullName = data['fullName'];
          if (data['phone'] != null && data['phone'].toString().isNotEmpty) _student!.phone = data['phone'];
          if (data['dob'] != null && data['dob'].toString().isNotEmpty) _student!.dob = data['dob'];
          _student!.gpa = (data['gpa'] ?? 0.0).toDouble();
        }
        notifyListeners();
      }
    } catch (e) {
      print("Chưa lấy được dữ liệu từ Backend, sử dụng Local/Firebase Data: $e");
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

    // 1. Lưu vào Bộ Nhớ Đệm Cục Bộ (Chống mất dữ liệu ngay lập tức)
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('name_${user.email}', name);
    await prefs.setString('phone_${user.email}', phone);
    await prefs.setString('dob_${user.email}', dob);

    // 2. Lưu Tên và Ảnh vào Firebase Auth
    if (name != 'Chưa có' && name.isNotEmpty) await user.updateDisplayName(name);
    if (avatarPath != null && avatarPath.isNotEmpty) await user.updatePhotoURL(avatarPath);

    // 3. ĐỒNG BỘ BACKEND: Lưu vào Database của Spring Boot
    try {
      String? token = await user.getIdToken();
      await http.put(
          Uri.parse('${ApiConfig.baseUrl}/students/profile'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'fullName': name,
            'phone': phone,
            'dob': dob,
            'studentCode': _student!.studentCode
          })
      );
    } catch (e) {
      print("Lỗi khi lưu vào Database Backend: $e");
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
    await Future.delayed(const Duration(milliseconds: 1000));
    if (!mounted) return;
    final auth = Provider.of<AuthProvider>(context, listen: false);

    if (auth.isAuthenticated) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MainNavScreen()));
    } else {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
    }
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
    const NotificationScreen(),
    const PersonalInfoScreen(),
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
            _buildNavItem(Icons.notifications_outlined, 'Noti', 1),
            _buildNavItem(Icons.person_outline, 'Profile', 2),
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
        width: 80,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: isSelected ? const Color(0xFF0054A6) : Colors.black87, size: 28),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isSelected ? const Color(0xFF0054A6) : Colors.black87)),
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

  void _handleLogout() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    await auth.logout();
    if (mounted) Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginScreen()), (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFD9D9D9),
      appBar: AppBar(
        backgroundColor: Colors.white, elevation: 0, centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.person_outline, size: 30, color: Colors.black87), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PersonalInfoScreen()))),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(padding: const EdgeInsets.all(4), decoration: const BoxDecoration(color: Color(0xFF0054A6), shape: BoxShape.circle), child: const Icon(Icons.school, color: Colors.white, size: 16)),
            const SizedBox(width: 8),
            const Text('LearningPath', style: TextStyle(fontSize: 22, color: Colors.black, fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.notifications_none, size: 28, color: Colors.black87), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationScreen()))),
          IconButton(icon: const Icon(Icons.logout, size: 26, color: Colors.redAccent), onPressed: _handleLogout),
          const SizedBox(width: 4),
        ],
      ),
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
// 7. WEBVIEW CHATBOT SCREEN (Liên kết tới WebUI RAG)
// ==========================================
class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    // Cấu hình WebView load đường link WebUI của bạn
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (String url) {
            if (mounted) {
              setState(() {
                _isLoading = false;
              });
            }

            // KỊCH BẢN JS: Tự động Login và Ẩn thanh Sidebar để lại nguyên khung Chat (Retrieval)
            _controller.runJavaScript("""
              setTimeout(function() {
                  // 1. TỰ ĐỘNG ĐIỀN LOGIN
                  var inputs = document.querySelectorAll('input');
                  var userInp, passInp;
                  for (var i = 0; i < inputs.length; i++) {
                      if (inputs[i].type === 'password') passInp = inputs[i];
                      else if (inputs[i].type === 'text' || inputs[i].type === 'email') userInp = inputs[i];
                  }
                  
                  // Chỉ chạy nếu đang ở màn hình có form đăng nhập
                  if(userInp && passInp && userInp.value === '') {
                      userInp.focus();
                      userInp.value = 'nhattanlht';
                      userInp.dispatchEvent(new Event('input', { bubbles: true }));
                      
                      passInp.focus();
                      passInp.value = '2502';
                      passInp.dispatchEvent(new Event('input', { bubbles: true }));
                      
                      var btns = document.querySelectorAll('button');
                      for (var j = 0; j < btns.length; j++) {
                          var text = btns[j].innerText.toLowerCase();
                          if(btns[j].type === 'submit' || text.includes('sign in') || text.includes('log in') || text.includes('đăng nhập')) {
                              btns[j].click();
                              break;
                          }
                      }
                  }
                  
                  // 2. ẨN SIDEBAR & HEADER BẰNG CSS
                  var style = document.createElement('style');
                  style.innerHTML = `
                      /* Tắt thanh bên và menu header */
                      aside, nav, header, .sidebar, [class*="sidebar"], [class*="header"], [class*="nav"] { 
                          display: none !important; 
                      }
                      /* Mở rộng toàn bộ content chat ra full màn hình */
                      main, #root, #app, .content, [class*="content"] { 
                          width: 100% !important; 
                          max-width: 100% !important;
                          padding: 0 !important;
                          margin: 0 !important;
                      }
                  `;
                  document.head.appendChild(style);
              }, 1500);
            """);
          },
        ),
      )
      ..loadRequest(Uri.parse('https://lightrag-v1.trannhattan.io.vn/webui/#/'));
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
            Text('AI Retrieval', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(color: Color(0xFF0054A6)),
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
    // Tạm thời nạp dữ liệu tĩnh cho Thông báo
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

  // Hàm hiển thị Bảng chọn Ngày sinh (Calendar Picker)
  Future<void> _selectDate() async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2000), // Mặc định mở ở năm 2000
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF0054A6),
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(foregroundColor: const Color(0xFF0054A6)),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        // Tự động format chuẩn dd/mm/yyyy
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
            IconButton(
              icon: const Icon(Icons.edit, color: Color(0xFF0054A6)),
              onPressed: () => _startEditing(student),
            ),
          if (!_isEditing)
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
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0054A6),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 2),
                                ),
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
                      Expanded(child: _buildInfoRow(Icons.calendar_today_outlined, 'Date of Birth', student.dob, _dobCtrl, isDate: true)), // Thêm cờ isDate cho Ngày sinh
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
                            style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Colors.red),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                padding: const EdgeInsets.symmetric(vertical: 14)
                            ),
                            child: const Text('Hủy', style: TextStyle(color: Colors.red, fontSize: 16)),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _saveEditing,
                            style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 14)
                            ),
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
                        // Hiển thị icon Lịch và mở bảng chọn nếu là trường Date
                        suffixIcon: isDate ? IconButton(
                          padding: EdgeInsets.zero,
                          icon: const Icon(Icons.calendar_month, color: Color(0xFF0054A6), size: 18),
                          onPressed: _selectDate,
                        ) : null,
                      ),
                    ),
                  ),
                )
              else
                Text(
                    value,
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: value == 'Chưa có' ? Colors.grey : Colors.black
                    )
                ),
            ],
          ),
        )
      ],
    );
  }
}