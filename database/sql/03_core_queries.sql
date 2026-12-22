-- ============================================================================
-- SmartOJT Core Business & Reporting SQL Queries (MySQL 8.0 - UUIDv7 & UTC)
-- Covers Auth/JWT Sessions + Modules A, B, C, D across 6 Roles + Guest QR
-- ============================================================================

USE `smartojt`;
SET time_zone = '+00:00';

-- ============================================================================
-- CORE AUTH: MULTI-ROLE RBAC & STATEFUL JWT SESSION MANAGEMENT
-- ============================================================================

-- [Q01] AUTH LOGIN: Load user identity, aggregated ENUM roles, and tenant company_id (if HR/Mentor)
SELECT
    u.id                       AS user_id,
    u.email,
    u.full_name,
    u.is_active,
    cm.company_id              AS tenant_company_id,
    sp.student_code,
    lp.lecturer_code,
    JSON_ARRAYAGG(ur.role)     AS assigned_roles
FROM `user` u
JOIN `user_role` ur            ON ur.user_id = u.id
LEFT JOIN `company_member` cm  ON cm.user_id = u.id
LEFT JOIN `student_profile` sp ON sp.user_id = u.id
LEFT JOIN `lecturer_profile` lp ON lp.user_id = u.id
WHERE u.email = 'coordinator@uni.edu.vn'
  AND u.is_active = TRUE
GROUP BY u.id, u.email, u.full_name, u.is_active, cm.company_id, sp.student_code, lp.lecturer_code;

-- [Q02] JWT REFRESH / SESSION VALIDATION: Verify session is active, unrevoked, and unexpired in UTC
SELECT
    s.id                       AS session_id,
    s.user_id,
    s.device_info,
    s.ip_address,
    s.expires_at_utc
FROM `user_session` s
JOIN `user` u ON u.id = s.user_id
WHERE s.refresh_token_hash = 'sha256_9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08'
  AND s.revoked_at_utc IS NULL
  AND s.expires_at_utc > UTC_TIMESTAMP()
  AND u.is_active = TRUE;

-- [Q03] FORCE LOGOUT ALL DEVICES (when Admin deactivates an account or user changes password)
UPDATE `user_session`
SET `revoked_at_utc` = UTC_TIMESTAMP(),
    `revoked_reason` = 'PASSWORD_CHANGED_OR_FORCE_LOGOUT'
WHERE `user_id` = '01978001-0000-7000-8000-000000000006'
  AND `revoked_at_utc` IS NULL;

-- ============================================================================
-- MODULE A (TP1): TERMS, RECRUITMENT & STRICT-3NF PLACEMENTS
-- ============================================================================

-- [Q04] STUDENT Job Board: List APPROVED positions with effective address & remaining quota
SELECT
    jp.id                      AS position_id,
    c.name                     AS company_name,
    jp.title,
    COALESCE(jp.work_location, c.ojt_address) AS effective_work_location,
    jp.quota,
    COUNT(p.id)                AS filled_slots,
    (jp.quota - COUNT(p.id))   AS remaining_slots
FROM `job_position` jp
JOIN `company` c
  ON c.id = jp.company_id
 AND c.approval_status = 'APPROVED'
LEFT JOIN `application` a
  ON a.position_id = jp.id
LEFT JOIN `placement` p
  ON p.application_id = a.id
 AND p.status <> 'CANCELLED'
WHERE jp.term_id = '01978005-0000-7000-8000-000000000001'
  AND jp.approval_status = 'APPROVED'
GROUP BY jp.id, c.name, jp.title, effective_work_location, jp.quota
HAVING remaining_slots > 0
ORDER BY jp.created_at_utc DESC;

-- [Q05] OJT_COORDINATOR: Track UNPLACED eligible students in an OJT term (strict 3NF join)
SELECT
    sp.student_code,
    u.full_name,
    u.email,
    u.phone,
    sp.major,
    sp.cohort,
    COUNT(DISTINCT a_all.id)   AS total_applications_in_term
FROM `term_student` ts
JOIN `student_profile` sp ON sp.user_id = ts.student_id
JOIN `user` u             ON u.id = sp.user_id
LEFT JOIN (
    `application` a_placed
    JOIN `job_position` jp_placed ON jp_placed.id = a_placed.position_id
    JOIN `placement` p            ON p.application_id = a_placed.id AND p.status <> 'CANCELLED'
) ON a_placed.student_id = ts.student_id
 AND jp_placed.term_id = ts.term_id
LEFT JOIN (
    `application` a_all
    JOIN `job_position` jp_all ON jp_all.id = a_all.position_id
) ON a_all.student_id = ts.student_id
 AND jp_all.term_id = ts.term_id
WHERE ts.term_id = '01978005-0000-7000-8000-000000000001'
  AND ts.eligibility_status = 'ELIGIBLE'
  AND p.id IS NULL
GROUP BY sp.student_code, u.full_name, u.email, u.phone, sp.major, sp.cohort
ORDER BY sp.student_code;

-- [Q06] COMPANY_REP / MENTOR Scoped Intern Roster (resolved cleanly via application -> job_position)
SELECT
    p.id                       AS placement_id,
    sp.student_code,
    su.full_name               AS student_name,
    jp.title                   AS position_title,
    mu.full_name               AS mentor_name,
    lu.full_name               AS lecturer_name,
    p.start_date,
    p.end_date,
    p.status
FROM `placement` p
JOIN `application` a      ON a.id = p.application_id
JOIN `job_position` jp    ON jp.id = a.position_id
JOIN `student_profile` sp ON sp.user_id = a.student_id
JOIN `user` su            ON su.id = sp.user_id
LEFT JOIN `user` mu       ON mu.id = p.mentor_id
LEFT JOIN `user` lu       ON lu.id = p.lecturer_id
WHERE jp.company_id = '01978004-0000-7000-8000-000000000001'
  -- Uncomment for MENTOR scoping:
  -- AND p.mentor_id = '01978001-0000-7000-8000-000000000005'
ORDER BY p.status, sp.student_code;

-- ============================================================================
-- MODULE B (TP4 & TP5): IOT KIOSK, UTC-TO-LOCAL TIMESHEET & OFFLINE SYNC
-- ============================================================================

-- [Q07] IOT KIOSK RFID Check-in Verification (converts UTC tap time to company local time +07:00)
SELECT
    p.id                       AS placement_id,
    k.id                       AS kiosk_id,
    sp.student_code,
    u.full_name                AS student_name,
    c.checkin_window_start,
    c.checkout_window_end
FROM `kiosk` k
JOIN `company` c          ON c.id = k.company_id
JOIN `student_profile` sp ON sp.rfid_uid = 'B81E4D22'
JOIN `user` u             ON u.id = sp.user_id AND u.is_active = TRUE
JOIN `application` a      ON a.student_id = sp.user_id
JOIN `job_position` jp    ON jp.id = a.position_id AND jp.company_id = k.company_id
JOIN `placement` p        ON p.application_id = a.id AND p.status = 'ACTIVE'
WHERE k.device_code = 'ESP32-FSOFT-FT1-01'
  AND k.is_active = TRUE
  AND TIME(DATE_ADD('2026-06-03 01:02:15', INTERVAL 7 HOUR))
      BETWEEN c.checkin_window_start AND c.checkout_window_end;

-- [Q08] IOT KIOSK Idempotent Offline Sync Insert (UUIDv7 + idempotency_key)
INSERT INTO `attendance_record` (
    `id`, `placement_id`, `kiosk_id`, `correction_request_id`, `idempotency_key`,
    `check_type`, `method`, `recorded_at_utc`, `synced_at_utc`, `is_offline_sync`
)
VALUES (
    '01978012-0000-7000-8000-000000000099',
    '01978009-0000-7000-8000-000000000002',
    '01978010-0000-7000-8000-000000000001',
    NULL,
    'ESP32-FT1-20260603T010015Z-B81E4D22',
    'CHECK_IN', 'RFID', '2026-06-03 01:00:15', UTC_TIMESTAMP(), TRUE
)
ON DUPLICATE KEY UPDATE
    `synced_at_utc` = `attendance_record`.`synced_at_utc`;

-- [Q09] STUDENT Daily Timesheet (derives Vietnam local date +07:00 from recorded_at_utc without redundant work_date)
SELECT
    DATE(DATE_ADD(ar.recorded_at_utc, INTERVAL 7 HOUR)) AS local_work_date_ict,
    MIN(CASE WHEN ar.check_type = 'CHECK_IN'  THEN DATE_ADD(ar.recorded_at_utc, INTERVAL 7 HOUR) END) AS first_check_in_ict,
    MAX(CASE WHEN ar.check_type = 'CHECK_OUT' THEN DATE_ADD(ar.recorded_at_utc, INTERVAL 7 HOUR) END) AS last_check_out_ict,
    GROUP_CONCAT(DISTINCT ar.method ORDER BY ar.method SEPARATOR ', ') AS methods_used,
    ROUND(
        TIMESTAMPDIFF(
            MINUTE,
            MIN(CASE WHEN ar.check_type = 'CHECK_IN'  THEN ar.recorded_at_utc END),
            MAX(CASE WHEN ar.check_type = 'CHECK_OUT' THEN ar.recorded_at_utc END)
        ) / 60.0,
        2
    ) AS gross_hours
FROM `attendance_record` ar
WHERE ar.placement_id = '01978009-0000-7000-8000-000000000001'
GROUP BY DATE(DATE_ADD(ar.recorded_at_utc, INTERVAL 7 HOUR))
ORDER BY local_work_date_ict DESC;

-- ============================================================================
-- MODULE C (TP2): WEEKLY LOGS, REQUESTS & BACKGROUND ALERT JOBS
-- ============================================================================

-- [Q10] STUDENT / MENTOR Weekly Logs with Computed Week Date Range (no redundant week_start_date stored)
SELECT
    wl.id                      AS weekly_log_id,
    wl.week_number,
    DATE_ADD(p.start_date, INTERVAL (wl.week_number - 1) * 7 DAY)       AS computed_week_start,
    DATE_ADD(p.start_date, INTERVAL ((wl.week_number - 1) * 7) + 6 DAY) AS computed_week_end,
    wl.working_hours,
    wl.status,
    wl.submitted_at_utc
FROM `weekly_log` wl
JOIN `placement` p ON p.id = wl.placement_id
WHERE wl.placement_id = '01978009-0000-7000-8000-000000000001'
ORDER BY wl.week_number;

-- [Q11] BACKGROUND JOB: Detect IoT Kiosks offline beyond threshold (> 5 mins in UTC)
SELECT
    k.id                       AS kiosk_id,
    k.device_code,
    k.name,
    c.name                     AS company_name,
    k.last_heartbeat_at_utc,
    TIMESTAMPDIFF(MINUTE, k.last_heartbeat_at_utc, UTC_TIMESTAMP()) AS minutes_offline
FROM `kiosk` k
JOIN `company` c ON c.id = k.company_id
WHERE k.is_active = TRUE
  AND k.connection_status <> 'MAINTENANCE'
  AND (
      k.last_heartbeat_at_utc IS NULL
      OR TIMESTAMPDIFF(MINUTE, k.last_heartbeat_at_utc, UTC_TIMESTAMP()) > 5
  );

-- [Q12] LECTURER Dashboard: Assigned students' approved logs & open alerts
SELECT
    p.id                       AS placement_id,
    sp.student_code,
    su.full_name               AS student_name,
    c.name                     AS company_name,
    t.required_weekly_logs,
    COUNT(DISTINCT CASE WHEN wl.status = 'APPROVED' THEN wl.id END) AS approved_logs_count,
    COUNT(DISTINCT CASE WHEN al.status = 'OPEN'     THEN al.id END) AS open_alerts_count
FROM `placement` p
JOIN `application` a      ON a.id = p.application_id
JOIN `job_position` jp    ON jp.id = a.position_id
JOIN `ojt_term` t         ON t.id = jp.term_id
JOIN `company` c          ON c.id = jp.company_id
JOIN `student_profile` sp ON sp.user_id = a.student_id
JOIN `user` su            ON su.id = sp.user_id
LEFT JOIN `weekly_log` wl ON wl.placement_id = p.id
LEFT JOIN `alert` al      ON al.placement_id = p.id
WHERE p.lecturer_id = '01978001-0000-7000-8000-000000000003'
  AND jp.term_id = '01978005-0000-7000-8000-000000000001'
GROUP BY p.id, sp.student_code, su.full_name, c.name, t.required_weekly_logs
ORDER BY open_alerts_count DESC, sp.student_code;

-- ============================================================================
-- MODULE D (TP3): EVALUATIONS, GRADING, QR VERIFICATION & AUDIT TRAIL
-- ============================================================================

-- [Q13] OJT_COORDINATOR Term Export: Dynamically computes Mentor evaluation average (no redundant total_score)
SELECT
    t.code                     AS term_code,
    sp.student_code,
    su.full_name               AS student_name,
    c.name                     AS company_name,
    jp.title                   AS position_title,
    p.status                   AS placement_status,
    ROUND((mid_ev.attitude_score + mid_ev.technical_score + mid_ev.teamwork_score) / 3.0, 2) AS midterm_mentor_avg,
    ROUND((fin_ev.attitude_score + fin_ev.technical_score + fin_ev.teamwork_score) / 3.0, 2) AS final_mentor_avg,
    fr.final_score             AS lecturer_final_grade,
    fr.pass_status,
    cc.certificate_no
FROM `placement` p
JOIN `application` a      ON a.id = p.application_id
JOIN `job_position` jp    ON jp.id = a.position_id
JOIN `ojt_term` t         ON t.id = jp.term_id
JOIN `company` c          ON c.id = jp.company_id
JOIN `student_profile` sp ON sp.user_id = a.student_id
JOIN `user` su            ON su.id = sp.user_id
LEFT JOIN `evaluation` mid_ev
  ON mid_ev.placement_id = p.id AND mid_ev.eval_type = 'MIDTERM'
LEFT JOIN `evaluation` fin_ev
  ON fin_ev.placement_id = p.id AND fin_ev.eval_type = 'FINAL'
LEFT JOIN `final_report` fr
  ON fr.placement_id = p.id
LEFT JOIN `completion_certificate` cc
  ON cc.placement_id = p.id AND cc.revoked_at_utc IS NULL
WHERE jp.term_id = '01978005-0000-7000-8000-000000000001'
ORDER BY sp.student_code;

-- [Q14] GUEST (Unauthenticated): Public QR Completion Certificate Verification
SELECT
    cc.certificate_no,
    cc.issued_at_utc,
    (cc.revoked_at_utc IS NOT NULL) AS is_revoked,
    cc.revoked_at_utc,
    cc.revoked_reason,
    u.full_name                AS student_name,
    sp.student_code,
    sp.major,
    c.name                     AS company_name,
    jp.title                   AS internship_position,
    t.name                     AS ojt_term_name,
    p.start_date,
    p.end_date,
    fr.pass_status
FROM `completion_certificate` cc
JOIN `placement` p        ON p.id = cc.placement_id
JOIN `application` a      ON a.id = p.application_id
JOIN `job_position` jp    ON jp.id = a.position_id
JOIN `company` c          ON c.id = jp.company_id
JOIN `ojt_term` t         ON t.id = jp.term_id
JOIN `student_profile` sp ON sp.user_id = a.student_id
JOIN `user` u             ON u.id = sp.user_id
JOIN `final_report` fr    ON fr.placement_id = p.id
WHERE cc.verify_token = '550e8400-e29b-41d4-a716-446655440000';

-- [Q15] ADMIN: Audit Log Trail for Sensitive Actions
SELECT
    al.id,
    al.created_at_utc,
    COALESCE(u.full_name, 'SYSTEM / IOT_SYNC') AS actor_name,
    al.action,
    al.entity_name,
    al.entity_id,
    al.old_value,
    al.new_value,
    al.ip_address
FROM `audit_log` al
LEFT JOIN `user` u ON u.id = al.actor_id
ORDER BY al.created_at_utc DESC
LIMIT 50;
