import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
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
// CONSTANTS & CONFIG (LINK BACKEND RENDER)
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

  // CÁC TRƯỜNG THÔNG TIN MỚI DỰA THEO SWAGGER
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

// ==========================================
// PROVIDER (FIREBASE AUTH + BACKEND DB SYNC)
// ==========================================
class AuthProvider with ChangeNotifier {
  Student? _student;
  bool _isLoading = false;

  List<AppNotification> _notifications = [];

  Student? get student => _student;
  bool get isLoading => _isLoading;
  List<AppNotification> get notifications => _notifications;
  int get unreadNotifCount => _notifications.where((n) => !n.isRead).length;

  bool get isAuthenticated => FirebaseAuth.instance.currentUser != null;

  AuthProvider() {
    FirebaseAuth.instance.authStateChanges().listen((User? user) {
      if (user != null) {
        fetchPersonalInfo();
      } else {
        _student = null;
        _notifications = [];
        notifyListeners();
      }
    });
  }

  Future<int> _findBackendId(String email, String token) async {
    final prefs = await SharedPreferences.getInstance();
    int? savedId = prefs.getInt('backend_id_$email');
    if (savedId != null && savedId > 0) return savedId;

    try {
      List<Future<int>> tasks = [];
      for (int i = 1; i <= 50; i++) {
        tasks.add(() async {
          try {
            final res = await http.get(
              Uri.parse('${ApiConfig.baseUrl}/students/$i/profile'),
            ).timeout(const Duration(milliseconds: 1500));
            if (res.statusCode == 200) {
              final data = jsonDecode(utf8.decode(res.bodyBytes))['result'];
              if (data != null && data['email'] != null && data['email'].toString().toLowerCase() == email.toLowerCase()) {
                return data['id'] as int;
              }
            }
          } catch (_) {}
          return 0;
        }());
      }

      List<int> results = await Future.wait(tasks);
      for (int id in results) {
        if (id > 0) {
          await prefs.setInt('backend_id_$email', id);
          return id;
        }
      }
    } catch (_) {}

    return 0;
  }

  Future<void> fetchPersonalInfo() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    String email = user.email ?? "Chưa có";
    String autoStudentCode = (email != "Chưa có" && email.contains('@')) ? email.split('@')[0] : "1";
    String? token = await user.getIdToken();

    final prefs = await SharedPreferences.getInstance();
    int backendId = await _findBackendId(email, token ?? "");

    // Khởi tạo student với dữ liệu local trước
    _student = Student(
      id: backendId,
      studentCode: autoStudentCode,
      fullName: prefs.getString('name_$email') ?? user.displayName ?? "Chưa có",
      email: email,
      gpa: 0.0,
      phone: prefs.getString('phone_$email') ?? "Chưa cập nhật",
      dob: prefs.getString('dob_$email') ?? "2000-01-01",
      avatarPath: user.photoURL,
      placeOfBirth: prefs.getString('pob_$email') ?? "Chưa cập nhật",
      industry: prefs.getString('industry_$email') ?? "IT",
      trainingLevel: prefs.getString('level_$email') ?? "Đại học",
      typeOfTraining: prefs.getString('type_$email') ?? "Chính quy",
      currentPosition: prefs.getString('pos_$email') ?? "Sinh viên",
      startDate: prefs.getString('start_$email') ?? "2024-01-01",
      course: prefs.getString('course_$email') ?? "Chưa cập nhật",
    );
    notifyListeners();

    if (backendId == 0) {
      try {
        var request = http.MultipartRequest('POST', Uri.parse('${ApiConfig.baseUrl}/students'));
        request.headers['Authorization'] = 'Bearer $token';

        Map<String, dynamic> studentData = {
          'studentCode': autoStudentCode,
          'fullName': _student!.fullName,
          'email': email,
          'dob': _student!.dob,
          'phone': _student!.phone,
          'placeOfBirth': _student!.placeOfBirth,
          'industry': _student!.industry,
          'trainingLevel': _student!.trainingLevel,
          'typeOfTraining': _student!.typeOfTraining,
          'currentPosition': _student!.currentPosition,
          'startDate': _student!.startDate,
          'avatarUrl': ''
        };
        request.fields['data'] = jsonEncode(studentData);

        var streamedResponse = await request.send().timeout(const Duration(seconds: 15));
        var response = await http.Response.fromStream(streamedResponse);

        if (response.statusCode == 200 || response.statusCode == 201) {
          final data = jsonDecode(utf8.decode(response.bodyBytes))['result'];
          if (data != null && data['id'] != null) {
            backendId = data['id'];
            _student!.id = backendId;
            await prefs.setInt('backend_id_$email', backendId);
          }
        }
      } catch (e) {
        print("Auto-heal create student error: $e");
      }
    }

    _fetchNotifications();

    if (backendId > 0) {
      try {
        final response = await http.get(
          Uri.parse('${ApiConfig.baseUrl}/students/$backendId/profile'),
          headers: {'Authorization': 'Bearer $token'},
        ).timeout(const Duration(seconds: 10));

        if (response.statusCode == 200) {
          final data = jsonDecode(utf8.decode(response.bodyBytes))['result'];
          if (data != null) {
            _student!.fullName = data['fullName'] ?? _student!.fullName;
            _student!.phone = data['phone'] ?? _student!.phone;
            _student!.dob = data['dob'] ?? _student!.dob;
            _student!.studentCode = data['studentCode'] ?? _student!.studentCode;
            _student!.placeOfBirth = data['placeOfBirth'] ?? _student!.placeOfBirth;
            _student!.industry = data['industry'] ?? _student!.industry;
            _student!.trainingLevel = data['trainingLevel'] ?? _student!.trainingLevel;
            _student!.typeOfTraining = data['typeOfTraining'] ?? _student!.typeOfTraining;
            _student!.currentPosition = data['currentPosition'] ?? _student!.currentPosition;
            _student!.startDate = data['startDate'] ?? _student!.startDate;
            _student!.course = data['course'] ?? _student!.course;
            _student!.avatarPath = data['avatarUrl'] ?? user.photoURL;

            await prefs.setString('name_$email', _student!.fullName);
          }
          notifyListeners();
        }
      } catch (e) {
        print("Lỗi kết nối BE Profile: $e");
      }
    }
  }

  Future<void> _fetchNotifications() async {
    if (_student == null) return;

    final prefs = await SharedPreferences.getInstance();
    List<String> readIds = prefs.getStringList('read_notifs_${_student!.email}') ?? [];
    List<AppNotification> fetchedNotifs = [];

    if (_student!.id > 0) {
      try {
        User? user = FirebaseAuth.instance.currentUser;
        String? token = await user?.getIdToken();
        final response = await http.get(
            Uri.parse('${ApiConfig.baseUrl}/notifications/${_student!.id}'),
            headers: {'Authorization': 'Bearer $token'}
        ).timeout(const Duration(seconds: 10));

        if (response.statusCode == 200) {
          final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes))['result'] ?? [];
          fetchedNotifs = data.map((json) => AppNotification.fromJson(json)).toList();
        }
      } catch (e) {
        print("Lỗi kéo Notification: $e");
      }
    }

    _notifications = fetchedNotifs.map((notif) {
      if (readIds.contains(notif.id.toString())) notif.isRead = true;
      return notif;
    }).toList();

    notifyListeners();
  }

  void markNotificationAsRead(int notifId) async {
    final index = _notifications.indexWhere((n) => n.id == notifId);
    if (index != -1 && !_notifications[index].isRead) {
      _notifications[index].isRead = true;
      notifyListeners();

      if (_student != null) {
        final prefs = await SharedPreferences.getInstance();
        List<String> readIds = prefs.getStringList('read_notifs_${_student!.email}') ?? [];
        if (!readIds.contains(notifId.toString())) {
          readIds.add(notifId.toString());
          await prefs.setStringList('read_notifs_${_student!.email}', readIds);
        }
      }
    }
  }

  void markAllNotificationsAsRead() async {
    if (_student == null) return;
    final prefs = await SharedPreferences.getInstance();
    List<String> readIds = prefs.getStringList('read_notifs_${_student!.email}') ?? [];

    for (var notif in _notifications) {
      notif.isRead = true;
      if (!readIds.contains(notif.id.toString())) {
        readIds.add(notif.id.toString());
      }
    }
    await prefs.setStringList('read_notifs_${_student!.email}', readIds);
    notifyListeners();
  }

  // HÀM UPDATE PROFILE ĐÃ THÊM ĐẦY ĐỦ CÁC TRƯỜNG THEO SWAGGER
  Future<String?> updateStudentInfo(Map<String, String> data, String? avatarPath) async {
    if (_student == null) return "Chưa tải xong dữ liệu";

    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return "Chưa đăng nhập";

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

    if (_student!.fullName.isNotEmpty) await user.updateDisplayName(_student!.fullName);
    if (avatarPath != null && avatarPath.isNotEmpty) await user.updatePhotoURL(avatarPath);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('name_${user.email}', _student!.fullName);
    await prefs.setString('phone_${user.email}', _student!.phone);
    await prefs.setString('dob_${user.email}', _student!.dob);
    await prefs.setString('pob_${user.email}', _student!.placeOfBirth);
    await prefs.setString('course_${user.email}', _student!.course);

    notifyListeners();

    if (_student!.id == 0) return "Lỗi: ID Sinh viên chưa được đồng bộ với Backend!";

    try {
      String? token = await user.getIdToken();
      Map<String, dynamic> bodyMap = {
        'fullName': _student!.fullName,
        'email': _student!.email,
        'studentCode': _student!.studentCode,
        'phone': _student!.phone == 'Chưa cập nhật' ? '' : _student!.phone,
        'placeOfBirth': _student!.placeOfBirth,
        'industry': _student!.industry,
        'trainingLevel': _student!.trainingLevel,
        'typeOfTraining': _student!.typeOfTraining,
        'currentPosition': _student!.currentPosition,
        'avatarUrl': _student!.avatarPath ?? '',
      };

      if (_student!.dob.contains(RegExp(r'\d{4}-\d{2}-\d{2}'))) {
        bodyMap['dob'] = _student!.dob;
      } else {
        bodyMap['dob'] = "2000-01-01";
      }

      if (_student!.startDate.contains(RegExp(r'\d{4}-\d{2}-\d{2}'))) {
        bodyMap['startDate'] = _student!.startDate;
      } else {
        bodyMap['startDate'] = "2024-01-01";
      }

      final response = await http.put(
          Uri.parse('${ApiConfig.baseUrl}/students/${_student!.id}'),
          headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json; charset=UTF-8'},
          body: jsonEncode(bodyMap)
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200 || response.statusCode == 201) {
        return null;
      } else {
        return "Cập nhật thất bại (Lỗi BE ${response.statusCode}: ${response.body})";
      }
    } catch (e) {
      return "Đã lưu vào máy! (Lỗi kết nối mạng)";
    }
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
      String todayDate = DateTime.now().toIso8601String().split('T')[0]; // LẤY NGÀY HIỆN TẠI

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('name_${email.trim()}', fullName);
      await prefs.setString('phone_${email.trim()}', 'Chưa cập nhật');
      await prefs.setString('dob_${email.trim()}', '2000-01-01');
      await prefs.setString('start_${email.trim()}', todayDate);

      UserCredential userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email.trim(), password: password.trim());
      await userCredential.user?.updateDisplayName(fullName);

      String autoCode = email.contains('@') ? email.split('@')[0] : "00000000";
      if (int.tryParse(autoCode) == null) {
        autoCode = DateTime.now().millisecondsSinceEpoch.toString().substring(5);
      }

      String? token = await userCredential.user?.getIdToken();

      try {
        var request = http.MultipartRequest('POST', Uri.parse('${ApiConfig.baseUrl}/students'));
        request.headers['Authorization'] = 'Bearer ${token ?? ''}';

        Map<String, dynamic> studentData = {
          'studentCode': autoCode,
          'fullName': fullName,
          'email': email,
          'dob': '2000-01-01',
          'phone': 'Chưa có',
          'placeOfBirth': 'Chưa có',
          'industry': 'Công nghệ thông tin',
          'trainingLevel': 'Đại học',
          'typeOfTraining': 'Chính quy',
          'currentPosition': 'Sinh viên',
          'startDate': todayDate,
          'avatarUrl': ''
        };

        request.fields['data'] = jsonEncode(studentData);

        var streamedResponse = await request.send().timeout(const Duration(seconds: 15));
        var response = await http.Response.fromStream(streamedResponse);

        if (response.statusCode == 200 || response.statusCode == 201) {
          final data = jsonDecode(utf8.decode(response.bodyBytes))['result'];
          if (data != null && data['id'] != null) {
            await prefs.setInt('backend_id_$email', data['id']);
          }
        }
      } catch (e) {
        print("Lỗi kết nối mạng lúc Đăng ký: $e");
      }

      _isLoading = false;
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      notifyListeners();
      if (e.code == 'weak-password') return 'Mật khẩu quá yếu.';
      if (e.code == 'email-already-in-use') return 'Email này đã được sử dụng.';
      return 'Lỗi đăng ký Firebase: ${e.message}';
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return null;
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
    await Future.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;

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
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đăng ký thành công! Đang lấy dữ liệu Backend...'), backgroundColor: Colors.green));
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

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DashboardStats? _stats;
  bool _isLoading = true;
  String _errorMsg = "";

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchDashboardData());
  }

  void _fetchDashboardData() async {
    final studentId = Provider.of<AuthProvider>(context, listen: false).student?.id ?? 0;
    if (studentId == 0) {
      if (mounted) setState(() {
        _errorMsg = "Lỗi lấy dữ liệu Tiến độ: Chưa đồng bộ được ID từ Backend.";
        _isLoading = false;
      });
      return;
    }

    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/academic/$studentId/progress'),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        if (mounted) setState(() { _stats = DashboardStats.fromJson(data['result']); _isLoading = false; });
      } else {
        if (mounted) setState(() {
          _stats = DashboardStats(totalCredits: 0, completedCourses: 0, academicStanding: "Tân sinh viên");
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _errorMsg = "Mất kết nối mạng hoặc Backend lỗi."; _isLoading = false; });
    }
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
// MÀN HÌNH DIỄN ĐÀN (FORUM SCREEN)
// ==========================================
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
    final studentId = Provider.of<AuthProvider>(context, listen: false).student?.id ?? 0;

    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/forums/feed?studentId=$studentId&page=0&size=20'),
      ).timeout(const Duration(seconds: 15));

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

  // THAY ĐỔI Ở ĐÂY: Thêm setState(() {}) khi trở về từ màn hình Chi Tiết Bài Viết
  void _viewPostDetail(ForumPost post) async {
    final result = await Navigator.push(context, MaterialPageRoute(builder: (_) => PostDetailScreen(post: post)));
    if (result == "deleted") {
      _fetchPosts();
    } else {
      // Cập nhật lại UI sau khi quay lại để làm mới trạng thái Like / Bình luận
      setState(() {});
    }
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
                ...post.tags.map((tag) => Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: const Color(0xFFE6F0FA), borderRadius: BorderRadius.circular(4)),
                  child: Text(tag, style: const TextStyle(fontSize: 11, color: Color(0xFF0054A6), fontWeight: FontWeight.bold)),
                )),
                const Spacer(),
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

    if (studentId == 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lỗi: Bạn chưa có ID trên Server. Vui lòng đăng xuất và đăng nhập lại để lấy ID.'), backgroundColor: Colors.red));
      setState(() => _isSubmitting = false);
      return;
    }

    try {
      User? fbUser = FirebaseAuth.instance.currentUser;
      String? token = await fbUser?.getIdToken();

      if (_selectedImage != null) {
        var request = http.MultipartRequest('POST', Uri.parse('${ApiConfig.baseUrl}/forums/posts'));
        request.headers['Authorization'] = 'Bearer ${token ?? ''}';

        request.fields['forumId'] = '1';
        request.fields['studentId'] = studentId.toString();
        request.fields['title'] = _titleCtrl.text.trim();
        request.fields['content'] = _contentCtrl.text.trim();
        request.fields['tags'] = tagsString;
        request.files.add(await http.MultipartFile.fromPath('image', _selectedImage!.path));

        var streamedResponse = await request.send().timeout(const Duration(seconds: 20));
        if (streamedResponse.statusCode == 200 || streamedResponse.statusCode == 201) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã đăng bài viết kèm ảnh!'), backgroundColor: Colors.green));
          if (mounted) Navigator.pop(context, true);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi Server (${streamedResponse.statusCode})'), backgroundColor: Colors.red, duration: const Duration(seconds: 5)));
        }
      } else {
        final response = await http.post(
            Uri.parse('${ApiConfig.baseUrl}/forums/posts-simple'),
            headers: {'Authorization': 'Bearer ${token ?? ''}', 'Content-Type': 'application/json; charset=UTF-8'},
            body: jsonEncode({
              "forumId": 1,
              "studentId": studentId,
              "title": _titleCtrl.text.trim(),
              "content": _contentCtrl.text.trim(),
              "tags": tagsString
            })
        ).timeout(const Duration(seconds: 15));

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

  // XỬ LÝ REPLY (TRẢ LỜI)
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
    final studentId = Provider.of<AuthProvider>(context, listen: false).student?.id ?? 0;
    if (studentId == 0) return;

    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/forums/posts/${widget.post.id}/is-liked?studentId=$studentId'),
      ).timeout(const Duration(seconds: 10));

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
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/forums/posts/${widget.post.id}/likes-count'),
      ).timeout(const Duration(seconds: 10));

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
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/forums/posts/${widget.post.id}/comments'),
      ).timeout(const Duration(seconds: 10));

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
    final studentId = Provider.of<AuthProvider>(context, listen: false).student?.id ?? 0;
    if (studentId == 0) return;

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
      User? user = FirebaseAuth.instance.currentUser;
      String? token = await user?.getIdToken();
      final response = await http.delete(
        Uri.parse('${ApiConfig.baseUrl}/forums/posts/${widget.post.id}?authorId=$studentId'),
        headers: {'Authorization': 'Bearer ${token ?? ''}'},
      ).timeout(const Duration(seconds: 10));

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
    final studentId = Provider.of<AuthProvider>(context, listen: false).student?.id ?? 0;
    if (studentId == 0) return;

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
      User? user = FirebaseAuth.instance.currentUser;
      String? token = await user?.getIdToken();
      final response = await http.delete(
        Uri.parse('${ApiConfig.baseUrl}/forums/comments/$commentId?authorId=$studentId'),
        headers: {'Authorization': 'Bearer ${token ?? ''}'},
      ).timeout(const Duration(seconds: 10));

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

    final studentId = Provider.of<AuthProvider>(context, listen: false).student?.id ?? 0;
    if (studentId == 0) {
      _isLiking = false;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lỗi: Bạn chưa có ID từ BE, không thể Thích.')));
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

    final studentId = Provider.of<AuthProvider>(context, listen: false).student?.id ?? 0;

    if (studentId == 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lỗi: Bạn chưa có ID từ Backend, không thể bình luận!'), backgroundColor: Colors.red));
      setState(() => _isSubmittingComment = false);
      return;
    }

    User? user = FirebaseAuth.instance.currentUser;
    String? token = await user?.getIdToken();

    // GỌI API THỰC TẾ CHO TEXT COMMENT VÀ REPLY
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
          headers: {'Authorization': 'Bearer ${token ?? ''}', 'Content-Type': 'application/json; charset=UTF-8'},
          body: jsonEncode(requestBody)
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200 || response.statusCode == 201) {
        setState(() {
          // Bổ sung vào list trên màn hình
          _comments.insert(0, ForumComment(
              id: jsonDecode(utf8.decode(response.bodyBytes))['result']['id'] ?? 999,
              authorId: studentId,
              authorName: user?.displayName ?? 'Bạn',
              content: content,
              timeAgo: 'Vừa xong'
          ));
          _commentCtrl.clear();
          widget.post.comments++;
        });

        // MOCK NOTIFICATION GỬI CHO NGƯỜI ĐƯỢC TAG NẾU CÓ REPLY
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
                          fit: BoxFit.contain,
                          width: double.infinity,
                          errorBuilder: (context, error, stackTrace) => const SizedBox(),
                        ),
                      ),
                    ),

                  const SizedBox(height: 24),

                  Row(
                    children: widget.post.tags.map((tag) => Container(
                      margin: const EdgeInsets.only(right: 8),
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
                                      Text(c.authorName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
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

                                  // Nút Trả Lời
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
                                                    Text(r.authorName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.black54)),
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

          // KHUNG NHẬP COMMENT CHỈ TEXT & REPLY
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
                          Text('Đang trả lời @$_replyingToName', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0054A6))),
                          const Spacer(),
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
// 7. MÀN HÌNH CHATBOT NATIVE (GỌI API LIGHTRAG)
// ==========================================
class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final TextEditingController _chatController = TextEditingController();
  final List<Map<String, dynamic>> _messages = [
    {"isUser": false, "text": "Xin chào! Mình là AI Advisor. Bạn có câu hỏi gì cần hỗ trợ không?"}
  ];
  bool _isTyping = false;

  // HÀM MỚI: Parse Markdown cơ bản (Chuyển **text** thành chữ in đậm và # thành Tiêu đề)
  Widget _buildFormattedText(String text, bool isUser) {
    final defaultStyle = TextStyle(color: isUser ? Colors.white : Colors.black87, fontSize: 15, height: 1.5);

    List<InlineSpan> spans = [];
    // Tách dòng an toàn, bắt cả trường hợp AI trả về \r\n
    List<String> lines = text.split(RegExp(r'\r?\n'));

    for (int i = 0; i < lines.length; i++) {
      String line = lines[i];
      double currentFontSize = defaultStyle.fontSize!;
      FontWeight currentFontWeight = FontWeight.normal;
      Color? currentColor = defaultStyle.color;

      // Xử lý Heading (Dấu # ở đầu dòng)
      if (line.trimLeft().startsWith('#')) {
        String trimmedLine = line.trimLeft();
        int hashCount = 0;
        while (hashCount < trimmedLine.length && trimmedLine[hashCount] == '#') {
          hashCount++;
        }

        line = trimmedLine.substring(hashCount).trimLeft();

        // Cấu hình size chữ TĂNG MẠNH HƠN để dễ nhận diện
        currentFontWeight = FontWeight.bold;
        if (hashCount == 1) {
          currentFontSize = 24;
          if (!isUser) currentColor = const Color(0xFF0054A6); // H1 cho AI có màu xanh
        } else if (hashCount == 2) {
          currentFontSize = 20;
          if (!isUser) currentColor = const Color(0xFF0054A6); // H2
        } else {
          currentFontSize = 18; // H3 trở lên
        }
      }

      final lineStyle = defaultStyle.copyWith(
        fontSize: currentFontSize,
        fontWeight: currentFontWeight,
        color: currentColor,
      );
      final boldStyle = lineStyle.copyWith(fontWeight: FontWeight.bold);

      // Tách chuỗi dựa trên dấu ** để in đậm
      List<String> parts = line.split('**');
      for (int j = 0; j < parts.length; j++) {
        if (parts[j].isEmpty) continue; // Bỏ qua chuỗi rỗng
        if (j % 2 == 0) {
          spans.add(TextSpan(text: parts[j], style: lineStyle));
        } else {
          spans.add(TextSpan(text: parts[j], style: boldStyle));
        }
      }

      // Thêm dấu xuống dòng nếu không phải dòng cuối
      if (i < lines.length - 1) {
        spans.add(TextSpan(text: '\n', style: lineStyle)); // Dùng lineStyle để khoảng cách dòng đều
      }
    }

    // Sửa lỗi UI của RichText bằng cách gán style mặc định cho root TextSpan
    return RichText(text: TextSpan(style: defaultStyle, children: spans));
  }

  Future<String?> _getLightRagToken() async {
    try {
      final response = await http.post(
        Uri.parse('https://lightrag.trannhattan.io.vn/login'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {'username': 'admin', 'password': 'admin', 'grant_type': 'password'},
      ).timeout(const Duration(seconds: 10));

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
          "query": userText,
          "mode": "mix",
        }),
      ).timeout(const Duration(seconds: 40));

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
        if (mounted) setState(() { _isTyping = false; _messages.insert(0, {"isUser": false, "text": "Lỗi máy chủ LightRAG: ${response.statusCode}\n${response.body}"}); });
      }
    } catch (e) {
      if (mounted) setState(() { _isTyping = false; _messages.insert(0, {"isUser": false, "text": "Không thể kết nối đến máy chủ AI (Timeout/Lỗi Mạng)."}); });
    }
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

                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                    decoration: BoxDecoration(
                      color: isUser ? const Color(0xFF0054A6) : Colors.white,
                      border: isUser ? null : Border.all(color: Colors.black12),
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(16),
                        topRight: const Radius.circular(16),
                        bottomLeft: isUser ? const Radius.circular(16) : const Radius.circular(4),
                        bottomRight: isUser ? const Radius.circular(4) : const Radius.circular(16),
                      ),
                    ),
                    // SỬ DỤNG HÀM VỪA TẠO THAY VÌ TEXT() BÌNH THƯỜNG
                    child: _buildFormattedText(msg["text"], isUser),
                  ),
                );
              },
            ),
          ),
          if (_isTyping)
            const Padding(
              padding: EdgeInsets.only(left: 20, bottom: 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5, color: Color(0xFF0054A6))),
              ),
            ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -2))],
            ),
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
                      onSubmitted: (_) => _sendMessage(),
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

// 8. Notification Screen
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

// 9. Personal Info Screen MỚI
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