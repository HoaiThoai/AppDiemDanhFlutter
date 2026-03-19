import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_client.dart';
import 'register_screen.dart';
import 'home_screen.dart';
import 'otp_login_screen.dart';
import 'package:google_sign_in/google_sign_in.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _userController = TextEditingController();
  final TextEditingController _passController = TextEditingController();
  final ApiClient _apiClient = ApiClient();
  bool _isLoading = false;

  // [MỚI] Khai báo Google Sign In
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email'],
  );

  // [MỚI] Hàm xử lý Đăng nhập Google
  Future<void> _handleGoogleSignIn() async {
    try {
      setState(() => _isLoading = true);

      // 1. Đăng xuất trước để đảm bảo chọn được tài khoản mới (tránh nó tự nhớ tk cũ)
      await _googleSignIn.signOut();

      // 2. Hiện popup chọn tài khoản
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      if (googleUser == null) {
        // Người dùng tắt popup không chọn gì cả
        setState(() => _isLoading = false);
        return;
      }

      // 3. Lấy Token xác thực từ Google
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      String? idToken = googleAuth.idToken; // Đây là "cái vé"

      if (idToken != null) {
        // 4. Gửi Token về Backend (.NET)
        final response = await _apiClient.post('UserApi/google-login', {
          "idToken": idToken
        });

        final data = jsonDecode(response.body);

        if (response.statusCode == 200) {
          // 5. Đăng nhập thành công -> Lưu Token hệ thống
          String token = data['token'];
          String role = data['role'] ?? "Employee";

          SharedPreferences prefs = await SharedPreferences.getInstance();
          await prefs.setString('jwt_token', token);
          await prefs.setString('user_role', role);

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("✅ Đăng nhập Google thành công!")));
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const HomeScreen()));
          }
        } else {
          // Lỗi từ server trả về (ví dụ: tài khoản bị khóa)
          String msg = data['message'] ?? "Lỗi đăng nhập Google";
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
        }
      }
    } catch (error) {
      print("Google Sign In Error: $error");
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lỗi kết nối Google (Check Log)")));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Hàm xử lý Đăng nhập thường (Username/Pass)
  Future<void> _login() async {
    if (_userController.text.isEmpty || _passController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Vui lòng nhập đầy đủ!")));
      return;
    }

    setState(() => _isLoading = true);

    try {
      final response = await _apiClient.post('UserApi/login', {
        "username": _userController.text,
        "password": _passController.text
      });

      // Decode data trước để check status
      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {

        // [MỚI] KIỂM TRA 2FA TRƯỚC
        if (data['status'] == '2FA_REQUIRED') {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Vui lòng nhập mã xác thực 2 bước")));
            // Chuyển sang màn hình nhập OTP
            Navigator.push(context, MaterialPageRoute(builder: (context) => OtpLoginScreen(username: _userController.text)));
          }
          return; // Dừng lại, không xử lý login token ở dưới nữa
        }

        // Logic đăng nhập bình thường (nếu không bật 2FA)
        String token = data['token'];
        String role = data['role'] ?? "Employee";

        SharedPreferences prefs = await SharedPreferences.getInstance();
        await prefs.setString('jwt_token', token);
        await prefs.setString('user_role', role);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đăng nhập thành công!")));
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const HomeScreen()));
        }
      } else {
        // Xử lý lỗi (đã sửa để lấy message từ server)
        String message = data['message'] ?? "Đăng nhập thất bại!";
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Lỗi kết nối: $e")));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.fingerprint, size: 80, color: Colors.blue), // Icon điểm danh
              const SizedBox(height: 20),
              const Text("ĐIỂM DANH", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 40),

              TextField(
                controller: _userController,
                decoration: const InputDecoration(labelText: "Tài khoản", border: OutlineInputBorder(), prefixIcon: Icon(Icons.person)),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _passController,
                obscureText: true,
                decoration: const InputDecoration(labelText: "Mật khẩu", border: OutlineInputBorder(), prefixIcon: Icon(Icons.lock)),
              ),
              const SizedBox(height: 24),

              // Nút Đăng nhập thường
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _login,
                  child: _isLoading ? const CircularProgressIndicator() : const Text("ĐĂNG NHẬP", style: TextStyle(fontSize: 16)),
                ),
              ),

              const SizedBox(height: 16),

              // [MỚI] Nút Đăng nhập Google
              OutlinedButton.icon(
                onPressed: _isLoading ? null : _handleGoogleSignIn,
                icon: const Icon(Icons.g_mobiledata, color: Colors.red, size: 30),
                label: const Text("Đăng nhập bằng Google", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  side: const BorderSide(color: Colors.red),
                ),
              ),

              const SizedBox(height: 16),

              TextButton(
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const RegisterScreen()));
                },
                child: const Text("Chưa có tài khoản? Đăng ký ngay"),
              )
            ],
          ),
        ),
      ),
    );
  }
}