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
- Nếu đã cài bản cũ, dừng máy chủ PHP rồi chạy lệnh sau trong PowerShell để cập nhật bảng, thủ tục và quyền. Thay localhost bằng tên instance trong .env nếu cần. Script chạy trong một giao dịch, giữ các tài khoản SQL Server và bỏ qua dữ liệu mẫu.

  ```powershell
  powershell -ExecutionPolicy Bypass -File .\scripts\upgrade_database.ps1 -Server localhost
  ```

- Mở lại **start.bat** và đăng nhập lại để nhận phiên mới.
- Khi muốn xóa sạch dữ liệu cũ và khởi tạo lại dữ liệu mẫu ban đầu: nhấn đúp **`reset_database.bat`** và gõ `RESET` để xác nhận.

---

## 3. Tài khoản đăng nhập mẫu trên Website
| Vai trò | Email | Mật khẩu | SQL Server Login tương ứng |
| :--- | :--- | :--- | :--- |
| **Giáo vụ khoa** | `admin@studyhub.edu.vn` | `admin123` | `studyhub_admin` (`role_admin`) |
| **Giảng viên** | `gv.minh@studyhub.edu.vn` / `gv.lan@studyhub.edu.vn` | `teacher123` | `studyhub_teacher` (`role_teacher`) |
| **Sinh viên** | `an@studyhub.edu.vn` / `binh@studyhub.edu.vn` | `student123` | `studyhub_student` (`role_student`) |
| *(Xác thực đăng nhập)* | *(Nội bộ)* | *(Trong `.env`)* | `studyhub_auth` (`role_auth`) |

---

## 4. Đối chiếu yêu cầu môn học

[Đọc báo cáo Word](docs/Bao-cao-StudyHub.docx) · [Sơ đồ 10 bảng](docs/ERD-StudyHub.png) · [Sơ đồ phân quyền](docs/Phan-quyen-StudyHub.png) · [Kịch bản demo và minh chứng](docs/Kich-ban-demo.md)

Mỗi thành viên trình bày một View, một Function, một Stored Procedure, một Trigger và một Transaction. Bảng dưới đây là phân công cho **25 đối tượng chính**. Trong mỗi cột, ghép tiền tố ở tiêu đề với tên trong ô để tìm đối tượng thuộc schema dbo.

| Thành viên | View (v_) | Function (fn_) | Thủ tục (sp_) | Trigger (trg_) | Giao dịch (sp_tx_) |
| --- | --- | --- | --- | --- | --- |
| Đông | student_overview | count_students_in_class | search_students | students_after_update | transfer_student_class |
| Tú | subject_statistics | get_subject_pass_rate | assign_teacher_subject | subjects_before_delete | delete_subject_safe |
| Long | grade_details | score_to_letter | upsert_grade | grades_before_update | batch_import_grades |
| Thực | student_gpa_ranking | calc_student_gpa | get_class_report | grades_after_update_log | lock_semester_grades |
| Dũng | audit_log_report | check_teacher_permission | get_student_transcript | users_before_delete | register_student_with_account |

Các đối tượng bổ sung gồm hai trigger đồng bộ sĩ số lớp hành chính khi thêm/xóa sinh viên, ba trigger bảo vệ học kỳ đã khóa trên điểm, lớp học phần và phân công, thủ tục đổi mật khẩu, thủ tục thêm/rút sinh viên lớp học phần (`sp_change_roster`), năm View lọc phạm vi theo phiên (`v_sections`, `v_section_assignments`, `v_roster`, `v_visible_students`, `v_visible_grades`), hàm tra phiên (`fn_session_user`) và hai thủ tục cấp/thu hồi phiên. Tổng thực tế là **12 bảng, 10 View, 6 Function, 14 Stored Procedure và 10 Trigger** (năm giao dịch ACID đã nằm trong 14 thủ tục).

Thư mục `sql/` chứa các tệp theo thứ tự khởi tạo từ `01` đến `09` (gồm `03b_Sections.sql` cho lớp học phần và danh sách đăng ký). Tệp `database.sql` ghép nội dung các tệp này để tra cứu. Tệp `10_TestCases.sql` chỉ dùng cho kiểm thử. Dùng `setup.bat` khi cài mới để tạo các Login với mật khẩu riêng của máy.

## 5. Phân quyền theo học chế tín chỉ và học kỳ

- PHP kiểm tra quyền truy cập trang. SQL Server kiểm tra mã phiên và người dùng tương ứng. Phiên hết hạn sau tám giờ hoặc khi đăng xuất. Giữ file `.env` và thư mục `runtime/` ngoài Git.
- **Giáo vụ khoa** (tài khoản SQL `studyhub_admin` / `role_admin`) quản lý hồ sơ sinh viên, lớp hành chính, mở lớp học phần, phân công giảng viên, thêm/rút sinh viên (từ nhiều lớp hành chính vào chung một lớp học phần), quản lý tài khoản, xem nhật ký và tạo/chốt học kỳ trong **Quản lý điểm → Học kỳ**. Chốt kỳ sẽ khóa thêm, sửa và xóa điểm, lớp học phần và phân công của cả kỳ đó.
- **Giảng viên** chỉ xem và nhập điểm cho các lớp học phần được phân công khi học kỳ còn mở. Báo cáo phân biệt số sinh viên với lượt điểm và tính tỷ lệ đạt theo lượt. Chuyển lớp hành chính không ảnh hưởng lớp học phần và điểm của các kỳ trước.
- **Sinh viên** chỉ xem các lớp học phần mình tham gia, bảng điểm cá nhân và đổi mật khẩu của chính mình. Tài khoản xác thực nội bộ quản lý phiên qua thủ tục.
- Dữ liệu mẫu và mật khẩu đăng nhập website chỉ phục vụ thực hành trên máy cục bộ.

## 6. Kiểm thử tự động

Sau khi cài đặt, mở PowerShell tại thư mục StudyHub. Tài khoản Windows cần quyền tạo và xóa CSDL thử trên SQL Server. Máy phải có sqlcmd, PHP với PDO_SQLSRV và bốn SQL Login do setup.bat tạo.

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\test_sql.ps1 -Server localhost
```

Thay localhost bằng .\SQLEXPRESS khi dùng instance đó. Script tạo CSDL riêng tên StudyHub_Test_ kèm mã ngẫu nhiên, nạp mẫu, chạy lại bản nâng cấp và kiểm tra PHP cùng SQL. Kết quả thành công có dòng **PASS StudyHub SQL suite**. Khối finally xóa đúng CSDL vừa tạo. Không chạy từng đoạn của 10_TestCases.sql trên CSDL học tập.
