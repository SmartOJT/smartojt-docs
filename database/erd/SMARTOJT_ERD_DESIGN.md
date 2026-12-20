# Thiết kế ERD & Kiến trúc CSDL SmartOJT — Bản Core 17 Bảng (MySQL 8.0)

> **Target Stack:** MySQL 8.0 + ASP.NET Core 10 + EF Core 10 (`MySql.EntityFrameworkCore`) + SignalR + ESP32 IoT Kiosk

![SmartOJT Core 17-Table ERD](./smartojt_erd.jpg)

---

## 1. Phân loại Thực thể (17 Bảng Core — 5 TableGroups)

Toàn bộ tên bảng dùng **danh từ số ít `snake_case`**, tránh từ khóa bảo lưu của MySQL 8.0 (dùng `job_position` thay cho `position`). Các tính năng ngoài phạm vi (lịch phỏng vấn, AI gợi ý CV, nhận diện khuôn mặt, tích hợp trực tiếp hệ thống đào tạo, chat real-time) được loại bỏ triệt để.

| TableGroup | Tên bảng | Loại thực thể (ERD) | Khóa chính (PK) | Ràng buộc Unique (UK) nổi bật |
| :--- | :--- | :--- | :--- | :--- |
| **Core_Identity** | `company` | Strong Entity | `id` | `(tax_code)` |
| **Core_Identity** | `user` | Strong Entity | `id` | `(email)` |
| **Core_Identity** | `student_profile` | Weak / Subtype (1:1 `user`) | `user_id` (PK, FK) | `(student_code)`, `(rfid_uid)` |
| **Core_Identity** | `audit_log` | Immutable Event Entity | `id` | — |
| **Recruitment_Placement** | `ojt_term` | Strong Entity | `id` | `(code)` |
| **Recruitment_Placement** | `term_student` | Associative (`ojt_term` × `student_profile`) | `id` | `(term_id, student_id)` |
| **Recruitment_Placement** | `job_position` | Strong Entity | `id` | — |
| **Recruitment_Placement** | `application` | Associative (`job_position` × `student_profile`) | `id` | `(position_id, student_id)` |
| **Recruitment_Placement** | `placement` | Core Associative / Strong Entity | `id` | `(application_id)`, `(term_id, student_id)` |
| **IoT_Attendance** | `kiosk` | Strong Entity | `id` | `(device_code)` |
| **IoT_Attendance** | `attendance_record` | Strong Event Entity | `id` | `(idempotency_key)` |
| **Tracking_Alerts** | `weekly_log` | Weak Entity (phụ thuộc `placement`) | `id` | `(placement_id, week_number)` |
| **Tracking_Alerts** | `attendance_request` | Strong Entity | `id` | — |
| **Tracking_Alerts** | `alert` | Strong Incident Entity | `id` | `(dedup_key)` |
| **Evaluation_Grading** | `evaluation` | Strong Entity | `id` | `(placement_id, eval_type)` |
| **Evaluation_Grading** | `final_report` | Weak 1:1 Entity (phụ thuộc `placement`) | `id` | `(placement_id)` |
| **Evaluation_Grading** | `completion_certificate` | Weak 1:1 Entity (phụ thuộc `placement`) | `id` | `(placement_id)`, `(certificate_no)`, `(verify_token)` |

---

## 2. Đặc tả Bản số Hai chiều (Bi-directional Cardinality)

1. **`user` ↔ `student_profile` (`1 : 0..1`)**: Một `user` có **không hoặc một** `student_profile` (chỉ khi `role = 'STUDENT'`); một `student_profile` thuộc về **duy nhất một** `user`.
2. **`company` ↔ `user` (`0..1 : 0..*`)**: Một `company` có **không hoặc nhiều** nhân sự (`COMPANY_REP`, `MENTOR`); tài khoản thuộc phía trường và sinh viên có `company_id = NULL`.
3. **`ojt_term` ↔ `term_student` ↔ `student_profile` (`M:N` đã phân giải)**: Quản lý danh sách sinh viên đủ điều kiện đi thực tập do Admin import Excel theo từng kỳ, phục vụ lọc *unplaced students* và học lại OJT.
4. **`application` ↔ `placement` (`1 : 0..1`)**: Hồ sơ ứng tuyển khi được chốt `OFFER_ACCEPTED` tạo thành đúng một `placement`.
5. **`ojt_term` & `student_profile` ↔ `placement` (`UNIQUE (term_id, student_id)`)**: Mỗi sinh viên có tối đa 1 nơi thực tập trong một kỳ OJT.
6. **`kiosk` ↔ `attendance_record` (`0..1 : 0..*`)**: Bản ghi chấm công từ RFID/QR gắn với `kiosk_id`, riêng chấm công bù (`MANUAL_CORRECTION`) có `kiosk_id = NULL` và nối với `attendance_request` qua `correction_request_id`.
7. **`placement` ↔ `evaluation` (`1 : 0..2`)**: Tối đa 2 phiếu đánh giá (`MIDTERM`, `FINAL`) nhờ `UNIQUE (placement_id, eval_type)` gồm 3 đầu điểm thành phần (`attitude_score`, `technical_score`, `teamwork_score`) và `total_score`.
8. **`placement` ↔ `final_report` & `completion_certificate` (`1 : 0..1`)**: Báo cáo tổng kết chấm bởi Giảng viên và chứng chỉ hoàn thành chứa `verify_token` cho mã QR xác thực công khai.

---

## 3. Thiết kế Chỉ mục theo Access Patterns

| Truy vấn thực tế theo Role / Background Job | Bảng | Composite Index |
| :--- | :--- | :--- |
| **Student** tìm việc làm đã duyệt trong kỳ đang mở | `job_position` | `(term_id, approval_status)` |
| **HR (`COMPANY_REP`)** quản lý vị trí tuyển dụng & Mentor nội bộ | `job_position`, `user` | `(company_id, term_id, approval_status)`, `(company_id, role, is_active)` |
| **Mentor** xem danh sách SV mình hướng dẫn tại công ty | `placement` | `(company_id, mentor_id, status)` |
| **Lecturer** theo dõi tiến độ & chấm điểm SV được phân công | `placement` | `(lecturer_id, term_id, status)` |
| **IoT Ingestion & Student Timesheet** tra cứu công theo ngày | `attendance_record` | `(placement_id, work_date, check_type)` |
| **Background Job** quét Kiosk mất kết nối > 5 phút | `kiosk` | `(connection_status, last_heartbeat_at)` |
| **Dashboard Cảnh báo** lọc sự cố `OPEN` theo SV hoặc Kiosk | `alert` | `(placement_id, status, alert_type)`, `(kiosk_id, status)` |
| **Guest** quét mã QR xác thực chứng nhận thực tập | `completion_certificate` | `UNIQUE (verify_token)` |
| **Admin** tra cứu lịch sử chỉnh sửa điểm / chấm công | `audit_log` | `(entity_name, entity_id, created_at)` |

---

## 4. Quy tắc Ánh xạ ASP.NET Core 10 + EF Core 10 (`MySql.EntityFrameworkCore`)

1. **Cấu hình `Enum`**: Dùng `.HasConversion<string>().HasMaxLength(32)` cho các thuộc tính enum C# để tương thích mượt với `MySql.EntityFrameworkCore` trên EF Core 10.
2. **Độ chính xác `decimal`**: Khai báo `.HasPrecision(5, 2)` cho `min_attendance_rate`, `working_hours`, các cột điểm `evaluation`, và `.HasPrecision(4, 2)` cho `final_report.final_score`.
3. **Cột `JSON` trên `audit_log`**: Map `string? OldValue` / `NewValue` kèm `.HasColumnType("json")` và ghi tự động qua `SaveChangesInterceptor`.
4. **Multi-tenant Global Query Filter**: Áp dụng `HasQueryFilter` theo `CompanyId` trên `JobPosition`, `Placement`, `Kiosk` cho hai role `COMPANY_REP` và `MENTOR`.
