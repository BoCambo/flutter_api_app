import 'package:flutter/material.dart';
import 'package:flutter_api_app/screens/login_screen.dart';

// --- MÀN HÌNH ĐĂNG KÝ (SIGN UP) ---
class SignUpScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text("Sign up", textAlign: TextAlign.center, style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.blue[800])),
            SizedBox(height: 40),
            _buildTextField("Email*", "Enter input"),
            SizedBox(height: 16),
            _buildTextField("Create password*", "Enter input", obscure: true),
            SizedBox(height: 16),
            _buildTextField("Confirm password*", "Enter input", obscure: true),
            SizedBox(height: 30),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue[800], padding: EdgeInsets.symmetric(vertical: 16)),
              child: Text("Sign up", style: TextStyle(color: Colors.white, fontSize: 16)),
            ),
            SizedBox(height: 10),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text("Already have an account? "),
              GestureDetector(onTap: () => Navigator.pop(context), child: Text("Login", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue[800])))
            ])
          ],
        ),
      ),
    );
  }
}

// --- MÀN HÌNH QUÊN MẬT KHẨU (BƯỚC 1) ---
class ForgotPasswordScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text("Forgot Password", textAlign: TextAlign.center, style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: Colors.blue[800])),
            SizedBox(height: 40),
            _buildTextField("Email*", "Enter input"),
            SizedBox(height: 30),
            ElevatedButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => VerifyCodeScreen())),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue[800], padding: EdgeInsets.symmetric(vertical: 16)),
              child: Text("Forgot password", style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}

// --- MÀN HÌNH NHẬP OTP (BƯỚC 2) ---
class VerifyCodeScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text("Verify Code", textAlign: TextAlign.center, style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: Colors.blue[800])),
            SizedBox(height: 40),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(6, (index) => Container(
                width: 40, height: 50,
                decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(8)),
              )),
            ),
            SizedBox(height: 20),
            Text("Resend code", textAlign: TextAlign.center, style: TextStyle(color: Colors.blue, decoration: TextDecoration.underline)),
            SizedBox(height: 30),
            ElevatedButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => NewPasswordScreen())),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue[800], padding: EdgeInsets.symmetric(vertical: 16)),
              child: Text("Verify code", style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}

// --- MÀN HÌNH ĐỔI PASS MỚI (BƯỚC 3) ---
class NewPasswordScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text("New Password", textAlign: TextAlign.center, style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: Colors.blue[800])),
            SizedBox(height: 40),
            _buildTextField("New password*", "Enter input", obscure: true),
            SizedBox(height: 16),
            _buildTextField("Confirm password*", "Enter input", obscure: true),
            SizedBox(height: 30),
            ElevatedButton(
              onPressed: () => Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => LoginScreen()), (r) => false),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue[800], padding: EdgeInsets.symmetric(vertical: 16)),
              child: Text("Change", style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _buildTextField(String label, String hint, {bool obscure = false}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
      SizedBox(height: 8),
      TextField(
        obscureText: obscure,
        decoration: InputDecoration(
          hintText: hint,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
    ],
  );
}