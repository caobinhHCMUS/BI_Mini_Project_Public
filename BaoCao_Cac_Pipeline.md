# Báo cáo pipeline ETL và DDS

## Phạm vi

Tài liệu mô tả 8 pipeline Mage trong dự án ASHRAE: 3 pipeline full load, 3 pipeline incremental và 2 pipeline Stage -> DDS. Thiết kế đáp ứng luồng yêu cầu của đề: Mage nạp dữ liệu vào SQL Server Stage, dbt chuẩn hóa/kiểm tra chất lượng/xây dựng Data Warehouse, đồng thời ghi audit cho các lần chạy.

## 1. `building_full_load`

### Tổng quan

Nạp lại toàn bộ dữ liệu Building từ CSV vào `stage.stg_building`. Pipeline dùng `TRUNCATE` trước khi insert và ghi trạng thái, chỉ số xử lý vào `control.etl_run_log` và `stage.stg_audit_log`.

### Sơ đồ luồng

`building_metadata.csv -> [init_building_full_load] -> [load_building_full] -> [standardize_validate_building] -> [load_stg_building_full] -> [commit_building_full_success] -> stage.stg_building + audit`

### Chi tiết từng khối

1. **`init_building_full_load`**
   - **Đầu vào:** Tham số `cet_override` tùy chọn.
   - **Xử lý:** Tạo `run_id`, thời điểm CET và bản ghi `RUNNING` cho full load.
   - **Đầu ra:** ETL context cho các block sau.

2. **`load_building_full`**
   - **Đầu vào:** `BUILDING_FILE` và ETL context.
   - **Xử lý:** Đọc CSV theo chunk, chọn 6 cột Building, ghi đường dẫn nguồn và số dòng nguồn/được chọn.
   - **Đầu ra:** DataFrame Building đầy đủ kèm context.

3. **`standardize_validate_building`**
   - **Đầu vào:** DataFrame Building.
   - **Xử lý:** Ép kiểu số; kiểm tra `building_id` không null, không trùng; kiểm tra `site_id` và `building_id` không âm; tạo SHA-256 fingerprint theo `building_id`.
   - **Đầu ra:** DataFrame chuẩn hóa, `source_state` và `loaded_rows = 0`.

4. **`load_stg_building_full`**
   - **Đầu vào:** DataFrame Building đã kiểm tra.
   - **Xử lý:** `TRUNCATE TABLE stage.stg_building`, sau đó append toàn bộ bản ghi; cập nhật số insert/update cho audit.
   - **Đầu ra:** Dữ liệu trong `stage.stg_building` và payload có số dòng đã nạp.

5. **`commit_building_full_success`**
   - **Đầu vào:** Payload sau khi nạp Stage.
   - **Xử lý:** Lưu fingerprint vào `control.source_row_state`, chuyển run/audit sang `SUCCESS`.
   - **Đầu ra:** Trạng thái hoàn tất và dữ liệu snapshot cho incremental sau này.

## 2. `train_full_load`

### Tổng quan

Nạp toàn bộ bản ghi tiêu thụ năng lượng từ CSV vào `stage.stg_train`. Pipeline tạo file batch, loại các lỗi dữ liệu cơ bản trước Stage và lưu trạng thái snapshot theo grain năng lượng.

### Sơ đồ luồng

`train.csv -> [init_train_full_load] -> [load_train_full] -> [standardize_validate_train] -> [load_stg_train_full] -> [commit_train_full_success] -> stage.stg_train + audit`

### Chi tiết từng khối

1. **`init_train_full_load`**
   - **Đầu vào:** `cet_override` tùy chọn.
   - **Xử lý:** Khởi tạo full-load run và hai bản ghi audit `RUNNING`.
   - **Đầu ra:** ETL context.

2. **`load_train_full`**
   - **Đầu vào:** `TRAIN_FILE` và context.
   - **Xử lý:** Đọc CSV theo chunk, hỗ trợ cả định dạng CSV dòng-bọc-ngoặc-kép, ghi mỗi chunk thành file batch; ghi source metrics.
   - **Đầu ra:** Danh sách file batch Train.

3. **`standardize_validate_train`**
   - **Đầu vào:** File batch Train.
   - **Xử lý:** Chuẩn hóa kiểu `timestamp`/số; giữ dòng có timestamp, `building_id`, meter hợp lệ cơ bản và `meter_reading >= 0`; bỏ trùng theo `(building_id, meter, timestamp)`; ghi số reject và fingerprint.
   - **Đầu ra:** Danh sách file batch hợp lệ và file state SHA-256.

4. **`load_stg_train_full`**
   - **Đầu vào:** File batch Train đã kiểm tra.
   - **Xử lý:** `TRUNCATE TABLE stage.stg_train`, sau đó nạp tuần tự toàn bộ batch hợp lệ.
   - **Đầu ra:** `stage.stg_train` và số dòng insert trong audit.

5. **`commit_train_full_success`**
   - **Đầu vào:** Payload sau khi nạp Stage.
   - **Xử lý:** Gộp state file vào `control.source_row_state`, đánh dấu run/audit thành công.
   - **Đầu ra:** Snapshot Train đã commit và trạng thái `SUCCESS`.

## 3. `weather_full_load`

### Tổng quan

Nạp lại toàn bộ quan sát thời tiết vào `stage.stg_weather`. Pipeline tách dữ liệu thành batch, kiểm tra khóa thời tiết cơ bản và ghi audit nạp Stage.

### Sơ đồ luồng

`weather_train.csv -> [init_weather_full_load] -> [load_weather_full] -> [standardize_validate_weather] -> [load_stg_weather_full] -> [commit_weather_full_success] -> stage.stg_weather + audit`

### Chi tiết từng khối

1. **`init_weather_full_load`**
   - **Đầu vào:** `cet_override` tùy chọn.
   - **Xử lý:** Khởi tạo run full load và các bản ghi audit `RUNNING`.
   - **Đầu ra:** ETL context.

2. **`load_weather_full`**
   - **Đầu vào:** `WEATHER_FILE` và context.
   - **Xử lý:** Đọc các cột Weather theo chunk, materialize thành file batch, lưu đường dẫn nguồn và metrics.
   - **Đầu ra:** Danh sách file batch Weather.

3. **`standardize_validate_weather`**
   - **Đầu vào:** File batch Weather.
   - **Xử lý:** Chuẩn hóa timestamp/kiểu số; loại `site_id` âm/null hoặc timestamp không hợp lệ; bỏ trùng theo `(site_id, timestamp)`; ghi reject count và fingerprint.
   - **Đầu ra:** File batch hợp lệ và file state SHA-256.

4. **`load_stg_weather_full`**
   - **Đầu vào:** File batch Weather đã kiểm tra.
   - **Xử lý:** `TRUNCATE TABLE stage.stg_weather`, sau đó append toàn bộ batch hợp lệ.
   - **Đầu ra:** `stage.stg_weather` và metrics insert trong audit.

5. **`commit_weather_full_success`**
   - **Đầu vào:** Payload sau khi nạp Stage.
   - **Xử lý:** Commit fingerprint nguồn, cập nhật `control.etl_run_log` và `stage.stg_audit_log` sang `SUCCESS`.
   - **Đầu ra:** Snapshot Weather đã commit và trạng thái hoàn tất.

## 4. `building_incremental`

### Tổng quan

Chỉ đồng bộ các bản ghi Building mới hoặc thay đổi vào `stage.stg_building`. Delta được xác định bằng SHA-256 fingerprint và được upsert theo khóa `building_id`.

### Sơ đồ luồng

`building_metadata.csv + source_row_state -> [init_building_extraction] -> [load_building_metadata] -> [standardize_validate_building] -> [load_stg_building] -> [commit_building_success] -> stage.stg_building + watermark + audit`

### Chi tiết từng khối

1. **`init_building_extraction`**
   - **Đầu vào:** `cet_override` tùy chọn.
   - **Xử lý:** Lấy LSET từ `control.etl_watermark`, kiểm tra CET không nhỏ hơn LSET, tạo run/audit `RUNNING`.
   - **Đầu ra:** Context chứa `run_id`, CET, LSET và loại load incremental.

2. **`load_building_metadata`**
   - **Đầu vào:** `BUILDING_FILE`, context và state nguồn.
   - **Xử lý:** Đọc 6 cột Building; so sánh hash của từng `building_id` với `control.source_row_state`; chọn bản ghi mới/thay đổi.
   - **Đầu ra:** DataFrame delta Building và source metrics.

3. **`standardize_validate_building`**
   - **Đầu vào:** DataFrame delta.
   - **Xử lý:** Chuẩn hóa kiểu, kiểm tra khóa/giá trị cơ bản, xử lý delta rỗng, tạo state hash cho delta hợp lệ.
   - **Đầu ra:** Delta hợp lệ, `source_state` và payload chuẩn.

4. **`load_stg_building`**
   - **Đầu vào:** Delta Building hợp lệ.
   - **Xử lý:** Ghi delta vào bảng tạm, `MERGE` vào `stage.stg_building` theo `building_id`, đếm `INSERT` và `UPDATE`.
   - **Đầu ra:** Stage Building cập nhật và metrics thực tế.

5. **`commit_building_success`**
   - **Đầu vào:** Payload sau `MERGE`.
   - **Xử lý:** Chỉ khi Stage thành công mới ghi source state và tăng watermark đến CET.
   - **Đầu ra:** Watermark/snapshot mới và audit `SUCCESS`.

## 5. `train_incremental`

### Tổng quan

Đồng bộ delta năng lượng từ CSV vào `stage.stg_train`. Pipeline quét theo chunk, chọn bản ghi mới/thay đổi theo grain năng lượng rồi `MERGE` vào Stage.

### Sơ đồ luồng

`train.csv + source_row_state -> [init_train_extraction] -> [load_train_incremental] -> [standardize_validate_train] -> [upsert_stg_train] -> [commit_train_success] -> stage.stg_train + watermark + audit`

### Chi tiết từng khối

1. **`init_train_extraction`**
   - **Đầu vào:** `cet_override` hoặc `TRAIN_CET_OVERRIDE`.
   - **Xử lý:** Lấy LSET, kiểm tra CET, khởi tạo run/audit incremental.
   - **Đầu ra:** Context incremental.

2. **`load_train_incremental`**
   - **Đầu vào:** `TRAIN_FILE`, source state và context.
   - **Xử lý:** Đọc từng chunk, chuẩn hóa sơ bộ kiểu dữ liệu, so sánh fingerprint theo `(building_id, meter, timestamp)`, ghi delta thành file batch.
   - **Đầu ra:** Danh sách file delta Train và source/selected metrics.

3. **`standardize_validate_train`**
   - **Đầu vào:** File delta Train.
   - **Xử lý:** Áp dụng kiểm tra timestamp, khóa, meter không âm, reading không âm; khử trùng grain; ghi `rejected_rows` và state hash cho dòng đạt.
   - **Đầu ra:** File batch hợp lệ và state file.

4. **`upsert_stg_train`**
   - **Đầu vào:** File batch Train hợp lệ.
   - **Xử lý:** `MERGE` từng batch vào `stage.stg_train` theo `(building_id, meter, timestamp)`; cập nhật `meter_reading` khi khớp.
   - **Đầu ra:** Stage Train cập nhật cùng số insert/update.

5. **`commit_train_success`**
   - **Đầu vào:** Payload sau Stage upsert.
   - **Xử lý:** Commit source state và dịch watermark sau khi toàn bộ batch thành công.
   - **Đầu ra:** Audit `SUCCESS`, LSET mới và snapshot Train mới.

## 6. `weather_incremental`

### Tổng quan

Đồng bộ delta quan sát thời tiết vào `stage.stg_weather`. Pipeline nhận diện thay đổi theo `(site_id, timestamp)`, sau đó `MERGE` các trường khí tượng vào Stage.

### Sơ đồ luồng

`weather_train.csv + source_row_state -> [init_weather_extraction] -> [load_weather_incremental] -> [standardize_validate_weather] -> [upsert_stg_weather] -> [commit_weather_success] -> stage.stg_weather + watermark + audit`

### Chi tiết từng khối

1. **`init_weather_extraction`**
   - **Đầu vào:** `cet_override` hoặc `WEATHER_CET_OVERRIDE`.
   - **Xử lý:** Đọc LSET, kiểm tra CET, mở run/audit incremental.
   - **Đầu ra:** Context incremental Weather.

2. **`load_weather_incremental`**
   - **Đầu vào:** `WEATHER_FILE`, context và source state.
   - **Xử lý:** Đọc theo chunk, chuẩn hóa sơ bộ, chọn delta bằng SHA-256 fingerprint theo `(site_id, timestamp)`, tạo file delta.
   - **Đầu ra:** Danh sách file delta Weather và metrics nguồn.

3. **`standardize_validate_weather`**
   - **Đầu vào:** File delta Weather.
   - **Xử lý:** Loại khóa site/timestamp không hợp lệ, khử trùng grain, ghi reject count và state hash cho dòng đạt.
   - **Đầu ra:** File batch hợp lệ và state file.

4. **`upsert_stg_weather`**
   - **Đầu vào:** File batch Weather hợp lệ.
   - **Xử lý:** `MERGE` theo `(site_id, timestamp)`; cập nhật các trường thời tiết khi khớp hoặc insert khi chưa có.
   - **Đầu ra:** `stage.stg_weather` cập nhật và metrics insert/update.

5. **`commit_weather_success`**
   - **Đầu vào:** Payload sau Stage upsert.
   - **Xử lý:** Commit state nguồn, chuyển audit thành công và cập nhật watermark.
   - **Đầu ra:** LSET mới, snapshot Weather mới và trạng thái `SUCCESS`.

## 7. `dds_full_refresh`

### Tổng quan

Tái tạo các model dbt từ ba bảng Stage sang các dimension, fact và bảng chất lượng trong DDS. Pipeline chạy `dbt build --full-refresh`, chạy dbt tests và ghi audit ở cấp pipeline/model.

### Sơ đồ luồng

`stage.stg_building + stage.stg_train + stage.stg_weather -> [init_dds_full_refresh] -> [run_dbt_dds_full_refresh: dbt build --full-refresh] -> dw_stage/dw_int + dds.* + dq.reject_* + dds_audit_log`

### Chi tiết từng khối

1. **`init_dds_full_refresh`**
   - **Đầu vào:** Không có dữ liệu nghiệp vụ trực tiếp.
   - **Xử lý:** Tạo `run_id` và dòng `PIPELINE/RUNNING` trong `dds.dds_audit_log` với cờ full refresh.
   - **Đầu ra:** `full_refresh = true` và DDS audit context.

2. **`run_dbt_dds_full_refresh`**
   - **Đầu vào:** Ba bảng `stage.stg_*` và DDS audit context.
   - **Xử lý:** Chạy `dbt build --full-refresh`; tạo view chuẩn hóa `dw_stage`, bảng reject `dq`, view trung gian `dw_int`, dimension/fact `dds`; thực thi data tests; tổng hợp metrics theo model.
   - **Đầu ra:** DDS được tái tạo, các bảng `dq.reject_*` và audit `SUCCESS` hoặc `FAILED`.

## 8. `dds_incremental`

### Tổng quan

Cập nhật DDS sau khi các pipeline incremental đã đồng bộ Stage. Pipeline chạy `dbt build` và tính số insert/update logic cho hai fact bằng cách so sánh hash trước/sau chạy.

### Sơ đồ luồng

`stage.stg_building + stage.stg_train + stage.stg_weather + fact snapshots -> [init_dds_incremental] -> [run_dbt_dds_incremental: dbt build] -> dw_stage/dw_int + dds.* + dq.reject_* + dds_audit_log`

### Chi tiết từng khối

1. **`init_dds_incremental`**
   - **Đầu vào:** DDS hiện có.
   - **Xử lý:** Tạo audit `RUNNING`; chụp snapshot hash theo business key của `dds.fact_energy_hourly` và `dds.fact_weather_hourly`.
   - **Đầu ra:** Audit context chứa tên bảng snapshot và cờ `full_refresh = false`.

2. **`run_dbt_dds_incremental`**
   - **Đầu vào:** Ba bảng Stage, snapshot fact và audit context.
   - **Xử lý:** Chạy `dbt build`; refresh các model view/table, xử lý fact incremental theo unique key; chạy test; so sánh hash fact trước/sau để ghi insert/update, rồi xóa snapshot tạm.
   - **Đầu ra:** DDS cập nhật, `dq.reject_*` cập nhật và audit model/pipeline hoàn tất.

## Dữ liệu bị reject trong luồng Stage -> DDS

Phần này áp dụng cho cả `dds_full_refresh` và `dds_incremental`. Các model dbt đọc dữ liệu thô từ `stage.stg_*`, tạo model chuẩn hóa `dw_stage.stg_*` cho dòng đạt và đồng thời lưu dòng không đạt vào bảng `dq.reject_*` cùng `reject_reason` và `rejected_at`.

Các kiểm tra ở transformer Mage có thể loại một số lỗi khóa cơ bản của Train/Weather trước khi vào Stage; các bảng reject dưới đây chỉ chứa dữ liệu đã hiện diện tại Stage nhưng không thỏa quy tắc dbt hoặc không liên kết được với dimension Building.

### `stage.stg_building` -> `dq.reject_building`

- `building_id` không chuyển được sang số hoặc nhỏ hơn 0: `INVALID_BUILDING_ID`.
- `site_id` không chuyển được sang số hoặc nhỏ hơn 0: `INVALID_SITE_ID`.
- `square_feet` không chuyển được sang số hoặc nhỏ hơn 1: `INVALID_SQUARE_FEET`.
- `year_built` có giá trị nhưng không phải số nguyên: `INVALID_YEAR_BUILT`.
- `year_built > 2016`: `YEAR_BUILT_AFTER_2016`.
- Nhiều dòng có cùng `building_id`: các dòng có thứ tự sau dòng đầu bị gắn `DUPLICATE_BUILDING_ID`.

### `stage.stg_train` -> `dq.reject_train`

- `building_id` không hợp lệ hoặc âm: `INVALID_BUILDING_ID`.
- `meter` không phải số nguyên trong khoảng 0-3: `INVALID_METER_CODE`.
- `timestamp` không chuyển được sang `datetime2`: `INVALID_TIMESTAMP`.
- `meter_reading` null, không chuyển được sang số hoặc âm: `INVALID_METER_READING`.
- Trùng grain `(building_id, meter, timestamp)`: `DUPLICATE_ENERGY_GRAIN`.
- Dòng Train đạt quy tắc cột nhưng `building_id` không tồn tại trong `dw_stage.stg_building`: `MISSING_DIM_BUILDING`.

### `stage.stg_weather` -> `dq.reject_weather`

- `site_id` không chuyển được sang số hoặc âm: `INVALID_SITE_ID`.
- `timestamp` không chuyển được sang `datetime2`: `INVALID_TIMESTAMP`.
- `wind_speed < 0`: `INVALID_WIND_SPEED`.
- `wind_direction` có giá trị ngoài khoảng 0-360: `INVALID_WIND_DIRECTION`.
- `cloud_coverage` có giá trị ngoài khoảng 0-9: `INVALID_CLOUD_COVERAGE`.
- `precip_depth_1_hr < 0`: `INVALID_PRECIP_DEPTH`.
- Trùng grain `(site_id, timestamp)`: `DUPLICATE_WEATHER_GRAIN`.

## Đầu ra DDS chính

- `dds.dim_date`, `dds.dim_hour`, `dds.dim_site`, `dds.dim_meter`, `dds.dim_temperature_band`, `dds.dim_building`: dimension/view phục vụ star schema.
- `dds.fact_energy_hourly`: grain `(building_id, meter, reading_timestamp)`; chứa chỉ số năng lượng và trạng thái quy đổi.
- `dds.fact_weather_hourly`: grain `(site_id, observation_timestamp)`; chứa quan sát khí tượng theo giờ.
- `dds.dds_audit_log`: audit ở cấp pipeline và model, bao gồm `loaded_rows`, `inserted_rows`, `updated_rows`, trạng thái và lỗi.
