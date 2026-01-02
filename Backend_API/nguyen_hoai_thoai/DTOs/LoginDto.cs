using System.ComponentModel.DataAnnotations;

namespace nguyen_hoai_thoai.DTOs
{
    public class LoginDto
    {
        [Required]
        public string Username { get; set; }
        [Required]
        public string Password { get; set; }
    }
}