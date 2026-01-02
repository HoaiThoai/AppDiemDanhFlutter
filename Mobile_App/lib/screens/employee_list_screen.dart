import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_client.dart';
import 'register_screen.dart';

class EmployeeListScreen extends StatefulWidget {
  const EmployeeListScreen({super.key});

  @override
  State<EmployeeListScreen> createState() => _EmployeeListScreenState();
}

class _EmployeeListScreenState extends State<EmployeeListScreen> {
  final ApiClient _apiClient = ApiClient();
  List<dynamic> _users = [];
  List<dynamic> _departments = []; // Danh sách phòng ban để chọn
  bool _isLoading = true;
  String _myRole = "Employee";

  @override
  void initState() {
    super.initState();
    _checkRoleAndLoadData();
  }

  Future<void> _checkRoleAndLoadData() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    setState(() {
      _myRole = prefs.getString('user_role') ?? "Employee";
    });
    await _fetchDepartments(); // Load phòng ban trước
    await _fetchUsers();       // Load user sau
  }

  // 1. Load danh sách phòng ban
  Future<void> _fetchDepartments() async {
    try {
      final response = await _apiClient.get('DepartmentApi');
      if (response.statusCode == 200) {
        setState(() {
          _departments = jsonDecode(response.body);
        });
      }
    } catch (e) {
      print("Lỗi load phòng ban: $e");
    }
  }

  // 2. Load danh sách nhân viên
  Future<void> _fetchUsers() async {
    setState(() => _isLoading = true);
    try {
      final response = await _apiClient.get('UserApi');
      if (response.statusCode == 200) {
        setState(() {
          _users = jsonDecode(response.body);
        });
      }
    } catch (e) {
      print("Lỗi: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteUser(String id) async {
    final confirm = await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Xác nhận xóa"),
        content: const Text("Hành động này không thể hoàn tác!"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Hủy")),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("Xóa", style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm == true) {
      await _apiClient.delete('UserApi/$id');
      _fetchUsers();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đã xóa nhân viên!")));
    }
  }

  Future<void> _toggleHideUser(String id, bool currentStatus) async {
    await _apiClient.put('UserApi/toggle-hide/$id', {});
    _fetchUsers();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(currentStatus ? "Đã mở khóa nhân viên" : "Đã ẩn nhân viên")),
      );
    }
  }

  // 3. Hàm Sửa (Nâng cấp: Chọn Role và Phòng ban)
  Future<void> _editUser(dynamic user) async {
    final nameController = TextEditingController(text: user['fullName']);
    final emailController = TextEditingController(text: user['email']);

    // Giá trị khởi tạo cho Dropdown
    String selectedRole = user['role'] ?? "Employee";
    int? selectedDeptId = user['departmentId'];

    // Kiểm tra xem ID phòng ban cũ có còn tồn tại trong danh sách không (tránh lỗi)
    bool deptExists = selectedDeptId != null && _departments.any((d) => d['id'] == selectedDeptId);
    if (!deptExists) selectedDeptId = null;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder( // Dùng StatefulBuilder để update lại Dropdown khi chọn
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text("Sửa thông tin"),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(controller: nameController, decoration: const InputDecoration(labelText: "Họ tên")),
                    const SizedBox(height: 10),
                    TextField(controller: emailController, decoration: const InputDecoration(labelText: "Email")),
                    const SizedBox(height: 10),

                    // Dropdown chọn Role
                    DropdownButtonFormField<String>(
                      value: selectedRole,
                      decoration: const InputDecoration(labelText: "Vai trò", border: OutlineInputBorder()),
                      items: const [
                        DropdownMenuItem(value: "Admin", child: Text("Admin (Quản trị)")),
                        DropdownMenuItem(value: "Manager", child: Text("Manager (Quản lý)")),
                        DropdownMenuItem(value: "Employee", child: Text("Employee (Nhân viên)")),
                      ],
                      onChanged: (val) => setStateDialog(() => selectedRole = val!),
                    ),
                    const SizedBox(height: 10),

                    // Dropdown chọn Phòng ban
                    DropdownButtonFormField<int?>(
                      value: selectedDeptId,
                      decoration: const InputDecoration(labelText: "Phòng ban", border: OutlineInputBorder()),
                      items: [
                        const DropdownMenuItem(value: null, child: Text("-- Chưa phân phòng --")),
                        ..._departments.map((dept) {
                          return DropdownMenuItem<int>(
                            value: dept['id'],
                            child: Text(dept['name']),
                          );
                        }).toList(),
                      ],
                      onChanged: (val) => setStateDialog(() => selectedDeptId = val),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Hủy")),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    // Gọi API update
                    await _apiClient.put('UserApi/${user['id']}', {
                      "fullName": nameController.text,
                      "email": emailController.text,
                      "username": user['userName'], // Giữ nguyên
                      "password": "NoChange",
                      "role": selectedRole, // Gửi role mới
                      "departmentId": selectedDeptId // Gửi ID phòng ban mới
                    });
                    _fetchUsers();
                    if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Cập nhật thành công!")));
                  },
                  child: const Text("Lưu"),
                ),
              ],
            );
          }
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = _myRole == 'Admin';

    return Scaffold(
      appBar: AppBar(title: const Text("Danh sách Nhân viên")),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
        itemCount: _users.length,
        itemBuilder: (context, index) {
          final user = _users[index];
          final isHidden = user['isHidden'] ?? false;

          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            color: isHidden ? Colors.grey.shade200 : null,
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: isHidden ? Colors.grey : Colors.blue,
                child: Text(user['userName'][0].toUpperCase()),
              ),
              title: Text(
                  user['fullName'] ?? user['userName'],
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      decoration: isHidden ? TextDecoration.lineThrough : null,
                      color: isHidden ? Colors.grey : Colors.black
                  )
              ),
              // Hiển thị thêm Phòng ban ở đây
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("${user['email']} • ${user['role'] ?? 'User'}"),
                  const SizedBox(height: 4),
                  // Badge hiển thị phòng ban
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                        color: Colors.purple.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: Colors.purple.shade200)
                    ),
                    child: Text(
                      user['departmentName'] ?? "Chưa phân phòng",
                      style: TextStyle(fontSize: 12, color: Colors.purple.shade700, fontWeight: FontWeight.bold),
                    ),
                  )
                ],
              ),
              trailing: isAdmin
                  ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(
                      isHidden ? Icons.visibility_off : Icons.visibility,
                      color: isHidden ? Colors.grey : Colors.green,
                    ),
                    onPressed: () => _toggleHideUser(user['id'], isHidden),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit, color: Colors.blue),
                    onPressed: () => _editUser(user),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () => _deleteUser(user['id']),
                  ),
                ],
              )
                  : null,
            ),
          );
        },
      ),
      floatingActionButton: isAdmin
          ? FloatingActionButton(
        child: const Icon(Icons.person_add),
        onPressed: () {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const RegisterScreen()))
              .then((_) => _fetchUsers());
        },
      )
          : null,
    );
  }
}