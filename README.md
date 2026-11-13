# BI_Mini_Project
Use mage.ai and dbt to manage ETL pipeline from source -> staging -> data warehouse

## Hướng dẫn chạy ETL

### 1. Chuẩn bị

1. Cài Docker Desktop và bảo đảm Docker Engine đang chạy.
2. File dữ liệu nguồn: https://drive.google.com/drive/folders/1ayhxxA7XC8rkAtJ0h6bpswCtmKa_midB?usp=drive_link
2. Kiểm tra ba file nguồn có trong `data/landing`:
   - `building_metadata.csv`
   - `train.csv`
   - `weather_train.csv`
3. Kiểm tra `.env`. Các biến kết nối SQL Server và đường dẫn file phải được giữ theo đường dẫn bên trong container, ví dụ `TRAIN_FILE=/home/src/data/landing/train.csv`.

### 2. Khởi động SQL Server và Mage

Tại thư mục gốc dự án, chạy:

```powershell
docker compose up --build -d
docker compose ps
```

Chờ `sqlserver` ở trạng thái healthy, `sql-init` hoàn tất thành công, và `mage` đang chạy. Sau đó mở Mage tại <http://localhost:6789>.

`sql-init` chạy `sql/01_init_sqlserver.sql` để tạo database `bi_warehouse`, schema `stage`/`control`, các bảng stage và metadata.

### Kết nối SQL Server bằng SSMS

Sau khi `sqlserver` healthy, có thể kết nối bằng SQL Server Management Studio (SSMS) **trên chính máy đang chạy Docker**:

1. Mở SSMS và chọn **Connect** → **Database Engine**.
2. Nhập các thông tin sau:

   | Trường trong SSMS | Giá trị |
   |---|---|
   | Server type | `Database Engine` |
   | Server name | `127.0.0.1,1433` |
   | Authentication | `SQL Server Authentication` |
   | Login | `sa` |
   | Password | Giá trị `SQLSERVER_PASSWORD` trong `.env` |

3. Nếu SSMS hiển thị lỗi chứng chỉ/encryption, chọn **Options** → **Connection Properties** → bật **Trust server certificate**, rồi kết nối lại.
4. Sau khi kết nối, chọn database `bi_warehouse` trong danh sách database.

Nếu cần **khởi tạo lại hoàn toàn** SQL Server trong môi trường phát triển, chạy lệnh dưới đây rồi khởi động lại compose. Lệnh này xóa Docker volume chứa toàn bộ dữ liệu SQL Server hiện tại.

```powershell
docker compose down -v
docker compose up --build -d
```

### 3. Chạy full load

Full load dùng `TRUNCATE TABLE` rồi nạp lại toàn bộ dòng hợp lệ từ source. Chạy thủ công từng pipeline trong giao diện Mage theo thứ tự bất kỳ:

1. `building_full_load` → `stage.stg_building`
2. `train_full_load` → `stage.stg_train`
3. `weather_full_load` → `stage.stg_weather`

Với full load, audit phải có `updated_rows = 0` và `inserted_rows = loaded_rows`.

### 4. Chạy incremental load

Ba pipeline incremental được giữ độc lập với full load:

1. `building_incremental`
2. `train_incremental`
3. `weather_incremental`

Mỗi pipeline tạo CET, đọc LSET, quét source theo chunk, rồi so sánh SHA-256 fingerprint với `control.source_row_state`. Chỉ dòng mới hoặc đã thay đổi mới được `MERGE` vào stage. Nếu source không thay đổi kể từ full load gần nhất, kết quả mong đợi là `selected_rows = 0` và `loaded_rows = 0`.

`train` và `weather` bỏ qua các dòng không hợp lệ, ghi số lượng vào `rejected_rows`, và vẫn nạp các dòng hợp lệ. Các dòng rejected không được lưu fingerprint, vì vậy sẽ được kiểm tra lại ở lần chạy sau.

## Nạp Data Warehouse bằng dbt

### Kiến trúc Stage sang DDS

dbt chỉ đọc ba bảng nghiệp vụ trong schema `stage`:

```text
stage.stg_building
stage.stg_train
stage.stg_weather
    -> dbt validation
    -> dq.reject_building / dq.reject_train / dq.reject_weather
    -> dds dimensions and facts
```

Schema `dds` gồm các dimension `dim_date`, `dim_hour`, `dim_site`, `dim_meter`, `dim_temperature_band`, `dim_building` và hai fact `fact_energy_hourly`, `fact_weather_hourly`. Sáu pipeline Source -> Stage vẫn độc lập; chỉ chạy DDS sau khi Stage đã sẵn sàng.

### Cấu hình dbt SQL Server

Dockerfile cài `dbt-sqlserver` và ODBC Driver 18. Sau khi nhận thay đổi, build lại Mage:

```powershell
docker compose up --build -d
docker compose ps
```

Lần khởi tạo database mới, `sql/01_init_sqlserver.sql` tạo schema `dds` và `dq`; dbt sẽ tạo các bảng/view cụ thể.

### Kiểm tra cấu hình dbt

Các lệnh sau chỉ kiểm tra code/configuration, không chạy nạp Stage -> DDS:

```bash
docker compose exec mage bash
cd /home/src/mage_project/dbt/ashrae_dw
dbt parse --profiles-dir .
dbt ls --profiles-dir .
```

Khi SQL Server và Stage đã tồn tại, kiểm tra kết nối bằng `dbt debug --profiles-dir .`.

### Chạy DDS

Trong Mage, chạy một trong hai pipeline độc lập:

| Pipeline | Mục đích | Lệnh tương đương |
|---|---|---|
| `dds_full_refresh` | Tạo lại DDS sau full load Stage | `dbt build --full-refresh` |
| `dds_incremental` | Cập nhật DDS sau incremental Stage | `dbt build` |

Hoặc chạy trong Mage container:

```bash
cd /home/src/mage_project/dbt/ashrae_dw
dbt build --profiles-dir . --full-refresh
dbt test --profiles-dir .
```

Không chạy `dbt build` hoặc `dbt test` khi ba bảng Stage chưa tồn tại. Sau khi build thành công, mở `sql/Test_DDS.sql` trong SSMS. File có sáu truy vấn được comment sẵn về số dòng DDS, grain fact, logical foreign key, measure và dữ liệu quarantine.

## Demo kiểm thử tích hợp Source → Stage → DDS

Phần demo này chạy trên môi trường Docker **tách biệt** với compose chính: SQL Server chỉ nằm trong mạng Docker, còn Mage mở tại <http://localhost:6790>. Dữ liệu mẫu có 10 dòng baseline mỗi nguồn và 11 dòng ở bản delta (một dòng thay đổi, một dòng mới).

Các thành phần phục vụ demo:

- `compose.demo.yaml`: SQL Server, khởi tạo schema, và Mage riêng cho demo.
- `demo/landing/baseline`: dữ liệu dùng cho full load.
- `demo/landing/delta`: dữ liệu dùng cho incremental load.
- `demo/prepare_demo.ps1`: chọn bộ dữ liệu active cho Mage.
- `sql/Test_Demo_ETL.sql`: các truy vấn kiểm tra kết quả và audit.

### 1. Chạy baseline (full load)

Tại thư mục gốc dự án, chạy:

```powershell
.\demo\prepare_demo.ps1 -Phase baseline
docker compose -f compose.demo.yaml -p bi_demo up -d --build

docker compose -f compose.demo.yaml -p bi_demo exec -T mage mage run /home/src/mage_project building_full_load --test
docker compose -f compose.demo.yaml -p bi_demo exec -T mage mage run /home/src/mage_project train_full_load --test
docker compose -f compose.demo.yaml -p bi_demo exec -T mage mage run /home/src/mage_project weather_full_load --test
docker compose -f compose.demo.yaml -p bi_demo exec -T mage mage run /home/src/mage_project dds_full_refresh --test
```

Sau bước này, chạy phần **1 đến 3** của `sql/Test_Demo_ETL.sql`. Kết quả mong đợi: ba audit Stage full load đều `loaded_rows = inserted_rows = 10`, `updated_rows = 0`; Stage có 10 dòng mỗi bảng; DDS có 9 dòng trong mỗi fact và 1 dòng trong mỗi bảng reject. Audit `dds_full_refresh` có 1 dòng `PIPELINE` và 11 dòng `MODEL`.

### 2. Chạy delta (incremental load)

```powershell
.\demo\prepare_demo.ps1 -Phase delta

docker compose -f compose.demo.yaml -p bi_demo exec -T mage mage run /home/src/mage_project building_incremental --test
docker compose -f compose.demo.yaml -p bi_demo exec -T mage mage run /home/src/mage_project train_incremental --test
docker compose -f compose.demo.yaml -p bi_demo exec -T mage mage run /home/src/mage_project weather_incremental --test
docker compose -f compose.demo.yaml -p bi_demo exec -T mage mage run /home/src/mage_project dds_incremental --test
```

Sau đó chạy phần **4 đến 8** của `sql/Test_Demo_ETL.sql`. Kết quả mong đợi: từng audit incremental Stage có `loaded_rows = 2`, `inserted_rows = 1`, `updated_rows = 1`; mỗi bảng Stage và mỗi fact có 11/10 dòng tương ứng; mỗi bảng reject vẫn có 1 dòng.

### 3. Kiểm tra audit Stage → DDS

`dds.dds_audit_log` ghi một audit tổng cấp `PIPELINE` và 11 audit cấp `MODEL` cho mỗi lần chạy DDS. Với data delta của demo, dòng `dds_incremental` cấp pipeline kỳ vọng `loaded_rows = 7`, `inserted_rows = 5`, `updated_rows = 2`:

- Hai fact đóng góp 2 dòng tác động mỗi bảng: tổng 2 insert và 2 update.
- Ba bảng `dq.reject_*` được tạo lại, mỗi bảng có 1 insert: tổng 3 insert.
- Sáu dimension view được audit số dòng đọc, nhưng không cộng vào các chỉ số insert/update của pipeline vì view không lưu vật lý.

Audit không áp dụng cho bốn model trung gian `dw_stage.stg_building`, `dw_stage.stg_train`, `dw_stage.stg_weather`, `dw_int.int_energy_enriched`; truy vấn số 8 trong `Test_Demo_ETL.sql` phải trả về rỗng.

### 4. Dừng và xóa môi trường demo

Khi không cần giữ database demo, xóa riêng containers và volume demo:

```powershell
docker compose -f compose.demo.yaml -p bi_demo down -v
```
