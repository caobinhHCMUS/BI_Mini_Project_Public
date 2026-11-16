# Kịch bản quay video demo ETL: Source → Stage → DDS

Kịch bản này được thực hiện **trực tiếp trên giao diện MageAI** tại `http://localhost:6789`. Không dùng `mage run` hay `compose.demo.yaml` khi quay video.

Luồng quay gồm bốn phần, theo đúng thứ tự để dữ liệu nhất quán:

1. Source → Stage: full load.
2. Stage → DDS: full refresh.
3. Source → Stage: incremental load.
4. Stage → DDS: incremental load.

## 0. Chuẩn bị trước khi quay

### 0.1. Ba file dữ liệu dùng cho video

Sử dụng các file mới trong `data/landing`:

| Bảng nguồn | File demo | Số dòng dữ liệu ban đầu |
|---|---|---:|
| Building | `building_demo.csv` | 10 |
| Train | `train_demo.csv` | 10 |
| Weather | `weather_demo.csv` | 10 |

Mỗi file có một dòng được giữ lại để minh họa kiểm soát chất lượng DDS:

- `building_demo.csv`: `building_id = 9`, `year_built = 2017` → vào Stage, sau đó vào `dq.reject_building`. Lý do: tập dữ liệu chỉ quan sát đến năm 2016, nên quy tắc DDS yêu cầu `year_built <= 2016`; giá trị `2017` là năm xây dựng nằm sau mốc quan sát và được gắn `reject_reason = YEAR_BUILT_AFTER_2016`.
- `train_demo.csv`: `building_id = 8`, `meter = 4` → vào Stage, sau đó vào `dq.reject_train` vì meter hợp lệ ở DDS chỉ từ 0 đến 3.
- `weather_demo.csv`: `site_id = 4`, `timestamp = 2016-01-01 01:00:00`, `cloud_coverage = 10` → vào Stage, sau đó vào `dq.reject_weather` vì khoảng hợp lệ là 0 đến 9.

### 0.2. Đổi đường dẫn nguồn cho Mage

Mở `.env`. Thay **ba dòng 9–11 hiện tại** bằng ba dòng sau (không thêm dòng mới):

```dotenv
BUILDING_FILE=/home/src/data/landing/building_demo.csv
TRAIN_FILE=/home/src/data/landing/train_demo.csv
WEATHER_FILE=/home/src/data/landing/weather_demo.csv
```

Sau khi lưu `.env`, nạp lại biến môi trường cho Mage:

```powershell
docker compose up -d --force-recreate mage
```

Mở hoặc refresh `http://localhost:6789` sau khi container `mage` chạy lại. Không cần thay đổi code pipeline.

> Nếu cần quay lại dữ liệu thật sau video, khôi phục ba dòng này về `building_metadata.csv`, `train.csv`, `weather_train.csv`, rồi chạy lại đúng lệnh trên.

### 0.3. Đưa database về trạng thái mới

Để số liệu audit trong video không lẫn với những lần chạy cũ, thực hiện trước khi quay nếu được phép xóa dữ liệu Docker hiện tại:

```powershell
docker compose down -v
docker compose up --build -d
```

Chờ `sqlserver` ở trạng thái `healthy`, `sql-init` hoàn tất và `mage` đang chạy. Nếu cần giữ database hiện có, không chạy hai lệnh này; khi đó chỉ đọc audit theo lần chạy mới nhất trong các truy vấn bên dưới.

---

## Phần 1 — Source → Stage: Full load

### Mục tiêu nói trong video

“Tôi nạp toàn bộ 10 dòng từ mỗi file demo vào vùng Stage. Full load dùng `TRUNCATE TABLE` rồi insert lại dữ liệu hợp lệ, nên không có update.”

### Thao tác trên UI MageAI

1. Mở mục **Pipelines**.
2. Mở `building_full_load`, chọn **Run** và chờ trạng thái **Completed/Done**.
3. Lần lượt chạy `train_full_load` và `weather_full_load` theo cùng cách.
4. Mở phần log của từng pipeline để cho thấy các block hoàn thành.

### Kiểm tra bằng SSMS

```sql
USE bi_warehouse;
GO

SELECT pipeline_name, status, loaded_rows, inserted_rows, updated_rows
FROM stage.stg_audit_log
WHERE run_id IN (
    SELECT MAX(run_id)
    FROM stage.stg_audit_log
    WHERE pipeline_name IN ('building_full_load', 'train_full_load', 'weather_full_load')
    GROUP BY pipeline_name
)
ORDER BY pipeline_name;

SELECT 'stage.stg_building' AS table_name, COUNT(*) AS row_count FROM stage.stg_building
UNION ALL SELECT 'stage.stg_train', COUNT(*) FROM stage.stg_train
UNION ALL SELECT 'stage.stg_weather', COUNT(*) FROM stage.stg_weather;
GO
```

### Kết quả cần nói

- Ba dòng audit đều `SUCCESS`.
- Mỗi pipeline có `loaded_rows = 10`, `inserted_rows = 10`, `updated_rows = 0`.
- Ba bảng Stage đều có 10 dòng.

---

## Phần 2 — Stage → DDS: Full refresh

### Mục tiêu nói trong video

“Sau khi Stage sẵn sàng, tôi chạy dbt thông qua pipeline `dds_full_refresh`. dbt đọc ba bảng Stage, lọc dữ liệu không phù hợp vào vùng quarantine và tạo lại các dimension/fact trong DDS.”

### Thao tác trên UI MageAI

1. Trong **Pipelines**, mở `dds_full_refresh`.
2. Chọn **Run**.
3. Mở log block chạy dbt, chờ pipeline ở trạng thái **Completed/Done**.

### Kiểm tra bằng SSMS

```sql
USE bi_warehouse;
GO

SELECT 'dds.fact_energy_hourly' AS object_name, COUNT(*) AS actual_rows FROM dds.fact_energy_hourly
UNION ALL SELECT 'dds.fact_weather_hourly', COUNT(*) FROM dds.fact_weather_hourly
UNION ALL SELECT 'dq.reject_building', COUNT(*) FROM dq.reject_building
UNION ALL SELECT 'dq.reject_train', COUNT(*) FROM dq.reject_train
UNION ALL SELECT 'dq.reject_weather', COUNT(*) FROM dq.reject_weather;

SELECT audit_level, model_name, target_schema, target_object,
       status, loaded_rows, inserted_rows, updated_rows
FROM dds.dds_audit_log
WHERE run_id = (
    SELECT TOP (1) run_id
    FROM dds.dds_audit_log
    WHERE audit_level = 'PIPELINE' AND pipeline_name = 'dds_full_refresh'
    ORDER BY started_at DESC
)
ORDER BY CASE audit_level WHEN 'PIPELINE' THEN 0 ELSE 1 END, model_name;
GO
```

### Truy vết lý do một dòng bị đưa vào reject

Full load **không loại dữ liệu theo quy tắc DDS**: cả 10 dòng của mỗi file nguồn đều được ghi vào bảng `stage.stg_*`. Vì vậy, với ba file demo, dòng nhìn thấy trong `stage.stg_*` chính là dòng cần đối chiếu lại trong file CSV gốc. dbt sau đó áp dụng quy tắc chất lượng, chỉ đưa 9 dòng hợp lệ vào các model `dw_stage`/DDS và lưu dòng không đạt cùng `reject_reason` vào `dq.reject_*`.

Mở ba file CSV và chỉ ra đúng các dòng sau trước khi chạy truy vấn:

| File nguồn | Dòng cần chỉ ra | Quy tắc bị vi phạm | Lý do vào reject |
|---|---|---|---|
| `building_demo.csv` | `4,9,Retail,25000,2017,2` | `year_built <= 2016` | `year_built = 2017` lớn hơn năm quan sát tối đa, nên có `YEAR_BUILT_AFTER_2016`. |
| `train_demo.csv` | `8,4,2016-01-01 00:00:00,109.0` | `meter` phải thuộc `0–3` | `meter = 4`, nên có `INVALID_METER_CODE`. |
| `weather_demo.csv` | `4,2016-01-01 01:00:00,24.5,10,14.5,0,1014.5,135,7.5` | `cloud_coverage` phải thuộc `0–9` | `cloud_coverage = 10`, nên có `INVALID_CLOUD_COVERAGE`. |

Chạy truy vấn dưới đây trong SSMS. Kết quả nối dòng ở Stage với dòng quarantine theo khóa nghiệp vụ; cột `stage_value` và `source_value_saved_in_reject` là bằng chứng cho thấy giá trị từ file nguồn nào đã vi phạm quy tắc nào.

```sql
USE bi_warehouse;
GO

SELECT
    'building_demo.csv' AS source_file,
    CONCAT('building_id=', s.building_id) AS business_key,
    CONCAT('year_built=', s.year_built) AS stage_value,
    CONCAT('year_built=', r.year_built_raw) AS source_value_saved_in_reject,
    r.reject_reason,
    'Rule: year_built <= 2016; actual: 2017' AS violated_rule
FROM stage.stg_building AS s
JOIN dq.reject_building AS r
    ON TRY_CONVERT(bigint, r.building_id_raw) = s.building_id
WHERE r.reject_reason = 'YEAR_BUILT_AFTER_2016'

UNION ALL

SELECT
    'train_demo.csv',
    CONCAT('building_id=', s.building_id, ', meter=', s.meter,
           ', timestamp=', CONVERT(varchar(19), s.[timestamp], 120)),
    CONCAT('meter=', s.meter),
    CONCAT('meter=', r.meter_raw),
    r.reject_reason,
    'Rule: meter in [0, 3]; actual: 4'
FROM stage.stg_train AS s
JOIN dq.reject_train AS r
    ON TRY_CONVERT(bigint, r.building_id_raw) = s.building_id
   AND TRY_CONVERT(int, r.meter_raw) = s.meter
   AND TRY_CONVERT(datetime2(0), r.timestamp_raw) = s.[timestamp]
WHERE r.reject_reason = 'INVALID_METER_CODE'

UNION ALL

SELECT
    'weather_demo.csv',
    CONCAT('site_id=', s.site_id,
           ', timestamp=', CONVERT(varchar(19), s.[timestamp], 120)),
    CONCAT('cloud_coverage=', s.cloud_coverage),
    CONCAT('cloud_coverage=', r.cloud_coverage_raw),
    r.reject_reason,
    'Rule: cloud_coverage in [0, 9]; actual: 10'
FROM stage.stg_weather AS s
JOIN dq.reject_weather AS r
    ON TRY_CONVERT(int, r.site_id_raw) = s.site_id
   AND TRY_CONVERT(datetime2(0), r.timestamp_raw) = s.[timestamp]
WHERE r.reject_reason = 'INVALID_CLOUD_COVERAGE';
GO
```

### Lời thoại khi trình bày

“Đây không phải lỗi khi nạp Source vào Stage: full load vẫn giữ cả 10 dòng. Tôi mở file gốc, lấy khóa của dòng cần kiểm tra và đối chiếu với `dq.reject_*`. Ví dụ `building_id = 9` có `year_built = 2017`, trong khi quy tắc DDS chỉ nhận tối đa 2016. Vì vậy dbt loại dòng này khỏi dữ liệu chuẩn hóa, gắn mã `YEAR_BUILT_AFTER_2016` và lưu nguyên giá trị nguồn vào bảng reject để có thể truy vết.”

### Kết quả cần nói

- Hai fact có 9 dòng hợp lệ mỗi bảng.
- Mỗi bảng `dq.reject_*` có 1 dòng, đúng ba ví dụ chất lượng đã nêu ở phần chuẩn bị.
- Audit có 1 dòng `PIPELINE` và 11 dòng `MODEL`; dòng pipeline full refresh có `loaded_rows = 21`, `inserted_rows = 21`, `updated_rows = 0`.

---

## Phần 3 — Source → Stage: Incremental load

### Mục tiêu nói trong video

“Incremental load không nạp lại toàn bộ source. Tôi thay đổi một bản ghi có khóa nghiệp vụ tồn tại để tạo update, và thêm một bản ghi có khóa mới để tạo insert. Pipeline so sánh SHA-256 fingerprint với trạng thái nguồn trước đó.”

### Sửa dữ liệu trước khi chạy

Không đổi lại `.env`. Chỉ mở đúng ba file demo và sửa như sau.

#### A. `data/landing/building_demo.csv`

- **Dòng 2** (khóa nghiệp vụ `building_id = 0`), thay:

```csv
0,0,Education,10000,2000,3
```

bằng:

```csv
0,0,Education Updated,12000,2000,3
```

- **Thêm cuối file** một dòng mới (khóa `building_id = 10`):

```csv
4,10,Retail,35000,2016,1
```

#### B. `data/landing/train_demo.csv`

- **Dòng 2** (khóa nghiệp vụ `(building_id, meter, timestamp) = (0, 0, 2016-01-01 00:00:00)`), thay:

```csv
0,0,2016-01-01 00:00:00,100.0
```

bằng:

```csv
0,0,2016-01-01 00:00:00,125.0
```

- **Thêm cuối file** một dòng mới có timestamp khác để tạo khóa mới:

```csv
1,0,2016-01-01 02:00:00,33.0
```

#### C. `data/landing/weather_demo.csv`

- **Dòng 2** (khóa nghiệp vụ `(site_id, timestamp) = (0, 2016-01-01 00:00:00)`), thay:

```csv
0,2016-01-01 00:00:00,20.0,1,10.0,0,1010.0,90,3.0
```

bằng:

```csv
0,2016-01-01 00:00:00,21.0,1,10.0,0,1010.0,90,3.0
```

- **Thêm cuối file** một dòng mới:

```csv
1,2016-01-01 02:00:00,19.0,2,10.0,0,1012.0,105,4.0
```

Sau ba thay đổi, mỗi file có 11 dòng dữ liệu (không tính header).

### Thao tác trên UI MageAI

1. Mở `building_incremental`, chọn **Run**, chờ hoàn tất.
2. Mở `train_incremental`, chọn **Run**, chờ hoàn tất.
3. Mở `weather_incremental`, chọn **Run**, chờ hoàn tất.
4. Trong log có thể chỉ ra thông tin source/delta: mỗi nguồn có 2 dòng thay đổi được chọn.

### Kiểm tra bằng SSMS

```sql
USE bi_warehouse;
GO

SELECT pipeline_name, status, loaded_rows, inserted_rows, updated_rows
FROM stage.stg_audit_log
WHERE run_id IN (
    SELECT MAX(run_id)
    FROM stage.stg_audit_log
    WHERE pipeline_name IN ('building_incremental', 'train_incremental', 'weather_incremental')
    GROUP BY pipeline_name
)
ORDER BY pipeline_name;

SELECT building_id, primary_use, square_feet
FROM stage.stg_building WHERE building_id IN (0, 10);

SELECT building_id, meter, [timestamp], meter_reading
FROM stage.stg_train
WHERE (building_id = 0 AND meter = 0 AND [timestamp] = '2016-01-01 00:00:00')
   OR (building_id = 1 AND meter = 0 AND [timestamp] = '2016-01-01 02:00:00');

SELECT site_id, [timestamp], air_temperature
FROM stage.stg_weather
WHERE (site_id = 0 AND [timestamp] = '2016-01-01 00:00:00')
   OR (site_id = 1 AND [timestamp] = '2016-01-01 02:00:00');
GO
```

### Kết quả cần nói

- Mỗi pipeline incremental có `loaded_rows = 2`, `inserted_rows = 1`, `updated_rows = 1`.
- Ba bảng Stage tăng từ 10 lên 11 dòng.
- Các giá trị thay đổi phải lần lượt là `Education Updated`, `125.0`, và `21.0`.

---

## Phần 4 — Stage → DDS: Incremental load

### Mục tiêu nói trong video

“Sau incremental ở Stage, tôi chạy `dds_incremental`. Audit DDS phân biệt logic bản ghi fact mới và fact thay đổi; các dimension được tạo dạng view nên chỉ ghi số dòng đọc, không có insert/update vật lý.”

### Thao tác trên UI MageAI

1. Mở pipeline `dds_incremental` trong **Pipelines**.
2. Chọn **Run** và chờ trạng thái **Completed/Done**.
3. Mở log dbt để cho thấy build hoàn tất.

### Kiểm tra bằng SSMS

```sql
USE bi_warehouse;
GO

SELECT 'dds.fact_energy_hourly' AS object_name, COUNT(*) AS actual_rows FROM dds.fact_energy_hourly
UNION ALL SELECT 'dds.fact_weather_hourly', COUNT(*) FROM dds.fact_weather_hourly
UNION ALL SELECT 'dq.reject_building', COUNT(*) FROM dq.reject_building
UNION ALL SELECT 'dq.reject_train', COUNT(*) FROM dq.reject_train
UNION ALL SELECT 'dq.reject_weather', COUNT(*) FROM dq.reject_weather;

DECLARE @run_id UNIQUEIDENTIFIER = (
    SELECT TOP (1) run_id
    FROM dds.dds_audit_log
    WHERE audit_level = 'PIPELINE' AND pipeline_name = 'dds_incremental'
    ORDER BY started_at DESC
);

SELECT audit_level, model_name, materialization, status,
       loaded_rows, inserted_rows, updated_rows
FROM dds.dds_audit_log
WHERE run_id = @run_id
ORDER BY CASE audit_level WHEN 'PIPELINE' THEN 0 ELSE 1 END, model_name;

SELECT model_name AS unexpected_audit_model
FROM dds.dds_audit_log
WHERE model_name IN ('stg_building', 'stg_train', 'stg_weather', 'int_energy_enriched');
GO
```

### Kết quả cần nói

- `dds.fact_energy_hourly = 10` và `dds.fact_weather_hourly = 10`.
- Ba bảng reject vẫn có 1 dòng mỗi bảng.
- Dòng `PIPELINE` của `dds_incremental` là `SUCCESS`, với `loaded_rows = 7`, `inserted_rows = 5`, `updated_rows = 2`.
- Mỗi fact có `loaded_rows = 2`, `inserted_rows = 1`, `updated_rows = 1`.
- Ba bảng reject có 1 insert mỗi bảng; sáu dimension view có insert/update bằng 0.
- Truy vấn cuối trả về rỗng: bốn model trung gian không thuộc phạm vi audit.

## Kết thúc video

Tóm tắt: full load nạp lại toàn bộ nguồn vào Stage và làm mới DDS; incremental chỉ chọn thay đổi dựa trên fingerprint, sau đó audit tách rõ số bản ghi insert/update ở cả Stage lẫn DDS.

Nếu quay lại từ đầu, hoàn tác ba thay đổi ở Phần 3 (đổi ba dòng về giá trị cũ và xóa ba dòng thêm), sau đó chạy lại quy trình làm sạch database ở mục 0.3.
