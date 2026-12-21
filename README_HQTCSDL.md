# ĐỒ ÁN MÔN HỆ QUẢN TRỊ CƠ SỞ DỮ LIỆU (HQTCSDL)
## Hệ Thống Quản Lý Sinh Viên — StudyHub (Kế thừa PHP MVC + MariaDB/MySQL)

---

## 1. Tổng quan kiến trúc nâng cấp
Dự án kế thừa hệ thống quản lý sinh viên PHP MVC thuần (`student-management-system`) và nâng cấp theo chuẩn môn **Hệ Quản Trị Cơ Sở Dữ Liệu** gồm 2 trụ cột chính:
1. **Mô hình phân quyền bảo mật 2 lớp (RBAC)**: Phân quyền thực sự ở tầng HQTCSDL (`CREATE ROLE`, `CREATE USER`, `GRANT`, `SET DEFAULT ROLE`) kết hợp với tầng ứng dụng PHP (`DbConnection.php` kết nối bằng tài khoản MySQL tương ứng với vai trò đang đăng nhập).
2. **25 đối tượng CSDL** chia đều cho **5 thành viên** (mỗi thành viên phụ trách 1 phân hệ và đủ 5 loại: **View, Stored Procedure, Function, Trigger, Transaction**).

---

## 2. Thiết kế Cơ sở dữ liệu (8 bảng chuẩn hóa)
File chính: [`database.sql`](database.sql) (Charset `utf8mb4_unicode_ci`, Engine `InnoDB`).

| STT | Tên bảng | Mô tả | Ràng buộc chính |
| :-: | :--- | :--- | :--- |
| 1 | `users` | Tài khoản đăng nhập (`admin`, `teacher`, `student`) | `UNIQUE(email)`, `ENUM` role |
| 2 | `teachers` | Thông tin giảng viên | `FK(user_id -> users.id)`, `UNIQUE(teacher_code)` |
| 3 | `classes` | Lớp học, sĩ số tối đa & sĩ số hiện tại | `UNIQUE(class_code)`, `CHECK(max_students > 0)`, `FK(advisor_id -> teachers.id)` |
| 4 | `students` | Hồ sơ sinh viên | `FK(user_id -> users.id)`, `FK(class_id -> classes.id)`, `UNIQUE(student_code)` |
| 5 | `subjects` | Danh mục môn học | `UNIQUE(code)`, `CHECK(credits BETWEEN 1 AND 15)` |
| 6 | `teaching_assignments` | Phân công giảng viên dạy môn theo lớp & học kỳ | `UNIQUE(teacher_id, subject_id, class_id, semester)` |
| 7 | `grades` | Điểm học tập theo học kỳ & trạng thái khóa (`open`/`locked`) | `UNIQUE(student_id, subject_id, semester)`, `CHECK(score BETWEEN 0 AND 10)` |
| 8 | `audit_logs` | Nhật ký kiểm toán (lưu giá trị cũ/mới, người thao tác, thời gian) | Index `(table_name, changed_at)` |

---

## 3. Mô hình phân quyền bảo mật (RBAC 2 lớp)

### 3.1. Tầng HQTCSDL (MariaDB 10.4+ / MySQL 8.0+)
| Role MySQL | Tài khoản DB | Mật khẩu DB | Quyền hạn chính (`GRANT`) |
| :--- | :--- | :--- | :--- |
| `role_admin` | `db_admin@localhost` | `Admin@123` | `ALL PRIVILEGES ON studyhub_hqtcsdl.*` |
| `role_teacher` | `db_teacher@localhost` | `Teacher@123` | **Chỉ `SELECT`** trên `students`, `classes`, `subjects`, `teachers`, `teaching_assignments`, `grades` và các View; **mọi thao tác nhập/sửa điểm bắt buộc đi qua Stored Procedure** (`sp_upsert_grade`, `sp_tx_batch_import_grades` có kiểm tra phân công theo lớp, môn, học kỳ). **Bị chặn `INSERT/UPDATE/DELETE` trực tiếp trên `grades`, `students`, `subjects`, `users`, `audit_logs`**. |
| `role_student` | `db_student@localhost` | `Student@123` | **Chỉ `EXECUTE`** trên `sp_get_student_transcript` (xác minh `@app_current_user` khớp email ở tầng CSDL), `sp_change_user_password` (tự xác minh danh tính người gọi), `fn_score_to_letter`, `fn_calc_student_gpa` và `SELECT` trên `v_subject_statistics`. **Bị chặn `SELECT` trên `v_grade_details`, `v_student_overview`, `users`, `audit_logs`, `students`, `grades` và chặn mọi `INSERT/UPDATE/DELETE`**. |

### 3.2. Tài khoản đăng nhập ứng dụng (Seed Data)
| Vai trò | Email | Mật khẩu | DB User tự động kết nối |
| :--- | :--- | :--- | :--- |
| **Admin** | `admin@studyhub.edu.vn` | `admin123` | `db_admin` |
| **Giảng viên** | `gv.minh@studyhub.edu.vn` / `gv.lan@studyhub.edu.vn` | `teacher123` | `db_teacher` |
| **Sinh viên** | `an@studyhub.edu.vn` / `binh@studyhub.edu.vn` | `student123` | `db_student` |

---

## 4. Bảng phân công 5 thành viên × 5 đối tượng = 25 đối tượng CSDL

| Thành viên & Phân hệ | View (5) | Function (5) | Stored Procedure (5) | Trigger (5) | Transaction (5) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **TV1: Sinh viên & Lớp** | `v_student_overview` | `fn_count_students_in_class` | `sp_search_students` | `trg_students_after_insert` *(+2 trigger đồng bộ UPDATE/DELETE)* | `sp_tx_transfer_student_class` |
| **TV2: Môn học & Phân công** | `v_subject_statistics` | `fn_get_subject_pass_rate` | `sp_assign_teacher_subject` | `trg_subjects_before_delete` | `sp_tx_delete_subject_safe` |
| **TV3: Điểm số** | `v_grade_details` | `fn_score_to_letter` | `sp_upsert_grade` | `trg_grades_before_update` | `sp_tx_batch_import_grades` |
| **TV4: Thống kê & Xếp loại** | `v_student_gpa_ranking` | `fn_calc_student_gpa` | `sp_get_class_report` | `trg_grades_after_update_log` | `sp_tx_lock_semester_grades` |
| **TV5: Bảo mật & Audit** | `v_audit_log_report` | `fn_check_teacher_permission` | `sp_get_student_transcript` | `trg_users_before_delete` | `sp_tx_register_student_with_account` |

---

## 5. Hướng dẫn cài đặt & chạy demo
1. Bật **Apache** và **MySQL** trong XAMPP Control Panel.
2. Import file `database.sql` qua phpMyAdmin hoặc dòng lệnh:
   ```bash
   D:\Xampp\mysql\bin\mysql.exe -u root < database.sql
   ```
3. (Tuỳ chọn) Chạy script kiểm thử 25 đối tượng tại `sql/test_dbms.sql`.
4. Truy cập ứng dụng web qua `http://localhost/studyhub-hqtcsdl/public/` và đăng nhập lần lượt bằng 3 tài khoản (Admin, Giảng viên, Sinh viên) để kiểm chứng sự khác biệt về menu, dữ liệu và quyền hạn:
   - Kết nối CSDL trong `DbConnection.php` dùng **nghiêm ngặt** đúng tài khoản role (`db_admin`, `db_teacher`, `db_student`), **không fallback về `root`**.
   - Các đối tượng SQL (View, Stored Procedure, Function, Trigger, Transaction) được tích hợp trực tiếp vào nghiệp vụ (tạo tài khoản đồng bộ hồ sơ, chuyển lớp, nhập điểm theo học kỳ/hàng loạt, chốt sổ điểm, đổi mật khẩu, thống kê GPA, nhật ký hệ thống).
   - Khi cần kiểm thử trực tiếp tầng MariaDB/RBAC, chạy kịch bản tại `sql/test_dbms.sql`.
