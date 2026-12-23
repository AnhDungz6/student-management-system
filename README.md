# STUDYHUB — Hệ Thống Quản Lý Sinh Viên & Điểm Học Tập (SQL Server 2022 + PHP 8.4 Độc Lập)

Đồ án môn **Hệ Quản Trị Cơ Sở Dữ Liệu (HQTCSDL)** (nhánh `sqlserver`) — nâng cấp từ hệ thống StudyHub PHP MVC sang **Microsoft SQL Server 2022 (T-SQL + `PDO_SQLSRV`)** và chạy độc lập hoàn toàn **không phụ thuộc XAMPP, Apache hay MySQL**.

---

## 1. Cấu trúc nhánh GitHub
- `main`: Phiên bản gốc môn Công nghệ Web (PHP + MySQL/XAMPP).
- `sqlserver`: Phiên bản nâng cấp môn HQTCSDL (**PHP 8.4 độc lập + Microsoft SQL Server 2022**).

---

## 2. Hướng dẫn cài đặt & chạy cho các thành viên (1-Click Setup)

### Yêu cầu trước khi cài đặt
- Máy đã cài **SQL Server 2022** (hoặc SQL Server Express) và đã bật **SQL Server and Windows Authentication mode (Mixed Mode)**.
- Có sẵn **Microsoft ODBC Driver 17/18 for SQL Server (64-bit)** và công cụ **`sqlcmd`** *(thường có sẵn khi cài SQL Server / SSMS)*.

### Lần đầu tiên (chỉ làm 1 lần)
1. Clone nhánh `sqlserver` về bất kỳ ổ đĩa nào (`C:`, `D:`, `E:`):
   ```bash
   git clone -b sqlserver https://github.com/AnhDungz6/student-management-system.git StudyHub
   cd StudyHub
   ```
2. Nhấn đúp **`setup.bat`**:
   - Tự kiểm tra môi trường Windows, SQL Server, ODBC Driver, `sqlcmd`, chế độ Mixed Mode & quyền quản trị.
   - Tự tải **PHP 8.4 NTS x64 + Microsoft `PDO_SQLSRV`** vào thư mục cục bộ `runtime/php/` *(không ảnh hưởng các bản PHP khác trên máy)*.
   - Cho chọn SQL Server Instance (`localhost`, `.\SQLEXPRESS`, hoặc tên khác), tự tạo file `.env` cục bộ với mật khẩu riêng và khởi tạo CSDL `StudyHub_HQTCSDL` (**an toàn, không xóa dữ liệu nếu CSDL đã tồn tại**).
3. Nhấn đúp **`start.bat`** → trình duyệt tự mở vào **http://127.0.0.1:8000**.

### Những lần sử dụng tiếp theo
- Chỉ cần nhấn đúp **`start.bat`** (không cần mở XAMPP, Apache hay SSMS).
- Khi muốn kéo code mới nhất từ nhóm:
  ```bash
  git pull origin sqlserver
  ```
- Khi muốn xóa sạch dữ liệu cũ và khởi tạo lại dữ liệu mẫu ban đầu: nhấn đúp **`reset_database.bat`** và gõ `RESET` để xác nhận.

---

## 3. Tài khoản đăng nhập mẫu trên Website
| Vai trò | Email | Mật khẩu | SQL Server Login tương ứng |
| :--- | :--- | :--- | :--- |
| **Quản trị viên** | `admin@studyhub.edu.vn` | `admin123` | `studyhub_admin` (`role_admin`) |
| **Giảng viên** | `gv.minh@studyhub.edu.vn` / `gv.lan@studyhub.edu.vn` | `teacher123` | `studyhub_teacher` (`role_teacher`) |
| **Sinh viên** | `an@studyhub.edu.vn` / `binh@studyhub.edu.vn` | `student123` | `studyhub_student` (`role_student`) |
| *(Xác thực đăng nhập)* | *(Nội bộ)* | *(Trong `.env`)* | `studyhub_auth` (`role_auth`) |

---

## 4. Kiến trúc CSDL & Phân công 5 thành viên (28 đối tượng T-SQL)
Thư mục `sql/` chia thành 10 file module (`01_CreateDatabase.sql` → `10_TestCases.sql`) kèm file tổng hợp `database.sql` tiện mở trên SSMS:

| Thành viên | Phân hệ | View | Function | SP | Trigger | Transaction |
| :--- | :--- | :-: | :-: | :-: | :-: | :-: |
| **Đông (TV1)** | Sinh viên & Lớp học | 1 | 1 | 1 | 3 | 1 |
| **Tú (TV2)** | Môn học & Phân công | 1 | 1 | 1 | 1 | 1 |
| **Long (TV3)** | Quản lý Điểm & Cổng GV | 1 | 1 | 1 | 1 | 1 |
| **Thực (TV4)** | Thống kê, Báo cáo & Chốt điểm | 1 | 1 | 1 | 1 | 1 |
| **Dũng (TV5)** | Bảo mật RBAC, Tài khoản & Cổng SV | 1 | 1 | 2 | 1 | 1 |
| **Tổng** | | **5** | **5** | **6** | **7** | **5** |

---

## 5. Bảo mật & Lưu ý làm việc nhóm
- Không lưu mật khẩu SQL Server trong mã nguồn Git; toàn bộ thông tin kết nối lưu trong `.env` (đã nằm trong `.gitignore`).
- Mỗi thành viên dùng CSDL SQL Server local riêng khởi tạo từ cùng một bộ dữ liệu mẫu. Khi có thay đổi bảng/SP/Trigger, cập nhật file trong `sql/` và đẩy lên nhánh `sqlserver`.
