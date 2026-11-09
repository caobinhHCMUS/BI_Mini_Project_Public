# BI_Mini_Project
Use mage.ai and dbt to manage ETL pipeline from source -> staging -> data warehouse

## Hướng dẫn chạy ETL

### 1. Chuẩn bị

1. Cài Docker Desktop và bảo đảm Docker Engine đang chạy.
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
