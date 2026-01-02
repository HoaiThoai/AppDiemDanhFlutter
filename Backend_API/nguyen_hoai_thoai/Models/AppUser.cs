using Microsoft.AspNetCore.Identity;

namespace nguyen_hoai_thoai.Models
{
    // Bảng User: Kế thừa IdentityUser để có sẵn Id, UserName, PasswordHash, Email...
    public class AppUser : IdentityUser
    {
        // Thêm các trường riêng của nhân viên
        public string FullName { get; set; } // Họ tên đầy đủ
        public string? EmployeeCode { get; set; } // Mã nhân viên (VD: NV001)

        // Khóa ngoại liên kết với phòng ban (1 nhân viên thuộc 1 phòng)
        public int? DepartmentId { get; set; }
        public Department? Department { get; set; }
        public bool IsHidden { get; set; } = false;
        public bool TwoFactorEnabled { get; set; } = false;
        public string? TwoFactorSecret { get; set; }
    }
}