# SmartOJT Documentation & Database Specifications

Tài liệu thiết kế cơ sở dữ liệu **MySQL 8.0 chuẩn 3NF (UUIDv7, UTC, Stateful JWT Session & CHECK Constraints)** cho nền tảng quản lý thực tập doanh nghiệp 3 bên tích hợp IoT Attendance Kiosk (**SmartOJT**).

- **Target DBMS:** MySQL 8.0 (`utf8mb4_0900_ai_ci`, `time_zone = '+00:00'`)
- **Backend Stack:** ASP.NET Core 10 Web API + EF Core 10 (`MySql.EntityFrameworkCore`) + SignalR
- **Frontend Stack:** ReactJS + TypeScript
- **IoT Kiosk:** ESP32 + RC522 RFID + TFT Rotating QR (TOTP) + RTC DS3231 (UTC) + MQTT (Mosquitto)

---

## Sơ đồ ERD (Strict 3NF — 21 Tables)

> **Bản PDF Vector đầy đủ (3 trang: Sơ đồ ERD + Tên Foreign Keys + Định nghĩa 16 Enums):** [**Xem / Tải `smartojt_erd.pdf`**](./database/erd/smartojt_erd.pdf)

[![SmartOJT ERD](./database/erd/smartojt_erd.jpg)](./database/erd/smartojt_erd.pdf)

---

## Cấu trúc thư mục

```text
smartojt-docs/
├── database/
│   ├── erd/
│   │   ├── smartojt_erd.pdf          # Bản xuất PDF Vector 3 trang từ dbdiagram.io (ERD + FKs + Enums)
│   │   ├── smartojt_erd.jpg          # Ảnh preview độ phân giải cao (2600x4622) trích xuất từ PDF
│   │   ├── smartojt.dbml             # Mã nguồn DBML (UUID, UTC, 30 CHECK Constraints & TableGroups)
│   │   └── SMARTOJT_ERD_DESIGN.md    # Đặc tả kiến trúc 3NF, Session JWT, Role Subtypes & EF Core 10
│   └── sql/
│       ├── 01_schema_mysql8.sql      # DDL khởi tạo Database, 21 bảng, 24 CHECK Constraints, Indexes & FKs
│       ├── 02_seed_sample_data.sql   # Dữ liệu mẫu UUIDv7 thực tế xuyên suốt toàn bộ 21 bảng
│       └── 03_core_queries.sql       # 15 câu truy vấn SQL nghiệp vụ cốt lõi (Auth/Session + TP1 -> TP5)
└── README.md
```

---

## Hướng dẫn khởi chạy SQL trên MySQL 8.0

Chạy lần lượt 3 file trong thư mục [`database/sql/`](./database/sql/) trên MySQL Workbench, DataGrip hoặc MySQL CLI:

```bash
mysql -u root -p < database/sql/01_schema_mysql8.sql
mysql -u root -p < database/sql/02_seed_sample_data.sql
mysql -u root -p < database/sql/03_core_queries.sql
```
