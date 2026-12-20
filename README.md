# SmartOJT Documentation & Database Specifications

Tài liệu thiết kế cơ sở dữ liệu (MySQL 8.0 — Core 17 Bảng) cho nền tảng quản lý thực tập doanh nghiệp 3 bên tích hợp IoT Attendance Kiosk (**SmartOJT**).

- **Target DBMS:** MySQL 8.0 (`utf8mb4_0900_ai_ci`)
- **Backend Stack:** ASP.NET Core 10 Web API + EF Core 10 (`MySql.EntityFrameworkCore`) + SignalR
- **Frontend Stack:** ReactJS + TypeScript
- **IoT Kiosk:** ESP32 + RC522 RFID + TFT Rotating QR (TOTP) + RTC DS3231 + MQTT (Mosquitto)

---

## Sơ đồ ERD (Core 17 Tables)

![SmartOJT ERD](./database/erd/smartojt_erd.jpg)

---

## Cấu trúc thư mục

```text
smartojt-docs/
├── database/
│   ├── erd/
│   │   ├── smartojt_erd.jpg          # Sơ đồ ERD trực quan (dbdiagram.io)
│   │   ├── smartojt.dbml             # Mã nguồn DBML Core 17 bảng (kèm TableGroups)
│   │   └── SMARTOJT_ERD_DESIGN.md    # Đặc tả kiến trúc 3NF, Indexes & hướng dẫn EF Core 10
│   └── sql/
│       ├── 01_schema_mysql8.sql      # DDL khởi tạo Database, 17 bảng, Indexes & Foreign Keys
│       ├── 02_seed_sample_data.sql   # Dữ liệu mẫu thực tế xuyên suốt toàn bộ 17 bảng
│       └── 03_core_queries.sql       # 14 câu truy vấn SQL nghiệp vụ cốt lõi (TP1 -> TP5)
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
