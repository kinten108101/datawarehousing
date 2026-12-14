> [!WARNING]
> This document is work-in-progress / LLM-generated!

# Hướng dẫn sử dụng Backend Scala 3 & Data Warehouse (TiDB / PostgreSQL)

Tài liệu này hướng dẫn thành viên trong nhóm cách cấu hình, khởi chạy và sử dụng **Backend Scala 3** kết nối với **TiDB Cloud (PostgreSQL-compatible)** hoặc **PostgreSQL local**, cũng như cách tích hợp dữ liệu Kaggle, Open-Meteo và giao diện Qt (`ui/`).

## 1. Tổng quan kiến trúc & Công nghệ

* **Ngôn ngữ & Runtime:** Scala `3.10.0` (JVM / `sbt 2.0.10`)
* **HTTP Server & JSON:** Cask `0.11.3` (Undertow + uJson), hỗ trợ CORS (`*`, gồm cả `OPTIONS` preflight)
* **Database & Pooling:** `org.postgresql:postgresql` `42.7.5` (`JDBC` + `CopyManager`) và `HikariCP` `6.3.0`
* **Cấu hình SSL & Timeout cho TiDB Cloud Starter:**
  * Hỗ trợ `sslmode=verify-full` qua `org.postgresql.ssl.DefaultJavaSSLFactory` (không cần chép file `root.crt` thủ công nếu dùng CA mặc định của JVM).
  * Cấu hình pool `idleTimeout = 180s`, `maxLifetime = 240s`, `keepaliveTime = 60s` để tự làm mới kết nối trước ngưỡng idle timeout ~340s của TiDB Cloud Starter.
* **Cấu trúc mã nguồn chính:**
  * [`build.sbt`](build.sbt) — khai báo dependencies (`Spark 4.2.0`, `Cask`, `HikariCP`, `PostgreSQL JDBC`, `commons-csv`, `munit`)
  * [`src/main/scala/dalatdss/config/AppConfig.scala`](src/main/scala/dalatdss/config/AppConfig.scala) — đọc biến môi trường từ hệ thống hoặc `.env`
  * [`src/main/scala/dalatdss/db/Database.scala`](src/main/scala/dalatdss/db/Database.scala) — HikariCP pool, transaction helper và chạy script DDL/seed
  * [`src/main/scala/dalatdss/services/KaggleIngestService.scala`](src/main/scala/dalatdss/services/KaggleIngestService.scala) — tải dataset từ Kaggle API và nạp thẳng vào schema `raw` bằng `COPY`
  * [`src/main/scala/dalatdss/services/WeatherSyncService.scala`](src/main/scala/dalatdss/services/WeatherSyncService.scala) — đồng bộ thời tiết Đà Lạt từ Open-Meteo và cập nhật `dw.dim_date`
  * [`src/main/scala/dalatdss/services/DssService.scala`](src/main/scala/dalatdss/services/DssService.scala) — truy vấn Star Schema (`dw.*`), chạy What-If simulation, drill-down và feedback loop
  * [`src/main/scala/dalatdss/Main.scala`](src/main/scala/dalatdss/Main.scala) — định nghĩa toàn bộ REST endpoints tại cổng `8000`
  * [`sql/01_init_dw.sql`](sql/01_init_dw.sql) — DDL tạo 2 schema `raw` và `dw` (Star Schema: `dim_date`, `dim_theme`, `dim_segment`, `dim_weather`, `fact_theme_signal` + các bảng metadata/feedback)
  * [`sql/02_seed_reference.sql`](sql/02_seed_reference.sql) — seed dữ liệu tham chiếu mặc định (4 chủ đề, 3 phân khúc, 4 trạng thái thời tiết, 3 bộ trọng số, 3 sự kiện)

## 2. Cấu hình môi trường (`.env`)

1. Tạo file `.env` từ mẫu [`.env.example`](.env.example):
   ```sh
   cp .env.example .env
   ```
2. Điền thông số kết nối TiDB Cloud (PostgreSQL-compatible) vào `.env`:
   ```dotenv
   DB_HOST=<your-cluster>.gateway01.us-east-1.prod.aws.pg.tidbcloud.com
   DB_PORT=5432
   DB_NAME=postgres
   DB_USER=<your-prefix>.postgres
   DB_PASSWORD=<your-password>
   DB_SSLMODE=verify-full
   DB_SSLROOTCERT=

   API_HOST=0.0.0.0
   API_PORT=8000

   # Kaggle (dataset công khai có thể chạy không cần key; dataset private cần điền token)
   KAGGLE_USERNAME=<your-kaggle-username>
   KAGGLE_KEY=<your-kaggle-key-or-KGAT-token>
   KAGGLE_DATASET=phamtheds/hotel-booking-rating-dataset
   RAW_DATA_DIR=./data/raw
   ```

> **Bảo mật:** File `.env` đã được khai báo trong `.gitignore` và `.dockerignore`. Tuyệt đối không đưa mật khẩu DB hoặc Kaggle key lên GitHub.

## 3. Cách chạy Backend

### Cách A: Chạy bằng Docker Compose (Khuyên dùng)
*(Yêu cầu đã bật Docker Desktop)*

```sh
docker compose up --build backend
```
* Server sẽ khởi động tại `http://localhost:8000`.
* Dữ liệu tải về từ Kaggle được lưu cache ở `./data/raw` (mount vào `/data/raw` trong container).
* Xem log: `docker compose logs -f backend`
* Dừng server: `docker compose down`

#### Chạy kèm PostgreSQL local (khi cần test offline không dùng TiDB Cloud)
[`docker-compose.yml`](docker-compose.yml) có sẵn profile `local-db`:
```sh
docker compose --profile local-db up --build
```
*(Khi dùng `local-db`, chỉnh `.env` thành `DB_HOST=postgres-local`, `DB_SSLMODE=disable` nếu chạy trong mạng Docker).*

### Cách B: Chạy trực tiếp bằng `sbt` (nếu máy đã cài JDK & `sbt`)

```sh
sbt compile
sbt test
sbt run
```

## 4. Quy trình khởi tạo & kiểm tra nhanh (Quickstart)

Sau khi server chạy tại `http://localhost:8000`, mở terminal khác (PowerShell hoặc bash) và gọi lần lượt:

1. **Kiểm tra sức khỏe kết nối DB:**
   ```powershell
   Invoke-RestMethod -Uri "http://localhost:8000/health"
   ```
2. **Khởi tạo toàn bộ bảng `raw` và `dw` + seed dữ liệu tham chiếu:**
   ```powershell
   Invoke-RestMethod -Method Post -Uri "http://localhost:8000/api/db/init"
   ```
3. **Tải dataset từ Kaggle API đổ thẳng xuống bảng `raw.kaggle_*` qua JDBC `COPY`:**
   ```powershell
   Invoke-RestMethod -Method Post -Uri "http://localhost:8000/api/ingest/kaggle" `
     -ContentType "application/json" `
     -Body '{"dataset_slug": "phamtheds/hotel-booking-rating-dataset", "force_refresh": true}'
   ```
4. **Kiểm tra lịch sử nạp:**
   ```powershell
   Invoke-RestMethod -Uri "http://localhost:8000/api/ingest/audit"
   ```
5. **Đồng bộ thời tiết Đà Lạt từ Open-Meteo (tự điền `raw.open_meteo_daily` và `dw.dim_date`):**
   ```powershell
   Invoke-RestMethod -Method Post -Uri "http://localhost:8000/api/ingest/open-meteo" `
     -ContentType "application/json" `
     -Body '{"start_date": "2026-11-01", "end_date": "2026-12-09"}'
   ```
6. *(Tùy chọn, để test giao diện trước khi chạy Spark ETL hoàn chỉnh)* **Seed dữ liệu mẫu vào `dw.fact_theme_signal`:**
   ```powershell
   Invoke-RestMethod -Method Post -Uri "http://localhost:8000/api/dw/seed-sample"
   ```

## 5. Danh sách REST API Endpoints

### System & Database
| Method | Endpoint | Mô tả |
| :--- | :--- | :--- |
| `GET` | `/` | Kiểm tra service đang chạy |
| `GET` | `/health` | Kiểm tra kết nối DB, trả về version & tên DB |
| `POST` | `/api/db/init?seed=true` | Thực thi `01_init_dw.sql` (và `02_seed_reference.sql` nếu `seed=true`) |
| `POST` | `/api/dw/seed-sample` | Upsert dữ liệu mẫu 8 tuần vào `dw.fact_theme_signal` |

### Ingestion (`raw` Schema)
| Method | Endpoint | Body / Query | Mô tả |
| :--- | :--- | :--- | :--- |
| `POST` | `/api/ingest/kaggle` | `{"dataset_slug": "owner/name", "force_refresh": false, "truncate_before_load": true}` | Tải zip/csv từ Kaggle API, tự tạo bảng `raw.kaggle_<tên_file>` và nạp bằng `COPY`. Có kiểm tra `raw.ingest_audit` để tránh nạp trùng nếu `force_refresh=false`. |
| `GET` | `/api/ingest/audit` | `?limit=30` | Xem lịch sử các batch đã nạp từ Kaggle |
| `POST` | `/api/ingest/open-meteo` | `{"start_date": "2026-11-01", "end_date": "2026-12-09"}` | Lấy nhiệt độ trung bình & lượng mưa Đà Lạt vào `raw.open_meteo_daily` + `dw.dim_date` |

### DSS & What-If Simulation (`dw` Star Schema)
| Method | Endpoint | Body / Query | Mô tả |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/dss/snapshot` | — | Trả về `themes`, `segments`, `weights`, `events` và thống kê `fact_stats` |
| `POST` | `/api/dss/what-if` | `{"start_date": "2026-11-01", "end_date": "2026-12-31", "segment_code": "all", "w1_seasonal": 0.25, "w2_momentary": 0.30, "w3_sentiment": 0.25, "w4_weather": 0.20, "sim_force_rain": false, "sim_cold_snap": false, "sim_holiday_peak": false, "sim_momentary_boost": false}` | Tính lại điểm cơ hội trực tiếp bằng SQL trên `dw.fact_theme_signal` và trả về `top_themes`, `ranked_themes`, `backup_theme` |
| `GET` | `/api/dss/themes/:themeCode/series` | `?start_date=...&end_date=...` | Trả về chuỗi thời gian chi tiết để drill-down theo chủ đề |
| `POST` | `/api/dss/themes` | `{"theme_code": "...", "theme_name": "...", "theme_category": "...", "primary_keywords": "...", "is_outdoor": true, "ideal_temp_min_c": 12.0, "ideal_temp_max_c": 22.0, "rain_sensitivity": "medium"}` | Thêm chủ đề mới vào `dw.dim_theme` |
| `PATCH` | `/api/dss/themes/:themeCode/toggle` | — | Bật / tắt `is_active` của chủ đề |
| `POST` | `/api/dss/events` | `{"event_code": "...", "event_name": "...", "start_date": "YYYY-MM-DD", "end_date": "YYYY-MM-DD", "boost": 0.15, "theme_code": "..."}` | Thêm hoặc cập nhật sự kiện trong `dw.dss_events` |
| `PATCH` | `/api/dss/events/:eventCode/toggle` | — | Bật / tắt `is_enabled` của sự kiện |
| `PUT` | `/api/dss/weights` | `{"profile_name": "balanced", "w1_seasonal": 0.25, "w2_momentary": 0.30, "w3_sentiment": 0.25, "w4_weather": 0.20}` | Lưu bộ trọng số (tự chuẩn hóa tổng = 1) |
| `POST` | `/api/dss/feedback` | `{"chosen_themes": ["cloud_glamping"], "w1_seasonal": 0.25, "w2_momentary": 0.30, "w3_sentiment": 0.25, "w4_weather": 0.20, "notes": "...", "auto_boost_momentary": true}` | Ghi nhận feedback chiến dịch vào `dw.dss_feedback_log` và cập nhật trọng số `balanced` |

## 6. Kiểm tra dữ liệu trực tiếp trong Database

### Qua TiDB Cloud SQL Editor / DBeaver / pgAdmin
Dùng cùng thông số host, port `5432`, database `postgres`, user, password trong `.env` (`sslmode=verify-full` hoặc `require`), sau đó truy vấn:
```sql
SELECT table_schema, table_name
FROM information_schema.tables
WHERE table_schema IN ('raw', 'dw')
ORDER BY 1, 2;

SELECT location, COUNT(*) AS cnt
FROM raw.kaggle_hotels_users_ratings
GROUP BY location
ORDER BY cnt DESC
LIMIT 10;
```

### Qua `psql` trong Docker (Windows PowerShell)
Trên Windows PowerShell 5.1, đặt `$OutputEncoding` sang UTF-8 trước khi pipe chuỗi có dấu tiếng Việt (như `'Đà Lạt'`):
```powershell
$OutputEncoding = [System.Text.UTF8Encoding]::new($false)
"SELECT hotelid, name_hotel, location, rating FROM raw.kaggle_hotels_users_ratings WHERE location = 'Đà Lạt' LIMIT 10;" | docker run --rm -i --env-file .env postgres:16-alpine sh -c 'apk add --no-cache ca-certificates >/dev/null 2>&1; PGPASSWORD="$DB_PASSWORD" PGSSLMODE="$DB_SSLMODE" PGSSLROOTCERT=/etc/ssl/certs/ca-certificates.crt psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -P pager=off'
```
*(Lưu ý: cột `user` trong bảng `raw.kaggle_hotels_users_ratings` trùng từ khóa SQL nên khi SELECT cần bọc ngoặc kép `"user"`).*
