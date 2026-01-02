namespace nguyen_hoai_thoai.DTOs
{
    public class CheckInDto
    {
        public string Code { get; set; } // Mã bí mật ("DIEM_DANH_HOAI_THOAI")
        public string Method { get; set; } // "QR Code" hoặc "Fingerprint"
        public string? Note { get; set; } // Ghi chú thêm (nếu cần)
    }
}