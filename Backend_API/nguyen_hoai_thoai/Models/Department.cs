namespace nguyen_hoai_thoai.Models
{
    public class Department
    {
        public int Id { get; set; }
        public string Name { get; set; } // Tên phòng: IT, Kế toán...
        public string? Location { get; set; } // Vị trí: Tầng 1, Tầng 2...

        // 1 Phòng có nhiều nhân viên (Optional - để navigation)
        // public ICollection<AppUser> Users { get; set; } 
    }
}