import 'package:flutter/material.dart';
import 'package:flutter_api_app/screens/main_nav_screen.dart';

class PersonalInfoScreen extends StatefulWidget {
  @override
  _PersonalInfoScreenState createState() => _PersonalInfoScreenState();
}

class _PersonalInfoScreenState extends State<PersonalInfoScreen> {
  Map<String, dynamic>? userProfile;

  @override
  void initState() {
    super.initState();
    _mockData();
  }

  void _mockData() {
    setState(() {
      userProfile = {
        'full_name': 'Nguyễn Trường Tân',
        'avatar': 'assets/images/my_avatar.png',
        'phone': '0855222799',
        'email': 'nguyentruongtana1k25@gmail.com',
        'start_date': 'October 10, 2022',
        'position': 'Front-end Developer',
        'student_id': '22120326',
        'place_of_birth': 'Binh Phuoc',
        'dob': '23/10/2004',
        'course': '2022',
        'training_level': 'Bachelor',
        'industry': 'Information Technology',
        'type_training': 'Official',
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[200],
      appBar: AppBar(
        title: Text("LearningPath", style: TextStyle(color: Colors.blue[800], fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => MainNavScreen()),
              );
            }
          },
        ),
        iconTheme: IconThemeData(color: Colors.black),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            // --- TOP CARD (AVATAR + CONTACT) ---
            Container(
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundImage: userProfile!['avatar'].startsWith('http')
                        ? NetworkImage(userProfile!['avatar'])
                        : AssetImage(userProfile!['avatar']) as ImageProvider,
                  ),
                  SizedBox(height: 10),
                  Text(userProfile!['full_name'], style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  SizedBox(height: 20),
                  _buildContactRow(Icons.phone, "Phone", userProfile!['phone']),
                  _buildContactRow(Icons.email, "Email", userProfile!['email']),
                  _buildContactRow(Icons.calendar_today, "Start date", userProfile!['start_date']),
                  _buildContactRow(Icons.work_outline, "Position", userProfile!['position']),
                ],
              ),
            ),
            SizedBox(height: 20),

            // --- BOTTOM CARD (DETAILS) ---
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Personal Info", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  SizedBox(height: 20),
                  Wrap(
                    spacing: 20,
                    runSpacing: 20,
                    children: [
                      _buildDetailItem("Full Name", userProfile!['full_name']),
                      _buildDetailItem("Student ID", userProfile!['student_id']),
                      _buildDetailItem("Place of birth", userProfile!['place_of_birth']),
                      _buildDetailItem("Birthday", userProfile!['dob']),
                      _buildDetailItem("Course", userProfile!['course']),
                      _buildDetailItem("Training Level", userProfile!['training_level']),
                      _buildDetailItem("Industry", userProfile!['industry']),
                      _buildDetailItem("Type of training", userProfile!['type_training']),
                    ],
                  )
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContactRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Colors.black87),
          SizedBox(width: 15),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(color: Colors.grey, fontSize: 12)),
              Text(value, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildDetailItem(String label, String value) {
    return Container(
      width: 140, // Độ rộng cố định để chia 2 cột
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: Colors.grey, fontSize: 12)),
          SizedBox(height: 4),
          Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        ],
      ),
    );
  }
}