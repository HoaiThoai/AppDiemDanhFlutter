using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using nguyen_hoai_thoai.Models;
using nguyen_hoai_thoai.DTOs; // Nhớ có dòng này để dùng CheckInDto
using System.Security.Claims;

namespace nguyen_hoai_thoai.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    [Authorize] // Bắt buộc phải đăng nhập mới được gọi API này
    public class AttendanceApiController : ControllerBase
    {
        private readonly ApplicationDbContext _context;

        public AttendanceApiController(ApplicationDbContext context)
        {
            _context = context;
        }

        // 1. Điểm danh (POST: api/AttendanceApi/checkin)
        // [UPDATE] Sửa tham số nhận vào là CheckInDto để lấy được Method (QR hay Vân tay)
        [HttpPost("checkin")]
        public async Task<IActionResult> CheckIn([FromBody] CheckInDto request)
        {
            // Kiểm tra mã QR có đúng là mã của công ty không?
            // (Giả sử mã bí mật là "DIEM_DANH_HOAI_THOAI")
            if (request.Code != "DIEM_DANH_HOAI_THOAI")
            {
                return BadRequest(new { message = "Mã xác thực không hợp lệ!" });
            }

            // Lấy ID của nhân viên đang đăng nhập từ Token
            var userId = User.FindFirst("userId")?.Value;
            if (userId == null) return Unauthorized();

            // Kiểm tra hôm nay đã điểm danh chưa? (Tùy chọn)
            var today = DateTime.Now.ToString("yyyy-MM-dd");
            var exists = await _context.Attendances.AnyAsync(a => a.UserId == userId && a.DateString == today);

            if (exists)
            {
                return BadRequest(new { message = "Hôm nay bạn đã điểm danh rồi!" });
            }

            // Lưu vào Database
            var record = new Attendance
            {
                UserId = userId,
                CheckInTime = DateTime.Now,
                DateString = today,
                Method = request.Method, // [UPDATE] Lưu phương thức từ Client gửi lên
                Status = DateTime.Now.Hour > 9 ? "Đi muộn" : "Đúng giờ" // Ví dụ: Sau 9h là muộn
            };

            _context.Attendances.Add(record);
            await _context.SaveChangesAsync();

            return Ok(new { message = $"Điểm danh bằng {request.Method} thành công!", time = DateTime.Now });
        }

        // 2. Xem lịch sử của chính mình (GET: api/AttendanceApi/my-history)
        [HttpGet("my-history")]
        public async Task<ActionResult<IEnumerable<Attendance>>> GetMyHistory()
        {
            var userId = User.FindFirst("userId")?.Value;

            return await _context.Attendances
                                 .Where(a => a.UserId == userId)
                                 .OrderByDescending(a => a.CheckInTime) // Mới nhất lên đầu
                                 .ToListAsync();
        }

        // 3. Xem toàn bộ lịch sử (Dành cho Admin/Manager) (GET: api/AttendanceApi/all-history)
        [HttpGet("all-history")]
        [Authorize(Roles = "Admin,Manager")] // Chỉ Admin và Manager được gọi
        public async Task<ActionResult<IEnumerable<dynamic>>> GetAllHistory()
        {
            // Join bảng Attendance với bảng User để lấy tên nhân viên
            var query = from a in _context.Attendances
                        join u in _context.Users on a.UserId equals u.Id
                        orderby a.CheckInTime descending // Mới nhất lên đầu
                        select new
                        {
                            Id = a.Id,
                            EmployeeName = u.FullName ?? u.UserName, // Lấy tên hiển thị
                            CheckInTime = a.CheckInTime,
                            Status = a.Status,
                            Method = a.Method
                        };

            return await query.ToListAsync();
        }
    }
}