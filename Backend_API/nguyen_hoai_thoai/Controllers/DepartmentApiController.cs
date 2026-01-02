using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using nguyen_hoai_thoai.Models; // Namespace chứa Models

namespace nguyen_hoai_thoai.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class DepartmentApiController : ControllerBase
    {
        private readonly ApplicationDbContext _context;

        public DepartmentApiController(ApplicationDbContext context)
        {
            _context = context;
        }

        // 1. Lấy danh sách phòng ban (GET: api/DepartmentApi)
        // Ai đăng nhập rồi cũng xem được
        [HttpGet]
        [Authorize]
        public async Task<ActionResult<IEnumerable<Department>>> GetDepartments()
        {
            return await _context.Departments.ToListAsync();
        }

        // 2. Thêm phòng ban (POST: api/DepartmentApi)
        // CHỈ ADMIN MỚI ĐƯỢC THÊM
        [HttpPost]
        [Authorize(Roles = "Admin")]
        public async Task<ActionResult<Department>> PostDepartment(Department department)
        {
            _context.Departments.Add(department);
            await _context.SaveChangesAsync();

            return CreatedAtAction("GetDepartments", new { id = department.Id }, department);
        }

        // 3. Sửa phòng ban (PUT: api/DepartmentApi/5)
        // CHỈ ADMIN MỚI ĐƯỢC SỬA
        [HttpPut("{id}")]
        [Authorize(Roles = "Admin")]
        public async Task<IActionResult> PutDepartment(int id, Department department)
        {
            if (id != department.Id) return BadRequest();

            _context.Entry(department).State = EntityState.Modified;

            try
            {
                await _context.SaveChangesAsync();
            }
            catch (DbUpdateConcurrencyException)
            {
                if (!_context.Departments.Any(e => e.Id == id)) return NotFound();
                else throw;
            }

            return NoContent();
        }

        // 4. Xóa phòng ban (DELETE: api/DepartmentApi/5)
        // CHỈ ADMIN MỚI ĐƯỢC XÓA
        [HttpDelete("{id}")]
        [Authorize(Roles = "Admin")]
        public async Task<IActionResult> DeleteDepartment(int id)
        {
            var department = await _context.Departments.FindAsync(id);
            if (department == null) return NotFound();

            _context.Departments.Remove(department);
            await _context.SaveChangesAsync();

            return NoContent();
        }
    }
}