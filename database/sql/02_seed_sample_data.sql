-- ============================================================================
-- SmartOJT Core 17-Table Sample Seed Data (MySQL 8.0)
-- Run AFTER 01_schema_mysql8.sql to test business queries & API endpoints.
-- ============================================================================

USE `smartojt`;
SET NAMES utf8mb4;

START TRANSACTION;

-- 1. University Users (ADMIN, OJT_COORDINATOR, LECTURER)
INSERT INTO `user` (`id`, `company_id`, `email`, `password_hash`, `full_name`, `phone`, `role`, `is_active`)
VALUES
  (1, NULL, 'admin@uni.edu.vn',       '$2a$12$demoHashAdmin000000000000000000000000000000000000', 'System Administrator', '0901000001', 'ADMIN',           TRUE),
  (2, NULL, 'coordinator@uni.edu.vn', '$2a$12$demoHashCoord000000000000000000000000000000000000', 'Tran Thi Dieu',        '0901000002', 'OJT_COORDINATOR', TRUE),
  (3, NULL, 'lecturer.hoa@uni.edu.vn','$2a$12$demoHashLectr000000000000000000000000000000000000', 'Nguyen Van Hoa',       '0901000003', 'LECTURER',        TRUE);

-- 2. Partner Companies (1 Approved, 1 Pending)
INSERT INTO `company` (
  `id`, `tax_code`, `name`, `website`, `contact_email`, `contact_phone`, `ojt_address`,
  `work_start_time`, `work_end_time`, `checkin_window_start`, `checkout_window_end`,
  `approval_status`, `reviewed_by`, `reviewed_at`
)
VALUES
  (1, '0301234567', 'FPT Software HCM', 'https://fptsoftware.com', 'hr.hcm@fsoft.com.vn', '02873007300',
   'Lot T2, D1 Street, Saigon Hi-Tech Park, Thu Duc City, HCMC',
   '08:00:00', '17:30:00', '06:30:00', '21:00:00', 'APPROVED', 2, '2026-05-02 10:00:00'),
  (2, '0319876543', 'KMS Technology Vietnam', 'https://kms-technology.com', 'talent@kms.com', '02838119977',
   '290/26 Nam Ky Khoi Nghia, District 3, HCMC',
   '08:30:00', '18:00:00', '07:00:00', '21:00:00', 'PENDING', NULL, NULL);

-- 3. Company Users (COMPANY_REP & MENTOR) & Student Users
INSERT INTO `user` (`id`, `company_id`, `email`, `password_hash`, `full_name`, `phone`, `role`, `is_active`)
VALUES
  (4, 1,    'hr@fsoft.com.vn',         '$2a$12$demoHashCompR000000000000000000000000000000000000', 'Le Hoang Lan (HR)',     '0902000001', 'COMPANY_REP', TRUE),
  (5, 1,    'mentor.minh@fsoft.com.vn','$2a$12$demoHashMentr000000000000000000000000000000000000', 'Pham Quang Minh',       '0902000002', 'MENTOR',      TRUE),
  (6, NULL, 'datvtse185059@fpt.edu.vn','$2a$12$demoHashStud1000000000000000000000000000000000000', 'Vo Tan Dat',            '0903000001', 'STUDENT',     TRUE),
  (7, NULL, 'annvse185100@fpt.edu.vn', '$2a$12$demoHashStud2000000000000000000000000000000000000', 'Nguyen Van An',         '0903000002', 'STUDENT',     TRUE),
  (8, NULL, 'binhltse185200@fpt.edu.vn','$2a$12$demoHashStud300000000000000000000000000000000000', 'Le Thanh Binh',         '0903000003', 'STUDENT',     TRUE);

-- 4. Student Profiles (1:1 with STUDENT users)
INSERT INTO `student_profile` (`user_id`, `student_code`, `major`, `cohort`, `rfid_uid`, `default_cv_url`)
VALUES
  (6, 'SE185059', 'Software Engineering', 'K18', 'A4F92C11', 'https://storage.smartojt.edu.vn/cv/SE185059_default.pdf'),
  (7, 'SE185100', 'Software Engineering', 'K18', 'B81E4D22', 'https://storage.smartojt.edu.vn/cv/SE185100_default.pdf'),
  (8, 'SE185200', 'Information Assurance','K18', NULL,       'https://storage.smartojt.edu.vn/cv/SE185200_default.pdf');

-- 5. OJT Term
INSERT INTO `ojt_term` (
  `id`, `code`, `name`, `start_date`, `end_date`, `registration_deadline`, `final_report_deadline`,
  `max_applications`, `min_attendance_rate`, `required_weekly_logs`,
  `late_log_grace_days`, `max_unexcused_absences`, `kiosk_offline_threshold_mins`, `status`, `created_by`
)
VALUES
  (1, 'OJT-2026-SUM', 'Summer 2026 OJT Term', '2026-06-01', '2026-08-31',
   '2026-05-25 23:59:59', '2026-09-05 23:59:59',
   3, 80.00, 12, 2, 3, 5, 'ONGOING', 2);

-- 6. Term Student Roster (3 students enrolled; student 8 will remain unplaced for testing)
INSERT INTO `term_student` (`id`, `term_id`, `student_id`, `eligibility_status`, `imported_by`)
VALUES
  (1, 1, 6, 'ELIGIBLE', 1),
  (2, 1, 7, 'ELIGIBLE', 1),
  (3, 1, 8, 'ELIGIBLE', 1);

-- 7. Job Positions
INSERT INTO `job_position` (
  `id`, `term_id`, `company_id`, `title`, `description`, `requirements`,
  `quota`, `work_location`, `approval_status`, `reviewed_by`, `reviewed_at`, `created_by`
)
VALUES
  (1, 1, 1, '.NET Backend Intern',
   'Build RESTful APIs with ASP.NET Core 10, EF Core 10, MySQL 8.0 and SignalR.',
   'Solid OOP, C#, SQL fundamentals, Git workflow.',
   3, 'F-Town 1, Saigon Hi-Tech Park, Thu Duc City', 'APPROVED', 2, '2026-05-05 14:00:00', 4),
  (2, 1, 1, 'Embedded IoT Intern (ESP32)',
   'Develop ESP32 firmware with RFID RC522, TOTP display and MQTT Mosquitto.',
   'C/C++, FreeRTOS or Arduino/ESP-IDF basics.',
   2, 'F-Town 2, Saigon Hi-Tech Park, Thu Duc City', 'APPROVED', 2, '2026-05-05 14:15:00', 4);

-- 8. Applications
INSERT INTO `application` (
  `id`, `position_id`, `student_id`, `cv_url`, `cover_note`, `status`, `reviewed_by`, `reviewed_at`, `applied_at`
)
VALUES
  (1, 1, 6, 'https://storage.smartojt.edu.vn/cv/SE185059_dotnet.pdf', 'Passionate about .NET 10 backend architecture.', 'OFFER_ACCEPTED', 4, '2026-05-12 09:30:00', '2026-05-10 08:00:00'),
  (2, 2, 7, 'https://storage.smartojt.edu.vn/cv/SE185100_iot.pdf',    'Experienced with ESP32 and MQTT.',               'OFFER_ACCEPTED', 4, '2026-05-12 10:00:00', '2026-05-10 09:15:00'),
  (3, 1, 8, 'https://storage.smartojt.edu.vn/cv/SE185200_default.pdf','Looking for backend OJT opportunity.',           'APPLIED',        NULL, NULL,               '2026-05-15 11:00:00');

-- 9. Placements (Students 6 & 7 placed; Student 8 still unplaced)
INSERT INTO `placement` (
  `id`, `application_id`, `term_id`, `student_id`, `company_id`, `position_id`,
  `mentor_id`, `lecturer_id`, `start_date`, `end_date`, `status`, `mentor_confirmed_at`
)
VALUES
  (1, 1, 1, 6, 1, 1, 5, 3, '2026-06-01', '2026-08-31', 'COMPLETED', '2026-08-30 17:00:00'),
  (2, 2, 1, 7, 1, 2, 5, 3, '2026-06-01', '2026-08-31', 'ACTIVE',    NULL);

-- 10. IoT Kiosks
INSERT INTO `kiosk` (
  `id`, `company_id`, `device_code`, `name`, `site_location`, `totp_secret`,
  `totp_step_seconds`, `connection_status`, `firmware_version`, `last_heartbeat_at`, `is_active`, `registered_by`
)
VALUES
  (1, 1, 'ESP32-FSOFT-FT1-01', 'F-Town 1 Main Lobby Kiosk', 'Floor 1 Reception, F-Town 1',
   'JBSWY3DPEHPK3PXPJBSWY3DPEHPK3PXP', 30, 'ONLINE',  'v1.2.0', NOW(), TRUE, 1),
  (2, 1, 'ESP32-FSOFT-FT2-01', 'F-Town 2 Gate B Kiosk',     'Floor 1 Gate B, F-Town 2',
   'KRSXG5CTMVRXEZLUKRSXG5CTMVRXEZLU', 30, 'OFFLINE', 'v1.2.0', DATE_SUB(NOW(), INTERVAL 15 MINUTE), TRUE, 1);

-- 11. Attendance Requests (1 Approved Correction, 1 Approved Leave, 1 Pending Leave)
INSERT INTO `attendance_request` (
  `id`, `placement_id`, `request_type`, `target_date`, `end_date`,
  `correction_check_type`, `proposed_recorded_at`, `reason`, `evidence_file_url`,
  `status`, `reviewed_by`, `reviewed_at`, `review_comment`
)
VALUES
  (1, 1, 'ATTENDANCE_CORRECTION', '2026-06-02', NULL, 'CHECK_OUT', '2026-06-02 17:35:00',
   'Forgot to tap RFID card when leaving with project team.',
   'https://storage.smartojt.edu.vn/evidence/req1_gate_pass.pdf',
   'APPROVED', 5, '2026-06-03 09:00:00', 'Confirmed intern stayed until 17:35.'),
  (2, 1, 'LEAVE', '2026-06-04', '2026-06-04', NULL, NULL,
   'Medical appointment at university hospital.',
   'https://storage.smartojt.edu.vn/evidence/req2_medical.pdf',
   'APPROVED', 5, '2026-06-03 15:00:00', 'Approved 1-day excused leave.'),
  (3, 2, 'LEAVE', '2026-06-10', '2026-06-11', NULL, NULL,
   'Attending mandatory university defense seminar.',
   NULL, 'PENDING', NULL, NULL, NULL);

-- 12. Attendance Records (Online RFID, Rotating QR, Offline RFID Sync, Manual Correction)
INSERT INTO `attendance_record` (
  `id`, `placement_id`, `kiosk_id`, `correction_request_id`, `idempotency_key`,
  `work_date`, `check_type`, `method`, `recorded_at`, `synced_at`, `is_offline_sync`
)
VALUES
  (1, 1, 1,    NULL, 'ESP32-FT1-20260601-075510-A4F92C11', '2026-06-01', 'CHECK_IN',  'RFID',              '2026-06-01 07:55:10', '2026-06-01 07:55:11', FALSE),
  (2, 1, 1,    NULL, 'QR-FT1-20260601-173205-U6',          '2026-06-01', 'CHECK_OUT', 'QR',                '2026-06-01 17:32:05', '2026-06-01 17:32:05', FALSE),
  (3, 1, 1,    NULL, 'ESP32-FT1-20260602-075800-A4F92C11', '2026-06-02', 'CHECK_IN',  'RFID',              '2026-06-02 07:58:00', '2026-06-02 09:40:00', TRUE),
  (4, 1, NULL, 1,    'CORR-REQ-1-CHECK_OUT',               '2026-06-02', 'CHECK_OUT', 'MANUAL_CORRECTION', '2026-06-02 17:35:00', '2026-06-03 09:00:00', FALSE),
  (5, 2, 1,    NULL, 'ESP32-FT1-20260602-080112-B81E4D22', '2026-06-02', 'CHECK_IN',  'RFID',              '2026-06-02 08:01:12', '2026-06-02 08:01:13', FALSE);

-- 13. Weekly Logs
INSERT INTO `weekly_log` (
  `id`, `placement_id`, `week_number`, `week_start_date`, `week_end_date`,
  `tasks_done`, `working_hours`, `learning_outcomes`, `status`, `mentor_comment`, `reviewed_by`, `reviewed_at`
)
VALUES
  (1, 1, 1, '2026-06-01', '2026-06-07',
   'Set up .NET 10 Web API solution, configured EF Core 10 MySQL migrations and JWT auth.',
   38.50, 'Learned EF Core 10 entity configurations and multi-tenant query filters.',
   'APPROVED', 'Great onboarding speed and clean code structure.', 5, '2026-06-08 10:30:00'),
  (2, 2, 1, '2026-06-01', '2026-06-07',
   'Tested RC522 SPI wiring and DS3231 RTC synchronization on ESP32.',
   40.00, 'Understood LittleFS ring buffer design for offline RFID events.',
   'SUBMITTED', NULL, NULL, NULL);

-- 14. Operational Alerts
INSERT INTO `alert` (
  `id`, `alert_type`, `severity`, `placement_id`, `kiosk_id`, `dedup_key`,
  `title`, `message`, `reference_date`, `status`, `resolved_by`, `resolved_at`
)
VALUES
  (1, 'MISSING_CHECKOUT', 'WARNING',  2,    NULL, 'MISSING_CHECKOUT:P2:2026-06-02',
   'Missing Check-Out Record', 'Student SE185100 checked in on 2026-06-02 without checking out.',
   '2026-06-02', 'OPEN', NULL, NULL),
  (2, 'KIOSK_OFFLINE',    'CRITICAL', NULL, 2,    'KIOSK_OFFLINE:K2:2026-06-02',
   'IoT Kiosk Offline > 5 Minutes', 'Kiosk ESP32-FSOFT-FT2-01 missed heartbeat for over 5 minutes.',
   '2026-06-02', 'OPEN', NULL, NULL);

-- 15. Mentor Evaluations (MIDTERM & FINAL for Placement 1)
INSERT INTO `evaluation` (
  `id`, `placement_id`, `eval_type`, `mentor_id`,
  `attitude_score`, `technical_score`, `teamwork_score`, `total_score`, `overall_comment`
)
VALUES
  (1, 1, 'MIDTERM', 5, 9.00, 8.50, 9.00, 8.83, 'Proactive attitude, solid grasp of ASP.NET Core and MySQL optimization.'),
  (2, 1, 'FINAL',   5, 9.50, 9.00, 9.50, 9.33, 'Delivered production-quality IoT attendance sync APIs ahead of schedule.');

-- 16. Final OJT Report & Lecturer Grade (Placement 1)
INSERT INTO `final_report` (
  `id`, `placement_id`, `report_file_url`, `student_note`,
  `final_score`, `pass_status`, `lecturer_feedback`, `graded_by`, `graded_at`
)
VALUES
  (1, 1, 'https://storage.smartojt.edu.vn/reports/SE185059_final_report.pdf',
   'Final OJT report covering backend API design and offline-first kiosk integration.',
   9.20, 'PASSED', 'Excellent technical depth, thorough attendance rate and strong mentor evaluations.',
   3, '2026-09-02 16:00:00');

-- 17. Completion Certificate with Public Verification QR Token (Placement 1)
INSERT INTO `completion_certificate` (
  `id`, `placement_id`, `certificate_no`, `verify_token`, `pdf_url`, `issued_by`, `is_revoked`
)
VALUES
  (1, 1, 'CERT-2026-SUM-0001', '550e8400-e29b-41d4-a716-446655440000',
   'https://storage.smartojt.edu.vn/certificates/CERT-2026-SUM-0001.pdf', 2, FALSE);

-- 18. Immutable Audit Logs
INSERT INTO `audit_log` (`id`, `actor_id`, `action`, `entity_name`, `entity_id`, `old_value`, `new_value`, `ip_address`)
VALUES
  (1, 5, 'ATTENDANCE_CORRECTED', 'attendance_record', '4',
   NULL,
   JSON_OBJECT('placement_id', 1, 'work_date', '2026-06-02', 'check_type', 'CHECK_OUT', 'method', 'MANUAL_CORRECTION'),
   '10.10.12.45'),
  (2, 3, 'GRADE_PUBLISHED', 'final_report', '1',
   JSON_OBJECT('final_score', NULL, 'pass_status', 'PENDING'),
   JSON_OBJECT('final_score', 9.20, 'pass_status', 'PASSED'),
   '172.16.0.20'),
  (3, 2, 'CERTIFICATE_ISSUED', 'completion_certificate', '1',
   NULL,
   JSON_OBJECT('certificate_no', 'CERT-2026-SUM-0001', 'verify_token', '550e8400-e29b-41d4-a716-446655440000'),
   '172.16.0.10');

COMMIT;
