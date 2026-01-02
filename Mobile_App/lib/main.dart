import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart'; // Import gói này
import 'screens/login_screen.dart'; // Lát nữa sẽ tạo file này

Future<void> main() async {
  // Nạp biến môi trường
  await dotenv.load(fileName: ".env");
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Điểm Danh Nhân Viên',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const LoginScreen(), // Màn hình đầu tiên là Login
    );
  }
}