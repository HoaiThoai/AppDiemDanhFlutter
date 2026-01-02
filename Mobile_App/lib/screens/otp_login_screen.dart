import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_client.dart';
import 'home_screen.dart';

class OtpLoginScreen extends StatefulWidget {
  final String username;
  const OtpLoginScreen({super.key, required this.username});

  @override
  State<OtpLoginScreen> createState() => _OtpLoginScreenState();
}

class _OtpLoginScreenState extends State<OtpLoginScreen> {
  final _otpController = TextEditingController();
  final ApiClient _apiClient = ApiClient();
  bool _isLoading = false;

  Future<void> _verifyOtp() async {
    setState(() => _isLoading = true);
    try {
      final response = await _apiClient.post('UserApi/login-2fa', {
        "username": widget.username,
        "code": _otpController.text
      });

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        // Đăng nhập thành công -> Lưu Token y chang Login thường
        String token = data['token'];
        String role = data['role'] ?? "Employee";

        SharedPreferences prefs = await SharedPreferences.getInstance();
        await prefs.setString('jwt_token', token);
        await prefs.setString('user_role', role);

        if (mounted) {
          Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (ctx) => const HomeScreen()), (route) => false);
        }
      } else {
        if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data['message'] ?? "Mã sai")));
      }
    } catch (e) {
      print(e);
    } finally {
      if(mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Xác thực 2 bước")),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Text("Vui lòng nhập 6 số từ ứng dụng Google Authenticator", textAlign: TextAlign.center),
            const SizedBox(height: 20),
            TextField(
              controller: _otpController,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 24, letterSpacing: 10),
              maxLength: 6,
              decoration: const InputDecoration(border: OutlineInputBorder(), counterText: ""),
            ),
            const SizedBox(height: 20),
            SizedBox(width: double.infinity, child: ElevatedButton(onPressed: _isLoading ? null : _verifyOtp, child: const Text("XÁC NHẬN")))
          ],
        ),
      ),
    );
  }
}