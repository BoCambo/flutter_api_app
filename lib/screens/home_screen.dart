import 'package:flutter/material.dart';
import 'package:flutter_api_app/services/auth_service.dart';
import 'package:flutter_api_app/screens/personal_info.dart';
import 'package:flutter_api_app/screens/login_screen.dart';
import 'package:flutter_api_app/screens/notification_screen.dart';

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? homeData;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    // _fetchHomeData(); // Tắt API thật
    _mockData();         // Dùng API fake giống ảnh
  }

  void _mockData() {
    Future.delayed(Duration(seconds: 1), () {
      setState(() {
        isLoading = false;
        homeData = {
          'credits_earned': 80,
          'credits_required': 138,
          'completed': 80,
          'semesters_left': 3,
        };
      });
    });
  }

  void _handleLogout() async {
    await AuthService.logout();
    Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (context) => LoginScreen()), (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.account_circle, color: Colors.black),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PersonalInfoScreen())),
        ),
        title: Row(
          children: [
            Icon(Icons.school, color: Colors.blue[800]),
            SizedBox(width: 8),
            Text("LearningPath", style: TextStyle(color: Colors.blue[800], fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.notifications_none, color: Colors.black),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const NotificationScreen()),
              );
            },
          ),
          IconButton(icon: Icon(Icons.logout, color: Colors.red), onPressed: _handleLogout)
        ],
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- CARD 1: ACADEMIC PROCESS ---
            Container(
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Academic Process", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  Text("Credits vs Required", style: TextStyle(color: Colors.grey)),
                  SizedBox(height: 20),

                  // Biểu đồ sóng (Vẽ thủ công bằng CustomPaint)
                  Container(
                    height: 150,
                    width: double.infinity,
                    child: CustomPaint(painter: WaveChartPainter()),
                  ),
                  SizedBox(height: 20),

                  // Số liệu thống kê
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatItem("80", "Total Credits", Colors.blue),
                      _buildStatItem("138", "Required Credits", Colors.black),
                      _buildStatItem("80", "Completed", Colors.green),
                    ],
                  ),
                  SizedBox(height: 20),

                  // Progress Bar
                  Text("Process to Graduation", style: TextStyle(color: Colors.grey, fontSize: 12)),
                  SizedBox(height: 5),
                  LinearProgressIndicator(
                    value: 80 / 138,
                    backgroundColor: Colors.grey[300],
                    color: Colors.teal,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text("On track to graduate in 3 semesters", style: TextStyle(color: Colors.grey, fontSize: 12)),
                  )
                ],
              ),
            ),

            SizedBox(height: 20),
            Text("Recommended Next Steps", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text("AI-powered suggestions based on your progress", style: TextStyle(color: Colors.grey)),
            SizedBox(height: 15),

            // --- CARD 2: RECOMMENDATION ---
            _buildRecCard(
              icon: Icons.school_outlined,
              title: "Explore Advanced Data Science Courses",
              desc: "Based on your ML foundation, consider taking Advanced Statistics...",
              btnText: "Browse Courses",
            ),
            SizedBox(height: 15),
            _buildRecCard(
              icon: Icons.people_outline,
              title: "Connect with Industry Mentors",
              desc: "Join discussion forums to network with AI professionals...",
              btnText: "Browse Forums",
              btnColor: Colors.teal,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String value, String label, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
        SizedBox(height: 4),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  Widget _buildRecCard({required IconData icon, required String title, required String desc, required String btnText, Color btnColor = Colors.blue}) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: Colors.blue[800]),
              SizedBox(width: 10),
              Expanded(child: Text(title, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16))),
            ],
          ),
          SizedBox(height: 10),
          Text(desc, style: TextStyle(color: Colors.grey[600], fontSize: 13)),
          SizedBox(height: 15),
          ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(backgroundColor: btnColor),
            child: Text(btnText, style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }
}

// Class vẽ biểu đồ sóng giả
class WaveChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    Paint paint = Paint()
      ..color = Colors.blue
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    Path path = Path();
    path.moveTo(0, size.height * 0.7);
    path.quadraticBezierTo(size.width * 0.25, size.height * 0.1, size.width * 0.5, size.height * 0.7);
    path.quadraticBezierTo(size.width * 0.75, size.height * 1.2, size.width, size.height * 0.5);

    canvas.drawPath(path, paint);

    // Vẽ đường kẻ ngang
    Paint linePaint = Paint()..color = Colors.grey.withOpacity(0.5)..style = PaintingStyle.stroke..strokeWidth = 1;
    canvas.drawLine(Offset(0, size.height*0.7), Offset(size.width, size.height*0.7), linePaint);
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}