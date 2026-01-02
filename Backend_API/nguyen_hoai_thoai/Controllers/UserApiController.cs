using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.Tokens;
using nguyen_hoai_thoai.DTOs;
using nguyen_hoai_thoai.Models;
using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text;
using OtpNet;
using Google.Apis.Auth;

namespace nguyen_hoai_thoai.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class UserApiController : ControllerBase
    {
        private readonly UserManager<AppUser> _userManager;
        private readonly RoleManager<IdentityRole> _roleManager;
        private readonly IConfiguration _configuration;
        private readonly ApplicationDbContext _context;

        public UserApiController(UserManager<AppUser> userManager, RoleManager<IdentityRole> roleManager, IConfiguration configuration, ApplicationDbContext context)
        {
            _userManager = userManager;
            _roleManager = roleManager;
            _configuration = configuration;
            _context = context;
        }

        // 1. Đăng ký (POST: api/UserApi/register)
        [HttpPost("register")]
        public async Task<IActionResult> Register([FromBody] RegisterDto model)
        {
            // Kiểm tra user tồn tại chưa
            var userExists = await _userManager.FindByNameAsync(model.Username);
            if (userExists != null)
                return StatusCode(StatusCodes.Status500InternalServerError, new { Status = "Error", Message = "User already exists!" });

            AppUser user = new AppUser()
            {
                Email = model.Email,
                SecurityStamp = Guid.NewGuid().ToString(),
                UserName = model.Username,
                FullName = model.FullName
            };

            var result = await _userManager.CreateAsync(user, model.Password);
            if (!result.Succeeded)
                return StatusCode(StatusCodes.Status500InternalServerError, new { Status = "Error", Message = "User creation failed! Please check user details and try again." });

            // Kiểm tra Role có tồn tại chưa, chưa thì tạo mới (Admin, Manager, Employee)
            if (!await _roleManager.RoleExistsAsync(model.Role))
                await _roleManager.CreateAsync(new IdentityRole(model.Role));

            // Gán Role cho User
            await _userManager.AddToRoleAsync(user, model.Role);

            return Ok(new { Status = "Success", Message = "User created successfully!" });
        }

        // 2. Đăng nhập (POST: api/UserApi/login)
        [HttpPost("login")]
        public async Task<IActionResult> Login([FromBody] LoginDto model)
        {
            var user = await _userManager.FindByNameAsync(model.Username);

            // Check Lock (Ẩn/Hiện)
            if (user != null && user.IsHidden)
                return Unauthorized(new { message = "Tài khoản này đã bị khóa/ẩn!" });

            if (user != null && await _userManager.CheckPasswordAsync(user, model.Password))
            {
                // [MỚI] CHECK 2FA (Bảo mật 2 lớp)
                if (user.TwoFactorEnabled)
                {
                    // Trả về mã đặc biệt để Frontend biết đường chuyển màn hình nhập OTP
                    return Ok(new
                    {
                        status = "2FA_REQUIRED",
                        message = "Vui lòng nhập mã từ Google Authenticator",
                        username = user.UserName // Trả về để lát gửi kèm OTP
                    });
                }

                // --- TẠO TOKEN (LOGIC CŨ KHI KHÔNG CÓ 2FA) ---
                var userRoles = await _userManager.GetRolesAsync(user);
                var authClaims = new List<Claim>
                {
                    new Claim(ClaimTypes.Name, user.UserName),
                    new Claim("userId", user.Id),
                    new Claim(JwtRegisteredClaimNames.Jti, Guid.NewGuid().ToString()),
                    new Claim("fullName", user.FullName ?? user.UserName),
                };

                foreach (var userRole in userRoles)
                {
                    authClaims.Add(new Claim(ClaimTypes.Role, userRole));
                    authClaims.Add(new Claim("role", userRole));
                }

                var authSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(_configuration["JWTKey:Secret"]));
                var token = new JwtSecurityToken(
                    issuer: _configuration["JWTKey:ValidIssuer"],
                    audience: _configuration["JWTKey:ValidAudience"],
                    expires: DateTime.Now.AddHours(24),
                    claims: authClaims,
                    signingCredentials: new SigningCredentials(authSigningKey, SecurityAlgorithms.HmacSha256)
                    );

                return Ok(new
                {
                    token = new JwtSecurityTokenHandler().WriteToken(token),
                    expiration = token.ValidTo,
                    role = userRoles.FirstOrDefault()
                });
            }
            return Unauthorized(new { message = "Sai tài khoản hoặc mật khẩu!" });
        }

        // [MỚI] API Xác thực OTP để lấy Token (Login bước 2)
        [HttpPost("login-2fa")]
        public async Task<IActionResult> Login2FA([FromBody] Login2faDto model)
        {
            var user = await _userManager.FindByNameAsync(model.Username);
            if (user == null || !user.TwoFactorEnabled) return Unauthorized();

            // Verify OTP (Sử dụng thư viện OtpNet)
            var bytes = Base32Encoding.ToBytes(user.TwoFactorSecret);
            var totp = new Totp(bytes);

            if (totp.VerifyTotp(model.Code, out long timeStepMatched))
            {
                // CODE ĐÚNG -> TẠO TOKEN (Copy logic tạo token xuống đây)
                var userRoles = await _userManager.GetRolesAsync(user);
                var authClaims = new List<Claim>
                {
                    new Claim(ClaimTypes.Name, user.UserName),
                    new Claim("userId", user.Id),
                    new Claim(JwtRegisteredClaimNames.Jti, Guid.NewGuid().ToString()),
                    new Claim("fullName", user.FullName ?? user.UserName),
                };
                foreach (var userRole in userRoles)
                {
                    authClaims.Add(new Claim(ClaimTypes.Role, userRole));
                    authClaims.Add(new Claim("role", userRole));
                }

                var authSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(_configuration["JWTKey:Secret"]));
                var token = new JwtSecurityToken(
                    issuer: _configuration["JWTKey:ValidIssuer"],
                    audience: _configuration["JWTKey:ValidAudience"],
                    expires: DateTime.Now.AddHours(24),
                    claims: authClaims,
                    signingCredentials: new SigningCredentials(authSigningKey, SecurityAlgorithms.HmacSha256)
                    );

                return Ok(new
                {
                    token = new JwtSecurityTokenHandler().WriteToken(token),
                    expiration = token.ValidTo,
                    role = userRoles.FirstOrDefault()
                });
            }

            return Unauthorized(new { message = "Mã OTP không đúng!" });
        }

        // 3. Lấy danh sách nhân viên (GET: api/UserApi)
        [HttpGet]
        [Authorize(Roles = "Admin,Manager")]
        public async Task<ActionResult<IEnumerable<dynamic>>> GetUsers()
        {
            var usersData = await _context.Users.Select(u => new
            {
                u.Id,
                u.UserName,
                u.Email,
                u.FullName,
                u.IsHidden,
                u.DepartmentId, // Lấy ID phòng
                // Lấy tên phòng ban (Nếu null thì báo "Chưa phân phòng")
                DepartmentName = u.Department != null ? u.Department.Name : "Chưa phân phòng",

                // Lấy Role (Giữ nguyên logic cũ)
                Role = _context.UserRoles.Join(_context.Roles,
                        ur => ur.RoleId,
                        r => r.Id,
                        (ur, r) => new { ur.UserId, r.Name })
                        .Where(x => x.UserId == u.Id)
                        .Select(x => x.Name)
                        .FirstOrDefault() ?? "Employee"
            }).ToListAsync();

            if (!User.IsInRole("Admin"))
            {
                usersData = usersData.Where(u => u.Role != "Admin").ToList();
            }

            return Ok(usersData);
        }

        // 4. Xóa nhân viên (DELETE: api/UserApi/{id})
        [HttpDelete("{id}")]
        [Authorize(Roles = "Admin")]
        public async Task<IActionResult> DeleteUser(string id)
        {
            var user = await _userManager.FindByIdAsync(id);
            if (user == null) return NotFound();

            await _userManager.DeleteAsync(user);
            return NoContent();
        }

        // 5. Cập nhật thông tin nhân viên (PUT: api/UserApi/{id})
        [HttpPut("{id}")]
        [Authorize(Roles = "Admin")]
        public async Task<IActionResult> UpdateUser(string id, [FromBody] RegisterDto model)
        {
            var user = await _userManager.FindByIdAsync(id);
            if (user == null) return NotFound();

            // 1. Cập nhật thông tin cơ bản
            user.FullName = model.FullName;
            user.Email = model.Email;
            user.DepartmentId = model.DepartmentId; // Cập nhật phòng ban

            // 2. Cập nhật Role (Quyền)
            // Lấy role hiện tại
            var currentRoles = await _userManager.GetRolesAsync(user);
            // Xóa hết role cũ
            await _userManager.RemoveFromRolesAsync(user, currentRoles);
            // Thêm role mới
            if (await _roleManager.RoleExistsAsync(model.Role))
            {
                await _userManager.AddToRoleAsync(user, model.Role);
            }
            else
            {
                // Nếu role gửi lên tào lao thì mặc định về Employee
                await _userManager.AddToRoleAsync(user, "Employee");
            }

            await _userManager.UpdateAsync(user);
            return Ok(new { message = "Cập nhật thành công" });
        }

        // 6. Ẩn/Hiện nhân viên (PUT: api/UserApi/toggle-hide/{id})
        [HttpPut("toggle-hide/{id}")]
        [Authorize(Roles = "Admin")]
        public async Task<IActionResult> ToggleHideUser(string id)
        {
            var user = await _userManager.FindByIdAsync(id);
            if (user == null) return NotFound();

            user.IsHidden = !user.IsHidden;

            await _userManager.UpdateAsync(user);
            return Ok(new { message = user.IsHidden ? "Đã ẩn nhân viên" : "Đã kích hoạt lại nhân viên" });
        }

        // 7. Đăng nhập bằng Google (POST: api/UserApi/google-login)
        [HttpPost("google-login")]
        public async Task<IActionResult> GoogleLogin([FromBody] GoogleLoginDto model)
        {
            try
            {
                // 1. Xác thực Token với Google
                var payload = await GoogleJsonWebSignature.ValidateAsync(model.IdToken);

                // 2. Kiểm tra xem Email này đã có trong SQL Server chưa?
                var user = await _userManager.FindByEmailAsync(payload.Email);

                if (user == null)
                {
                    // 3. Nếu chưa có -> TỰ ĐỘNG ĐĂNG KÝ
                    user = new AppUser
                    {
                        UserName = payload.Email,
                        Email = payload.Email,
                        FullName = payload.Name,
                        SecurityStamp = Guid.NewGuid().ToString(),
                        EmailConfirmed = true
                    };

                    // Tạo user với mật khẩu ngẫu nhiên
                    var result = await _userManager.CreateAsync(user, "GoogleAuth@123");

                    if (result.Succeeded)
                    {
                        await _userManager.AddToRoleAsync(user, "Employee"); // Mặc định là nhân viên
                    }
                    else
                    {
                        return BadRequest(new { message = "Lỗi khi tạo tài khoản Google" });
                    }
                }

                // Kiểm tra khóa/ẩn
                if (user.IsHidden)
                    return Unauthorized(new { message = "Tài khoản này đã bị khóa/ẩn!" });

                // 4. CẤP TOKEN (Logic y hệt đăng nhập thường)
                var userRoles = await _userManager.GetRolesAsync(user);
                var authClaims = new List<Claim>
                {
                    new Claim(ClaimTypes.Name, user.UserName),
                    new Claim("userId", user.Id),
                    new Claim(JwtRegisteredClaimNames.Jti, Guid.NewGuid().ToString()),
                    new Claim("fullName", user.FullName ?? user.UserName),
                };
                foreach (var userRole in userRoles)
                {
                    authClaims.Add(new Claim(ClaimTypes.Role, userRole));
                    authClaims.Add(new Claim("role", userRole));
                }

                var authSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(_configuration["JWTKey:Secret"]));
                var token = new JwtSecurityToken(
                    issuer: _configuration["JWTKey:ValidIssuer"],
                    audience: _configuration["JWTKey:ValidAudience"],
                    expires: DateTime.Now.AddHours(24),
                    claims: authClaims,
                    signingCredentials: new SigningCredentials(authSigningKey, SecurityAlgorithms.HmacSha256)
                    );

                return Ok(new
                {
                    token = new JwtSecurityTokenHandler().WriteToken(token),
                    expiration = token.ValidTo,
                    role = userRoles.FirstOrDefault(),
                    message = "Đăng nhập Google thành công!"
                });

            }
            catch (Exception ex)
            {
                return BadRequest(new { message = "Lỗi xác thực Google: " + ex.Message });
            }
        }
    }
}