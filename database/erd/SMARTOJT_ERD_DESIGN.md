# Thiết kế ERD & Kiến trúc CSDL SmartOJT — Bản Chuẩn 3NF (UUIDv7, UTC, Stateful JWT & CHECK Constraints)

> **Target Stack:** MySQL 8.0 (`utf8mb4_0900_ai_ci`, `time_zone = '+00:00'`) + ASP.NET Core 10 + EF Core 10 (`MySql.EntityFrameworkCore`) + SignalR + ESP32 IoT Kiosk
>
> **Bản PDF Vector 3 trang (ERD + Foreign Keys + 16 Enums):** [**`smartojt_erd.pdf`**](./smartojt_erd.pdf)

[![SmartOJT ERD](./smartojt_erd.jpg)](./smartojt_erd.pdf)

---

## 1. Tổng hợp 6 Nâng cấp Kiến trúc theo Review của Mentor

1. **Toàn bộ Khóa chính & Khóa ngoại dùng UUID (`char(36)`)**:
   - Loại bỏ hoàn toàn `int` / `bigint AUTO_INCREMENT` để chống lỗi đoán ID (**IDOR / Enumeration Attack**) và hỗ trợ tạo ID phân tán.
   - Trên **.NET 10**, toàn bộ Entity sinh khóa bằng **`Guid.CreateVersion7()`** (UUIDv7 có thứ tự thời gian giúp B-Tree Index của MySQL InnoDB insert tuần tự, không bị phân mảnh trang nhớ như UUIDv4).
2. **Tách bảng Phân quyền (`user_role` dùng `ENUM`) & Bảng Vai trò Chuyên biệt (Subtypes)**:
   - Bảng `user` trở thành bảng định danh thuần khiết (**không** lưu `role`, **không** lưu `company_id`).
   - Bảng **`user_role`** quản lý vai trò bằng cột `role` kiểu **`ENUM`** đồng bộ trực tiếp với C# `enum RoleType` (không tạo bảng danh mục `roles` để tránh hardcode dữ liệu tên role trong DB, đồng thời cho phép 1 Giảng viên kiêm nhiệm `OJT_COORDINATOR`).
   - Tách 3 bảng hồ sơ chuyên biệt 1:1 với `user`: **`student_profile`**, **`lecturer_profile`**, và **`company_member`** (gắn `company_id NOT NULL` cho `COMPANY_REP` & `MENTOR`). Các khóa ngoại nghiệp vụ (`placement.mentor_id`, `placement.lecturer_id`, `application.student_id`) trỏ trực tiếp vào bảng vai trò tương ứng thay vì trỏ chung vào `user`.
3. **Quản lý Phiên đăng nhập cho JWT (`user_session`)**:
   - Khắc phục nhược điểm của *stateless JWT* bằng bảng **`user_session`** lưu `id` (nhúng vào claim `sid`/`jti` của JWT), `refresh_token_hash` (SHA-256), `device_info`, `ip_address`, `expires_at_utc`, `last_active_at_utc`, `revoked_at_utc`, `revoked_reason`.
   - Hỗ trợ **Refresh Token Rotation**, thu hồi phiên tức thì khi Logout / đổi mật khẩu / khóa tài khoản.
4. **Triệt tiêu 100% Cột Lưu trùng & Cột Dẫn xuất (Strict 3NF)**:
   - **`placement`**: Xóa 4 cột trùng `term_id`, `student_id`, `company_id`, `position_id` (truy xuất chuẩn 3NF qua `application_id` → `application` → `job_position`).
   - **`attendance_record`**: Xóa `work_date` (trùng với ngày trong `recorded_at_utc`).
   - **`weekly_log`**: Xóa `week_start_date`, `week_end_date` (tính trực tiếp từ `placement.start_date` + `week_number`).
   - **`evaluation`**: Xóa `total_score` lưu cứng (tính động từ 3 đầu điểm `attitude_score`, `technical_score`, `teamwork_score`).
   - **`job_position`**: Cho phép `work_location` nhận `NULL` khi dùng chung địa chỉ mặc định `company.ojt_address`.
5. **Hệ thống 24 `CHECK Constraints` thực thi ở tầng MySQL 8.0**:
   - Khai báo trực tiếp trong khối `checks {}` của DBML và biên dịch ra `CONSTRAINT chk_... CHECK (...)` trong DDL: kiểm soát điểm số (`0..10`), tỷ lệ chuyên cần (`0..100`), `quota > 0`, thứ tự ngày bắt đầu/kết thúc, và tính toàn vẹn chéo trên `attendance_record` (`MANUAL_CORRECTION` vs `RFID`/`QR`), `attendance_request`, `alert`, `final_report`, `completion_certificate`, `user_session`.
6. **Chuẩn hóa Múi giờ UTC (`*_utc` + `UTC_TIMESTAMP()`)**:
   - Mọi cột thời điểm đều mang hậu tố **`_utc`**, dùng `DEFAULT (UTC_TIMESTAMP())` và khóa `SET time_zone = '+00:00'` trên kết nối MySQL (tránh giới hạn năm 2038 của kiểu `TIMESTAMP` 32-bit mà vẫn đảm bảo 100% UTC xuyên suốt ESP32 RTC → Backend .NET 10 → MySQL 8.0).

---

## 2. Danh mục 21 Bảng theo 5 Phân hệ (`TableGroup`)

| TableGroup | Tên bảng | Loại thực thể (ERD) | Khóa chính (UUID) | Ràng buộc Unique (UK) nổi bật |
| :--- | :--- | :--- | :--- | :--- |
| **Core_Identity** | `user` | Strong Entity | `id` | `(email)` |
| **Core_Identity** | `user_role` | Associative / Role Assignment | `id` | `(user_id, role)` |
| **Core_Identity** | `user_session` | Session / Refresh Token Entity | `id` | `(refresh_token_hash)` |
| **Core_Identity** | `student_profile` | Role Subtype (1:1 `user`) | `user_id` (PK, FK) | `(student_code)`, `(rfid_uid)` |
| **Core_Identity** | `lecturer_profile` | Role Subtype (1:1 `user`) | `user_id` (PK, FK) | `(lecturer_code)` |
| **Core_Identity** | `company` | Strong Entity | `id` | `(tax_code)` |
| **Core_Identity** | `company_member` | Role Subtype (1:1 `user`) | `user_id` (PK, FK) | — |
| **Core_Identity** | `audit_log` | Immutable Event Entity | `id` | — |
| **Recruitment_Placement** | `ojt_term` | Strong Entity | `id` | `(code)` |
| **Recruitment_Placement** | `term_student` | Associative (`ojt_term` × `student_profile`) | `id` | `(term_id, student_id)` |
| **Recruitment_Placement** | `job_position` | Strong Entity | `id` | — |
| **Recruitment_Placement** | `application` | Associative (`job_position` × `student_profile`) | `id` | `(position_id, student_id)` |
| **Recruitment_Placement** | `placement` | Core 3NF Entity (1:1 `application`) | `id` | `(application_id)` |
| **IoT_Attendance** | `kiosk` | Strong Entity | `id` | `(device_code)` |
| **IoT_Attendance** | `attendance_record` | Strong Event Entity | `id` | `(idempotency_key)`, `(correction_request_id)` |
| **Tracking_Alerts** | `weekly_log` | Weak Entity (phụ thuộc `placement`) | `id` | `(placement_id, week_number)` |
| **Tracking_Alerts** | `attendance_request` | Strong Entity | `id` | — |
| **Tracking_Alerts** | `alert` | Strong Incident Entity | `id` | `(dedup_key)` |
| **Evaluation_Grading** | `evaluation` | Strong Entity | `id` | `(placement_id, eval_type)` |
| **Evaluation_Grading** | `final_report` | Weak 1:1 Entity (phụ thuộc `placement`) | `id` | `(placement_id)` |
| **Evaluation_Grading** | `completion_certificate` | Weak 1:1 Entity (phụ thuộc `placement`) | `id` | `(placement_id)`, `(certificate_no)`, `(verify_token)` |

---

## 3. Quy tắc Ánh xạ ASP.NET Core 10 + EF Core 10 (`MySql.EntityFrameworkCore`)

1. **Sinh khóa chính UUIDv7**: Khởi tạo `public Guid Id { get; set; } = Guid.CreateVersion7();` trong Base Entity và cấu hình `.HasColumnType("char(36)")`.
2. **Đảm bảo UTC cho `DateTime`**: Cấu hình global `ValueConverter<DateTime, DateTime>` trong `ConfigureConventions` gắn `DateTime.SpecifyKind(v, DateTimeKind.Utc)` khi đọc từ MySQL và chỉ sử dụng `DateTime.UtcNow` trong toàn bộ Domain/Application layer.
3. **Cấu hình `Enum` & `CheckConstraint`**: Dùng `.HasConversion<string>()` cho toàn bộ enum (bao gồm `user_role.role`) và khai báo đồng bộ `builder.ToTable(t => t.HasCheckConstraint("chk_...", "..."))` trong `IEntityTypeConfiguration<T>`.
