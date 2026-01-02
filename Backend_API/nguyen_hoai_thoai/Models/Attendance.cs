using System.ComponentModel.DataAnnotations.Schema;

namespace nguyen_hoai_thoai.Models
{
    public class Attendance
    {
        public int Id { get; set; }

        public DateTime CheckInTime { get; set; } // Giờ vào
        public DateTime? CheckOutTime { get; set; } // Giờ ra (có thể null nếu chưa về)

        public string DateString { get; set; } // Lưu ngày dạng string "2023-12-30" để dễ query

        public string Status { get; set; } // "Đúng giờ", "Đi muộn", "Về sớm"
        public string Method { get; set; } // "QR Code", "FaceID", "Wifi"

        // Liên kết với Nhân viên (Ai chấm công?)
        public string UserId { get; set; }

        [ForeignKey("UserId")]
        public AppUser User { get; set; }
    }
}