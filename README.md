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

## Kịch bản quay video demo trên MageAI

Demo sử dụng ba file nguồn nhỏ trong `data/landing`: `building_demo.csv`, `train_demo.csv`, `weather_demo.csv`. Chạy pipeline bằng nút **Run** trên giao diện MageAI, không sử dụng lệnh `mage run`.

Để Mage đọc dữ liệu demo, thay ba dòng `BUILDING_FILE`, `TRAIN_FILE`, `WEATHER_FILE` ở **dòng 9–11 của `.env`** bằng đường dẫn ba file `_demo.csv`, sau đó chạy:

```powershell
docker compose up -d --force-recreate mage
```

Kịch bản đầy đủ, bao gồm bốn phần quay video, dữ liệu phải sửa/thêm ở lần incremental, thao tác UI MageAI, SQL kiểm tra và kết quả mong đợi, nằm tại [Demo_script.md](Demo_script.md).
