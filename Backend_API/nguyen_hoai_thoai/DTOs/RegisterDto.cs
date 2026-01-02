using System.ComponentModel.DataAnnotations;

namespace nguyen_hoai_thoai.DTOs
{
    public class RegisterDto
    {
        [Required]
        public string Username { get; set; }
        [Required]
        public string Password { get; set; }
        [Required]
        public string Email { get; set; }

        public string FullName { get; set; } // Tên đầy đủ
        public string Role { get; set; } = "Employee"; // Mặc định là Nhân viên
        public int? DepartmentId { get; set; }
    }
}