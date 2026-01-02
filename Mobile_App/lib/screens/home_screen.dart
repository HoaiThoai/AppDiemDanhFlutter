import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import 'login_screen.dart';
import 'department_screen.dart';
import 'attendance_screen.dart';
import 'history_screen.dart';
import 'employee_list_screen.dart';
import 'package:local_auth/local_auth.dart';
import '../services/api_client.dart';
import 'setup_2fa_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _role = "Loading...";
  String _username = "User";

  // [UPDATE] Khai báo thêm công cụ hỗ trợ vân tay và API
  final LocalAuthentication auth = LocalAuthentication();
  final ApiClient _apiClient = ApiClient();

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
  }

  Future<void> _loadUserInfo() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? token = prefs.getString('jwt_token');
    String? role = prefs.getString('user_role');

    if (token != null && !JwtDecoder.isExpired(token)) {
      Map<String, dynamic> decodedToken = JwtDecoder.decode(token);

      setState(() {
        // Ưu tiên lấy key 'fullName', nếu không có mới lấy 'unique_name'
        _username = decodedToken['fullName']
            ?? decodedToken['unique_name']
            ?? "Người dùng";

        _role = role ?? "Employee";
      });
    } else {
      _logout();
    }
  }

  Future<void> _logout() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    if (mounted) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LoginScreen()));
    }
  }

  // [UPDATE] Hàm xử lý Điểm danh bằng Vân tay
  Future<void> _biometricCheckIn() async {
    try {
      final bool canAuthenticateWithBiometrics = await auth.canCheckBiometrics;
      if (!canAuthenticateWithBiometrics) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Thiết bị không hỗ trợ vân tay/FaceID")));
        return;
      }

      final bool didAuthenticate = await auth.authenticate(
        localizedReason: 'Vui lòng xác thực để điểm danh',
        options: const AuthenticationOptions(stickyAuth: true),
      );

      if (didAuthenticate) {
        // Gọi API với method là Vân tay
        final body = {
          "code": "DIEM_DANH_HOAI_THOAI",
          "method": "Vân tay/FaceID"
        };

        final response = await _apiClient.post('AttendanceApi/checkin', body);

        if (mounted) {
          if (response.statusCode == 200) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("✅ Điểm danh Vân tay thành công!"), backgroundColor: Colors.green));
          } else {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Điểm danh thất bại (Có thể đã điểm danh rồi)")));
          }
        }
      }
    } catch (e) {
      print("Lỗi sinh trắc học: $e");
    }
  }

  // [UPDATE] Hàm hiện Menu chọn phương thức (QR hoặc Vân tay)
  void _showAttendanceOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          height: 200,
          child: Column(
            children: [
              const Text("Chọn hình thức điểm danh", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildOptionButton(
                      icon: Icons.qr_code_scanner,
                      label: "QR Code",
                      color: Colors.blue,
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(context, MaterialPageRoute(builder: (context) => const AttendanceScreen()));
                      }
                  ),
                  _buildOptionButton(
                      icon: Icons.fingerprint,
                      label: "Vân tay",
                      color: Colors.red,
                      onTap: () {
                        Navigator.pop(context);
                        _biometricCheckIn();
                      }
                  ),
                ],
              )
            ],
          ),
        );
      },
    );
  }

  // Helper widget cho menu chọn
  Widget _buildOptionButton({required IconData icon, required String label, required Color color, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: Column(
        children: [
          CircleAvatar(radius: 30, backgroundColor: color.withOpacity(0.1), child: Icon(icon, size: 30, color: color)),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold))
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Hệ thống Điểm danh"),
        actions: [
          IconButton(icon: const Icon(Icons.exit_to_app), onPressed: _logout)
        ],
      ),
      drawer: _buildDrawer(),
      body: Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Thẻ thông tin User
            Card(
              elevation: 4,
              color: Colors.blue.shade50,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.blue,
                  child: Text(_role.isNotEmpty ? _role.substring(0, 1) : "U", style: const TextStyle(color: Colors.white)),
                ),
                title: Text("Xin chào, $_username!", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                subtitle: Text("Vai trò: $_role", style: const TextStyle(color: Colors.grey)),
              ),
            ),
            const SizedBox(height: 20),
            const Text("Chức năng", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),

            // Lưới chức năng
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                children: [
                  // 1. Nút ĐIỂM DANH (Admin KHÔNG thấy)
                  if (_role != 'Admin')
                    _buildMenuCard(
                        icon: Icons.fingerprint,
                        title: "Điểm danh",
                        color: Colors.green,
                        onTap: () {
                          // [UPDATE] Gọi menu chọn thay vì vào thẳng QR
                          _showAttendanceOptions();
                        }
                    ),

                  // 2. Nút LỊCH SỬ
                  _buildMenuCard(
                      icon: Icons.history,
                      title: "Lịch sử",
                      color: Colors.orange,
                      onTap: () {
                        Navigator.push(context, MaterialPageRoute(builder: (context) => const HistoryScreen()));
                      }
                  ),

                  // 3. Nút QUẢN LÝ NHÂN VIÊN (Chỉ Admin & Manager thấy)
                  if (_role == 'Admin' || _role == 'Manager')
                    _buildMenuCard(
                        icon: Icons.people,
                        title: "DS Nhân viên",
                        color: Colors.blue,
                        onTap: () {
                          Navigator.push(context, MaterialPageRoute(builder: (context) => const EmployeeListScreen()));
                        }
                    ),

                  // 4. Nút QUẢN LÝ PHÒNG BAN (Chỉ Admin thấy)
                  if (_role == 'Admin')
                    _buildMenuCard(
                        icon: Icons.apartment,
                        title: "QL Phòng ban",
                        color: Colors.purple,
                        onTap: () {
                          Navigator.push(context, MaterialPageRoute(builder: (context) => const DepartmentScreen()));
                        }
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          UserAccountsDrawerHeader(
            accountName: Text(_username),
            accountEmail: Text(_role),
            currentAccountPicture: const CircleAvatar(backgroundColor: Colors.white, child: Icon(Icons.person)),
          ),
          ListTile(
            leading: const Icon(Icons.home),
            title: const Text('Trang chủ'),
            onTap: () => Navigator.pop(context),
          ),

          if (_role == 'Admin')
            ListTile(
              leading: const Icon(Icons.settings),
              title: const Text('Cấu hình hệ thống'),
              onTap: () {},
            ),

          // [MỚI] Nút Bảo mật 2 lớp (Nên để trước nút Đăng xuất)
          ListTile(
            leading: const Icon(Icons.security),
            title: const Text('Bảo mật 2 lớp (2FA)'),
            onTap: () {
              Navigator.pop(context); // Đóng drawer trước
              Navigator.push(context, MaterialPageRoute(builder: (context) => const Setup2FAScreen()));
            },
          ),

          const Divider(),

          // Nút Đăng xuất (Thường để cuối cùng)
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('Đăng xuất'),
            onTap: _logout,
          ),
        ],
      ),
    );
  }

  Widget _buildMenuCard({required IconData icon, required String title, required Color color, required VoidCallback onTap}) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 40, color: color),
            ),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ],
        ),
      ),
    );
  }
}