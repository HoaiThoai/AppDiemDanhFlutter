using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using nguyen_hoai_thoai.Models;
using nguyen_hoai_thoai.DTOs; 
using OtpNet;
using Microsoft.AspNetCore.Identity;

namespace nguyen_hoai_thoai.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class TwoFactorApiController : ControllerBase
    {
        private readonly ApplicationDbContext _context;
        private readonly UserManager<AppUser> _userManager;

        public TwoFactorApiController(ApplicationDbContext context, UserManager<AppUser> userManager)
        {
            _context = context;
            _userManager = userManager;
        }

        // 1. Bật 2FA -> Trả về mã QR (Link) để client hiển thị
        [HttpPost("enable")]
        [Authorize]
        public async Task<IActionResult> EnableTwoFactor()
        {
            var userId = User.FindFirst("userId")?.Value;
            var user = await _userManager.FindByIdAsync(userId);
            if (user == null) return Unauthorized();

            // Tạo mã bí mật ngẫu nhiên
            var key = KeyGeneration.GenerateRandomKey(20);
            var base32String = Base32Encoding.ToString(key);

            // Lưu tạm vào DB (chưa bật hẳn, đợi user xác nhận)
            user.TwoFactorSecret = base32String;
            await _userManager.UpdateAsync(user);

            // Tạo link để Client biến thành QR Code
            // Format: otpauth://totp/{Label}?secret={Secret}&issuer={Issuer}
            string label = $"HoaiThoaiApp:{user.Email}";
            string issuer = "HoaiThoaiApp";
            string qrUri = $"otpauth://totp/{label}?secret={base32String}&issuer={issuer}";

            return Ok(new { qrUri = qrUri, secret = base32String });
        }

        // 2. Xác nhận bật 2FA (User nhập code 6 số lần đầu)
        [HttpPost("confirm-enable")]
        [Authorize]
        public async Task<IActionResult> ConfirmEnable([FromBody] string code)
        {
            var userId = User.FindFirst("userId")?.Value;
            var user = await _userManager.FindByIdAsync(userId);
            if (user == null || user.TwoFactorSecret == null) return BadRequest();

            // Check code
            var bytes = Base32Encoding.ToBytes(user.TwoFactorSecret);
            var totp = new Totp(bytes);
            if (totp.VerifyTotp(code, out long timeStepMatched))
            {
                user.TwoFactorEnabled = true; // Chính thức bật
                await _userManager.UpdateAsync(user);
                return Ok(new { message = "Đã bật bảo mật 2 lớp thành công!" });
            }

            return BadRequest(new { message = "Mã xác thực không đúng!" });
        }

        // 3. Tắt 2FA
        [HttpPost("disable")]
        [Authorize]
        public async Task<IActionResult> DisableTwoFactor()
        {
            var userId = User.FindFirst("userId")?.Value;
            var user = await _userManager.FindByIdAsync(userId);
            if (user != null)
            {
                user.TwoFactorEnabled = false;
                user.TwoFactorSecret = null;
                await _userManager.UpdateAsync(user);
            }
            return Ok(new { message = "Đã tắt bảo mật 2 lớp." });
        }
    }
}