import 'package:flutter/material.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/personal_info.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false, // Tắt chữ Debug ở góc
      title: 'LearningPath',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true, // Dùng giao diện Material 3 mới nhất
      ),
      // home: LoginScreen(),
      home: HomeScreen(),
      // home: PersonalInfoScreen(),
    );
  }
}