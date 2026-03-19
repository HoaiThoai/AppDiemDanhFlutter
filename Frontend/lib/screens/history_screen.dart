import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart'; // Để format ngày giờ cho đẹp
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_client.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final ApiClient _apiClient = ApiClient();
  List<dynamic> _records = [];
  bool _isLoading = true;
  String _role = "Employee";

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    // 1. Lấy quyền hiện tại
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String role = prefs.getString('user_role') ?? "Employee";
    setState(() => _role = role);

    try {
      // 2. Chọn API dựa theo quyền
      // Nếu là Admin hoặc Manager -> Gọi API lấy tất cả
      // Nếu là Nhân viên -> Gọi API lấy của mình
      String endpoint = (role == 'Admin' || role == 'Manager')
          ? 'AttendanceApi/all-history'
          : 'AttendanceApi/my-history';

      final response = await _apiClient.get(endpoint);

      if (response.statusCode == 200) {
        setState(() {
          _records = jsonDecode(response.body);
        });
      }
    } catch (e) {
      print("Lỗi: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_role == 'Employee' ? "Lịch sử của tôi" : "Lịch sử toàn công ty"),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _records.isEmpty
          ? const Center(child: Text("Chưa có dữ liệu điểm danh."))
          : ListView.builder(
        itemCount: _records.length,
        itemBuilder: (context, index) {
          final item = _records[index];

          // Format ngày giờ (Ví dụ: 30/12/2025 08:30)
          final date = DateTime.parse(item['checkInTime']);
          final dateStr = DateFormat('dd/MM/yyyy HH:mm').format(date);

          // Nếu là sếp thì hiển thị tên nhân viên, nếu là nhân viên thì thôi
          final name = item['employeeName'] ?? "Bạn";

          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            // Đổi màu viền dựa theo trạng thái (Đi muộn màu đỏ, Đúng giờ màu xanh)
            shape: RoundedRectangleBorder(
              side: BorderSide(
                  color: item['status'] == 'Đi muộn' ? Colors.red : Colors.green,
                  width: 2
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: ListTile(
              leading: Icon(
                  Icons.check_circle,
                  color: item['status'] == 'Đi muộn' ? Colors.red : Colors.green
              ),
              title: Text(
                  (_role != 'Employee') ? name : item['status'], // Sếp thấy tên, NV thấy trạng thái
                  style: const TextStyle(fontWeight: FontWeight.bold)
              ),
              subtitle: Text("$dateStr • ${item['method']}"),
              trailing: Text(
                item['status'],
                style: TextStyle(
                    color: item['status'] == 'Đi muộn' ? Colors.red : Colors.green,
                    fontWeight: FontWeight.bold
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}