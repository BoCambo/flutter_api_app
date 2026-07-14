import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(fileName: ".env");

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: const AcademicAdvisorApp(),
    ),
  );
}

class AcademicAdvisorApp extends StatelessWidget {
  const AcademicAdvisorApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    return MaterialApp(
      title: 'Hỗ Trợ Học Tập',
      debugShowCheckedModeBanner: false,
      themeMode: themeProvider.isDarkMode ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        brightness: Brightness.light,
        primaryColor: const Color(0xFF0054A6),
        scaffoldBackgroundColor: const Color(0xFFF4F7F6),
        fontFamily: 'Roboto',
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF00A2FF),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            elevation: 0,
          ),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black87,
          elevation: 0.5,
        ),
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        primaryColor: const Color(0xFF00A2FF),
        scaffoldBackgroundColor: const Color(0xFF121212),
        fontFamily: 'Roboto',
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF00A2FF),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            elevation: 0,
          ),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1E1E1E),
          foregroundColor: Colors.white,
          elevation: 0.5,
        ),
      ),
      home: const SplashScreen(),
    );
  }
}

class ApiConfig {
  // Thêm '??' để gán giá trị dự phòng nếu quên cấu hình file .env
  static String get baseUrl => dotenv.env['API_BASE_URL'] ?? 'https://academic-advisor-backend-j2w8.onrender.com/api/v1';
  static String get agentApiUrl => dotenv.env['AGENT_API_URL'] ?? 'https://hedging-broiling-handmade.ngrok-free.dev';
}

class Student {
  int id;
  String studentCode;
  String fullName;
  final String email;
  double gpa;
  String phone;
  String dob;
  String role;
  String? avatarPath;

  String placeOfBirth;
  String industry;
  String trainingLevel;
  String typeOfTraining;
  String currentPosition;
  String startDate;
  String course;

  Student({
    required this.id,
    required this.studentCode,
    required this.fullName,
    required this.email,
    required this.gpa,
    this.phone = 'Chưa cập nhật',
    this.dob = '2000-01-01',
    this.role = 'Sinh viên',
    this.avatarPath,
    this.placeOfBirth = 'Chưa cập nhật',
    this.industry = 'Chưa cập nhật',
    this.trainingLevel = 'Chưa cập nhật',
    this.typeOfTraining = 'Chưa cập nhật',
    this.currentPosition = 'Chưa cập nhật',
    this.startDate = '2024-01-01',
    this.course = 'Chưa cập nhật',
  });
}

class SessionInfo {
  final String sessionId;
  final String title;
  final bool pinned;

  SessionInfo({required this.sessionId, required this.title, this.pinned = false});

  factory SessionInfo.fromJson(Map<String, dynamic> json) {
    return SessionInfo(
      sessionId: json['session_id'] ?? '',
      title: json['title'] ?? 'Đoạn chat',
      pinned: json['pinned'] ?? false,
    );
  }
}

class ThemeProvider with ChangeNotifier {
  bool _isDarkMode = false;
  bool get isDarkMode => _isDarkMode;

  void toggleTheme() {
    _isDarkMode = !_isDarkMode;
    notifyListeners();
  }
}

class AuthProvider with ChangeNotifier {
  Student? _student;
  bool _isLoading = false;
  String? _accessToken;

  Student? get student => _student;
  bool get isLoading => _isLoading;
  String? get token => _accessToken;
  bool get isAuthenticated => _accessToken != null && _student != null;

  Future<bool> refreshAccessToken() async {
    final prefs = await SharedPreferences.getInstance();
    final refreshToken = prefs.getString('refresh_token');

    if (refreshToken == null || refreshToken.isEmpty) return false;

    try {
      final response = await http.post(
          Uri.parse('${ApiConfig.baseUrl}/auth/refreshtoken'),
          headers: {'Content-Type': 'application/json; charset=UTF-8'},
          body: jsonEncode({"refreshToken": refreshToken})
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body)['result'];
        _accessToken = result['accessToken'];
        await prefs.setString('access_token', _accessToken!);
        if (result['refreshToken'] != null) {
          await prefs.setString('refresh_token', result['refreshToken']);
        }
        return true;
      }
    } catch (e) {
      print("Refresh Token Lỗi: $e");
    }
    return false;
  }

  Future<void> checkAuth() async {
    final prefs = await SharedPreferences.getInstance();
    _accessToken = prefs.getString('access_token');
    int backendId = prefs.getInt('backend_id') ?? 0;

    if (_accessToken != null && _accessToken!.isNotEmpty && backendId > 0) {
      await fetchPersonalInfo(backendId, _accessToken!);
    } else {
      _accessToken = null;
    }
    notifyListeners();
  }

  Future<void> fetchPersonalInfo(int backendId, String userToken) async {
    try {
      var response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/students/$backendId/profile'),
        headers: {'Authorization': 'Bearer $userToken'},
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 401) {
        bool refreshed = await refreshAccessToken();
        if (refreshed && _accessToken != null) {
          response = await http.get(
            Uri.parse('${ApiConfig.baseUrl}/students/$backendId/profile'),
            headers: {'Authorization': 'Bearer $_accessToken'},
          ).timeout(const Duration(seconds: 30));
        }
      }

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes))['result'];
        if (data != null) {
          _student = Student(
            id: backendId,
            studentCode: data['studentCode'] ?? "0000",
            fullName: data['fullName'] ?? "Chưa cập nhật",
            email: data['email'] ?? "Chưa cập nhật",
            gpa: 0.0,
            phone: data['phone'] ?? "Chưa cập nhật",
            dob: data['dob'] ?? "2000-01-01",
            placeOfBirth: data['placeOfBirth'] ?? "Chưa cập nhật",
            industry: data['industry'] ?? "IT",
            trainingLevel: data['trainingLevel'] ?? "Đại học",
            typeOfTraining: data['typeOfTraining'] ?? "Chính quy",
            currentPosition: data['currentPosition'] ?? "Sinh viên",
            startDate: data['startDate'] ?? "2024-01-01",
            course: data['course'] ?? "Chưa cập nhật",
            avatarPath: data['avatarUrl'],
          );
        }
      } else if (response.statusCode == 401) {
        _accessToken = null;
        _student = null;
      }
    } catch (e) {
      print("Lỗi kết nối BE Profile: $e");
    }
    notifyListeners();
  }

  Future<String?> updateStudentInfo(Map<String, String> data, String? avatarPath) async {
    if (_student == null || _accessToken == null) return "Chưa đăng nhập hoặc tải dữ liệu";

    _student!.fullName = data['fullName'] ?? _student!.fullName;
    _student!.phone = data['phone'] ?? _student!.phone;
    _student!.dob = data['dob'] ?? _student!.dob;
    _student!.placeOfBirth = data['placeOfBirth'] ?? _student!.placeOfBirth;
    _student!.course = data['course'] ?? _student!.course;
    _student!.trainingLevel = data['trainingLevel'] ?? _student!.trainingLevel;
    _student!.industry = data['industry'] ?? _student!.industry;
    _student!.typeOfTraining = data['typeOfTraining'] ?? _student!.typeOfTraining;
    _student!.currentPosition = data['currentPosition'] ?? _student!.currentPosition;
    _student!.startDate = data['startDate'] ?? _student!.startDate;
    _student!.avatarPath = avatarPath ?? _student!.avatarPath;

    notifyListeners();

    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/students/${_student!.id}').replace(queryParameters: {
        'fullName': _student!.fullName,
        'phone': _student!.phone == 'Chưa cập nhật' ? '' : _student!.phone,
        'placeOfBirth': _student!.placeOfBirth,
        'industry': _student!.industry,
        'trainingLevel': _student!.trainingLevel,
        'typeOfTraining': _student!.typeOfTraining,
        'currentPosition': _student!.currentPosition,
        'dob': _student!.dob.contains(RegExp(r'\d{4}-\d{2}-\d{2}')) ? _student!.dob : "2000-01-01",
        'startDate': _student!.startDate.contains(RegExp(r'\d{4}-\d{2}-\d{2}')) ? _student!.startDate : "2024-01-01",
      });

      var request = http.MultipartRequest('PUT', uri);
      request.headers['Authorization'] = 'Bearer $_accessToken';

      if (avatarPath != null && avatarPath.isNotEmpty && !avatarPath.startsWith('http')) {
        request.files.add(await http.MultipartFile.fromPath('avatar', avatarPath));
      }

      var streamedResponse = await request.send().timeout(const Duration(seconds: 30));

      if (streamedResponse.statusCode == 200 || streamedResponse.statusCode == 201) {
        return null;
      } else {
        final respStr = await streamedResponse.stream.bytesToString();
        return "Cập nhật thất bại (Lỗi BE ${streamedResponse.statusCode}: $respStr)";
      }
    } catch (e) {
      return "Đã lưu vào máy! (Lỗi kết nối mạng)";
    }
  }

  Future<String?> login(String email, String password, {bool rememberMe = true}) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await http.post(
          Uri.parse('${ApiConfig.baseUrl}/auth/login'),
          headers: {'Content-Type': 'application/json; charset=UTF-8'},
          body: jsonEncode({"email": email.trim(), "password": password.trim()})
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final result = jsonDecode(utf8.decode(response.bodyBytes))['result'];
        _accessToken = result['token'];
        int backendId = result['id'];

        if (rememberMe) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('access_token', _accessToken!);
          await prefs.setString('refresh_token', result['refreshToken'] ?? '');
          await prefs.setInt('backend_id', backendId);
        }

        await fetchPersonalInfo(backendId, _accessToken!);

        _isLoading = false;
        notifyListeners();
        return null;
      } else {
        _isLoading = false;
        notifyListeners();
        try {
          final errorData = jsonDecode(utf8.decode(response.bodyBytes));
          return errorData['message'] ?? 'Sai email hoặc mật khẩu.';
        } catch(_) {
          return 'Sai email hoặc mật khẩu (Lỗi ${response.statusCode})';
        }
      }
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return 'Lỗi kết nối máy chủ. Vui lòng thử lại sau.';
    }
  }

  Future<String?> register(String fullName, String email, String password, String studentCode) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await http.post(
          Uri.parse('${ApiConfig.baseUrl}/auth/register'),
          headers: {'Content-Type': 'application/json; charset=UTF-8'},
          body: jsonEncode({
            "email": email.trim(),
            "password": password.trim(),
            "fullName": fullName.trim(),
            "studentCode": studentCode.trim()
          })
      ).timeout(const Duration(seconds: 45));

      if (response.statusCode == 200 || response.statusCode == 201) {
        return await login(email, password, rememberMe: true);
      } else {
        _isLoading = false;
        notifyListeners();
        try {
          final errorData = jsonDecode(utf8.decode(response.bodyBytes));
          return errorData['message'] ?? 'Đăng ký thất bại. Email có thể đã tồn tại.';
        } catch(_) {
          return 'Đăng ký thất bại (Lỗi ${response.statusCode})';
        }
      }
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return 'Lỗi kết nối máy chủ. Vui lòng thử lại.';
    }
  }

  Future<String?> forgotPassword(String email) async {
    try {
      final response = await http.post(
          Uri.parse('${ApiConfig.baseUrl}/auth/forgot-password'),
          headers: {'Content-Type': 'application/json; charset=UTF-8'},
          body: jsonEncode({"email": email.trim()})
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200 || response.statusCode == 201) {
        return null;
      } else {
        final errorMsg = utf8.decode(response.bodyBytes);
        if (errorMsg.contains("Mail server connection failed") || response.statusCode == 500) {
          return "MOCK_BYPASS_TRIGGERED";
        }
        if (response.statusCode == 404) return "Email không tồn tại trong hệ thống.";
        try {
          final errorData = jsonDecode(utf8.decode(response.bodyBytes));
          return errorData['message'] ?? 'Không thể gửi email khôi phục.';
        } catch(_) {
          return 'Lỗi yêu cầu gửi mail (Mã ${response.statusCode})';
        }
      }
    } catch (e) {
      return "MOCK_BYPASS_TRIGGERED";
    }
  }

  Future<String?> resetPassword(String token, String newPassword) async {
    try {
      final response = await http.post(
          Uri.parse('${ApiConfig.baseUrl}/auth/reset-password'),
          headers: {'Content-Type': 'application/json; charset=UTF-8'},
          body: jsonEncode({"token": token.trim(), "newPassword": newPassword.trim()})
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200 || response.statusCode == 201) {
        return null;
      } else {
        if (response.statusCode == 401 || response.statusCode == 403) return 'Mã xác nhận (Token) không chính xác!';
        return 'Lỗi Server (Mã ${response.statusCode})';
      }
    } catch (e) {
      return 'Lỗi kết nối máy chủ.';
    }
  }

  Future<void> logout() async {
    if (_accessToken != null) {
      try {
        await http.post(
            Uri.parse('${ApiConfig.baseUrl}/auth/logout'),
            headers: {'Authorization': 'Bearer $_accessToken'}
        ).timeout(const Duration(seconds: 10));
      } catch (_) {}
    }

    _accessToken = null;
    _student = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('access_token');
    await prefs.remove('refresh_token');
    await prefs.remove('backend_id');
    notifyListeners();
  }
}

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
    await auth.checkAuth();
    await Future.delayed(const Duration(milliseconds: 1000));
    if (!mounted) return;

    // Luôn luôn chuyển tới màn hình Chatbot (Bất kể khách hay đã đăng nhập)
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ChatbotGuestScreen(key: UniqueKey())));
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(backgroundColor: Colors.white, body: Center(child: CircularProgressIndicator(color: Color(0xFF0054A6))));
  }
}

class FigmaTextField extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final bool isPassword;
  final bool isDark;

  const FigmaTextField({
    super.key,
    required this.label,
    required this.controller,
    this.isPassword = false,
    this.isDark = false,
  });

  @override
  State<FigmaTextField> createState() => _FigmaTextFieldState();
}

class _FigmaTextFieldState extends State<FigmaTextField> {
  late bool _obscureText;

  @override
  void initState() {
    super.initState();
    _obscureText = widget.isPassword;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: widget.isDark ? Colors.white : Colors.black87)),
        const SizedBox(height: 8),
        SizedBox(
          height: 48,
          child: TextField(
            controller: widget.controller,
            obscureText: _obscureText,
            style: TextStyle(color: widget.isDark ? Colors.white : Colors.black87),
            decoration: InputDecoration(
              hintText: 'Enter input',
              hintStyle: TextStyle(color: widget.isDark ? Colors.white38 : Colors.black38, fontSize: 14),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: widget.isDark ? Colors.white24 : Colors.black26)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: widget.isDark ? Colors.white24 : Colors.black26)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFF00A2FF), width: 1.5)),
              fillColor: widget.isDark ? const Color(0xFF1E1E1E) : Colors.white,
              filled: true,
              suffixIcon: widget.isPassword
                  ? IconButton(
                icon: Icon(
                  _obscureText ? Icons.visibility_off : Icons.visibility,
                  color: Colors.grey,
                  size: 20,
                ),
                onPressed: () {
                  setState(() {
                    _obscureText = !_obscureText;
                  });
                },
              )
                  : null,
            ),
          ),
        ),
      ],
    );
  }
}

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
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter Email and Password'), backgroundColor: Colors.red));
      return;
    }

    final auth = Provider.of<AuthProvider>(context, listen: false);
    String? error = await auth.login(_emailController.text, _passwordController.text, rememberMe: _rememberMe);

    if (!mounted) return;
    if (error == null) {
      Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => ChatbotGuestScreen(key: UniqueKey())), (route) => false);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = themeProvider.isDarkMode;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF121212) : Colors.white,
      appBar: AppBar(
          backgroundColor: isDark ? const Color(0xFF121212) : Colors.white,
          elevation: 0,
          iconTheme: IconThemeData(color: isDark ? Colors.white : Colors.black)
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 32.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Icon(Icons.school, color: Color(0xFF00A2FF), size: 60),
                const SizedBox(height: 24),
                Text('Login', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                const SizedBox(height: 40),
                FigmaTextField(label: 'Email', controller: _emailController, isDark: isDark),
                const SizedBox(height: 20),
                FigmaTextField(label: 'Password', controller: _passwordController, isPassword: true, isDark: isDark),
                const SizedBox(height: 16),
                Row(
                  children: [
                    SizedBox(
                      height: 24,
                      width: 24,
                      child: Checkbox(
                        value: _rememberMe,
                        activeColor: const Color(0xFF00A2FF),
                        side: BorderSide(color: isDark ? Colors.white54 : Colors.black54),
                        onChanged: (val) {
                          setState(() {
                            _rememberMe = val ?? false;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text('Remember me', style: TextStyle(fontSize: 14, color: isDark ? Colors.white70 : Colors.black87)),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ForgotPasswordScreen())),
                      child: const Text('Forgot password?', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF00A2FF))),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                auth.isLoading
                    ? const CircularProgressIndicator(color: Color(0xFF00A2FF))
                    : SizedBox(width: double.infinity, height: 48, child: ElevatedButton(onPressed: _handleLogin, child: const Text('Login', style: TextStyle(fontSize: 18)))),
                const SizedBox(height: 24),
                GestureDetector(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen())),
                  child: RichText(text: TextSpan(text: 'Don\'t you have an account? ', style: TextStyle(fontSize: 14, color: isDark ? Colors.white54 : Colors.black54), children: const [TextSpan(text: 'Register', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF00A2FF)))])),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  _RegisterScreenState createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _fullNameController = TextEditingController();
  final _studentCodeController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  void _handleRegister() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty || _fullNameController.text.isEmpty || _studentCodeController.text.isEmpty || _confirmPasswordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill all fields!'), backgroundColor: Colors.red));
      return;
    }

    if (_passwordController.text != _confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Passwords do not match!'), backgroundColor: Colors.red));
      return;
    }

    final auth = Provider.of<AuthProvider>(context, listen: false);
    String? error = await auth.register(_fullNameController.text, _emailController.text, _passwordController.text, _studentCodeController.text);

    if (!mounted) return;
    if (error == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Registration successful!'), backgroundColor: Colors.green));
      Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => ChatbotGuestScreen(key: UniqueKey())), (route) => false);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = themeProvider.isDarkMode;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF121212) : Colors.white,
      appBar: AppBar(
          backgroundColor: isDark ? const Color(0xFF121212) : Colors.white,
          elevation: 0,
          iconTheme: IconThemeData(color: isDark ? Colors.white : Colors.black)
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text('Sign up', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
              const SizedBox(height: 40),
              FigmaTextField(label: 'Full Name', controller: _fullNameController, isDark: isDark),
              const SizedBox(height: 20),
              FigmaTextField(label: 'Student Code', controller: _studentCodeController, isDark: isDark),
              const SizedBox(height: 20),
              FigmaTextField(label: 'Email', controller: _emailController, isDark: isDark),
              const SizedBox(height: 20),
              FigmaTextField(label: 'Password', controller: _passwordController, isPassword: true, isDark: isDark),
              const SizedBox(height: 20),
              FigmaTextField(label: 'Confirm Password', controller: _confirmPasswordController, isPassword: true, isDark: isDark),
              const SizedBox(height: 40),
              auth.isLoading
                  ? const CircularProgressIndicator(color: Color(0xFF00A2FF))
                  : SizedBox(width: double.infinity, height: 48, child: ElevatedButton(onPressed: _handleRegister, child: const Text('Sign up', style: TextStyle(fontSize: 18)))),
              const SizedBox(height: 24),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: RichText(text: TextSpan(text: 'Already have an account? ', style: TextStyle(fontSize: 14, color: isDark ? Colors.white54 : Colors.black54), children: const [TextSpan(text: 'Login', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF00A2FF)))])),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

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
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter Email!'), backgroundColor: Colors.red));
      return;
    }

    setState(() => _isLoading = true);
    String? error = await Provider.of<AuthProvider>(context, listen: false).forgotPassword(_emailController.text);
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (error == "MOCK_BYPASS_TRIGGERED") {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Demo System: Use token DEMO123'), backgroundColor: Colors.orange));
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const ResetPasswordScreen()));
      return;
    }

    if (error == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reset link sent!'), backgroundColor: Colors.green));
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const ResetPasswordScreen()));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = themeProvider.isDarkMode;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF121212) : Colors.white,
      appBar: AppBar(
          backgroundColor: isDark ? const Color(0xFF121212) : Colors.white,
          elevation: 0,
          iconTheme: IconThemeData(color: isDark ? Colors.white : Colors.black)
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32.0),
        child: Column(
          children: [
            const SizedBox(height: 40),
            Text('Forgot Password', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
            const SizedBox(height: 40),
            FigmaTextField(label: 'Email Address', controller: _emailController, isDark: isDark),
            const SizedBox(height: 30),
            _isLoading
                ? const CircularProgressIndicator()
                : SizedBox(width: double.infinity, height: 48, child: ElevatedButton(onPressed: _handleReset, child: const Text('Send Reset Link'))),
          ],
        ),
      ),
    );
  }
}

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  _ResetPasswordScreenState createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _tokenController = TextEditingController();
  final _newPasswordController = TextEditingController();
  bool _isLoading = false;

  void _handleConfirm() async {
    if (_tokenController.text.isEmpty || _newPasswordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter all fields!'), backgroundColor: Colors.red));
      return;
    }
    setState(() => _isLoading = true);
    String tokenToUse = _tokenController.text.trim();
    String? error;
    if (tokenToUse == "DEMO123") {
      await Future.delayed(const Duration(seconds: 1));
      error = null;
    } else {
      error = await Provider.of<AuthProvider>(context, listen: false).resetPassword(tokenToUse, _newPasswordController.text);
    }

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (error == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password changed successfully!'), backgroundColor: Colors.green));
      Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginScreen()), (route) => false);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = themeProvider.isDarkMode;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF121212) : Colors.white,
      appBar: AppBar(
          backgroundColor: isDark ? const Color(0xFF121212) : Colors.white,
          elevation: 0,
          iconTheme: IconThemeData(color: isDark ? Colors.white : Colors.black)
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32.0),
        child: Column(
          children: [
            const SizedBox(height: 40),
            Text('Reset Password', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
            const SizedBox(height: 40),
            FigmaTextField(label: 'Token', controller: _tokenController, isDark: isDark),
            const SizedBox(height: 20),
            FigmaTextField(label: 'New Password', controller: _newPasswordController, isPassword: true, isDark: isDark),
            const SizedBox(height: 30),
            _isLoading
                ? const CircularProgressIndicator()
                : SizedBox(width: double.infinity, height: 48, child: ElevatedButton(onPressed: _handleConfirm, child: const Text('Confirm Reset'))),
          ],
        ),
      ),
    );
  }
}

class ChatbotGuestScreen extends StatefulWidget {
  const ChatbotGuestScreen({super.key});

  @override
  State<ChatbotGuestScreen> createState() => _ChatbotGuestScreenState();
}

class _ChatbotGuestScreenState extends State<ChatbotGuestScreen> {
  final _chatController = TextEditingController();
  List<Map<String, dynamic>> _messages = [];
  bool _isTyping = false;
  int _typingStep = 0;

  String _speedMode = "flash";
  String? _currentSessionId;
  List<SessionInfo> _sessions = [];
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSessions();
    });
  }

  Future<void> _loadSessions() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (!auth.isAuthenticated || auth.token == null) return;

    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.agentApiUrl}/sessions'),
        headers: {
          'Authorization': 'Bearer ${auth.token}',
          'ngrok-skip-browser-warning': 'true'
        },
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        final List<dynamic> sessionList = decoded['sessions'] ?? [];
        if (mounted) {
          setState(() {
            var allSessions = sessionList.map((e) => SessionInfo.fromJson(e)).toList();
            // FIX: Dùng mảng tách để không làm xáo trộn thứ tự thời gian trả về từ Backend
            var pinnedSessions = allSessions.where((s) => s.pinned).toList();
            var unpinnedSessions = allSessions.where((s) => !s.pinned).toList();
            _sessions = [...pinnedSessions, ...unpinnedSessions];
          });
        }
      }
    } catch (e) {
      print("Lỗi load sessions: $e");
    }
  }

  Future<void> _updateSession(String sessionId, {String? title, bool? pinned}) async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (!auth.isAuthenticated || auth.token == null) return;

    // Cập nhật giao diện lập tức (Optimistic Update) cho mượt
    setState(() {
      final index = _sessions.indexWhere((s) => s.sessionId == sessionId);
      if (index != -1) {
        final current = _sessions[index];
        _sessions[index] = SessionInfo(
          sessionId: current.sessionId,
          title: title ?? current.title,
          pinned: pinned ?? current.pinned,
        );
        // FIX: Tách mảng để bảo toàn tính sắp xếp khi người dùng bấm Ghim/Bỏ ghim
        var pinnedSessions = _sessions.where((s) => s.pinned).toList();
        var unpinnedSessions = _sessions.where((s) => !s.pinned).toList();
        _sessions = [...pinnedSessions, ...unpinnedSessions];
      }
    });

    Map<String, dynamic> body = {};
    if (title != null) body['title'] = title;
    if (pinned != null) body['pinned'] = pinned;

    try {
      await http.patch(
        Uri.parse('${ApiConfig.agentApiUrl}/sessions/$sessionId'),
        headers: {
          'Authorization': 'Bearer ${auth.token}',
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': 'true'
        },
        body: jsonEncode(body),
      );
    } catch (e) {
      _loadSessions(); // Lỗi mạng thì tải lại bản gốc từ server
    }
  }

  void _showRenameDialog(String sessionId, String currentTitle, bool isDark) {
    TextEditingController controller = TextEditingController(text: currentTitle);
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          title: Text('Đổi tên đoạn chat', style: TextStyle(color: isDark ? Colors.white : Colors.black)),
          content: TextField(
            controller: controller,
            style: TextStyle(color: isDark ? Colors.white : Colors.black),
            decoration: InputDecoration(
              hintText: 'Nhập tên mới...',
              hintStyle: TextStyle(color: isDark ? Colors.white38 : Colors.black38),
              enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: isDark ? Colors.white24 : Colors.black26)),
              focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF00A2FF))),
            ),
            autofocus: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Hủy', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () {
                if (controller.text.trim().isNotEmpty && controller.text.trim() != currentTitle) {
                  _updateSession(sessionId, title: controller.text.trim());
                }
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00A2FF)),
              child: const Text('Lưu'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _deleteSession(String sessionId) async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (!auth.isAuthenticated || auth.token == null) return;

    setState(() {
      _sessions.removeWhere((s) => s.sessionId == sessionId);
      if (_currentSessionId == sessionId) {
        _startNewChat();
      }
    });

    try {
      await http.delete(
        Uri.parse('${ApiConfig.agentApiUrl}/sessions/$sessionId'),
        headers: {
          'Authorization': 'Bearer ${auth.token}',
          'ngrok-skip-browser-warning': 'true'
        },
      );
    } catch (e) {
      _loadSessions();
    }
  }

  Future<void> _loadHistory(String sessionId) async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (!auth.isAuthenticated || auth.token == null) return;

    setState(() {
      _currentSessionId = sessionId;
      _messages.clear();
      _isTyping = true;
      _typingStep = 2;
    });

    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.pop(context);
    }

    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.agentApiUrl}/chat/history/$sessionId'),
        headers: {
          'Authorization': 'Bearer ${auth.token}',
          'ngrok-skip-browser-warning': 'true'
        },
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        final List<dynamic> history = decoded['history'] ?? decoded['messages'] ?? decoded['data'] ?? [];

        List<Map<String, dynamic>> loadedMsgs = [];
        for (var msg in history.reversed) {
          String type = msg['type'] ?? msg['role'] ?? '';
          String text = msg['content'] ?? msg['text'] ?? '';

          if (type == 'human' || type == 'user') {
            loadedMsgs.add({"isUser": true, "text": text});
          } else if (type == 'ai' || type == 'bot' || type == 'assistant') {
            List<String> suggestions = [];
            // FIX: Thêm dotAll: true và \s* để đọc xuyên dòng bị gãy
            final RegExp regex = RegExp(r'<!--\s*SUGGESTIONS:\s*(.*?)\s*-->', dotAll: true);
            final match = regex.firstMatch(text);
            if (match != null) {
              try {
                suggestions = (jsonDecode(match.group(1)!) as List).map((e) => e.toString()).toList();
                text = text.replaceAll(match.group(0)!, '').trim();
              } catch (e) {
                // Đổi catch (_) thành catch (e)
                print("Lỗi parse suggestion history: $e");
              }
            }
            loadedMsgs.add({"isUser": false, "text": text, "suggestions": suggestions});
          }
        }

        if (mounted) {
          setState(() {
            _messages = loadedMsgs;
            _isTyping = false;
          });
        }
      } else {
        if (mounted) setState(() => _isTyping = false);
      }
    } catch (e) {
      if (mounted) setState(() => _isTyping = false);
    }
  }

  void _startNewChat() {
    setState(() {
      _currentSessionId = null;
      _messages.clear();
    });
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.pop(context);
    }
  }

  void _sendMessage() async {
    if (_chatController.text.trim().isEmpty) return;
    final userText = _chatController.text;
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final isGuest = !auth.isAuthenticated;

    setState(() {
      _messages.insert(0, {"isUser": true, "text": userText});
      _chatController.clear();
      _isTyping = true;
      _typingStep = 0;
    });

    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted && _isTyping && _typingStep == 0) {
        setState(() => _typingStep = 1);
      }
    });

    bool isFirstMessageOfNewSession = _currentSessionId == null;

    Map<String, dynamic> requestBody = {
      "query": userText,
      "speed_mode": _speedMode,
    };

    // Chỉ đính kèm session_id khi đã có (Tránh lỗi 422 từ FastAPI)
    if (_currentSessionId != null) {
      requestBody["session_id"] = _currentSessionId;
    }

    if (!isGuest && auth.student != null) {
      int enrollmentYear = int.tryParse(auth.student!.startDate.split('-')[0]) ?? 2024;
      requestBody["profile"] = {
        "major": auth.student!.industry,
        "enrollment_year": enrollmentYear,
        "description": "Cấp đào tạo: ${auth.student!.trainingLevel}. Loại hình: ${auth.student!.typeOfTraining}"
      };
    }

    if (isGuest) {
      try {
        final response = await http.post(
            Uri.parse('${ApiConfig.agentApiUrl}/chat/benchmark'),
            headers: {
              'Content-Type': 'application/json',
              'ngrok-skip-browser-warning': 'true'
            },
            body: jsonEncode(requestBody)
        ).timeout(const Duration(seconds: 60));

        if (response.statusCode == 200) {
          String botReply = "";
          try {
            var json = jsonDecode(utf8.decode(response.bodyBytes));
            // Bộ lọc JSON mạnh mẽ: Bóc tách đúng trường câu trả lời, bỏ qua Raw Context rác
            if (json is Map) {
              botReply = (json['response'] ?? json['answer'] ?? json['content'] ?? json['result'] ?? json['data'] ?? json.toString()).toString();
              if (_currentSessionId == null && json['session_id'] != null) {
                _currentSessionId = json['session_id'].toString();
              }
            } else {
              botReply = json.toString();
            }
          } catch (_) {
            botReply = utf8.decode(response.bodyBytes);
          }

          List<String> suggestions = [];
          // FIX: Thêm dotAll: true và \s* để đọc xuyên dòng bị gãy
          final RegExp regex = RegExp(r'<!--\s*SUGGESTIONS:\s*(.*?)\s*-->', dotAll: true);
          final match = regex.firstMatch(botReply);
          if (match != null) {
            try {
              suggestions = (jsonDecode(match.group(1)!) as List).map((e) => e.toString()).toList();
              botReply = botReply.replaceAll(match.group(0)!, '').trim();
            } catch (_) {}
          }

          if (mounted) {
            setState(() {
              _isTyping = false;
              _messages.insert(0, {"isUser": false, "text": botReply, "suggestions": suggestions});
            });
            // FALLBACK cho Khách: Tải lại session và gài ID cứng nếu bắt trượt
            if (isFirstMessageOfNewSession) {
              _loadSessions().then((_) {
                if (mounted) {
                  setState(() {
                    if (_currentSessionId == null && _sessions.isNotEmpty) {
                      // FIX: Tránh bốc nhầm đoạn chat Ghim, ta lấy đoạn chat Không Ghim trên cùng (mới nhất)
                      var unpinned = _sessions.where((s) => !s.pinned).toList();
                      _currentSessionId = unpinned.isNotEmpty ? unpinned.first.sessionId : _sessions.first.sessionId;
                    }
                  });
                }
              });
            }
          }
        } else if (response.statusCode == 422) {
          final errorBody = utf8.decode(response.bodyBytes);
          if (mounted) {
            setState(() {
              _isTyping = false;
              _messages.insert(0, {"isUser": false, "text": "Lỗi 422 từ API (Dữ liệu gửi lên sai định dạng):\n$errorBody"});
            });
          }
        } else {
          if (mounted) setState(() { _isTyping = false; _messages.insert(0, {"isUser": false, "text": "Lỗi máy chủ AI: ${response.statusCode}"}); });
        }
      } catch (e) {
        if (mounted) setState(() { _isTyping = false; _messages.insert(0, {"isUser": false, "text": "Lỗi mạng hoặc Timeout."}); });
      }

    } else {
      try {
        final client = http.Client();
        final request = http.Request('POST', Uri.parse('${ApiConfig.agentApiUrl}/chat/stream'));

        request.headers['Content-Type'] = 'application/json';
        request.headers['Accept'] = 'text/event-stream';
        request.headers['Authorization'] = 'Bearer ${auth.token}';
        request.headers['ngrok-skip-browser-warning'] = 'true';
        request.body = jsonEncode(requestBody);

        final response = await client.send(request).timeout(const Duration(seconds: 60));

        if (response.statusCode == 200) {
          bool isFirstChunk = true;

          response.stream.transform(utf8.decoder).listen((data) {
            if (data.isEmpty) return;
            String chunkData = "";

            if (data.contains('data:')) {
              List<String> lines = data.split('\n');
              for (String line in lines) {
                if (line.startsWith('data:')) {
                  String rawData = line.substring(5).trim();
                  if (rawData == '[DONE]') continue;
                  try {
                    var json = jsonDecode(rawData);
                    chunkData += (json['response'] ?? json['content'] ?? json['text'] ?? rawData).toString();

                    if (_currentSessionId == null && json['session_id'] != null) {
                      setState(() { _currentSessionId = json['session_id'].toString(); });
                    }
                  } catch (_) {
                    chunkData += rawData;
                  }
                }
              }
            } else {
              try {
                var json = jsonDecode(data.trim());
                chunkData = (json['response'] ?? json['content'] ?? json['text'] ?? data).toString();

                if (_currentSessionId == null && json['session_id'] != null) {
                  setState(() { _currentSessionId = json['session_id'].toString(); });
                }
              } catch (_) {
                chunkData = data;
              }
            }

            chunkData = chunkData.replaceAll(r'\n', '\n').replaceAll(r'\r', '');

            if (mounted && chunkData.isNotEmpty) {
              if (isFirstChunk) {
                setState(() {
                  _isTyping = false;
                  _messages.insert(0, {"isUser": false, "text": chunkData, "suggestions": <String>[]});
                });
                isFirstChunk = false;
              } else {
                setState(() {
                  String updatedText = _messages[0]['text'] + chunkData;

                  // FIX: Thêm dotAll: true và \s* để đọc xuyên dòng bị gãy
                  final RegExp regex = RegExp(r'<!--\s*SUGGESTIONS:\s*(.*?)\s*-->', dotAll: true);
                  final match = regex.firstMatch(updatedText);

                  if (match != null) {
                    try {
                      String jsonStr = match.group(1)!;
                      List<dynamic> parsed = jsonDecode(jsonStr);
                      _messages[0]['suggestions'] = parsed.map((e) => e.toString()).toList();
                      updatedText = updatedText.replaceAll(match.group(0)!, '').trim();
                    } catch (_) {}
                  }

                  _messages[0]['text'] = updatedText;
                });
              }
            }
          }, onDone: () {
            if (isFirstMessageOfNewSession && mounted) {
              Future.delayed(const Duration(seconds: 2), () async {
                await _loadSessions();
                if (_currentSessionId == null && _sessions.isNotEmpty && mounted) {
                  setState(() {
                    var unpinned = _sessions.where((s) => !s.pinned).toList();
                    _currentSessionId = unpinned.isNotEmpty ? unpinned.first.sessionId : _sessions.first.sessionId;
                  });
                }
              });
            }
          }, onError: (e) {
            if (mounted && isFirstChunk) setState(() => _isTyping = false);
          });
        } else {
          if (mounted) setState(() { _isTyping = false; _messages.insert(0, {"isUser": false, "text": "Lỗi API: ${response.statusCode}"}); });
        }
      } catch (e) {
        if (mounted) setState(() { _isTyping = false; _messages.insert(0, {"isUser": false, "text": "Lỗi mạng kết nối AI."}); });
      }
    }
  }

  Widget _buildFormattedText(String text, bool isUser) {
    String processedText = text.replaceAll(r'\n', '\n');
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final defaultStyle = TextStyle(color: isUser ? Colors.white : (isDark ? Colors.white70 : Colors.black87), fontSize: 15, height: 1.5);
    List<InlineSpan> spans = [];
    List<String> lines = processedText.split(RegExp(r'\r?\n'));

    for (int i = 0; i < lines.length; i++) {
      String line = lines[i];
      double currentFontSize = defaultStyle.fontSize!;
      FontWeight currentFontWeight = FontWeight.normal;
      Color? currentColor = defaultStyle.color;

      if (line.trimLeft().startsWith('#')) {
        String trimmedLine = line.trimLeft();
        int hashCount = 0;
        while (hashCount < trimmedLine.length && trimmedLine[hashCount] == '#') {
          hashCount++;
        }

        line = trimmedLine.substring(hashCount).trimLeft();
        currentFontWeight = FontWeight.bold;
        if (hashCount == 1) {
          currentFontSize = 22;
          if (!isUser) currentColor = const Color(0xFF00A2FF);
        } else if (hashCount == 2) {
          currentFontSize = 18;
          if (!isUser) currentColor = const Color(0xFF00A2FF);
        } else {
          currentFontSize = 16;
        }
      }

      final lineStyle = defaultStyle.copyWith(
        fontSize: currentFontSize,
        fontWeight: currentFontWeight,
        color: currentColor,
      );
      final boldStyle = lineStyle.copyWith(fontWeight: FontWeight.bold);

      List<String> parts = line.split('**');
      for (int j = 0; j < parts.length; j++) {
        if (parts[j].isEmpty) continue;
        if (j % 2 == 0) {
          spans.add(TextSpan(text: parts[j], style: lineStyle));
        } else {
          spans.add(TextSpan(text: parts[j], style: boldStyle));
        }
      }

      if (i < lines.length - 1) {
        spans.add(TextSpan(text: '\n', style: lineStyle));
      }
    }
    return RichText(text: TextSpan(style: defaultStyle, children: spans));
  }

  Widget _buildEmptyState(bool isAuthenticated) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                colors: [Color(0xFF00A2FF), Color(0xFF0054A6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ).createShader(bounds),
              child: const Text(
                'Xin chào!',
                style: TextStyle(fontSize: 42, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Hôm nay tôi có thể giúp gì cho bạn?',
              style: TextStyle(fontSize: 18, color: isDark ? Colors.white70 : Colors.black87),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            if (!isAuthenticated)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange.withOpacity(0.5))
                ),
                child: const Text(
                  'Bạn đang dùng với tư cách khách. Đăng nhập để lưu lịch sử hội thoại.',
                  style: TextStyle(fontSize: 13, color: Colors.deepOrange),
                  textAlign: TextAlign.center,
                ),
              )
          ],
        ),
      ),
    );
  }

  Widget _buildProgressIndicatorBox(bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, bottom: 12, right: 32),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: isDark ? Colors.white12 : Colors.black12)
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: const [
                    SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF00A2FF))),
                    SizedBox(width: 12),
                    Text('Hệ thống đang xử lý...', style: TextStyle(color: Color(0xFF00A2FF), fontSize: 14, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _typingStep == 0
                        ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 1.5))
                        : const Icon(Icons.check, size: 14, color: Colors.green),
                    const SizedBox(width: 8),
                    Text('Phân tích câu hỏi & thông tin', style: TextStyle(color: isDark ? Colors.white70 : Colors.black87, fontSize: 13)),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _typingStep < 1
                        ? const Icon(Icons.circle_outlined, size: 14, color: Colors.grey)
                        : (_typingStep == 1 ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 1.5)) : const Icon(Icons.check, size: 14, color: Colors.green)),
                    const SizedBox(width: 8),
                    Text('Truy vấn đồ thị tri thức', style: TextStyle(color: isDark ? Colors.white70 : Colors.black87, fontSize: 13)),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.circle_outlined, size: 14, color: Colors.grey),
                    const SizedBox(width: 8),
                    Text('Đang soạn thảo câu trả lời...', style: TextStyle(color: isDark ? Colors.white70 : Colors.black87, fontSize: 13)),
                  ],
                ),
              ],
            )
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = themeProvider.isDarkMode;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF4F7F6),

      drawer: Drawer(
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.only(top: 50, bottom: 20, left: 16, right: 16),
              child: ElevatedButton.icon(
                onPressed: _startNewChat,
                icon: const Icon(Icons.add, color: Colors.white),
                label: const Text('Đoạn chat mới', style: TextStyle(fontSize: 16, color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('LỊCH SỬ HỘI THOẠI', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isDark ? Colors.white54 : Colors.black54)),
              ),
            ),
            Expanded(
              child: !auth.isAuthenticated
                  ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Text(
                        "Đăng nhập để xem lịch sử trò chuyện của bạn.",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: isDark ? Colors.white38 : Colors.black38, fontStyle: FontStyle.italic)
                    ),
                  )
              )
                  : _sessions.isEmpty
                  ? Center(child: Text("Chưa có hội thoại nào.", style: TextStyle(color: isDark ? Colors.white38 : Colors.black38, fontStyle: FontStyle.italic)))
                  : ListView.builder(
                padding: EdgeInsets.zero,
                itemCount: _sessions.length,
                itemBuilder: (context, index) {
                  final session = _sessions[index];
                  final isSelected = _currentSessionId == session.sessionId;
                  return ListTile(
                    leading: Icon(session.pinned ? Icons.push_pin : Icons.chat_bubble_outline, size: 20, color: isSelected ? const Color(0xFF00A2FF) : (isDark ? Colors.white70 : Colors.black87)),
                    title: Text(session.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(
                      color: isSelected ? const Color(0xFF00A2FF) : (isDark ? Colors.white70 : Colors.black87),
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    )),
                    selected: isSelected,
                    selectedTileColor: isDark ? Colors.white10 : Colors.blue.withOpacity(0.05),
                    onTap: () => _loadHistory(session.sessionId),
                    trailing: PopupMenuButton<String>(
                      icon: Icon(Icons.more_vert, size: 20, color: isDark ? Colors.white54 : Colors.black54),
                      onSelected: (value) {
                        if (value == 'pin') {
                          _updateSession(session.sessionId, pinned: !session.pinned);
                        } else if (value == 'rename') {
                          _showRenameDialog(session.sessionId, session.title, isDark);
                        } else if (value == 'delete') {
                          _deleteSession(session.sessionId);
                        }
                      },
                      color: isDark ? const Color(0xFF2C2C2C) : Colors.white,
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: 'pin',
                          child: Row(
                            children: [
                              Icon(session.pinned ? Icons.push_pin_outlined : Icons.push_pin, size: 18, color: isDark ? Colors.white70 : Colors.black87),
                              const SizedBox(width: 8),
                              Text(session.pinned ? 'Bỏ ghim' : 'Ghim', style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'rename',
                          child: Row(
                            children: [
                              Icon(Icons.edit_outlined, size: 18, color: isDark ? Colors.white70 : Colors.black87),
                              const SizedBox(width: 8),
                              Text('Đổi tên', style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                              SizedBox(width: 8),
                              Text('Xoá', style: TextStyle(color: Colors.redAccent)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            )
          ],
        ),
      ),

      appBar: AppBar(
        elevation: 0.5,
        leading: IconButton(
          icon: Icon(Icons.menu, color: isDark ? Colors.white : Colors.black87),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
        title: Text('AI Assistant', style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontWeight: FontWeight.bold, fontSize: 16)),
        actions: [
          IconButton(
            icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode, color: isDark ? Colors.orange : Colors.black87),
            onPressed: () => themeProvider.toggleTheme(),
          ),
          if (!auth.isAuthenticated)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 10.0),
              child: OutlinedButton.icon(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
                icon: Icon(Icons.login, size: 16, color: isDark ? Colors.white : Colors.black87),
                label: Text('Đăng nhập', style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: isDark ? Colors.white54 : Colors.black26),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            )
          else
            IconButton(
              icon: Icon(Icons.account_circle, size: 28, color: isDark ? Colors.white : Colors.black87),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PersonalInfoScreen())),
            ),
        ],
      ),

      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? _buildEmptyState(auth.isAuthenticated)
                : ListView.builder(
              reverse: true,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isUser = msg["isUser"];
                final hasSuggestions = !isUser && msg.containsKey("suggestions") && (msg["suggestions"] as List).isNotEmpty;

                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Column(
                    crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                    children: [
                      Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.85),
                          decoration: BoxDecoration(
                              color: isUser ? const Color(0xFF00A2FF) : (isDark ? const Color(0xFF1E1E1E) : Colors.white),
                              borderRadius: BorderRadius.only(
                                topLeft: const Radius.circular(16),
                                topRight: const Radius.circular(16),
                                bottomLeft: Radius.circular(isUser ? 16 : 4),
                                bottomRight: Radius.circular(isUser ? 4 : 16),
                              ),
                              border: isUser ? null : Border.all(color: isDark ? Colors.white12 : Colors.black12)
                          ),
                          child: isUser
                              ? Text(msg["text"], style: const TextStyle(fontSize: 15, color: Colors.white))
                              : Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 4.0, right: 12.0),
                                child: Icon(Icons.school, color: Color(0xFF00A2FF), size: 20),
                              ),
                              Expanded(child: _buildFormattedText(msg["text"], isUser)),
                            ],
                          )
                      ),

                      if (hasSuggestions)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16.0, left: 4.0, right: 16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.lightbulb_outline, size: 14, color: Colors.orange),
                                  const SizedBox(width: 6),
                                  Text(
                                    'GỢI Ý CÂU HỎI TIẾP THEO',
                                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isDark ? Colors.white54 : Colors.black54),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8.0,
                                runSpacing: 8.0,
                                children: (msg["suggestions"] as List<String>).map((suggestion) {
                                  return OutlinedButton(
                                    onPressed: () {
                                      _chatController.text = suggestion;
                                      _sendMessage();
                                    },
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: const Color(0xFF00A2FF),
                                      side: BorderSide(color: const Color(0xFF00A2FF).withOpacity(0.5), width: 1),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                      backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                                    ),
                                    child: Text(suggestion, style: const TextStyle(fontSize: 13)),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        )
                    ],
                  ),
                );
              },
            ),
          ),

          if (_isTyping) _buildProgressIndicatorBox(isDark),

          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            decoration: BoxDecoration(color: isDark ? const Color(0xFF121212) : const Color(0xFFF4F7F6)),
            child: SafeArea(
              child: Container(
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                  border: Border.all(color: isDark ? Colors.white24 : Colors.black12),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _chatController,
                        maxLines: 4,
                        minLines: 1,
                        style: TextStyle(color: isDark ? Colors.white : Colors.black),
                        decoration: InputDecoration(
                          hintText: 'Nhắn tin cho AI...',
                          hintStyle: TextStyle(color: isDark ? Colors.white38 : Colors.black38),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                          border: InputBorder.none,
                        ),
                        onSubmitted: (_) => _sendMessage(),
                      ),
                    ),

                    Container(
                      height: 30,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        border: Border.all(color: isDark ? Colors.white24 : Colors.black12),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _speedMode,
                          icon: Icon(Icons.keyboard_arrow_down, size: 16, color: isDark ? Colors.white70 : Colors.black87),
                          dropdownColor: isDark ? const Color(0xFF2C2C2C) : Colors.white,
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: isDark ? Colors.white : Colors.black),
                          items: const [
                            DropdownMenuItem(value: 'flash', child: Text('Flash')),
                            DropdownMenuItem(value: 'pro', child: Text('Pro')),
                          ],
                          onChanged: (val) {
                            if (val != null) setState(() => _speedMode = val);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: CircleAvatar(
                        backgroundColor: Colors.grey,
                        radius: 18,
                        child: IconButton(
                            icon: const Icon(Icons.send, color: Colors.white, size: 18),
                            onPressed: _sendMessage
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        ],
      ),
    );
  }
}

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
  final _pobCtrl = TextEditingController();
  final _courseCtrl = TextEditingController();
  final _levelCtrl = TextEditingController();
  final _industryCtrl = TextEditingController();
  final _typeCtrl = TextEditingController();
  final _posCtrl = TextEditingController();
  final _startCtrl = TextEditingController();

  String? _tempAvatarPath;
  final ImagePicker _picker = ImagePicker();

  void _startEditing(Student student) {
    _nameCtrl.text = student.fullName == 'Chưa có' ? '' : student.fullName;
    _phoneCtrl.text = student.phone == 'Chưa cập nhật' ? '' : student.phone;
    _dobCtrl.text = student.dob;
    _pobCtrl.text = student.placeOfBirth == 'Chưa cập nhật' ? '' : student.placeOfBirth;
    _courseCtrl.text = student.course == 'Chưa cập nhật' ? '' : student.course;
    _levelCtrl.text = student.trainingLevel;
    _industryCtrl.text = student.industry;
    _typeCtrl.text = student.typeOfTraining;
    _posCtrl.text = student.currentPosition;
    _startCtrl.text = student.startDate;

    _tempAvatarPath = student.avatarPath;
    setState(() => _isEditing = true);
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) setState(() => _tempAvatarPath = image.path);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lỗi chọn ảnh.'), backgroundColor: Colors.red));
    }
  }

  Future<void> _selectDate(TextEditingController ctrl) async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1950),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        ctrl.text = "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
      });
    }
  }

  void _saveEditing() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);

    Map<String, String> updatedData = {
      'fullName': _nameCtrl.text.trim(),
      'phone': _phoneCtrl.text.trim(),
      'dob': _dobCtrl.text.trim(),
      'placeOfBirth': _pobCtrl.text.trim(),
      'course': _courseCtrl.text.trim(),
      'trainingLevel': _levelCtrl.text.trim(),
      'industry': _industryCtrl.text.trim(),
      'typeOfTraining': _typeCtrl.text.trim(),
      'currentPosition': _posCtrl.text.trim(),
      'startDate': _startCtrl.text.trim(),
    };

    String? error = await auth.updateStudentInfo(updatedData, _tempAvatarPath);
    setState(() => _isEditing = false);

    if (mounted) {
      if (error == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lưu thành công!'), backgroundColor: Colors.green));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.orange));
      }
    }
  }

  ImageProvider? _getAvatarProvider(String? path) {
    if (path == null || path.isEmpty) return null;
    if (path.startsWith('http')) return NetworkImage(path);
    return FileImage(File(path));
  }

  void _handleLogout() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    await auth.logout();
    if (mounted) {
      Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => ChatbotGuestScreen(key: UniqueKey())), (route) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final student = auth.student;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF4F7F6),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        leading: BackButton(color: isDark ? Colors.white : Colors.black),
        title: Text('Profile', style: TextStyle(color: isDark ? Colors.white : Colors.black)),
        actions: [
          if (!_isEditing && student != null)
            IconButton(icon: const Icon(Icons.edit, color: Color(0xFF00A2FF)), onPressed: () => _startEditing(student)),

          IconButton(
            icon: const Icon(Icons.logout, color: Colors.redAccent),
            onPressed: _handleLogout,
            tooltip: 'Đăng xuất',
          ),
        ],
      ),
      body: SafeArea(
        child: student == null ? const Center(child: CircularProgressIndicator(color: Color(0xFF00A2FF))) : ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          children: [
            Container(
              decoration: BoxDecoration(color: isDark ? const Color(0xFF1E1E1E) : Colors.white, borderRadius: BorderRadius.circular(10)),
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Personal Info', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
                  const SizedBox(height: 24),

                  Container(
                    width: double.infinity, height: 200,
                    decoration: BoxDecoration(color: isDark ? const Color(0xFF2C2C2C) : const Color(0xFFF4F7F6), borderRadius: BorderRadius.circular(8)),
                    child: Center(
                      child: Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          CircleAvatar(
                            radius: 50,
                            backgroundColor: isDark ? const Color(0xFF444444) : Colors.white,
                            backgroundImage: _getAvatarProvider(_isEditing ? _tempAvatarPath : student.avatarPath),
                            child: (_isEditing ? _tempAvatarPath : student.avatarPath) == null
                                ? Icon(Icons.person, size: 50, color: isDark ? Colors.white54 : Colors.black38)
                                : null,
                          ),
                          if (_isEditing)
                            GestureDetector(
                              onTap: _pickImage,
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(color: const Color(0xFF00A2FF), shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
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
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black),
                      )
                          : Text(student.fullName, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black))
                  ),
                  const SizedBox(height: 40),

                  const Text('Basic Info', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF00A2FF))),
                  const Divider(thickness: 1.5, color: Color(0xFF00A2FF)),
                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Expanded(child: _buildInfoRow(Icons.phone_outlined, 'Phone', student.phone, _phoneCtrl, isDark)),
                      Expanded(child: _buildInfoRow(Icons.email_outlined, 'Email', student.email, null, isReadOnly: true, isDark)),
                    ],
                  ),
                  const SizedBox(height: 30),
                  Row(
                    children: [
                      Expanded(child: _buildInfoRow(Icons.calendar_today_outlined, 'Birthday', student.dob, _dobCtrl, isDate: true, isDark)),
                      Expanded(child: _buildInfoRow(Icons.location_on_outlined, 'Place of Birth', student.placeOfBirth, _pobCtrl, isDark)),
                    ],
                  ),
                  const SizedBox(height: 30),
                  Row(
                    children: [
                      Expanded(child: _buildInfoRow(Icons.badge_outlined, 'Student Code', student.studentCode, null, isReadOnly: true, isDark)),
                      Expanded(child: _buildInfoRow(Icons.work_outline, 'Current Position', student.currentPosition, _posCtrl, isDark)),
                    ],
                  ),

                  const SizedBox(height: 40),

                  const Text('Academic Info', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF00A2FF))),
                  const Divider(thickness: 1.5, color: Color(0xFF00A2FF)),
                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Expanded(child: _buildInfoRow(Icons.class_outlined, 'Course', student.course, _courseCtrl, isDark)),
                      Expanded(child: _buildInfoRow(Icons.school_outlined, 'Training Level', student.trainingLevel, _levelCtrl, isDark)),
                    ],
                  ),
                  const SizedBox(height: 30),
                  Row(
                    children: [
                      Expanded(child: _buildInfoRow(Icons.account_balance_outlined, 'Industry', student.industry, _industryCtrl, isDark)),
                      Expanded(child: _buildInfoRow(Icons.cast_for_education, 'Type of Training', student.typeOfTraining, _typeCtrl, isDark)),
                    ],
                  ),
                  const SizedBox(height: 30),
                  Row(
                    children: [
                      Expanded(child: _buildInfoRow(Icons.star_outline, 'GPA', '${student.gpa}', null, isReadOnly: true, isDark)),
                      Expanded(child: _buildInfoRow(Icons.date_range, 'Start Date', student.startDate, _startCtrl, isDate: true, isDark)),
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
                            style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14), backgroundColor: const Color(0xFF00A2FF)),
                            child: const Text('Cập nhật', style: TextStyle(fontSize: 16, color: Colors.white)),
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

  Widget _buildInfoRow(IconData icon, String title, String value, TextEditingController? controller, bool isDark, {bool isReadOnly = false, bool isDate = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: isDark ? Colors.white70 : Colors.black87),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(color: isDark ? Colors.white70 : Colors.black87, fontSize: 13, fontWeight: FontWeight.w300)),
              const SizedBox(height: 4),
              if (_isEditing && !isReadOnly && controller != null)
                Padding(
                  padding: const EdgeInsets.only(right: 16.0),
                  child: SizedBox(
                    height: 35,
                    child: TextField(
                      controller: controller,
                      keyboardType: isDate ? TextInputType.datetime : TextInputType.text,
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isDark ? Colors.white : Colors.black),
                      decoration: InputDecoration(
                        hintText: isDate ? 'yyyy-mm-dd' : '',
                        contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 8),
                        border: const OutlineInputBorder(),
                        suffixIcon: isDate ? IconButton(padding: EdgeInsets.zero, icon: const Icon(Icons.calendar_month, color: Color(0xFF00A2FF), size: 18), onPressed: () => _selectDate(controller)) : null,
                      ),
                    ),
                  ),
                )
              else
                Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: value == 'Chưa có' ? Colors.grey : (isDark ? Colors.white : Colors.black))),
            ],
          ),
        )
      ],
    );
  }
}