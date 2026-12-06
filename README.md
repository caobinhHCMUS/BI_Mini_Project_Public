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

Mỗi pipeline tạo CET, đọc LSET, quét source theo chunk, rồi so sánh SHA-256 fingerprint với `control.source_row_state`. Chỉ dòng mới hoặc đã thay đổi mới được `MERGE` vào stage. Sau mỗi full load thành công, trạng thái hash của nguồn được thay bằng tập hash vừa nạp; các khóa không còn trong nguồn sẽ bị xóa khỏi trạng thái. Nếu source không thay đổi kể từ full load gần nhất, kết quả mong đợi là `selected_rows = 0` và `loaded_rows = 0`.

Ba bảng Stage có `row_id BIGINT IDENTITY` riêng cho từng bảng. Audit `stage.stg_audit_log.updated_row_ids` lưu mảng JSON các `row_id` thực sự được `UPDATE` trong lượt chạy, ví dụ `[4,9]`; khi không có update, giá trị là `[]`. Hash nguồn và điều kiện `MERGE` vẫn dựa trên khóa nghiệp vụ. Full load dùng `TRUNCATE TABLE` nên bộ đếm `row_id` bắt đầu lại; ID trong audit cũ chỉ có ý nghĩa trong trạng thái Stage của lượt chạy đó.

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

### Quy tắc kiểm tra Stage → DDS

`sql/01_init_sqlserver.sql` tạo và nạp các rule ban đầu vào `control.dq_rule`. Tám cột của bảng là `rule_id`, `source_table`, `rule_type`, `column_name`, `parameters_json`, `error_code`, `priority`, `is_active`. dbt đọc các rule đang bật khi chạy `dbt build`; cùng một bộ rule lọc các view `dw_stage.stg_*` và tạo các bảng `dq.reject_*`. Mỗi dòng bị loại có `error_code` và `reject_reason` (hiện cùng giá trị mã lỗi). Nếu nhiều rule cùng lỗi, rule có `priority` nhỏ hơn được chọn trước.

Các loại rule hiện được hỗ trợ:

| `rule_type` | `parameters_json` | Ý nghĩa |
|---|---|---|
| `NOT_NULL` | `NULL` | Cột không được rỗng |
| `MIN_VALUE` | `{"min":0}` | Giá trị tối thiểu |
| `MAX_VALUE` | `{"max":2016}` | Giá trị tối đa |
| `BETWEEN` | `{"min":0,"max":3}` | Khoảng giá trị cho phép |
| `UNIQUE_KEY` | `{"columns":["building_id","meter","timestamp"]}` | Giữ một dòng cho mỗi khóa |
| `REFERENCE_EXISTS` | `{"model":"stg_building","reference_column":"building_id"}` | Giá trị phải có trong `stg_building` đã lọc |

`column_name` để `NULL` cho `UNIQUE_KEY`; các loại còn lại dùng tên cột vật lý của bảng Stage. `REFERENCE_EXISTS` hiện hỗ trợ tham chiếu từ `stg_train` hoặc `stg_weather` đến `stg_building`. Ví dụ thêm rule mới để giới hạn chỉ số tiêu thụ:

```sql
INSERT INTO control.dq_rule
    (source_table, rule_type, column_name, parameters_json, error_code, priority)
VALUES
    (N'stg_train', 'MAX_VALUE', N'meter_reading', N'{"max":1000000}', 'READING_TOO_HIGH', 45);
```

Sau khi thêm, sửa hoặc tắt rule, chạy lại `dds_full_refresh` hoặc `dds_incremental` để dbt biên dịch các view và bảng reject theo rule mới. Với database đã tồn tại trước thay đổi này, chạy lại script khởi tạo bằng `docker compose run --rm sql-init` để tạo và nạp bảng rule mà không xóa dữ liệu hiện có.

Audit của DDS trong `dds.dds_audit_log` có thêm `rejected_rows` và `rejected_row_rules`. Dòng `PIPELINE` ghi tổng số dòng bị loại và danh sách JSON của cả ba nguồn; mỗi dòng `MODEL` thuộc `dq.reject_*` ghi riêng nguồn đó. Các model khác ghi `0` và `[]`. Mỗi phần tử JSON gồm `source_table`, `row_identifier` và `rule_id` từ `control.dq_rule`. Nếu một dòng vi phạm nhiều rule, `rule_id` là rule đầu tiên theo `priority`. Các bảng reject được dbt tạo lại mỗi lần build, nên audit ghi các dòng lỗi trong ảnh chụp Stage được xử lý ở lần chạy đó; một dòng lỗi còn tồn tại có thể xuất hiện trong nhiều lần chạy. `row_identifier` dùng khóa nghiệp vụ; các dòng trùng khóa có thể cùng giá trị vì Stage hiện không lưu số dòng nguồn duy nhất.

Hai cột audit mới cũng được khai báo trong semantic model Power BI; cần refresh model để xem dữ liệu mới. `sql/Test_DDS.sql` kiểm tra số phần tử JSON khớp với `rejected_rows`.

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

Các model dimension trong schema `dds` được materialize thành bảng vật lý và được dbt dựng lại từ staging ở mỗi lần build. Hai fact vẫn giữ cấu hình `incremental` riêng; dbt chạy dimension trước fact theo dependency `ref()`. Vì vậy pipeline Mage không cần đổi, nhưng các dimension sẽ được làm mới toàn bộ cả trong pipeline incremental.

Hoặc chạy trong Mage container:

```bash
cd /home/src/mage_project/dbt/ashrae_dw
dbt build --profiles-dir . --full-refresh
dbt test --profiles-dir .
```

Không chạy `dbt build` hoặc `dbt test` khi ba bảng Stage chưa tồn tại. Sau khi build thành công, mở `sql/Test_DDS.sql` trong SSMS. File có sáu truy vấn được comment sẵn về số dòng DDS, grain fact, logical foreign key, measure và dữ liệu quarantine.

## Kịch bản quay video demo trên MageAI

Trong kịch bản quay video này, demo sử dụng ba file nguồn nhỏ trong `data/landing`: `building_demo.csv`, `train_demo.csv`, `weather_demo.csv`. Chạy pipeline bằng nút **Run** trên giao diện MageAI; cách chạy từ terminal được hướng dẫn ở phần tiếp theo.

Để Mage đọc dữ liệu demo, thay ba dòng `BUILDING_FILE`, `TRAIN_FILE`, `WEATHER_FILE` ở **dòng 9–11 của `.env`** bằng đường dẫn ba file `_demo.csv`, sau đó chạy:

```powershell
docker compose up -d --force-recreate mage
```

Kịch bản đầy đủ, bao gồm bốn phần quay video, dữ liệu phải sửa/thêm ở lần incremental, thao tác UI MageAI, SQL kiểm tra và kết quả mong đợi, nằm tại [Demo_script.md](Demo_script.md).

## Chạy 11 pipeline bằng Docker Compose

Chạy các lệnh tại thư mục gốc `BI_Mini_Project`. Nếu chưa có `.env`, sao chép `.env.example` thành `.env` và đặt mật khẩu SQL Server riêng. Các job dùng profile `manual-jobs`, nên `docker compose up --build -d` chỉ khởi động SQL Server, `sql-init` và Mage; chạy từng pipeline bằng `docker compose run --rm <service>`.

```powershell
docker compose up --build -d
docker compose run --rm building-full-load
docker compose run --rm train-full-load
docker compose run --rm weather-full-load
docker compose run --rm dds-full-refresh
```

Ba job incremental sau đây đọc các CSV trong `data/landing`. Sau full load, nếu dữ liệu nguồn chưa đổi, chúng có thể không ghi thêm dòng nào.

```powershell
docker compose run --rm building-incremental
docker compose run --rm train-incremental
docker compose run --rm weather-incremental
```

Ba job `-delta` gọi lại chính các pipeline incremental, nhưng đọc CSV trong `data/incremental_run2`. Với dữ liệu demo hiện tại, building có 4 dòng update và 1 dòng insert; train và weather mỗi nguồn có 1 dòng update và 1 dòng insert. Chạy DDS incremental sau khi cả ba job Stage hoàn tất.

```powershell
docker compose run --rm building-incremental-delta
docker compose run --rm train-incremental-delta
docker compose run --rm weather-incremental-delta
docker compose run --rm dds-incremental
```

Các job chỉ chạy khi được gọi bằng lệnh; không có service `test-*` trong Compose. Để xem cấu hình và danh sách service mà không chạy pipeline, dùng `docker compose --profile manual-jobs config --services`.
