-- ============================================================================
-- SmartOJT Core Business & Reporting SQL Queries (MySQL 8.0)
-- Covers Modules A, B, C, D across all 6 Authenticated Roles + Guest QR Verify
-- ============================================================================

USE `smartojt`;

-- ============================================================================
-- MODULE A (TP1): TERMS, RECRUITMENT & PLACEMENTS
-- ============================================================================

-- [Q01] STUDENT Job Board: List APPROVED positions in an active term with remaining quota
SELECT
    jp.id                  AS position_id,
    c.name                 AS company_name,
    jp.title,
    jp.work_location,
    jp.quota,
    COUNT(p.id)            AS filled_slots,
    (jp.quota - COUNT(p.id)) AS remaining_slots
FROM `job_position` jp
JOIN `company` c
  ON c.id = jp.company_id
 AND c.approval_status = 'APPROVED'
LEFT JOIN `placement` p
  ON p.position_id = jp.id
 AND p.status <> 'CANCELLED'
WHERE jp.term_id = 1
  AND jp.approval_status = 'APPROVED'
GROUP BY jp.id, c.name, jp.title, jp.work_location, jp.quota
HAVING remaining_slots > 0
ORDER BY jp.created_at DESC;

-- [Q02] STUDENT Application Limit Check: Verify remaining allowed applications in a term
SELECT
    t.id                   AS term_id,
    t.code                 AS term_code,
    t.max_applications,
    COUNT(a.id)            AS active_applications_used,
    (t.max_applications - COUNT(a.id)) AS remaining_allowed
FROM `ojt_term` t
LEFT JOIN `job_position` jp
  ON jp.term_id = t.id
LEFT JOIN `application` a
  ON a.position_id = jp.id
 AND a.student_id = 6
 AND a.status NOT IN ('WITHDRAWN', 'REJECTED')
WHERE t.id = 1
GROUP BY t.id, t.code, t.max_applications;

-- [Q03] OJT_COORDINATOR: Track UNPLACED eligible students in a specific OJT term
SELECT
    sp.student_code,
    u.full_name,
    u.email,
    u.phone,
    sp.major,
    sp.cohort,
    COUNT(a.id)            AS total_applications_submitted
FROM `term_student` ts
JOIN `student_profile` sp ON sp.user_id = ts.student_id
JOIN `user` u             ON u.id = sp.user_id
LEFT JOIN `placement` p
  ON p.term_id = ts.term_id
 AND p.student_id = ts.student_id
 AND p.status <> 'CANCELLED'
LEFT JOIN `job_position` jp
  ON jp.term_id = ts.term_id
LEFT JOIN `application` a
  ON a.position_id = jp.id
 AND a.student_id = ts.student_id
WHERE ts.term_id = 1
  AND ts.eligibility_status = 'ELIGIBLE'
  AND p.id IS NULL
GROUP BY sp.student_code, u.full_name, u.email, u.phone, sp.major, sp.cohort
ORDER BY sp.student_code;

-- [Q04] COMPANY_REP / MENTOR Scoped Intern Roster (strictly scoped by company_id)
SELECT
    p.id                   AS placement_id,
    sp.student_code,
    su.full_name           AS student_name,
    jp.title               AS position_title,
    mu.full_name           AS mentor_name,
    lu.full_name           AS lecturer_name,
    p.start_date,
    p.end_date,
    p.status
FROM `placement` p
JOIN `student_profile` sp ON sp.user_id = p.student_id
JOIN `user` su            ON su.id = sp.user_id
JOIN `job_position` jp    ON jp.id = p.position_id
LEFT JOIN `user` mu       ON mu.id = p.mentor_id
LEFT JOIN `user` lu       ON lu.id = p.lecturer_id
WHERE p.company_id = 1
  -- Uncomment for MENTOR role scoping:
  -- AND p.mentor_id = 5
ORDER BY p.status, sp.student_code;

-- ============================================================================
-- MODULE B (TP4 & TP5): IOT ATTENDANCE KIOSK, OFFLINE SYNC & TIMESHEET
-- ============================================================================

-- [Q05] IOT KIOSK RFID Verification: Validate tapped rfid_uid belongs to an ACTIVE intern
--       at that kiosk's company AND current timestamp falls within company check-in/out window
SELECT
    p.id                   AS placement_id,
    k.id                   AS kiosk_id,
    sp.student_code,
    u.full_name            AS student_name,
    c.checkin_window_start,
    c.checkout_window_end
FROM `kiosk` k
JOIN `company` c          ON c.id = k.company_id
JOIN `student_profile` sp ON sp.rfid_uid = 'A4F92C11'
JOIN `user` u             ON u.id = sp.user_id AND u.is_active = TRUE
JOIN `placement` p
  ON p.student_id = sp.user_id
 AND p.company_id = k.company_id
 AND p.status = 'ACTIVE'
WHERE k.device_code = 'ESP32-FSOFT-FT1-01'
  AND k.is_active = TRUE
  AND TIME('2026-06-03 08:02:15') BETWEEN c.checkin_window_start AND c.checkout_window_end;

-- [Q06] IOT KIOSK Idempotent Offline Sync Insert (safe against ESP32 MQTT/HTTP retries)
INSERT INTO `attendance_record` (
    `placement_id`, `kiosk_id`, `correction_request_id`, `idempotency_key`,
    `work_date`, `check_type`, `method`, `recorded_at`, `synced_at`, `is_offline_sync`
)
VALUES (
    2, 1, NULL, 'ESP32-FT1-20260603-080015-B81E4D22',
    '2026-06-03', 'CHECK_IN', 'RFID', '2026-06-03 08:00:15', NOW(), TRUE
)
ON DUPLICATE KEY UPDATE
    `synced_at` = `attendance_record`.`synced_at`;

-- [Q07] STUDENT / MENTOR Personal Daily Timesheet (paired CHECK_IN & CHECK_OUT + hours worked)
SELECT
    ar.work_date,
    MIN(CASE WHEN ar.check_type = 'CHECK_IN'  THEN ar.recorded_at END) AS first_check_in,
    MAX(CASE WHEN ar.check_type = 'CHECK_OUT' THEN ar.recorded_at END) AS last_check_out,
    GROUP_CONCAT(DISTINCT ar.method ORDER BY ar.method SEPARATOR ', ')  AS methods_used,
    ROUND(
        TIMESTAMPDIFF(
            MINUTE,
            MIN(CASE WHEN ar.check_type = 'CHECK_IN'  THEN ar.recorded_at END),
            MAX(CASE WHEN ar.check_type = 'CHECK_OUT' THEN ar.recorded_at END)
        ) / 60.0,
        2
    ) AS gross_hours
FROM `attendance_record` ar
WHERE ar.placement_id = 1
GROUP BY ar.work_date
ORDER BY ar.work_date DESC;

-- [Q08] Attendance Summary per Placement (valid full days + approved leave days)
SELECT
    p.id                   AS placement_id,
    sp.student_code,
    u.full_name,
    t.min_attendance_rate  AS required_rate_pct,
    COALESCE(att.completed_work_days, 0) AS completed_work_days,
    COALESCE(lv.approved_leave_days, 0)  AS approved_leave_days
FROM `placement` p
JOIN `ojt_term` t         ON t.id = p.term_id
JOIN `student_profile` sp ON sp.user_id = p.student_id
JOIN `user` u             ON u.id = sp.user_id
LEFT JOIN (
    SELECT
        placement_id,
        COUNT(*) AS completed_work_days
    FROM (
        SELECT placement_id, work_date
        FROM `attendance_record`
        GROUP BY placement_id, work_date
        HAVING SUM(check_type = 'CHECK_IN') > 0
           AND SUM(check_type = 'CHECK_OUT') > 0
    ) daily_complete
    GROUP BY placement_id
) att ON att.placement_id = p.id
LEFT JOIN (
    SELECT
        placement_id,
        SUM(DATEDIFF(COALESCE(end_date, target_date), target_date) + 1) AS approved_leave_days
    FROM `attendance_request`
    WHERE request_type = 'LEAVE'
      AND status = 'APPROVED'
    GROUP BY placement_id
) lv ON lv.placement_id = p.id
WHERE p.term_id = 1;

-- ============================================================================
-- MODULE C (TP2): WEEKLY LOGS, REQUESTS & BACKGROUND ALERT JOBS
-- ============================================================================

-- [Q09] BACKGROUND JOB: Detect IoT Kiosks offline beyond term threshold (> 5 mins)
SELECT
    k.id                   AS kiosk_id,
    k.device_code,
    k.name,
    c.name                 AS company_name,
    k.last_heartbeat_at,
    TIMESTAMPDIFF(MINUTE, k.last_heartbeat_at, NOW()) AS minutes_since_heartbeat
FROM `kiosk` k
JOIN `company` c ON c.id = k.company_id
WHERE k.is_active = TRUE
  AND k.connection_status <> 'MAINTENANCE'
  AND (
      k.last_heartbeat_at IS NULL
      OR TIMESTAMPDIFF(MINUTE, k.last_heartbeat_at, NOW()) > 5
  );

-- [Q10] BACKGROUND JOB: Detect placements with CHECK_IN but missing CHECK_OUT on a given date
SELECT
    p.id                   AS placement_id,
    sp.student_code,
    u.full_name,
    ar.work_date,
    MIN(ar.recorded_at)    AS check_in_time
FROM `attendance_record` ar
JOIN `placement` p        ON p.id = ar.placement_id
JOIN `student_profile` sp ON sp.user_id = p.student_id
JOIN `user` u             ON u.id = sp.user_id
WHERE ar.work_date = '2026-06-02'
GROUP BY p.id, sp.student_code, u.full_name, ar.work_date
HAVING SUM(ar.check_type = 'CHECK_IN') > 0
   AND SUM(ar.check_type = 'CHECK_OUT') = 0;

-- [Q11] LECTURER Dashboard: Assigned students' approved logs, total hours & open alerts
SELECT
    p.id                   AS placement_id,
    sp.student_code,
    su.full_name           AS student_name,
    c.name                 AS company_name,
    t.required_weekly_logs,
    COUNT(DISTINCT CASE WHEN wl.status = 'APPROVED' THEN wl.id END) AS approved_logs_count,
    COALESCE(SUM(DISTINCT CASE WHEN wl.status = 'APPROVED' THEN wl.working_hours END), 0) AS approved_hours,
    COUNT(DISTINCT CASE WHEN al.status = 'OPEN' THEN al.id END)     AS open_alerts_count
FROM `placement` p
JOIN `ojt_term` t         ON t.id = p.term_id
JOIN `student_profile` sp ON sp.user_id = p.student_id
JOIN `user` su            ON su.id = sp.user_id
JOIN `company` c          ON c.id = p.company_id
LEFT JOIN `weekly_log` wl ON wl.placement_id = p.id
LEFT JOIN `alert` al      ON al.placement_id = p.id
WHERE p.lecturer_id = 3
  AND p.term_id = 1
GROUP BY p.id, sp.student_code, su.full_name, c.name, t.required_weekly_logs
ORDER BY open_alerts_count DESC, sp.student_code;

-- ============================================================================
-- MODULE D (TP3): EVALUATIONS, GRADING, QR VERIFICATION & AUDIT TRAIL
-- ============================================================================

-- [Q12] OJT_COORDINATOR / LECTURER: Full Term Grading & Evaluation Report (Excel Export Query)
SELECT
    t.code                 AS term_code,
    sp.student_code,
    su.full_name           AS student_name,
    sp.major,
    c.name                 AS company_name,
    jp.title               AS position_title,
    p.status               AS placement_status,
    mid_ev.total_score     AS midterm_mentor_score,
    fin_ev.total_score     AS final_mentor_score,
    fr.final_score         AS lecturer_final_grade,
    fr.pass_status,
    cc.certificate_no
FROM `placement` p
JOIN `ojt_term` t         ON t.id = p.term_id
JOIN `student_profile` sp ON sp.user_id = p.student_id
JOIN `user` su            ON su.id = sp.user_id
JOIN `company` c          ON c.id = p.company_id
JOIN `job_position` jp    ON jp.id = p.position_id
LEFT JOIN `evaluation` mid_ev
  ON mid_ev.placement_id = p.id AND mid_ev.eval_type = 'MIDTERM'
LEFT JOIN `evaluation` fin_ev
  ON fin_ev.placement_id = p.id AND fin_ev.eval_type = 'FINAL'
LEFT JOIN `final_report` fr
  ON fr.placement_id = p.id
LEFT JOIN `completion_certificate` cc
  ON cc.placement_id = p.id AND cc.is_revoked = FALSE
WHERE p.term_id = 1
ORDER BY sp.student_code;

-- [Q13] GUEST (Unauthenticated): Public QR Completion Certificate Verification
SELECT
    cc.certificate_no,
    cc.issued_at,
    cc.is_revoked,
    cc.revoked_reason,
    u.full_name            AS student_name,
    sp.student_code,
    sp.major,
    c.name                 AS company_name,
    jp.title               AS internship_position,
    t.name                 AS ojt_term_name,
    p.start_date,
    p.end_date,
    fr.pass_status
FROM `completion_certificate` cc
JOIN `placement` p        ON p.id = cc.placement_id
JOIN `student_profile` sp ON sp.user_id = p.student_id
JOIN `user` u             ON u.id = sp.user_id
JOIN `company` c          ON c.id = p.company_id
JOIN `job_position` jp    ON jp.id = p.position_id
JOIN `ojt_term` t         ON t.id = p.term_id
JOIN `final_report` fr    ON fr.placement_id = p.id
WHERE cc.verify_token = '550e8400-e29b-41d4-a716-446655440000';

-- [Q14] ADMIN: Audit Log Trail for Sensitive Actions (Grades, Attendance Corrections, Certificates)
SELECT
    al.id,
    al.created_at,
    COALESCE(u.full_name, 'SYSTEM / IOT_SYNC') AS actor_name,
    u.role                 AS actor_role,
    al.action,
    al.entity_name,
    al.entity_id,
    al.old_value,
    al.new_value,
    al.ip_address
FROM `audit_log` al
LEFT JOIN `user` u ON u.id = al.actor_id
ORDER BY al.created_at DESC
LIMIT 50;
