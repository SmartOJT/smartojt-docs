-- ============================================================================
-- SmartOJT Production 3NF Sample Seed Data (MySQL 8.0 - UUIDv7 & UTC)
-- Run AFTER 01_schema_mysql8.sql to test business queries & API endpoints.
-- Uses readable time-ordered UUIDv7 IDs (01978000-xxxx-7000-8000-xxxxxxxxxxxx).
-- ============================================================================

USE `smartojt`;
SET NAMES utf8mb4;
SET time_zone = '+00:00';

START TRANSACTION;

-- 1. Pure Identity Accounts (`user`)
INSERT INTO `user` (`id`, `email`, `password_hash`, `full_name`, `phone`, `is_active`)
VALUES
  ('01978001-0000-7000-8000-000000000001', 'admin@uni.edu.vn',         '$2a$12$demoHashAdmin000000000000000000000000000000000000', 'System Administrator', '0901000001', TRUE),
  ('01978001-0000-7000-8000-000000000002', 'coordinator@uni.edu.vn',   '$2a$12$demoHashCoord000000000000000000000000000000000000', 'Tran Thi Dieu',        '0901000002', TRUE),
  ('01978001-0000-7000-8000-000000000003', 'lecturer.hoa@uni.edu.vn',  '$2a$12$demoHashLectr000000000000000000000000000000000000', 'Nguyen Van Hoa',       '0901000003', TRUE),
  ('01978001-0000-7000-8000-000000000004', 'hr@fsoft.com.vn',          '$2a$12$demoHashCompR000000000000000000000000000000000000', 'Le Hoang Lan',         '0902000001', TRUE),
  ('01978001-0000-7000-8000-000000000005', 'mentor.minh@fsoft.com.vn', '$2a$12$demoHashMentr000000000000000000000000000000000000', 'Pham Quang Minh',      '0902000002', TRUE),
  ('01978001-0000-7000-8000-000000000006', 'datvtse185059@fpt.edu.vn', '$2a$12$demoHashStud1000000000000000000000000000000000000', 'Vo Tan Dat',           '0903000001', TRUE),
  ('01978001-0000-7000-8000-000000000007', 'annvse185100@fpt.edu.vn',  '$2a$12$demoHashStud2000000000000000000000000000000000000', 'Nguyen Van An',        '0903000002', TRUE),
  ('01978001-0000-7000-8000-000000000008', 'binhltse185200@fpt.edu.vn','$2a$12$demoHashStud3000000000000000000000000000000000000', 'Le Thanh Binh',        '0903000003', TRUE);

-- 2. ENUM Role Assignments (`user_role` - note User 2 holds BOTH OJT_COORDINATOR and LECTURER)
INSERT INTO `user_role` (`id`, `user_id`, `role`)
VALUES
  ('01978002-0000-7000-8000-000000000001', '01978001-0000-7000-8000-000000000001', 'ADMIN'),
  ('01978002-0000-7000-8000-000000000002', '01978001-0000-7000-8000-000000000002', 'OJT_COORDINATOR'),
  ('01978002-0000-7000-8000-000000000003', '01978001-0000-7000-8000-000000000002', 'LECTURER'),
  ('01978002-0000-7000-8000-000000000004', '01978001-0000-7000-8000-000000000003', 'LECTURER'),
  ('01978002-0000-7000-8000-000000000005', '01978001-0000-7000-8000-000000000004', 'COMPANY_REP'),
  ('01978002-0000-7000-8000-000000000006', '01978001-0000-7000-8000-000000000005', 'MENTOR'),
  ('01978002-0000-7000-8000-000000000007', '01978001-0000-7000-8000-000000000006', 'STUDENT'),
  ('01978002-0000-7000-8000-000000000008', '01978001-0000-7000-8000-000000000007', 'STUDENT'),
  ('01978002-0000-7000-8000-000000000009', '01978001-0000-7000-8000-000000000008', 'STUDENT');

-- 3. Stateful JWT Sessions (`user_session` - 1 active session, 1 revoked session)
INSERT INTO `user_session` (
  `id`, `user_id`, `refresh_token_hash`, `device_info`, `ip_address`,
  `expires_at_utc`, `last_active_at_utc`, `revoked_at_utc`, `revoked_reason`, `created_at_utc`
)
VALUES
  ('01978003-0000-7000-8000-000000000001', '01978001-0000-7000-8000-000000000006',
   'sha256_9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08',
   'Chrome 142 on Windows 11', '14.161.22.105',
   DATE_ADD(UTC_TIMESTAMP(), INTERVAL 7 DAY), UTC_TIMESTAMP(), NULL, NULL,
   DATE_SUB(UTC_TIMESTAMP(), INTERVAL 1 HOUR)),
  ('01978003-0000-7000-8000-000000000002', '01978001-0000-7000-8000-000000000006',
   'sha256_4b227777d4dd1fc61c6f884f48641d02b4d121d3fd328cb08b5531fcacdabf8a',
   'Safari iOS 19 on iPhone 16', '14.161.22.108',
   DATE_ADD(UTC_TIMESTAMP(), INTERVAL 5 DAY), DATE_SUB(UTC_TIMESTAMP(), INTERVAL 2 HOUR),
   DATE_SUB(UTC_TIMESTAMP(), INTERVAL 2 HOUR), 'USER_LOGOUT',
   DATE_SUB(UTC_TIMESTAMP(), INTERVAL 1 DAY));

-- 4. Partner Companies (`company`)
INSERT INTO `company` (
  `id`, `tax_code`, `name`, `website`, `contact_email`, `contact_phone`, `ojt_address`,
  `work_start_time`, `work_end_time`, `checkin_window_start`, `checkout_window_end`,
  `approval_status`, `reviewed_by`, `reviewed_at_utc`, `rejection_reason`
)
VALUES
  ('01978004-0000-7000-8000-000000000001', '0301234567', 'FPT Software HCM', 'https://fptsoftware.com',
   'hr.hcm@fsoft.com.vn', '02873007300',
   'Lot T2, D1 Street, Saigon Hi-Tech Park, Thu Duc City, HCMC',
   '08:00:00', '17:30:00', '06:30:00', '21:00:00',
   'APPROVED', '01978001-0000-7000-8000-000000000002', '2026-05-02 03:00:00', NULL),
  ('01978004-0000-7000-8000-000000000002', '0319876543', 'KMS Technology Vietnam', 'https://kms-technology.com',
   'talent@kms.com', '02838119977',
   '290/26 Nam Ky Khoi Nghia, District 3, HCMC',
   '08:30:00', '18:00:00', '07:00:00', '21:00:00',
   'PENDING', NULL, NULL, NULL);

-- 5. Dedicated Role Subtype Profiles (`student_profile`, `lecturer_profile`, `company_member`)
INSERT INTO `student_profile` (`user_id`, `student_code`, `major`, `cohort`, `rfid_uid`, `default_cv_url`)
VALUES
  ('01978001-0000-7000-8000-000000000006', 'SE185059', 'Software Engineering',  'K18', 'A4F92C11', 'https://storage.smartojt.edu.vn/cv/SE185059_default.pdf'),
  ('01978001-0000-7000-8000-000000000007', 'SE185100', 'Software Engineering',  'K18', 'B81E4D22', 'https://storage.smartojt.edu.vn/cv/SE185100_default.pdf'),
  ('01978001-0000-7000-8000-000000000008', 'SE185200', 'Information Assurance', 'K18', NULL,       'https://storage.smartojt.edu.vn/cv/SE185200_default.pdf');

INSERT INTO `lecturer_profile` (`user_id`, `lecturer_code`, `department`)
VALUES
  ('01978001-0000-7000-8000-000000000002', 'LEC-00102', 'Software Engineering'),
  ('01978001-0000-7000-8000-000000000003', 'LEC-00215', 'Software Engineering');

INSERT INTO `company_member` (`user_id`, `company_id`, `job_title`, `department`)
VALUES
  ('01978001-0000-7000-8000-000000000004', '01978004-0000-7000-8000-000000000001', 'Campus Recruitment Specialist', 'Human Resources'),
  ('01978001-0000-7000-8000-000000000005', '01978004-0000-7000-8000-000000000001', 'Senior .NET Tech Lead',        'FHM.NET Delivery Unit');

-- 6. OJT Term (`ojt_term`)
INSERT INTO `ojt_term` (
  `id`, `code`, `name`, `start_date`, `end_date`,
  `registration_deadline_utc`, `final_report_deadline_utc`,
  `max_applications`, `min_attendance_rate`, `required_weekly_logs`,
  `late_log_grace_days`, `max_unexcused_absences`, `kiosk_offline_threshold_mins`,
  `status`, `created_by`
)
VALUES
  ('01978005-0000-7000-8000-000000000001', 'OJT-2026-SUM', 'Summer 2026 OJT Term',
   '2026-06-01', '2026-08-31',
   '2026-05-25 16:59:59', '2026-09-05 16:59:59',
   3, 80.00, 12, 2, 3, 5, 'ONGOING', '01978001-0000-7000-8000-000000000002');

-- 7. Term Student Roster (`term_student` - Student 8 remains unplaced)
INSERT INTO `term_student` (`id`, `term_id`, `student_id`, `eligibility_status`, `imported_by`)
VALUES
  ('01978006-0000-7000-8000-000000000001', '01978005-0000-7000-8000-000000000001', '01978001-0000-7000-8000-000000000006', 'ELIGIBLE', '01978001-0000-7000-8000-000000000001'),
  ('01978006-0000-7000-8000-000000000002', '01978005-0000-7000-8000-000000000001', '01978001-0000-7000-8000-000000000007', 'ELIGIBLE', '01978001-0000-7000-8000-000000000001'),
  ('01978006-0000-7000-8000-000000000003', '01978005-0000-7000-8000-000000000001', '01978001-0000-7000-8000-000000000008', 'ELIGIBLE', '01978001-0000-7000-8000-000000000001');

-- 8. Job Positions (`job_position` - work_location NULL inherits company.ojt_address)
INSERT INTO `job_position` (
  `id`, `term_id`, `company_id`, `title`, `description`, `requirements`,
  `quota`, `work_location`, `approval_status`, `reviewed_by`, `reviewed_at_utc`, `created_by`
)
VALUES
  ('01978007-0000-7000-8000-000000000001', '01978005-0000-7000-8000-000000000001', '01978004-0000-7000-8000-000000000001',
   '.NET Backend Intern',
   'Build RESTful APIs with ASP.NET Core 10, EF Core 10, MySQL 8.0 and SignalR.',
   'Solid OOP, C#, SQL fundamentals, Git workflow.',
   3, NULL, 'APPROVED',
   '01978001-0000-7000-8000-000000000002', '2026-05-05 07:00:00', '01978001-0000-7000-8000-000000000004'),
  ('01978007-0000-7000-8000-000000000002', '01978005-0000-7000-8000-000000000001', '01978004-0000-7000-8000-000000000001',
   'Embedded IoT Intern (ESP32)',
   'Develop ESP32 firmware with RFID RC522, TOTP display and MQTT Mosquitto.',
   'C/C++, FreeRTOS or ESP-IDF basics.',
   2, 'F-Town 2 Campus, Saigon Hi-Tech Park, Thu Duc City', 'APPROVED',
   '01978001-0000-7000-8000-000000000002', '2026-05-05 07:15:00', '01978001-0000-7000-8000-000000000004');

-- 9. Applications (`application`)
INSERT INTO `application` (
  `id`, `position_id`, `student_id`, `cv_url`, `cover_note`,
  `status`, `reviewed_by`, `reviewed_at_utc`, `applied_at_utc`
)
VALUES
  ('01978008-0000-7000-8000-000000000001', '01978007-0000-7000-8000-000000000001', '01978001-0000-7000-8000-000000000006',
   'https://storage.smartojt.edu.vn/cv/SE185059_dotnet.pdf', 'Passionate about .NET 10 backend architecture.',
   'OFFER_ACCEPTED', '01978001-0000-7000-8000-000000000004', '2026-05-12 02:30:00', '2026-05-10 01:00:00'),
  ('01978008-0000-7000-8000-000000000002', '01978007-0000-7000-8000-000000000002', '01978001-0000-7000-8000-000000000007',
   'https://storage.smartojt.edu.vn/cv/SE185100_iot.pdf', 'Experienced with ESP32 and MQTT.',
   'OFFER_ACCEPTED', '01978001-0000-7000-8000-000000000004', '2026-05-12 03:00:00', '2026-05-10 02:15:00'),
  ('01978008-0000-7000-8000-000000000003', '01978007-0000-7000-8000-000000000001', '01978001-0000-7000-8000-000000000008',
   'https://storage.smartojt.edu.vn/cv/SE185200_default.pdf', 'Looking for backend OJT opportunity.',
   'APPLIED', NULL, NULL, '2026-05-15 04:00:00');

-- 10. Placements (`placement` - strict 3NF: derives student, position, company, term from application_id)
INSERT INTO `placement` (
  `id`, `application_id`, `mentor_id`, `lecturer_id`,
  `start_date`, `end_date`, `status`, `mentor_confirmed_at_utc`
)
VALUES
  ('01978009-0000-7000-8000-000000000001', '01978008-0000-7000-8000-000000000001',
   '01978001-0000-7000-8000-000000000005', '01978001-0000-7000-8000-000000000003',
   '2026-06-01', '2026-08-31', 'COMPLETED', '2026-08-30 10:00:00'),
  ('01978009-0000-7000-8000-000000000002', '01978008-0000-7000-8000-000000000002',
   '01978001-0000-7000-8000-000000000005', '01978001-0000-7000-8000-000000000003',
   '2026-06-01', '2026-08-31', 'ACTIVE', NULL);

-- 11. IoT Kiosks (`kiosk`)
INSERT INTO `kiosk` (
  `id`, `company_id`, `device_code`, `name`, `site_location`, `totp_secret`,
  `totp_step_seconds`, `connection_status`, `firmware_version`, `last_heartbeat_at_utc`, `is_active`, `registered_by`
)
VALUES
  ('01978010-0000-7000-8000-000000000001', '01978004-0000-7000-8000-000000000001',
   'ESP32-FSOFT-FT1-01', 'F-Town 1 Main Lobby Kiosk', 'Floor 1 Reception, F-Town 1',
   'JBSWY3DPEHPK3PXPJBSWY3DPEHPK3PXP', 30, 'ONLINE', 'v1.2.0', UTC_TIMESTAMP(), TRUE,
   '01978001-0000-7000-8000-000000000001'),
  ('01978010-0000-7000-8000-000000000002', '01978004-0000-7000-8000-000000000001',
   'ESP32-FSOFT-FT2-01', 'F-Town 2 Gate B Kiosk', 'Floor 1 Gate B, F-Town 2',
   'KRSXG5CTMVRXEZLUKRSXG5CTMVRXEZLU', 30, 'OFFLINE', 'v1.2.0', DATE_SUB(UTC_TIMESTAMP(), INTERVAL 15 MINUTE), TRUE,
   '01978001-0000-7000-8000-000000000001');

-- 12. Attendance Requests (`attendance_request` - obeys chk_request_type_payload)
-- Note: 17:35 Vietnam (+07:00) = 10:35 UTC
INSERT INTO `attendance_request` (
  `id`, `placement_id`, `request_type`, `target_date`, `end_date`,
  `correction_check_type`, `proposed_recorded_at_utc`, `reason`, `evidence_file_url`,
  `status`, `reviewed_by`, `reviewed_at_utc`, `review_comment`
)
VALUES
  ('01978011-0000-7000-8000-000000000001', '01978009-0000-7000-8000-000000000001',
   'ATTENDANCE_CORRECTION', '2026-06-02', NULL,
   'CHECK_OUT', '2026-06-02 10:35:00',
   'Forgot to tap RFID card when leaving office with project team.',
   'https://storage.smartojt.edu.vn/evidence/req1_gate_pass.pdf',
   'APPROVED', '01978001-0000-7000-8000-000000000005', '2026-06-03 02:00:00', 'Confirmed intern stayed until 17:35 ICT.'),
  ('01978011-0000-7000-8000-000000000002', '01978009-0000-7000-8000-000000000001',
   'LEAVE', '2026-06-04', '2026-06-04',
   NULL, NULL,
   'Medical appointment at university hospital.',
   'https://storage.smartojt.edu.vn/evidence/req2_medical.pdf',
   'APPROVED', '01978001-0000-7000-8000-000000000005', '2026-06-03 08:00:00', 'Approved 1-day excused leave.'),
  ('01978011-0000-7000-8000-000000000003', '01978009-0000-7000-8000-000000000002',
   'LEAVE', '2026-06-10', '2026-06-11',
   NULL, NULL,
   'Attending mandatory university seminar.',
   NULL, 'PENDING', NULL, NULL, NULL);

-- 13. Attendance Records (`attendance_record` - UTC timestamps; obeys chk_attendance_source_consistency)
-- Note: 07:55 ICT (+07:00) = 00:55 UTC; 17:32 ICT (+07:00) = 10:32 UTC
INSERT INTO `attendance_record` (
  `id`, `placement_id`, `kiosk_id`, `correction_request_id`, `idempotency_key`,
  `check_type`, `method`, `recorded_at_utc`, `synced_at_utc`, `is_offline_sync`
)
VALUES
  ('01978012-0000-7000-8000-000000000001', '01978009-0000-7000-8000-000000000001',
   '01978010-0000-7000-8000-000000000001', NULL,
   'ESP32-FT1-20260601T005510Z-A4F92C11', 'CHECK_IN', 'RFID',
   '2026-06-01 00:55:10', '2026-06-01 00:55:11', FALSE),
  ('01978012-0000-7000-8000-000000000002', '01978009-0000-7000-8000-000000000001',
   '01978010-0000-7000-8000-000000000001', NULL,
   'QR-FT1-20260601T103205Z-SE185059', 'CHECK_OUT', 'QR',
   '2026-06-01 10:32:05', '2026-06-01 10:32:05', FALSE),
  ('01978012-0000-7000-8000-000000000003', '01978009-0000-7000-8000-000000000001',
   '01978010-0000-7000-8000-000000000001', NULL,
   'ESP32-FT1-20260602T005800Z-A4F92C11', 'CHECK_IN', 'RFID',
   '2026-06-02 00:58:00', '2026-06-02 02:40:00', TRUE),
  ('01978012-0000-7000-8000-000000000004', '01978009-0000-7000-8000-000000000001',
   NULL, '01978011-0000-7000-8000-000000000001',
   'CORR-REQ-01978011-0001-CHECK_OUT', 'CHECK_OUT', 'MANUAL_CORRECTION',
   '2026-06-02 10:35:00', '2026-06-03 02:00:00', FALSE),
  ('01978012-0000-7000-8000-000000000005', '01978009-0000-7000-8000-000000000002',
   '01978010-0000-7000-8000-000000000001', NULL,
   'ESP32-FT1-20260602T010112Z-B81E4D22', 'CHECK_IN', 'RFID',
   '2026-06-02 01:01:12', '2026-06-02 01:01:13', FALSE);

-- 14. Weekly Logs (`weekly_log` - strict 3NF: week range derived from placement.start_date + week_number)
INSERT INTO `weekly_log` (
  `id`, `placement_id`, `week_number`, `tasks_done`, `working_hours`,
  `learning_outcomes`, `status`, `mentor_comment`, `reviewed_by`, `reviewed_at_utc`
)
VALUES
  ('01978013-0000-7000-8000-000000000001', '01978009-0000-7000-8000-000000000001', 1,
   'Set up .NET 10 Web API solution, configured EF Core 10 UUIDv7 entities and JWT session auth.',
   38.50, 'Learned EF Core 10 check constraints and UTC timestamp interceptors.',
   'APPROVED', 'Great onboarding speed and clean code structure.',
   '01978001-0000-7000-8000-000000000005', '2026-06-08 03:30:00'),
  ('01978013-0000-7000-8000-000000000002', '01978009-0000-7000-8000-000000000002', 1,
   'Tested RC522 SPI wiring and DS3231 UTC RTC synchronization on ESP32.',
   40.00, 'Understood LittleFS ring buffer design for offline RFID events.',
   'SUBMITTED', NULL, NULL, NULL);

-- 15. Operational Alerts (`alert` - obeys chk_alert_exclusive_target)
INSERT INTO `alert` (
  `id`, `alert_type`, `severity`, `placement_id`, `kiosk_id`, `dedup_key`,
  `title`, `message`, `reference_date`, `status`, `resolved_by`, `resolved_at_utc`
)
VALUES
  ('01978014-0000-7000-8000-000000000001', 'MISSING_CHECKOUT', 'WARNING',
   '01978009-0000-7000-8000-000000000002', NULL,
   'MISSING_CHECKOUT:01978009-0002:2026-06-02',
   'Missing Check-Out Record', 'Student SE185100 checked in on 2026-06-02 without checking out.',
   '2026-06-02', 'OPEN', NULL, NULL),
  ('01978014-0000-7000-8000-000000000002', 'KIOSK_OFFLINE', 'CRITICAL',
   NULL, '01978010-0000-7000-8000-000000000002',
   'KIOSK_OFFLINE:01978010-0002:2026-06-02',
   'IoT Kiosk Offline > 5 Minutes', 'Kiosk ESP32-FSOFT-FT2-01 missed heartbeat for over 5 minutes.',
   '2026-06-02', 'OPEN', NULL, NULL);

-- 16. Mentor Evaluations (`evaluation` - strict 3NF: no redundant total_score stored)
INSERT INTO `evaluation` (
  `id`, `placement_id`, `eval_type`, `evaluated_by`,
  `attitude_score`, `technical_score`, `teamwork_score`, `overall_comment`
)
VALUES
  ('01978015-0000-7000-8000-000000000001', '01978009-0000-7000-8000-000000000001', 'MIDTERM',
   '01978001-0000-7000-8000-000000000005', 9.00, 8.50, 9.00,
   'Proactive attitude, solid grasp of ASP.NET Core 10 and MySQL 8.0.'),
  ('01978015-0000-7000-8000-000000000002', '01978009-0000-7000-8000-000000000001', 'FINAL',
   '01978001-0000-7000-8000-000000000005', 9.50, 9.00, 9.50,
   'Delivered production-quality IoT attendance sync APIs ahead of schedule.');

-- 17. Final OJT Report & Lecturer Grade (`final_report` - obeys chk_final_report_grading_consistency)
INSERT INTO `final_report` (
  `id`, `placement_id`, `report_file_url`, `student_note`,
  `final_score`, `pass_status`, `lecturer_feedback`, `graded_by`, `graded_at_utc`
)
VALUES
  ('01978016-0000-7000-8000-000000000001', '01978009-0000-7000-8000-000000000001',
   'https://storage.smartojt.edu.vn/reports/SE185059_final_report.pdf',
   'Final OJT report covering backend API design and offline-first kiosk integration.',
   9.20, 'PASSED', 'Excellent technical depth, thorough attendance rate and strong mentor evaluations.',
   '01978001-0000-7000-8000-000000000003', '2026-09-02 09:00:00');

-- 18. Completion Certificate (`completion_certificate` - obeys chk_certificate_revocation_consistency)
INSERT INTO `completion_certificate` (
  `id`, `placement_id`, `certificate_no`, `verify_token`, `pdf_url`, `issued_by`, `revoked_at_utc`, `revoked_reason`
)
VALUES
  ('01978017-0000-7000-8000-000000000001', '01978009-0000-7000-8000-000000000001',
   'CERT-2026-SUM-0001', '550e8400-e29b-41d4-a716-446655440000',
   'https://storage.smartojt.edu.vn/certificates/CERT-2026-SUM-0001.pdf',
   '01978001-0000-7000-8000-000000000002', NULL, NULL);

-- 19. Immutable Audit Logs (`audit_log` - obeys chk_audit_payload_present)
INSERT INTO `audit_log` (`id`, `actor_id`, `action`, `entity_name`, `entity_id`, `old_value`, `new_value`, `ip_address`)
VALUES
  ('01978018-0000-7000-8000-000000000001', '01978001-0000-7000-8000-000000000005',
   'ATTENDANCE_CORRECTED', 'attendance_record', '01978012-0000-7000-8000-000000000004',
   NULL,
   JSON_OBJECT('placement_id', '01978009-0000-7000-8000-000000000001', 'check_type', 'CHECK_OUT', 'method', 'MANUAL_CORRECTION'),
   '10.10.12.45'),
  ('01978018-0000-7000-8000-000000000002', '01978001-0000-7000-8000-000000000003',
   'GRADE_PUBLISHED', 'final_report', '01978016-0000-7000-8000-000000000001',
   JSON_OBJECT('final_score', NULL, 'pass_status', 'PENDING'),
   JSON_OBJECT('final_score', 9.20, 'pass_status', 'PASSED'),
   '172.16.0.20'),
  ('01978018-0000-7000-8000-000000000003', '01978001-0000-7000-8000-000000000002',
   'CERTIFICATE_ISSUED', 'completion_certificate', '01978017-0000-7000-8000-000000000001',
   NULL,
   JSON_OBJECT('certificate_no', 'CERT-2026-SUM-0001', 'verify_token', '550e8400-e29b-41d4-a716-446655440000'),
   '172.16.0.10');

COMMIT;
