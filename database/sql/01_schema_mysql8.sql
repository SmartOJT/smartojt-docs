-- ============================================================================
-- SmartOJT Core 17-Table Database Schema (MySQL 8.0)
-- Target Stack: ASP.NET Core 10 + EF Core 10 (MySql.EntityFrameworkCore)
-- Charset / Collation: utf8mb4 / utf8mb4_0900_ai_ci
-- ============================================================================

CREATE DATABASE IF NOT EXISTS `smartojt`
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_0900_ai_ci;

USE `smartojt`;

SET NAMES utf8mb4;
-- SQL dump generated using DBML (dbml.dbdiagram.io)
-- Database: MySQL
-- Generated at: 2026-12-20T09:04:22.157Z

CREATE TABLE `user` (
  `id` bigint PRIMARY KEY AUTO_INCREMENT,
  `company_id` bigint COMMENT 'Populated strictly for COMPANY_REP and MENTOR for tenant scoping',
  `email` varchar(255) UNIQUE NOT NULL,
  `password_hash` varchar(255) NOT NULL,
  `full_name` varchar(150) NOT NULL,
  `phone` varchar(20),
  `role` ENUM ('ADMIN', 'OJT_COORDINATOR', 'LECTURER', 'COMPANY_REP', 'MENTOR', 'STUDENT') NOT NULL,
  `is_active` boolean NOT NULL DEFAULT true COMMENT 'Soft deactivation; preserves historical FKs and audit trail',
  `last_login_at` datetime,
  `created_at` datetime NOT NULL DEFAULT (CURRENT_TIMESTAMP),
  `updated_at` datetime NOT NULL DEFAULT (CURRENT_TIMESTAMP)
);

CREATE TABLE `student_profile` (
  `user_id` bigint PRIMARY KEY COMMENT 'Shared 1:1 PK/FK with user.id (strict 3NF subtype)',
  `student_code` varchar(30) UNIQUE NOT NULL COMMENT 'University student ID (MSSV) imported from Excel',
  `major` varchar(100) NOT NULL,
  `cohort` varchar(20) COMMENT 'Academic cohort, e.g., K17',
  `rfid_uid` varchar(32) UNIQUE COMMENT 'RC522 RFID card UID for on-site kiosk check-in',
  `default_cv_url` varchar(500) COMMENT 'Latest uploaded PDF CV URL',
  `updated_at` datetime NOT NULL DEFAULT (CURRENT_TIMESTAMP)
);

CREATE TABLE `ojt_term` (
  `id` bigint PRIMARY KEY AUTO_INCREMENT,
  `code` varchar(30) UNIQUE NOT NULL COMMENT 'e.g., OJT-2026-SUM',
  `name` varchar(150) NOT NULL,
  `start_date` date NOT NULL,
  `end_date` date NOT NULL,
  `registration_deadline` datetime NOT NULL,
  `final_report_deadline` datetime NOT NULL,
  `max_applications` int NOT NULL DEFAULT 3,
  `min_attendance_rate` decimal(5,2) NOT NULL DEFAULT 80,
  `required_weekly_logs` int NOT NULL DEFAULT 10,
  `late_log_grace_days` int NOT NULL DEFAULT 2 COMMENT 'Alert rule: days after week_end_date before raising LATE_LOG',
  `max_unexcused_absences` int NOT NULL DEFAULT 3 COMMENT 'Alert rule threshold for ABSENCE escalation',
  `kiosk_offline_threshold_mins` int NOT NULL DEFAULT 5 COMMENT 'Alert rule threshold for KIOSK_OFFLINE',
  `status` ENUM ('DRAFT', 'OPEN', 'ONGOING', 'CLOSED') NOT NULL DEFAULT 'DRAFT',
  `created_by` bigint NOT NULL,
  `created_at` datetime NOT NULL DEFAULT (CURRENT_TIMESTAMP),
  `updated_at` datetime NOT NULL DEFAULT (CURRENT_TIMESTAMP)
);

CREATE TABLE `term_student` (
  `id` bigint PRIMARY KEY AUTO_INCREMENT,
  `term_id` bigint NOT NULL,
  `student_id` bigint NOT NULL COMMENT 'References student_profile.user_id',
  `eligibility_status` ENUM ('ELIGIBLE', 'DEFERRED', 'WITHDRAWN') NOT NULL DEFAULT 'ELIGIBLE',
  `imported_by` bigint NOT NULL COMMENT 'Admin who imported the Excel roster',
  `imported_at` datetime NOT NULL DEFAULT (CURRENT_TIMESTAMP)
);

CREATE TABLE `company` (
  `id` bigint PRIMARY KEY AUTO_INCREMENT,
  `tax_code` varchar(30) UNIQUE NOT NULL,
  `name` varchar(200) NOT NULL,
  `website` varchar(255),
  `contact_email` varchar(255) NOT NULL,
  `contact_phone` varchar(20) NOT NULL,
  `ojt_address` varchar(500) NOT NULL COMMENT 'Physical on-site OJT address',
  `work_start_time` time NOT NULL DEFAULT '08:00:00' COMMENT 'Standard shift start time',
  `work_end_time` time NOT NULL DEFAULT '17:30:00' COMMENT 'Standard shift end time',
  `checkin_window_start` time NOT NULL DEFAULT '06:30:00' COMMENT 'Earliest allowed kiosk check-in time',
  `checkout_window_end` time NOT NULL DEFAULT '21:00:00' COMMENT 'Latest allowed kiosk check-out time',
  `approval_status` ENUM ('PENDING', 'APPROVED', 'REJECTED', 'SUSPENDED') NOT NULL DEFAULT 'PENDING',
  `reviewed_by` bigint COMMENT 'OJT Coordinator who reviewed registration',
  `reviewed_at` datetime,
  `rejection_reason` varchar(500),
  `created_at` datetime NOT NULL DEFAULT (CURRENT_TIMESTAMP),
  `updated_at` datetime NOT NULL DEFAULT (CURRENT_TIMESTAMP)
);

CREATE TABLE `job_position` (
  `id` bigint PRIMARY KEY AUTO_INCREMENT,
  `term_id` bigint NOT NULL,
  `company_id` bigint NOT NULL,
  `title` varchar(200) NOT NULL,
  `description` text NOT NULL,
  `requirements` text,
  `quota` int NOT NULL COMMENT 'Maximum accepted interns for this position',
  `work_location` varchar(500) NOT NULL,
  `approval_status` ENUM ('PENDING', 'APPROVED', 'REJECTED', 'CLOSED') NOT NULL DEFAULT 'PENDING',
  `reviewed_by` bigint,
  `reviewed_at` datetime,
  `created_by` bigint NOT NULL,
  `created_at` datetime NOT NULL DEFAULT (CURRENT_TIMESTAMP),
  `updated_at` datetime NOT NULL DEFAULT (CURRENT_TIMESTAMP)
);

CREATE TABLE `application` (
  `id` bigint PRIMARY KEY AUTO_INCREMENT,
  `position_id` bigint NOT NULL,
  `student_id` bigint NOT NULL,
  `cv_url` varchar(500) NOT NULL COMMENT 'Immutable snapshot of PDF CV submitted at application time',
  `cover_note` text,
  `status` ENUM ('APPLIED', 'ACCEPTED', 'REJECTED', 'OFFER_ACCEPTED', 'OFFER_DECLINED', 'WITHDRAWN') NOT NULL DEFAULT 'APPLIED',
  `reviewed_by` bigint COMMENT 'COMPANY_REP reviewer',
  `reviewed_at` datetime,
  `applied_at` datetime NOT NULL DEFAULT (CURRENT_TIMESTAMP),
  `updated_at` datetime NOT NULL DEFAULT (CURRENT_TIMESTAMP)
);

CREATE TABLE `placement` (
  `id` bigint PRIMARY KEY AUTO_INCREMENT,
  `application_id` bigint UNIQUE NOT NULL COMMENT 'Originating application with status OFFER_ACCEPTED',
  `term_id` bigint NOT NULL,
  `student_id` bigint NOT NULL,
  `company_id` bigint NOT NULL,
  `position_id` bigint NOT NULL,
  `mentor_id` bigint COMMENT 'Assigned by COMPANY_REP (must belong to same company_id)',
  `lecturer_id` bigint COMMENT 'Assigned by OJT_COORDINATOR',
  `start_date` date NOT NULL,
  `end_date` date NOT NULL,
  `status` ENUM ('ACTIVE', 'MENTOR_CONFIRMED', 'COMPLETED', 'CANCELLED') NOT NULL DEFAULT 'ACTIVE',
  `mentor_confirmed_at` datetime,
  `created_at` datetime NOT NULL DEFAULT (CURRENT_TIMESTAMP),
  `updated_at` datetime NOT NULL DEFAULT (CURRENT_TIMESTAMP)
);

CREATE TABLE `kiosk` (
  `id` bigint PRIMARY KEY AUTO_INCREMENT,
  `company_id` bigint NOT NULL,
  `device_code` varchar(64) UNIQUE NOT NULL COMMENT 'Unique hardware identifier used in MQTT topics',
  `name` varchar(150) NOT NULL,
  `site_location` varchar(255),
  `totp_secret` varchar(128) NOT NULL COMMENT 'Encrypted shared secret for rotating QR TOTP verification',
  `totp_step_seconds` int NOT NULL DEFAULT 30,
  `connection_status` ENUM ('ONLINE', 'OFFLINE', 'MAINTENANCE') NOT NULL DEFAULT 'OFFLINE',
  `firmware_version` varchar(30),
  `last_heartbeat_at` datetime,
  `is_active` boolean NOT NULL DEFAULT true,
  `registered_by` bigint NOT NULL,
  `created_at` datetime NOT NULL DEFAULT (CURRENT_TIMESTAMP),
  `updated_at` datetime NOT NULL DEFAULT (CURRENT_TIMESTAMP)
);

CREATE TABLE `attendance_record` (
  `id` bigint PRIMARY KEY AUTO_INCREMENT,
  `placement_id` bigint NOT NULL,
  `kiosk_id` bigint COMMENT 'NULL only when method = MANUAL_CORRECTION',
  `correction_request_id` bigint COMMENT 'Populated when created from an approved ATTENDANCE_CORRECTION request',
  `idempotency_key` varchar(100) UNIQUE NOT NULL COMMENT 'Prevents duplicate inserts during offline ESP32 retry or manual correction',
  `work_date` date NOT NULL COMMENT 'Local business date for fast timesheet grouping and absence checks',
  `check_type` ENUM ('CHECK_IN', 'CHECK_OUT') NOT NULL,
  `method` ENUM ('RFID', 'QR', 'MANUAL_CORRECTION') NOT NULL,
  `recorded_at` datetime NOT NULL COMMENT 'Actual event timestamp from kiosk RTC DS3231 or approved correction time',
  `synced_at` datetime NOT NULL DEFAULT (CURRENT_TIMESTAMP) COMMENT 'Server ingestion timestamp',
  `is_offline_sync` boolean NOT NULL DEFAULT false
);

CREATE TABLE `weekly_log` (
  `id` bigint PRIMARY KEY AUTO_INCREMENT,
  `placement_id` bigint NOT NULL,
  `week_number` int NOT NULL,
  `week_start_date` date NOT NULL,
  `week_end_date` date NOT NULL,
  `tasks_done` text NOT NULL,
  `working_hours` decimal(5,2) NOT NULL,
  `learning_outcomes` text NOT NULL,
  `status` ENUM ('SUBMITTED', 'APPROVED', 'REVISION_REQUESTED') NOT NULL DEFAULT 'SUBMITTED',
  `mentor_comment` text,
  `reviewed_by` bigint,
  `reviewed_at` datetime,
  `submitted_at` datetime NOT NULL DEFAULT (CURRENT_TIMESTAMP),
  `updated_at` datetime NOT NULL DEFAULT (CURRENT_TIMESTAMP)
);

CREATE TABLE `attendance_request` (
  `id` bigint PRIMARY KEY AUTO_INCREMENT,
  `placement_id` bigint NOT NULL,
  `request_type` ENUM ('LEAVE', 'ATTENDANCE_CORRECTION') NOT NULL,
  `target_date` date NOT NULL COMMENT 'Leave start date or missed attendance date',
  `end_date` date COMMENT 'Optional end date for multi-day LEAVE; NULL or equal to target_date otherwise',
  `correction_check_type` ENUM ('CHECK_IN', 'CHECK_OUT') COMMENT 'Required when request_type = ATTENDANCE_CORRECTION',
  `proposed_recorded_at` datetime COMMENT 'Proposed check-in/out timestamp when request_type = ATTENDANCE_CORRECTION',
  `reason` text NOT NULL,
  `evidence_file_url` varchar(500),
  `status` ENUM ('PENDING', 'APPROVED', 'REJECTED') NOT NULL DEFAULT 'PENDING',
  `reviewed_by` bigint COMMENT 'Assigned MENTOR reviewer',
  `reviewed_at` datetime,
  `review_comment` varchar(500),
  `created_at` datetime NOT NULL DEFAULT (CURRENT_TIMESTAMP),
  `updated_at` datetime NOT NULL DEFAULT (CURRENT_TIMESTAMP)
);

CREATE TABLE `alert` (
  `id` bigint PRIMARY KEY AUTO_INCREMENT,
  `alert_type` ENUM ('LATE_LOG', 'ABSENCE', 'MISSING_CHECKOUT', 'KIOSK_OFFLINE') NOT NULL,
  `severity` ENUM ('INFO', 'WARNING', 'CRITICAL') NOT NULL DEFAULT 'WARNING',
  `placement_id` bigint COMMENT 'Set for LATE_LOG, ABSENCE, MISSING_CHECKOUT',
  `kiosk_id` bigint COMMENT 'Set for KIOSK_OFFLINE',
  `dedup_key` varchar(120) UNIQUE NOT NULL COMMENT 'Idempotent key preventing background job alert storms',
  `title` varchar(200) NOT NULL,
  `message` varchar(500) NOT NULL,
  `reference_date` date,
  `status` ENUM ('OPEN', 'RESOLVED', 'DISMISSED') NOT NULL DEFAULT 'OPEN',
  `resolved_by` bigint,
  `resolved_at` datetime,
  `created_at` datetime NOT NULL DEFAULT (CURRENT_TIMESTAMP)
);

CREATE TABLE `evaluation` (
  `id` bigint PRIMARY KEY AUTO_INCREMENT,
  `placement_id` bigint NOT NULL,
  `eval_type` ENUM ('MIDTERM', 'FINAL') NOT NULL,
  `mentor_id` bigint NOT NULL,
  `attitude_score` decimal(5,2) NOT NULL COMMENT '0.00 - 10.00 discipline & work attitude score',
  `technical_score` decimal(5,2) NOT NULL COMMENT '0.00 - 10.00 professional & technical skill score',
  `teamwork_score` decimal(5,2) NOT NULL COMMENT '0.00 - 10.00 communication & teamwork score',
  `total_score` decimal(5,2) NOT NULL COMMENT '0.00 - 10.00 overall evaluation score',
  `overall_comment` text NOT NULL,
  `submitted_at` datetime NOT NULL DEFAULT (CURRENT_TIMESTAMP),
  `updated_at` datetime NOT NULL DEFAULT (CURRENT_TIMESTAMP)
);

CREATE TABLE `final_report` (
  `id` bigint PRIMARY KEY AUTO_INCREMENT,
  `placement_id` bigint UNIQUE NOT NULL COMMENT '1:1 final OJT report & lecturer grading record per placement',
  `report_file_url` varchar(500) NOT NULL,
  `student_note` text,
  `submitted_at` datetime NOT NULL DEFAULT (CURRENT_TIMESTAMP),
  `final_score` decimal(4,2) COMMENT '0.00 - 10.00 final OJT grade entered by Lecturer',
  `pass_status` ENUM ('PENDING', 'PASSED', 'FAILED') NOT NULL DEFAULT 'PENDING',
  `lecturer_feedback` text,
  `graded_by` bigint,
  `graded_at` datetime,
  `updated_at` datetime NOT NULL DEFAULT (CURRENT_TIMESTAMP)
);

CREATE TABLE `completion_certificate` (
  `id` bigint PRIMARY KEY AUTO_INCREMENT,
  `placement_id` bigint UNIQUE NOT NULL COMMENT 'Issued only for PASSED placements',
  `certificate_no` varchar(50) UNIQUE NOT NULL,
  `verify_token` char(36) UNIQUE NOT NULL COMMENT 'Public UUID token embedded in QR code for Guest verification',
  `pdf_url` varchar(500),
  `issued_by` bigint NOT NULL,
  `issued_at` datetime NOT NULL DEFAULT (CURRENT_TIMESTAMP),
  `is_revoked` boolean NOT NULL DEFAULT false,
  `revoked_reason` varchar(300)
);

CREATE TABLE `audit_log` (
  `id` bigint PRIMARY KEY AUTO_INCREMENT,
  `actor_id` bigint COMMENT 'NULL for automated background jobs or IoT sync rejections',
  `action` varchar(100) NOT NULL COMMENT 'e.g., GRADE_UPDATED, ATTENDANCE_CORRECTED, CERTIFICATE_ISSUED',
  `entity_name` varchar(100) NOT NULL,
  `entity_id` varchar(64) NOT NULL,
  `old_value` json,
  `new_value` json,
  `ip_address` varchar(45),
  `created_at` datetime NOT NULL DEFAULT (CURRENT_TIMESTAMP)
);

CREATE INDEX `idx_user_company_role` ON `user` (`company_id`, `role`, `is_active`);

CREATE INDEX `idx_user_role_active` ON `user` (`role`, `is_active`);

CREATE INDEX `idx_ojt_term_status_start` ON `ojt_term` (`status`, `start_date`);

CREATE UNIQUE INDEX `uq_term_student_enrollment` ON `term_student` (`term_id`, `student_id`);

CREATE INDEX `idx_term_student_eligibility` ON `term_student` (`term_id`, `eligibility_status`);

CREATE INDEX `idx_company_approval_status` ON `company` (`approval_status`, `created_at`);

CREATE INDEX `idx_job_position_term_status` ON `job_position` (`term_id`, `approval_status`);

CREATE INDEX `idx_job_position_company_term` ON `job_position` (`company_id`, `term_id`, `approval_status`);

CREATE UNIQUE INDEX `uq_application_position_student` ON `application` (`position_id`, `student_id`);

CREATE INDEX `idx_application_student_status` ON `application` (`student_id`, `status`);

CREATE INDEX `idx_application_position_status` ON `application` (`position_id`, `status`);

CREATE UNIQUE INDEX `uq_placement_term_student` ON `placement` (`term_id`, `student_id`);

CREATE INDEX `idx_placement_company_status` ON `placement` (`company_id`, `status`);

CREATE INDEX `idx_placement_company_mentor` ON `placement` (`company_id`, `mentor_id`, `status`);

CREATE INDEX `idx_placement_lecturer_term` ON `placement` (`lecturer_id`, `term_id`, `status`);

CREATE INDEX `idx_kiosk_company_active` ON `kiosk` (`company_id`, `is_active`);

CREATE INDEX `idx_kiosk_heartbeat_monitor` ON `kiosk` (`connection_status`, `last_heartbeat_at`);

CREATE INDEX `idx_attendance_placement_date_type` ON `attendance_record` (`placement_id`, `work_date`, `check_type`);

CREATE INDEX `idx_attendance_kiosk_recorded` ON `attendance_record` (`kiosk_id`, `recorded_at`);

CREATE INDEX `idx_attendance_correction_req` ON `attendance_record` (`correction_request_id`);

CREATE UNIQUE INDEX `uq_weekly_log_placement_week` ON `weekly_log` (`placement_id`, `week_number`);

CREATE INDEX `idx_weekly_log_placement_status` ON `weekly_log` (`placement_id`, `status`);

CREATE INDEX `idx_request_placement_status_date` ON `attendance_request` (`placement_id`, `status`, `target_date`);

CREATE INDEX `idx_request_placement_type_date` ON `attendance_request` (`placement_id`, `request_type`, `target_date`);

CREATE INDEX `idx_alert_placement_status` ON `alert` (`placement_id`, `status`, `alert_type`);

CREATE INDEX `idx_alert_kiosk_status` ON `alert` (`kiosk_id`, `status`);

CREATE INDEX `idx_alert_open_queue` ON `alert` (`status`, `alert_type`, `created_at`);

CREATE UNIQUE INDEX `uq_evaluation_placement_type` ON `evaluation` (`placement_id`, `eval_type`);

CREATE INDEX `idx_evaluation_mentor` ON `evaluation` (`mentor_id`, `submitted_at`);

CREATE INDEX `idx_final_report_grader_status` ON `final_report` (`graded_by`, `pass_status`);

CREATE INDEX `idx_audit_entity_history` ON `audit_log` (`entity_name`, `entity_id`, `created_at`);

CREATE INDEX `idx_audit_actor_time` ON `audit_log` (`actor_id`, `created_at`);

CREATE INDEX `idx_audit_action_time` ON `audit_log` (`action`, `created_at`);

ALTER TABLE `term_student` COMMENT = 'Tracks students enrolled in each OJT term so Coordinator can track unplaced students and support OJT retakes across terms.';

ALTER TABLE `job_position` COMMENT = 'Named job_position instead of reserved MySQL keyword POSITION.';

ALTER TABLE `placement` COMMENT = 'Uses single-column FKs for clean EF Core 10 mapping; term_id and company_id are derived from job_position at creation time to support uq_placement_term_student and O(1) tenant scoping.';

ALTER TABLE `alert` COMMENT = 'Persisted operational alerts; real-time user notifications are pushed transiently via SignalR.';

ALTER TABLE `audit_log` COMMENT = 'Immutable append-only audit trail for sensitive mutations.';

ALTER TABLE `user` ADD CONSTRAINT `fk_user_company` FOREIGN KEY (`company_id`) REFERENCES `company` (`id`) ON DELETE RESTRICT;

ALTER TABLE `student_profile` ADD CONSTRAINT `fk_student_profile_user` FOREIGN KEY (`user_id`) REFERENCES `user` (`id`) ON DELETE CASCADE;

ALTER TABLE `ojt_term` ADD CONSTRAINT `fk_ojt_term_creator` FOREIGN KEY (`created_by`) REFERENCES `user` (`id`) ON DELETE RESTRICT;

ALTER TABLE `term_student` ADD CONSTRAINT `fk_term_student_term` FOREIGN KEY (`term_id`) REFERENCES `ojt_term` (`id`) ON DELETE RESTRICT;

ALTER TABLE `term_student` ADD CONSTRAINT `fk_term_student_student` FOREIGN KEY (`student_id`) REFERENCES `student_profile` (`user_id`) ON DELETE RESTRICT;

ALTER TABLE `term_student` ADD CONSTRAINT `fk_term_student_importer` FOREIGN KEY (`imported_by`) REFERENCES `user` (`id`) ON DELETE RESTRICT;

ALTER TABLE `company` ADD CONSTRAINT `fk_company_reviewer` FOREIGN KEY (`reviewed_by`) REFERENCES `user` (`id`) ON DELETE RESTRICT;

ALTER TABLE `job_position` ADD CONSTRAINT `fk_job_position_term` FOREIGN KEY (`term_id`) REFERENCES `ojt_term` (`id`) ON DELETE RESTRICT;

ALTER TABLE `job_position` ADD CONSTRAINT `fk_job_position_company` FOREIGN KEY (`company_id`) REFERENCES `company` (`id`) ON DELETE RESTRICT;

ALTER TABLE `job_position` ADD CONSTRAINT `fk_job_position_reviewer` FOREIGN KEY (`reviewed_by`) REFERENCES `user` (`id`) ON DELETE RESTRICT;

ALTER TABLE `job_position` ADD CONSTRAINT `fk_job_position_creator` FOREIGN KEY (`created_by`) REFERENCES `user` (`id`) ON DELETE RESTRICT;

ALTER TABLE `application` ADD CONSTRAINT `fk_application_position` FOREIGN KEY (`position_id`) REFERENCES `job_position` (`id`) ON DELETE RESTRICT;

ALTER TABLE `application` ADD CONSTRAINT `fk_application_student` FOREIGN KEY (`student_id`) REFERENCES `student_profile` (`user_id`) ON DELETE RESTRICT;

ALTER TABLE `application` ADD CONSTRAINT `fk_application_reviewer` FOREIGN KEY (`reviewed_by`) REFERENCES `user` (`id`) ON DELETE RESTRICT;

ALTER TABLE `placement` ADD CONSTRAINT `fk_placement_application` FOREIGN KEY (`application_id`) REFERENCES `application` (`id`) ON DELETE RESTRICT;

ALTER TABLE `placement` ADD CONSTRAINT `fk_placement_term` FOREIGN KEY (`term_id`) REFERENCES `ojt_term` (`id`) ON DELETE RESTRICT;

ALTER TABLE `placement` ADD CONSTRAINT `fk_placement_student` FOREIGN KEY (`student_id`) REFERENCES `student_profile` (`user_id`) ON DELETE RESTRICT;

ALTER TABLE `placement` ADD CONSTRAINT `fk_placement_company` FOREIGN KEY (`company_id`) REFERENCES `company` (`id`) ON DELETE RESTRICT;

ALTER TABLE `placement` ADD CONSTRAINT `fk_placement_position` FOREIGN KEY (`position_id`) REFERENCES `job_position` (`id`) ON DELETE RESTRICT;

ALTER TABLE `placement` ADD CONSTRAINT `fk_placement_mentor` FOREIGN KEY (`mentor_id`) REFERENCES `user` (`id`) ON DELETE RESTRICT;

ALTER TABLE `placement` ADD CONSTRAINT `fk_placement_lecturer` FOREIGN KEY (`lecturer_id`) REFERENCES `user` (`id`) ON DELETE RESTRICT;

ALTER TABLE `kiosk` ADD CONSTRAINT `fk_kiosk_company` FOREIGN KEY (`company_id`) REFERENCES `company` (`id`) ON DELETE RESTRICT;

ALTER TABLE `kiosk` ADD CONSTRAINT `fk_kiosk_registrar` FOREIGN KEY (`registered_by`) REFERENCES `user` (`id`) ON DELETE RESTRICT;

ALTER TABLE `attendance_record` ADD CONSTRAINT `fk_attendance_placement` FOREIGN KEY (`placement_id`) REFERENCES `placement` (`id`) ON DELETE RESTRICT;

ALTER TABLE `attendance_record` ADD CONSTRAINT `fk_attendance_kiosk` FOREIGN KEY (`kiosk_id`) REFERENCES `kiosk` (`id`) ON DELETE RESTRICT;

ALTER TABLE `attendance_record` ADD CONSTRAINT `fk_attendance_correction_req` FOREIGN KEY (`correction_request_id`) REFERENCES `attendance_request` (`id`) ON DELETE RESTRICT;

ALTER TABLE `weekly_log` ADD CONSTRAINT `fk_weekly_log_placement` FOREIGN KEY (`placement_id`) REFERENCES `placement` (`id`) ON DELETE RESTRICT;

ALTER TABLE `weekly_log` ADD CONSTRAINT `fk_weekly_log_reviewer` FOREIGN KEY (`reviewed_by`) REFERENCES `user` (`id`) ON DELETE RESTRICT;

ALTER TABLE `attendance_request` ADD CONSTRAINT `fk_request_placement` FOREIGN KEY (`placement_id`) REFERENCES `placement` (`id`) ON DELETE RESTRICT;

ALTER TABLE `attendance_request` ADD CONSTRAINT `fk_request_reviewer` FOREIGN KEY (`reviewed_by`) REFERENCES `user` (`id`) ON DELETE RESTRICT;

ALTER TABLE `alert` ADD CONSTRAINT `fk_alert_placement` FOREIGN KEY (`placement_id`) REFERENCES `placement` (`id`) ON DELETE CASCADE;

ALTER TABLE `alert` ADD CONSTRAINT `fk_alert_kiosk` FOREIGN KEY (`kiosk_id`) REFERENCES `kiosk` (`id`) ON DELETE CASCADE;

ALTER TABLE `alert` ADD CONSTRAINT `fk_alert_resolver` FOREIGN KEY (`resolved_by`) REFERENCES `user` (`id`) ON DELETE SET NULL;

ALTER TABLE `evaluation` ADD CONSTRAINT `fk_evaluation_placement` FOREIGN KEY (`placement_id`) REFERENCES `placement` (`id`) ON DELETE RESTRICT;

ALTER TABLE `evaluation` ADD CONSTRAINT `fk_evaluation_mentor` FOREIGN KEY (`mentor_id`) REFERENCES `user` (`id`) ON DELETE RESTRICT;

ALTER TABLE `final_report` ADD CONSTRAINT `fk_final_report_placement` FOREIGN KEY (`placement_id`) REFERENCES `placement` (`id`) ON DELETE RESTRICT;

ALTER TABLE `final_report` ADD CONSTRAINT `fk_final_report_grader` FOREIGN KEY (`graded_by`) REFERENCES `user` (`id`) ON DELETE RESTRICT;

ALTER TABLE `completion_certificate` ADD CONSTRAINT `fk_certificate_placement` FOREIGN KEY (`placement_id`) REFERENCES `placement` (`id`) ON DELETE RESTRICT;

ALTER TABLE `completion_certificate` ADD CONSTRAINT `fk_certificate_issuer` FOREIGN KEY (`issued_by`) REFERENCES `user` (`id`) ON DELETE RESTRICT;

ALTER TABLE `audit_log` ADD CONSTRAINT `fk_audit_log_actor` FOREIGN KEY (`actor_id`) REFERENCES `user` (`id`) ON DELETE SET NULL;

