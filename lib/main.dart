import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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

class DashboardStats {
  final int totalCredits;
  final int completedCourses;
  final String academicStanding;

  DashboardStats({required this.totalCredits, required this.completedCourses, required this.academicStanding});

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    return DashboardStats(
      totalCredits: json['totalCreditsEarned'] ?? json['totalCredits'] ?? 0,
      completedCourses: json['creditsCompleted'] ?? json['completedCourses'] ?? 0,
      academicStanding: json['academicStanding'] ?? 'Chưa có',
    );
  }
}

class AiRecommendation {
  final int id;
  final String title;
  final String description;
  final String category;

  AiRecommendation({required this.id, required this.title, required this.description, required this.category});

  factory AiRecommendation.fromJson(Map<String, dynamic> json) {
    return AiRecommendation(
      id: json['id'] ?? 0,
      title: json['title'] ?? 'Gợi ý học tập',
      description: json['description'] ?? '',
      category: json['category'] ?? 'Học thuật',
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
      message: json['content'] ?? json['message'] ?? '',
      type: json['type'] ?? 'INFO',
      isRead: json['isRead'] ?? json['read'] ?? false,
      createdAt: json['createdAt'] ?? 'Vừa xong',
    );
  }
}

class ForumComment {
  final int id;
  final int authorId;
  final String authorName;
  final String content;
  final String timeAgo;
  final String? authorAvatarUrl;
  final List<ForumComment>? replies;

  ForumComment({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.content,
    required this.timeAgo,
    this.authorAvatarUrl,
    this.replies
  });

  factory ForumComment.fromJson(Map<String, dynamic> json) {
    List<ForumComment>? parsedReplies;
    if (json['replies'] != null) {
      parsedReplies = (json['replies'] as List).map((i) => ForumComment.fromJson(i)).toList();
    }
    return ForumComment(
      id: json['id'] ?? 0,
      authorId: json['authorId'] ?? 0,
      authorName: json['authorName'] ?? 'Ẩn danh',
      content: json['content'] ?? '',
      timeAgo: json['createdAt'] ?? 'Vừa xong',
      authorAvatarUrl: json['authorAvatarUrl'],
      replies: parsedReplies,
    );
  }
}

class ForumPost {
  final String id;
  final int authorId;
  final String authorName;
  final String? authorAvatar;
  final String title;
  final String snippet;
  final String content;
  final String? imageUrl;
  final String timeAgo;
  final List<String> tags;
  int upvotes;
  int comments;
  bool isLikedLocally;

  ForumPost({
    required this.id, required this.authorId, required this.authorName, this.authorAvatar,
    required this.title, required this.snippet, required this.content, this.imageUrl,
    required this.timeAgo, required this.tags, required this.upvotes, required this.comments,
    this.isLikedLocally = false,
  });

  factory ForumPost.fromJson(Map<String, dynamic> json) {
    String rawTags = json['tags']?.toString() ?? '';
    List<String> parsedTags = rawTags.isNotEmpty ? rawTags.split(',').map((e) => e.trim()).toList() : [];

    return ForumPost(
      id: json['id']?.toString() ?? '',
      authorId: json['authorId'] ?? 0,
      authorName: json['authorName'] ?? 'Ẩn danh',
      authorAvatar: json['authorAvatarUrl'],
      title: json['title'] ?? '',
      snippet: json['content'] != null && json['content'].toString().length > 60
          ? '${json['content'].toString().substring(0, 60)}...'
          : (json['content'] ?? ''),
      content: json['content'] ?? '',
      imageUrl: json['imageUrl'],
      timeAgo: json['createdAt'] ?? 'Vừa xong',
      tags: parsedTags,
      upvotes: json['likesCount'] ?? 0,
      comments: json['commentsCount'] ?? 0,
    );
  }
}

class ChatSession {
  String id;
  String title;
  List<Map<String, dynamic>> messages;
  DateTime updatedAt;

  ChatSession({required this.id, required this.title, required this.messages, required this.updatedAt});

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'messages': messages,
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory ChatSession.fromJson(Map<String, dynamic> json) {
    return ChatSession(
      id: json['id'],
      title: json['title'],
      messages: List<Map<String, dynamic>>.from(json['messages']),
      updatedAt: DateTime.parse(json['updatedAt']),
    );
  }
}

// ==========================================
// PROVIDER (BE JWT AUTH)
// ==========================================
class AuthProvider with ChangeNotifier {
  Student? _student;
  bool _isLoading = false;
  String? _accessToken;

  List<AppNotification> _notifications = [];

  Student? get student => _student;
  bool get isLoading => _isLoading;
  List<AppNotification> get notifications => _notifications;
  int get unreadNotifCount => _notifications.where((n) => !n.isRead).length;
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
          _fetchNotifications();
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

  Future<void> _fetchNotifications() async {
    if (_student == null || _accessToken == null) return;
    try {
      final response = await http.get(
          Uri.parse('${ApiConfig.baseUrl}/notifications/${_student!.id}'),
          headers: {'Authorization': 'Bearer $_accessToken'}
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes))['result'] ?? [];
        _notifications = data.map((json) => AppNotification.fromJson(json)).toList();
        notifyListeners();
      }
    } catch (e) {
      print("Lỗi kéo Notification: $e");
    }
  }

  void markNotificationAsRead(int notifId) async {
    final index = _notifications.indexWhere((n) => n.id == notifId);
    if (index != -1 && !_notifications[index].isRead) {
      _notifications[index].isRead = true;
      notifyListeners();

      if (_accessToken != null) {
        try {
          http.put(
              Uri.parse('${ApiConfig.baseUrl}/notifications/$notifId/read'),
              headers: {'Authorization': 'Bearer $_accessToken'}
          );
        } catch (_) {}
      }
    }
  }

  void markAllNotificationsAsRead() async {
    if (_student == null) return;

    bool hasChanges = false;
    for (var notif in _notifications) {
      if (!notif.isRead) {
        notif.isRead = true;
        hasChanges = true;
        if (_accessToken != null) {
          try {
            http.put(
                Uri.parse('${ApiConfig.baseUrl}/notifications/${notif.id}/read'),
                headers: {'Authorization': 'Bearer $_accessToken'}
            );
          } catch (_) {}
        }
      }
    }

    if (hasChanges) {
      notifyListeners();
    }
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

  Future<String?> login(String email, String password) async {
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

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('access_token', _accessToken!);
        await prefs.setString('refresh_token', result['refreshToken'] ?? '');
        await prefs.setInt('backend_id', backendId);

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
      return 'Lỗi kết nối máy chủ. Backend có thể đang ngủ, vui lòng thử lại sau 30s.';
    }
  }

  Future<String?> register(String fullName, String email, String password) async {
    _isLoading = true;
    notifyListeners();
    try {
      String autoCode = email.contains('@') ? email.split('@')[0] : "00000000";
      if (int.tryParse(autoCode) == null) {
        autoCode = DateTime.now().millisecondsSinceEpoch.toString().substring(5);
      }

      final response = await http.post(
          Uri.parse('${ApiConfig.baseUrl}/auth/register'),
          headers: {'Content-Type': 'application/json; charset=UTF-8'},
          body: jsonEncode({
            "email": email.trim(),
            "password": password.trim(),
            "fullName": fullName.trim(),
            "studentCode": autoCode
          })
      ).timeout(const Duration(seconds: 45));

      if (response.statusCode == 200 || response.statusCode == 201) {
        return await login(email, password);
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
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200 || response.statusCode == 201) {
        try {
          final data = jsonDecode(utf8.decode(response.bodyBytes));
          if (data['code'] != null && data['code'] != 200 && data['code'] != 201) {
            return data['message'] ?? 'Lỗi không xác định từ Backend.';
          }
        } catch (_) {}
        return null;
      } else {
        if (response.statusCode == 404) return "Email không tồn tại trong hệ thống.";
        try {
          final errorData = jsonDecode(utf8.decode(response.bodyBytes));
          return errorData['message'] ?? errorData['error'] ?? 'Không thể gửi email khôi phục.';
        } catch(_) {
          return 'Lỗi yêu cầu gửi mail (Mã ${response.statusCode})';
        }
      }
    } catch (e) {
      return 'Lỗi kết nối máy chủ.';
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
        try {
          final data = jsonDecode(utf8.decode(response.bodyBytes));
          if (data['code'] != null && data['code'] != 200 && data['code'] != 201) {
            return data['message'] ?? 'Đặt lại mật khẩu thất bại.';
          }
        } catch (_) {}
        return null;
      } else {
        if (response.statusCode == 401 || response.statusCode == 403) {
          return 'Mã xác nhận (Token) không chính xác hoặc đã hết hạn!';
        }
        try {
          final errorData = jsonDecode(utf8.decode(response.bodyBytes));
          return errorData['message'] ?? errorData['error'] ?? 'Đặt lại mật khẩu thất bại.';
        } catch(_) {
          return 'Lỗi Server (Mã ${response.statusCode})';
        }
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
    _notifications = [];

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('access_token');
    await prefs.remove('refresh_token');
    await prefs.remove('backend_id');

    notifyListeners();
  }
}

// ==========================================
// SCREENS
// ==========================================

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

    // Đã đăng nhập -> Màn hình chính có Bottom Navigation
    if (auth.isAuthenticated) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MainNavScreen()));
    } else {
      // Chưa đăng nhập -> Vào màn hình Chat (Guest)
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const ChatbotGuestScreen()));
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
      appBar: AppBar(
        backgroundColor: Colors.white, elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        leading: IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
      ),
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
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đăng ký và Đăng nhập thành công!'), backgroundColor: Colors.green));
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
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã gửi yêu cầu khôi phục mật khẩu! Vui lòng kiểm tra hộp thư.'), backgroundColor: Colors.green));
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const ResetPasswordScreen()));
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

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _tokenController = TextEditingController();
  final _newPasswordController = TextEditingController();
  bool _isLoading = false;

  void _handleConfirm() async {
    if (_tokenController.text.isEmpty || _newPasswordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vui lòng nhập Token và Mật khẩu mới!'), backgroundColor: Colors.red));
      return;
    }

    final pwd = _newPasswordController.text;
    if (pwd.length < 6 || !RegExp(r'(?=.*[a-zA-Z])(?=.*\d)').hasMatch(pwd)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Mật khẩu mới phải có ít nhất 6 ký tự, bao gồm cả chữ và số!'),
          backgroundColor: Colors.red));
      return;
    }

    setState(() => _isLoading = true);
    String? error = await Provider.of<AuthProvider>(context, listen: false).resetPassword(_tokenController.text, pwd);
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (error == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đổi mật khẩu thành công! Vui lòng đăng nhập lại.'), backgroundColor: Colors.green));
      Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginScreen()), (route) => false);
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
            const Text('Reset Password', textAlign: TextAlign.center, style: TextStyle(fontSize: 42, fontWeight: FontWeight.bold, color: Color(0xFF0054A6), letterSpacing: -0.02, height: 1.1)),
            const SizedBox(height: 20),
            const Text('Nhập mã Token bạn nhận được trong email và mật khẩu mới.', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
            const SizedBox(height: 30),
            figmaTextField('Mã xác nhận (Token)', _tokenController),
            const SizedBox(height: 20),
            figmaTextField('Mật khẩu mới', _newPasswordController, isPassword: true),
            const SizedBox(height: 40),
            _isLoading
                ? const CircularProgressIndicator(color: Color(0xFF0054A6))
                : SizedBox(width: double.infinity, height: 48, child: ElevatedButton(onPressed: _handleConfirm, child: const Text('Confirm Reset', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w400)))),
          ],
        ),
      ),
    );
  }
}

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
        Consumer<AuthProvider>(
            builder: (context, auth, child) {
              return Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                      icon: const Icon(Icons.notifications_none, size: 28, color: Colors.black87),
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationScreen()))
                  ),
                  if (auth.unreadNotifCount > 0)
                    Positioned(
                      right: 8,
                      top: 12,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                        constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                        child: Text(
                          '${auth.unreadNotifCount}',
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                ],
              );
            }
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

class MainNavScreen extends StatefulWidget {
  const MainNavScreen({super.key});

  @override
  _MainNavScreenState createState() => _MainNavScreenState();
}

class _MainNavScreenState extends State<MainNavScreen> {
  int _currentIndex = 0;
  final List<Widget> _pages = [
    const ChatbotScreen(),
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
            _buildNavItem(Icons.auto_awesome, 'AI Chat', 0),
            _buildNavItem(Icons.home, 'Home', 1),
            _buildNavItem(Icons.forum_outlined, 'Forum', 2),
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

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DashboardStats? _stats;
  List<AiRecommendation> _recommendations = [];
  bool _isLoading = true;
  String _errorMsg = "";

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchDashboardData());
  }

  void _fetchDashboardData() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final studentId = auth.student?.id ?? 0;
    final token = auth.token;

    if (studentId == 0 || token == null) {
      if (mounted) setState(() {
        _errorMsg = "Lỗi lấy dữ liệu: Vui lòng đăng nhập lại.";
        _isLoading = false;
      });
      return;
    }

    try {
      final resProgress = await http.get(
          Uri.parse('${ApiConfig.baseUrl}/academic/$studentId/progress'),
          headers: {'Authorization': 'Bearer $token'}
      ).timeout(const Duration(seconds: 45));

      if (resProgress.statusCode == 200) {
        final data = jsonDecode(utf8.decode(resProgress.bodyBytes));
        if (mounted) setState(() { _stats = DashboardStats.fromJson(data['result']); });
      } else {
        if (mounted) setState(() {
          _stats = DashboardStats(totalCredits: 0, completedCourses: 0, academicStanding: "Tân sinh viên");
        });
      }

      try {
        final resRec = await http.get(
            Uri.parse('${ApiConfig.baseUrl}/recommendations/$studentId'),
            headers: {'Authorization': 'Bearer $token'}
        ).timeout(const Duration(seconds: 30));

        if (resRec.statusCode == 200) {
          final List<dynamic> recData = jsonDecode(utf8.decode(resRec.bodyBytes))['result'] ?? [];
          if (mounted) setState(() {
            _recommendations = recData.map((json) => AiRecommendation.fromJson(json)).toList();
          });
        }
      } catch (e) {
        print("Không thể lấy recommendations: $e");
      }

      if (mounted) setState(() { _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() { _errorMsg = "Mất kết nối mạng hoặc Backend lỗi."; _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFD9D9D9),
      appBar: const CustomAppBar(),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF0054A6)))
          : _errorMsg.isNotEmpty
          ? Center(child: Padding(padding: const EdgeInsets.all(20), child: Text(_errorMsg, style: const TextStyle(color: Colors.red, fontSize: 16), textAlign: TextAlign.center)))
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
                    _buildStatNumber('${_stats?.totalCredits ?? 0}', 'Total Credits', const Color(0xFF0054A6)),
                    _buildStatNumber('138', 'Required Credits', Colors.black),
                    _buildStatNumber('${_stats?.completedCourses ?? 0}', 'Completed', const Color(0xFF10B981)),
                  ],
                ),
                const SizedBox(height: 30),
                const Text('Process to Graduation', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w300)),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: LinearProgressIndicator(value: (_stats?.totalCredits ?? 0) / 138, minHeight: 10, backgroundColor: const Color(0xFFE0E0E0), color: const Color(0xFF0054A6)),
                ),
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

                if (_recommendations.isEmpty)
                  const Center(child: Text("Đang cập nhật gợi ý cho bạn...", style: TextStyle(color: Colors.black54, fontStyle: FontStyle.italic)))
                else
                  ..._recommendations.map((rec) => Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: _buildAiCard(rec.title, rec.description, Icons.school, const Color(0xFF0054A6)),
                  )),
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

class ForumScreen extends StatefulWidget {
  const ForumScreen({super.key});

  @override
  State<ForumScreen> createState() => _ForumScreenState();
}

class _ForumScreenState extends State<ForumScreen> {
  List<ForumPost> _posts = [];
  bool _isLoading = true;
  String _errorMsg = "";

  int _selectedTabIndex = 0;
  final List<String> _tabs = ["All Discussions", "My Posts", "Trending", "Q&A"];
  String _searchQuery = "";

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchPosts());
  }

  Future<void> _fetchPosts() async {
    setState(() { _isLoading = true; _errorMsg = ""; });

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final studentId = auth.student?.id ?? 0;
    final token = auth.token;

    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/forums/feed?studentId=$studentId&page=0&size=20'),
        headers: token != null ? {'Authorization': 'Bearer $token'} : {},
      ).timeout(const Duration(seconds: 45));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes))['result']['content'] ?? [];
        setState(() {
          _posts = data.map((json) => ForumPost.fromJson(json)).toList();
          _isLoading = false;
        });
      } else {
        setState(() { _errorMsg = "Lỗi Server Forum: ${response.statusCode}"; _isLoading = false; });
      }
    } catch (e) {
      setState(() { _errorMsg = "Lỗi kết nối mạng hoặc BE chưa mở."; _isLoading = false; });
    }
  }

  List<ForumPost> get _filteredPosts {
    List<ForumPost> result = List.from(_posts);

    if (_searchQuery.isNotEmpty) {
      result = result.where((p) => p.title.toLowerCase().contains(_searchQuery.toLowerCase()) || p.snippet.toLowerCase().contains(_searchQuery.toLowerCase())).toList();
    }

    if (_selectedTabIndex == 1) {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final myId = auth.student?.id ?? 0;
      final myName = auth.student?.fullName ?? "";
      result = result.where((p) => p.authorId == myId || p.authorName == myName).toList();
    } else if (_selectedTabIndex == 2) {
      result.sort((a, b) => (b.upvotes + b.comments).compareTo(a.upvotes + a.comments));
      if (result.length > 5) result = result.sublist(0, 5);
    } else if (_selectedTabIndex == 3) {
      result = result.where((p) => p.tags.contains('Hỏi đáp') || p.tags.contains('Q&A')).toList();
    }

    return result;
  }

  void _createNewPost() async {
    final result = await Navigator.push(context, MaterialPageRoute(builder: (_) => const CreatePostScreen()));
    if (result == true || result == "deleted") {
      _fetchPosts();
    }
  }

  void _viewPostDetail(ForumPost post) async {
    final result = await Navigator.push(context, MaterialPageRoute(builder: (_) => PostDetailScreen(post: post)));
    if (result == "deleted") {
      _fetchPosts();
    } else {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayPosts = _filteredPosts;

    return Scaffold(
      backgroundColor: const Color(0xFFD9D9D9),
      appBar: const CustomAppBar(),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF0054A6)))
          : ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text('Community Forum', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black)),
          const SizedBox(height: 4),
          const Text('Kết nối, đặt câu hỏi và chia sẻ tài liệu cùng bạn bè.', style: TextStyle(fontSize: 14, color: Colors.black54)),
          const SizedBox(height: 24),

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

          if (_errorMsg.isNotEmpty)
            Center(child: Text(_errorMsg, style: const TextStyle(color: Colors.red, fontSize: 15), textAlign: TextAlign.center))
          else if (displayPosts.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 40),
              child: Center(child: Text('Chưa có bài đăng nào.', style: TextStyle(color: Colors.black54, fontSize: 16))),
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

            if (post.imageUrl != null && post.imageUrl!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12.0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    post.imageUrl!,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: 150,
                    errorBuilder: (context, error, stackTrace) => const SizedBox(),
                  ),
                ),
              ),

            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: post.tags.map((tag) => Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: const Color(0xFFE6F0FA), borderRadius: BorderRadius.circular(4)),
                        child: Text(tag, style: const TextStyle(fontSize: 11, color: Color(0xFF0054A6), fontWeight: FontWeight.bold)),
                      )).toList(),
                    ),
                  ),
                ),
                Icon(post.isLikedLocally ? Icons.thumb_up : Icons.thumb_up_alt_outlined, size: 16, color: post.isLikedLocally ? const Color(0xFF0054A6) : Colors.black54),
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

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final _titleCtrl = TextEditingController();
  final _contentCtrl = TextEditingController();
  final _tagsCtrl = TextEditingController();
  bool _isSubmitting = false;

  File? _selectedImage;
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Không thể tải ảnh lên')));
    }
  }

  void _submitPost() async {
    if (_titleCtrl.text.trim().isEmpty || _contentCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vui lòng nhập đủ Tiêu đề và Nội dung!'), backgroundColor: Colors.red));
      return;
    }

    setState(() => _isSubmitting = true);

    final auth = Provider.of<AuthProvider>(context, listen: false);
    List<String> parsedTags = _tagsCtrl.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    if (parsedTags.isEmpty) parsedTags = ['Thảo luận'];
    String tagsString = parsedTags.join(', ');

    final studentId = auth.student?.id ?? 0;
    final token = auth.token;

    if (studentId == 0 || token == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lỗi: Bạn chưa đăng nhập hợp lệ.'), backgroundColor: Colors.red));
      setState(() => _isSubmitting = false);
      return;
    }

    try {
      if (_selectedImage != null) {
        var request = http.MultipartRequest('POST', Uri.parse('${ApiConfig.baseUrl}/forums/posts'));
        request.headers['Authorization'] = 'Bearer $token';

        request.fields['forumId'] = '1';
        request.fields['studentId'] = studentId.toString();
        request.fields['title'] = _titleCtrl.text.trim();
        request.fields['content'] = _contentCtrl.text.trim();
        request.fields['tags'] = tagsString;
        request.files.add(await http.MultipartFile.fromPath('image', _selectedImage!.path));

        var streamedResponse = await request.send().timeout(const Duration(seconds: 45));
        if (streamedResponse.statusCode == 200 || streamedResponse.statusCode == 201) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã đăng bài viết kèm ảnh!'), backgroundColor: Colors.green));
          if (mounted) Navigator.pop(context, true);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi Server (${streamedResponse.statusCode})'), backgroundColor: Colors.red, duration: const Duration(seconds: 5)));
        }
      } else {
        final response = await http.post(
            Uri.parse('${ApiConfig.baseUrl}/forums/posts-simple'),
            headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json; charset=UTF-8'},
            body: jsonEncode({
              "forumId": 1,
              "studentId": studentId,
              "title": _titleCtrl.text.trim(),
              "content": _contentCtrl.text.trim(),
              "tags": tagsString
            })
        ).timeout(const Duration(seconds: 45));

        if (response.statusCode == 200 || response.statusCode == 201) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã đăng bài viết!'), backgroundColor: Colors.green));
          if (mounted) Navigator.pop(context, true);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi Server (${response.statusCode}): ${response.body}'), backgroundColor: Colors.red, duration: const Duration(seconds: 5)));
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lỗi Mạng / Timeout khi kết nối Backend'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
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
          _isSubmitting
              ? const Padding(padding: EdgeInsets.all(16.0), child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF0054A6))))
              : TextButton(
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
            if (_selectedImage != null)
              Stack(
                alignment: Alignment.topRight,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 8, bottom: 8),
                    height: 150,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      image: DecorationImage(image: FileImage(_selectedImage!), fit: BoxFit.cover),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.cancel, color: Colors.white),
                    onPressed: () => setState(() => _selectedImage = null),
                  )
                ],
              ),
            const Divider(),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _tagsCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Thêm thẻ (VD: HĐH)',
                      prefixIcon: Icon(Icons.local_offer_outlined, color: Colors.black54),
                      border: InputBorder.none,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.image_outlined, color: Color(0xFF0054A6)),
                  onPressed: _pickImage,
                  tooltip: 'Đính kèm ảnh',
                )
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class PostDetailScreen extends StatefulWidget {
  final ForumPost post;
  const PostDetailScreen({super.key, required this.post});

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  late int _upvotes;
  late bool _isLiked;
  bool _isLiking = false;

  final TextEditingController _commentCtrl = TextEditingController();
  final FocusNode _commentFocusNode = FocusNode();
  List<ForumComment> _comments = [];
  bool _isLoadingComments = true;
  bool _isSubmittingComment = false;

  int? _replyingToId;
  String? _replyingToName;

  @override
  void initState() {
    super.initState();
    _upvotes = widget.post.upvotes;
    _isLiked = widget.post.isLikedLocally;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchComments();
      _checkIfLiked();
      _fetchLikesCount();
    });
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    _commentFocusNode.dispose();
    super.dispose();
  }

  Future<void> _checkIfLiked() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final studentId = auth.student?.id ?? 0;
    if (studentId == 0 || auth.token == null) return;

    try {
      final response = await http.get(
          Uri.parse('${ApiConfig.baseUrl}/forums/posts/${widget.post.id}/is-liked?studentId=$studentId'),
          headers: {'Authorization': 'Bearer ${auth.token}'}
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        if (mounted) {
          setState(() {
            _isLiked = data['result'] ?? false;
            widget.post.isLikedLocally = _isLiked;
          });
        }
      }
    } catch (e) {
      print("Lỗi check Like: $e");
    }
  }

  Future<void> _fetchLikesCount() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    try {
      final response = await http.get(
          Uri.parse('${ApiConfig.baseUrl}/forums/posts/${widget.post.id}/likes-count'),
          headers: auth.token != null ? {'Authorization': 'Bearer ${auth.token}'} : {}
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        if (mounted) {
          setState(() {
            _upvotes = data['result'] ?? _upvotes;
            widget.post.upvotes = _upvotes;
          });
        }
      }
    } catch (e) {
      print("Lỗi kéo Like count: $e");
    }
  }

  Future<void> _fetchComments() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    try {
      final response = await http.get(
          Uri.parse('${ApiConfig.baseUrl}/forums/posts/${widget.post.id}/comments'),
          headers: auth.token != null ? {'Authorization': 'Bearer ${auth.token}'} : {}
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes))['result']['content'] ?? [];
        if (mounted) {
          setState(() {
            _comments = data.map((json) => ForumComment.fromJson(json)).toList();
            _isLoadingComments = false;
          });
        }
      } else {
        if (mounted) setState(() => _isLoadingComments = false);
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingComments = false);
    }
  }

  void _deletePost() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final studentId = auth.student?.id ?? 0;
    if (studentId == 0 || auth.token == null) return;

    bool confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa bài viết'),
        content: const Text('Bạn có chắc chắn muốn xóa bài viết này không?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Hủy')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Xóa', style: TextStyle(color: Colors.red))),
        ],
      ),
    ) ?? false;

    if (!confirm) return;

    try {
      final response = await http.delete(
        Uri.parse('${ApiConfig.baseUrl}/forums/posts/${widget.post.id}?authorId=$studentId'),
        headers: {'Authorization': 'Bearer ${auth.token}'},
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã xóa bài viết!'), backgroundColor: Colors.green));
        Navigator.pop(context, "deleted");
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi BE: ${response.statusCode}'), backgroundColor: Colors.red));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lỗi mạng!'), backgroundColor: Colors.red));
    }
  }

  void _deleteComment(int commentId) async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final studentId = auth.student?.id ?? 0;
    if (studentId == 0 || auth.token == null) return;

    bool confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa bình luận'),
        content: const Text('Bạn có muốn xóa bình luận này?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Hủy')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Xóa', style: TextStyle(color: Colors.red))),
        ],
      ),
    ) ?? false;

    if (!confirm) return;

    try {
      final response = await http.delete(
        Uri.parse('${ApiConfig.baseUrl}/forums/comments/$commentId?authorId=$studentId'),
        headers: {'Authorization': 'Bearer ${auth.token}'},
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        setState(() {
          _comments.removeWhere((c) => c.id == commentId);
          widget.post.comments--;
        });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã xóa bình luận!'), backgroundColor: Colors.green));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi BE: ${response.statusCode}'), backgroundColor: Colors.red));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lỗi mạng!'), backgroundColor: Colors.red));
    }
  }

  void _toggleLike() async {
    if (_isLiking) return;
    _isLiking = true;

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final studentId = auth.student?.id ?? 0;

    if (studentId == 0 || auth.token == null) {
      _isLiking = false;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lỗi: Bạn chưa đăng nhập, không thể Thích.')));
      return;
    }

    setState(() {
      _isLiked = !_isLiked;
      _isLiked ? _upvotes++ : _upvotes--;
      widget.post.isLikedLocally = _isLiked;
      widget.post.upvotes = _upvotes;
    });

    try {
      final response = await http.post(
          Uri.parse('${ApiConfig.baseUrl}/forums/posts/${widget.post.id}/like?studentId=$studentId'),
          headers: {'Authorization': 'Bearer ${auth.token}'}
      );
      if (response.statusCode != 200) {
        if (mounted) {
          setState(() {
            _isLiked ? _upvotes-- : _upvotes++;
            _isLiked = !_isLiked;
            widget.post.isLikedLocally = _isLiked;
            widget.post.upvotes = _upvotes;
          });
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lỗi BE: Không thể lưu lượt thích')));
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLiked ? _upvotes-- : _upvotes++;
          _isLiked = !_isLiked;
          widget.post.isLikedLocally = _isLiked;
          widget.post.upvotes = _upvotes;
        });
      }
    } finally {
      _isLiking = false;
    }
  }

  void _startReply(int commentId, String authorName) {
    setState(() {
      _replyingToId = commentId;
      _replyingToName = authorName;
    });
    _commentCtrl.text = "@$authorName ";
    _commentFocusNode.requestFocus();
  }

  void _cancelReply() {
    setState(() {
      _replyingToId = null;
      _replyingToName = null;
    });
    _commentCtrl.clear();
  }

  void _submitComment() async {
    if (_commentCtrl.text.trim().isEmpty) return;

    final content = _commentCtrl.text.trim();
    setState(() => _isSubmittingComment = true);

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final studentId = auth.student?.id ?? 0;

    if (studentId == 0 || auth.token == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lỗi: Bạn chưa đăng nhập, không thể bình luận!'), backgroundColor: Colors.red));
      setState(() => _isSubmittingComment = false);
      return;
    }

    try {
      Map<String, dynamic> requestBody = {
        "postId": int.parse(widget.post.id),
        "studentId": studentId,
        "content": content
      };

      if (_replyingToId != null) {
        requestBody["parentId"] = _replyingToId;
      }

      final response = await http.post(
          Uri.parse('${ApiConfig.baseUrl}/forums/comments'),
          headers: {'Authorization': 'Bearer ${auth.token}', 'Content-Type': 'application/json; charset=UTF-8'},
          body: jsonEncode(requestBody)
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200 || response.statusCode == 201) {
        setState(() {
          _comments.insert(0, ForumComment(
              id: jsonDecode(utf8.decode(response.bodyBytes))['result']['id'] ?? 999,
              authorId: studentId,
              authorName: auth.student?.fullName ?? 'Bạn',
              content: content,
              timeAgo: 'Vừa xong'
          ));
          _commentCtrl.clear();
          widget.post.comments++;
        });

        if (_replyingToName != null) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Đã gửi thông báo tag tên đến @_replyingToName!'), backgroundColor: Colors.green));
        }

        _cancelReply();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi Server (${response.statusCode}): ${response.body}'), backgroundColor: Colors.red));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lỗi mạng, chưa thể bình luận!'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isSubmittingComment = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentStudentId = Provider.of<AuthProvider>(context, listen: false).student?.id ?? 0;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white, elevation: 1, leading: const BackButton(color: Colors.black),
        title: const Text('Chi Tiết Bài Viết', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        actions: [
          if (currentStudentId == widget.post.authorId)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: _deletePost,
              tooltip: 'Xóa bài viết',
            )
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: const Color(0xFFE0E0E0),
                        backgroundImage: widget.post.authorAvatar != null ? NetworkImage(widget.post.authorAvatar!) : null,
                        child: widget.post.authorAvatar == null ? const Icon(Icons.person, size: 24, color: Colors.black38) : null,
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.post.authorName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                          const SizedBox(height: 2),
                          Text(widget.post.timeAgo, style: const TextStyle(fontSize: 12, color: Colors.black45)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  Text(widget.post.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: Color(0xFF0054A6))),
                  const SizedBox(height: 16),

                  Text(widget.post.content, style: const TextStyle(fontSize: 16, color: Colors.black87, height: 1.6)),

                  if (widget.post.imageUrl != null && widget.post.imageUrl!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 16.0),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          widget.post.imageUrl!,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: 250,
                          errorBuilder: (context, error, stackTrace) => const SizedBox(),
                        ),
                      ),
                    ),

                  const SizedBox(height: 24),

                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: widget.post.tags.map((tag) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: const Color(0xFFE6F0FA), borderRadius: BorderRadius.circular(4)),
                      child: Text(tag, style: const TextStyle(fontSize: 12, color: Color(0xFF0054A6), fontWeight: FontWeight.bold)),
                    )).toList(),
                  ),
                  const SizedBox(height: 24),
                  const Divider(),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      TextButton.icon(
                        onPressed: _toggleLike,
                        icon: Icon(_isLiked ? Icons.thumb_up : Icons.thumb_up_alt_outlined, color: _isLiked ? const Color(0xFF0054A6) : Colors.black54),
                        label: Text('$_upvotes Thích', style: TextStyle(color: _isLiked ? const Color(0xFF0054A6) : Colors.black54)),
                      ),
                      TextButton.icon(
                        onPressed: () => _commentFocusNode.requestFocus(),
                        icon: const Icon(Icons.chat_bubble_outline, color: Colors.black54),
                        label: Text('${widget.post.comments} Bình luận', style: const TextStyle(color: Colors.black54)),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: '${ApiConfig.baseUrl}/forums/posts/${widget.post.id}'));
                          if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã sao chép liên kết bài viết!'), backgroundColor: Colors.green));
                        },
                        icon: const Icon(Icons.share_outlined, color: Colors.black54),
                        label: const Text('Chia sẻ', style: TextStyle(color: Colors.black54)),
                      ),
                    ],
                  ),
                  const Divider(),
                  const SizedBox(height: 16),
                  const Text('Bình luận', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),

                  if (_isLoadingComments)
                    const Center(child: CircularProgressIndicator())
                  else if (_comments.isEmpty)
                    const Text('Chưa có bình luận nào.', style: TextStyle(color: Colors.black54, fontStyle: FontStyle.italic))
                  else
                    ..._comments.map((c) => Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: const Color(0xFFE0E0E0),
                            backgroundImage: c.authorAvatarUrl != null ? NetworkImage(c.authorAvatarUrl!) : null,
                            child: c.authorAvatarUrl == null ? const Icon(Icons.person, size: 20, color: Colors.black38) : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: const Color(0xFFF4F6F9), borderRadius: BorderRadius.circular(12)),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(child: Text(c.authorName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13), overflow: TextOverflow.ellipsis)),
                                      Row(
                                        children: [
                                          Text(c.timeAgo, style: const TextStyle(fontSize: 11, color: Colors.black45)),
                                          if (c.authorId == currentStudentId) ...[
                                            const SizedBox(width: 4),
                                            GestureDetector(
                                              onTap: () => _deleteComment(c.id),
                                              child: const Icon(Icons.delete_outline, size: 16, color: Colors.redAccent),
                                            )
                                          ]
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(c.content, style: const TextStyle(fontSize: 14)),

                                  Padding(
                                    padding: const EdgeInsets.only(top: 4.0),
                                    child: GestureDetector(
                                      onTap: () => _startReply(c.id, c.authorName),
                                      child: const Text('Trả lời', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0054A6))),
                                    ),
                                  ),

                                  if (c.replies != null && c.replies!.isNotEmpty)
                                    ...c.replies!.map((r) => Padding(
                                      padding: const EdgeInsets.only(top: 8.0, left: 16.0),
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Icon(Icons.subdirectory_arrow_right, size: 16, color: Colors.black38),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                  children: [
                                                    Expanded(child: Text(r.authorName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.black54), overflow: TextOverflow.ellipsis)),
                                                    if (r.authorId == currentStudentId)
                                                      GestureDetector(
                                                        onTap: () => _deleteComment(r.id),
                                                        child: const Icon(Icons.delete_outline, size: 14, color: Colors.redAccent),
                                                      )
                                                  ],
                                                ),
                                                Text(r.content, style: const TextStyle(fontSize: 13, color: Colors.black87)),
                                              ],
                                            ),
                                          )
                                        ],
                                      ),
                                    ))
                                ],
                              ),
                            ),
                          )
                        ],
                      ),
                    )),
                ],
              ),
            ),
          ),

          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -2))],
            ),
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_replyingToName != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: Row(
                        children: [
                          Expanded(child: Text('Đang trả lời @$_replyingToName', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0054A6)), overflow: TextOverflow.ellipsis)),
                          GestureDetector(onTap: _cancelReply, child: const Icon(Icons.close, size: 16, color: Colors.black54))
                        ],
                      ),
                    ),

                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _commentCtrl,
                          focusNode: _commentFocusNode,
                          minLines: 1,
                          maxLines: 3,
                          decoration: InputDecoration(
                            hintText: 'Thêm bình luận...',
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            filled: true, fillColor: const Color(0xFFF4F6F9),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _isSubmittingComment
                          ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                          : IconButton(
                        icon: const Icon(Icons.send, color: Color(0xFF0054A6)),
                        onPressed: _submitComment,
                      )
                    ],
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
// 7. MÀN HÌNH CHATBOT (DÀNH CHO THÀNH VIÊN ĐÃ ĐĂNG NHẬP)
// ==========================================
class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _chatController = TextEditingController();

  List<Map<String, dynamic>> _messages = [];
  bool _isTyping = false;

  List<ChatSession> _chatHistory = [];
  String? _currentSessionId;

  @override
  void initState() {
    super.initState();
    _loadChatHistory();
  }

  Future<void> _loadChatHistory() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final prefs = await SharedPreferences.getInstance();
    final String? historyJson = prefs.getString('chat_history_${auth.student?.id}');

    if (historyJson != null) {
      final List<dynamic> decodedList = jsonDecode(historyJson);
      setState(() {
        _chatHistory = decodedList.map((item) => ChatSession.fromJson(item)).toList();
        _chatHistory.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      });
    }
  }

  Future<void> _saveChatHistory() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final prefs = await SharedPreferences.getInstance();
    final String encodedList = jsonEncode(_chatHistory.map((s) => s.toJson()).toList());
    await prefs.setString('chat_history_${auth.student?.id}', encodedList);
  }

  void _createNewSession() {
    setState(() {
      _currentSessionId = null;
      _messages = [];
    });
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.pop(context);
    }
  }

  void _loadSession(String sessionId) {
    final session = _chatHistory.firstWhere((s) => s.id == sessionId);
    setState(() {
      _currentSessionId = session.id;
      _messages = List<Map<String, dynamic>>.from(session.messages);
    });
    Navigator.pop(context);
  }

  void _updateCurrentSession(String userText) {
    if (_currentSessionId == null) {
      _currentSessionId = DateTime.now().millisecondsSinceEpoch.toString();
      final newSession = ChatSession(
          id: _currentSessionId!,
          title: userText.length > 25 ? '${userText.substring(0, 25)}...' : userText,
          messages: List.from(_messages),
          updatedAt: DateTime.now()
      );
      _chatHistory.insert(0, newSession);
    } else {
      final index = _chatHistory.indexWhere((s) => s.id == _currentSessionId);
      if (index != -1) {
        _chatHistory[index].messages = List.from(_messages);
        _chatHistory[index].updatedAt = DateTime.now();
        final session = _chatHistory.removeAt(index);
        _chatHistory.insert(0, session);
      }
    }
    _saveChatHistory();
  }

  Widget _buildFormattedText(String text, bool isUser) {
    final defaultStyle = TextStyle(color: isUser ? Colors.white : Colors.black87, fontSize: 15, height: 1.5);
    List<InlineSpan> spans = [];
    List<String> lines = text.split(RegExp(r'\r?\n'));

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
          currentFontSize = 24;
          if (!isUser) currentColor = const Color(0xFF0054A6);
        } else if (hashCount == 2) {
          currentFontSize = 20;
          if (!isUser) currentColor = const Color(0xFF0054A6);
        } else {
          currentFontSize = 18;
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

  Future<String?> _getLightRagToken() async {
    try {
      final response = await http.post(
        Uri.parse('https://lightrag.trannhattan.io.vn/login'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {'username': 'admin', 'password': 'admin', 'grant_type': 'password'},
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        return jsonDecode(response.body)['access_token'];
      }
    } catch (e) {
      print("Login LightRAG Error: $e");
    }
    return null;
  }

  void _sendMessage() async {
    if (_chatController.text.trim().isEmpty) return;
    final userText = _chatController.text;

    setState(() {
      _messages.insert(0, {"isUser": true, "text": userText});
      _chatController.clear();
      _isTyping = true;
    });

    _updateCurrentSession(userText);

    String queryToSend = userText;
    if (_messages.length >= 3) {
      String lastAI = _messages[1]['text'];
      String lastUser = _messages[2]['text'];
      queryToSend = "Lịch sử trò chuyện gần nhất:\nUser: $lastUser\nAI: $lastAI\n\nDựa vào ngữ cảnh trên, hãy trả lời câu hỏi hiện tại: $userText";
    }

    try {
      String? token = await _getLightRagToken();
      if (token == null) {
        if (mounted) {
          setState(() {
            _isTyping = false;
            _messages.insert(0, {"isUser": false, "text": "Lỗi: Không thể lấy token xác thực từ AI Server."});
          });
          _updateCurrentSession(userText);
        }
        return;
      }

      final response = await http.post(
        Uri.parse('https://lightrag.trannhattan.io.vn/query'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          "query": queryToSend,
          "mode": "mix",
        }),
      ).timeout(const Duration(seconds: 60));

      if (response.statusCode == 200) {
        String botReply = "";
        try {
          final decoded = jsonDecode(utf8.decode(response.bodyBytes));
          if (decoded is Map) {
            botReply = decoded['response']?.toString() ?? decoded['answer']?.toString() ?? decoded['data']?.toString() ?? decoded.toString();
          } else {
            botReply = decoded.toString();
          }
        } catch (e) {
          botReply = utf8.decode(response.bodyBytes);
        }

        if (botReply.startsWith('"') && botReply.endsWith('"')) {
          botReply = botReply.substring(1, botReply.length - 1).replaceAll(r'\n', '\n');
        }

        if (mounted) {
          setState(() {
            _isTyping = false;
            _messages.insert(0, {"isUser": false, "text": botReply});
          });
          _updateCurrentSession(userText);
        }
      } else {
        if (mounted) {
          setState(() { _isTyping = false; _messages.insert(0, {"isUser": false, "text": "Lỗi máy chủ LightRAG: ${response.statusCode}"}); });
          _updateCurrentSession(userText);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() { _isTyping = false; _messages.insert(0, {"isUser": false, "text": "Không thể kết nối đến máy chủ AI (Timeout/Lỗi Mạng)."}); });
        _updateCurrentSession(userText);
      }
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                colors: [Color(0xFF4A00E0), Color(0xFF8E2DE2)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ).createShader(bounds),
              child: const Text(
                'Xin chào!',
                style: TextStyle(fontSize: 42, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Hôm nay tôi có thể giúp gì cho bạn?',
              style: TextStyle(fontSize: 18, color: Colors.black87),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.white,
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: ElevatedButton.icon(
                  onPressed: _createNewSession,
                  icon: const Icon(Icons.add),
                  label: const Text('Đoạn chat mới'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black87,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    alignment: Alignment.centerLeft,
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Text('Lịch sử hội thoại', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black54)),
              ),
              Expanded(
                child: _chatHistory.isEmpty
                    ? const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text('Chưa có hội thoại nào.', style: TextStyle(color: Colors.black45, fontStyle: FontStyle.italic)),
                )
                    : ListView.builder(
                  itemCount: _chatHistory.length,
                  itemBuilder: (context, index) {
                    final session = _chatHistory[index];
                    final isSelected = session.id == _currentSessionId;
                    return ListTile(
                      title: Text(
                        session.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 14, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal),
                      ),
                      selected: isSelected,
                      selectedTileColor: Colors.black.withOpacity(0.05),
                      onTap: () => _loadSession(session.id),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.menu, color: Colors.black87),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.dashboard_customize, color: Colors.black87, size: 20),
            SizedBox(width: 8),
            Text('AI Assistant', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 16)),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
              reverse: true,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isUser = msg["isUser"];

                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.85),
                      decoration: BoxDecoration(
                        color: isUser ? const Color(0xFFF4F4F4) : Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: isUser
                          ? Text(msg["text"], style: const TextStyle(fontSize: 15, color: Colors.black87))
                          : Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 4.0, right: 12.0),
                            child: Icon(Icons.auto_awesome, color: Color(0xFF8E2DE2), size: 20),
                          ),
                          Expanded(child: _buildFormattedText(msg["text"], isUser)),
                        ],
                      )
                  ),
                );
              },
            ),
          ),
          if (_isTyping)
            const Padding(
              padding: EdgeInsets.only(left: 48, bottom: 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF8E2DE2))),
              ),
            ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            decoration: const BoxDecoration(color: Colors.white),
            child: SafeArea(
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.black12),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _chatController,
                        maxLines: 4,
                        minLines: 1,
                        decoration: const InputDecoration(
                          hintText: 'Nhắn tin cho AI...',
                          hintStyle: TextStyle(color: Colors.black38),
                          contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                          border: InputBorder.none,
                        ),
                        onSubmitted: (_) => _sendMessage(),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: CircleAvatar(
                        backgroundColor: Colors.black45,
                        radius: 18,
                        child: IconButton(
                            icon: const Icon(Icons.arrow_upward, color: Colors.white, size: 18),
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

// ==========================================
// 8. MÀN HÌNH CHATBOT (DÀNH CHO KHÁCH CHƯA ĐĂNG NHẬP)
// ==========================================
class ChatbotGuestScreen extends StatefulWidget {
  const ChatbotGuestScreen({super.key});

  @override
  State<ChatbotGuestScreen> createState() => _ChatbotGuestScreenState();
}

class _ChatbotGuestScreenState extends State<ChatbotGuestScreen> {
  final TextEditingController _chatController = TextEditingController();
  List<Map<String, dynamic>> _messages = [];
  bool _isTyping = false;

  Widget _buildFormattedText(String text, bool isUser) {
    final defaultStyle = TextStyle(color: isUser ? Colors.white : Colors.black87, fontSize: 15, height: 1.5);
    List<InlineSpan> spans = [];
    List<String> lines = text.split(RegExp(r'\r?\n'));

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
          currentFontSize = 24;
          if (!isUser) currentColor = const Color(0xFF0054A6);
        } else if (hashCount == 2) {
          currentFontSize = 20;
          if (!isUser) currentColor = const Color(0xFF0054A6);
        } else {
          currentFontSize = 18;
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

  Future<String?> _getLightRagToken() async {
    try {
      final response = await http.post(
        Uri.parse('https://lightrag.trannhattan.io.vn/login'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {'username': 'admin', 'password': 'admin', 'grant_type': 'password'},
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        return jsonDecode(response.body)['access_token'];
      }
    } catch (e) {
      print("Login LightRAG Error: $e");
    }
    return null;
  }

  void _sendMessage() async {
    if (_chatController.text.trim().isEmpty) return;
    final userText = _chatController.text;

    setState(() {
      _messages.insert(0, {"isUser": true, "text": userText});
      _chatController.clear();
      _isTyping = true;
    });

    String queryToSend = userText;
    if (_messages.length >= 3) {
      String lastAI = _messages[1]['text'];
      String lastUser = _messages[2]['text'];
      queryToSend = "Lịch sử trò chuyện gần nhất:\nUser: $lastUser\nAI: $lastAI\n\nDựa vào ngữ cảnh trên, hãy trả lời câu hỏi hiện tại: $userText";
    }

    try {
      String? token = await _getLightRagToken();
      if (token == null) {
        if (mounted) setState(() { _isTyping = false; _messages.insert(0, {"isUser": false, "text": "Lỗi: Không thể lấy token xác thực từ AI Server."}); });
        return;
      }

      final response = await http.post(
        Uri.parse('https://lightrag.trannhattan.io.vn/query'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          "query": queryToSend,
          "mode": "mix",
        }),
      ).timeout(const Duration(seconds: 60));

      if (response.statusCode == 200) {
        String botReply = "";
        try {
          final decoded = jsonDecode(utf8.decode(response.bodyBytes));
          if (decoded is Map) {
            botReply = decoded['response']?.toString() ?? decoded['answer']?.toString() ?? decoded['data']?.toString() ?? decoded.toString();
          } else {
            botReply = decoded.toString();
          }
        } catch (e) {
          botReply = utf8.decode(response.bodyBytes);
        }

        if (botReply.startsWith('"') && botReply.endsWith('"')) {
          botReply = botReply.substring(1, botReply.length - 1).replaceAll(r'\n', '\n');
        }

        if (mounted) {
          setState(() {
            _isTyping = false;
            _messages.insert(0, {"isUser": false, "text": botReply});
          });
        }
      } else {
        if (mounted) setState(() { _isTyping = false; _messages.insert(0, {"isUser": false, "text": "Lỗi máy chủ LightRAG: ${response.statusCode}"}); });
      }
    } catch (e) {
      if (mounted) setState(() { _isTyping = false; _messages.insert(0, {"isUser": false, "text": "Không thể kết nối đến máy chủ AI (Timeout/Lỗi Mạng)."}); });
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                colors: [Color(0xFF4A00E0), Color(0xFF8E2DE2)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ).createShader(bounds),
              child: const Text(
                'Xin chào!',
                style: TextStyle(fontSize: 42, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Hôm nay tôi có thể giúp gì cho bạn?',
              style: TextStyle(fontSize: 18, color: Colors.black87),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.dashboard_customize, color: Colors.black87, size: 20),
            SizedBox(width: 8),
            Text('AI Assistant', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 16)),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 10.0),
            child: OutlinedButton.icon(
              onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
              icon: const Icon(Icons.login, size: 16, color: Colors.black87),
              label: const Text('Đăng nhập', style: TextStyle(color: Colors.black87)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.black26),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
              reverse: true,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isUser = msg["isUser"];

                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.85),
                      decoration: BoxDecoration(
                        color: isUser ? const Color(0xFFF4F4F4) : Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: isUser
                          ? Text(msg["text"], style: const TextStyle(fontSize: 15, color: Colors.black87))
                          : Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 4.0, right: 12.0),
                            child: Icon(Icons.auto_awesome, color: Color(0xFF8E2DE2), size: 20),
                          ),
                          Expanded(child: _buildFormattedText(msg["text"], isUser)),
                        ],
                      )
                  ),
                );
              },
            ),
          ),
          if (_isTyping)
            const Padding(
              padding: EdgeInsets.only(left: 48, bottom: 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF8E2DE2))),
              ),
            ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            decoration: const BoxDecoration(color: Colors.white),
            child: SafeArea(
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.black12),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _chatController,
                        maxLines: 4,
                        minLines: 1,
                        decoration: const InputDecoration(
                          hintText: 'Nhắn tin cho AI...',
                          hintStyle: TextStyle(color: Colors.black38),
                          contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                          border: InputBorder.none,
                        ),
                        onSubmitted: (_) => _sendMessage(),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: CircleAvatar(
                        backgroundColor: Colors.black45,
                        radius: 18,
                        child: IconButton(
                            icon: const Icon(Icons.arrow_upward, color: Colors.white, size: 18),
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

// 9. Notification Screen
class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});
  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _isLoading = false);
    });
  }

  void _showNotificationDetail(AppNotification notif) {
    Provider.of<AuthProvider>(context, listen: false).markNotificationAsRead(notif.id);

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

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);

    return Scaffold(
      backgroundColor: const Color(0xFFD9D9D9),
      appBar: AppBar(backgroundColor: const Color(0xFFD9D9D9), elevation: 0, leading: const BackButton(color: Colors.black)),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: Color(0xFF0054A6)))
            : auth.notifications.isEmpty
            ? const Center(child: Text("Không có thông báo nào", style: TextStyle(color: Colors.black54, fontSize: 16)))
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
                      TextButton(onPressed: auth.markAllNotificationsAsRead, child: const Text('Mark all as read', style: TextStyle(color: Color(0xFF0054A6), fontWeight: FontWeight.w600))),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: auth.notifications.length,
                    itemBuilder: (context, index) {
                      final notif = auth.notifications[index];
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

// 10. Personal Info Screen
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

  Future<void> _selectDate(TextEditingController ctrl) async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1950),
      lastDate: DateTime.now().add(const Duration(days: 365)),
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

    setState(() {
      _isEditing = false;
    });

    if (mounted) {
      if (error == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lưu thông tin thành công!'), backgroundColor: Colors.green));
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

                  // BASIC INFO SECTION
                  const Text('Basic Info', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0054A6))),
                  const Divider(thickness: 1.5, color: Color(0xFF0054A6)),
                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Expanded(child: _buildInfoRow(Icons.phone_outlined, 'Phone', student.phone, _phoneCtrl)),
                      Expanded(child: _buildInfoRow(Icons.email_outlined, 'Email', student.email, null, isReadOnly: true)),
                    ],
                  ),
                  const SizedBox(height: 30),
                  Row(
                    children: [
                      Expanded(child: _buildInfoRow(Icons.calendar_today_outlined, 'Birthday', student.dob, _dobCtrl, isDate: true)),
                      Expanded(child: _buildInfoRow(Icons.location_on_outlined, 'Place of Birth', student.placeOfBirth, _pobCtrl)),
                    ],
                  ),
                  const SizedBox(height: 30),
                  Row(
                    children: [
                      Expanded(child: _buildInfoRow(Icons.badge_outlined, 'Student Code', student.studentCode, null, isReadOnly: true)),
                      Expanded(child: _buildInfoRow(Icons.work_outline, 'Current Position', student.currentPosition, _posCtrl)),
                    ],
                  ),

                  const SizedBox(height: 40),

                  // ACADEMIC INFO SECTION
                  const Text('Academic Info', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0054A6))),
                  const Divider(thickness: 1.5, color: Color(0xFF0054A6)),
                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Expanded(child: _buildInfoRow(Icons.class_outlined, 'Course', student.course, _courseCtrl)),
                      Expanded(child: _buildInfoRow(Icons.school_outlined, 'Training Level', student.trainingLevel, _levelCtrl)),
                    ],
                  ),
                  const SizedBox(height: 30),
                  Row(
                    children: [
                      Expanded(child: _buildInfoRow(Icons.account_balance_outlined, 'Industry', student.industry, _industryCtrl)),
                      Expanded(child: _buildInfoRow(Icons.cast_for_education, 'Type of Training', student.typeOfTraining, _typeCtrl)),
                    ],
                  ),
                  const SizedBox(height: 30),
                  Row(
                    children: [
                      Expanded(child: _buildInfoRow(Icons.star_outline, 'GPA', '${student.gpa}', null, isReadOnly: true)),
                      Expanded(child: _buildInfoRow(Icons.date_range, 'Start Date', student.startDate, _startCtrl, isDate: true)),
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
                        hintText: isDate ? 'yyyy-mm-dd' : '',
                        contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 8),
                        border: const OutlineInputBorder(),
                        suffixIcon: isDate ? IconButton(padding: EdgeInsets.zero, icon: const Icon(Icons.calendar_month, color: Color(0xFF0054A6), size: 18), onPressed: () => _selectDate(controller)) : null,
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