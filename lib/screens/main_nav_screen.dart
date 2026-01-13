import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'personal_info.dart';

class MainNavScreen extends StatefulWidget {
  @override
  _MainNavScreenState createState() => _MainNavScreenState();
}

class _MainNavScreenState extends State<MainNavScreen> {
  int _currentIndex = 0;

  // Danh sách các màn hình
  final List<Widget> _screens = [
    HomeScreen(),          // Dashboard
    Center(child: Text("AI Roadmap (Coming Soon)")), // Roadmap
    Center(child: Text("Course (Coming Soon)")),     // Course
    Center(child: Text("Forum (Coming Soon)")),      // Forum
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed, // Cố định để hiện đủ 4 icon
        selectedItemColor: Colors.black,
        unselectedItemColor: Colors.grey,
        showUnselectedLabels: true,
        items: [
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: 'Dashboard'),
          BottomNavigationBarItem(icon: Icon(Icons.map_outlined), label: 'AI Roadmap'),
          BottomNavigationBarItem(icon: Icon(Icons.book_outlined), label: 'Course'),
          BottomNavigationBarItem(icon: Icon(Icons.forum_outlined), label: 'Forum'),
        ],
      ),
    );
  }
}