# Hướng dẫn & Đặc tả 02 Dashboard Kiểm toán ETL (`Audit Stage ETL` & `Audit DDS ETL`)

Tài liệu này mô tả chi tiết mô hình dữ liệu (Semantic Model), ánh xạ bảng/cột từ SQL Server, hệ thống DAX Measures, yêu cầu phân tích và thiết kế giao diện cho 02 trang Dashboard kiểm toán vận hành ETL mới được tích hợp vào `powerbi/ASHRAE_Energy_Analytics.pbip`:

1. **`Audit Stage ETL`** (`AuditStageETL`): Giám sát và phân tích chi tiết quá trình ETL từ **Raw CSV → Staging** (`stage.stg_building`, `stage.stg_train`, `stage.stg_weather`).
2. **`Audit DDS ETL`** (`AuditDDSETL`): Giám sát và phân tích chi tiết quá trình ETL từ **Stage → Data Warehouse (DDS & DQ)** qua dbt (`dds.dim_*`, `dds.fact_*`, `dq.reject_*`).

---

## 1. Kiến trúc Semantic Model & Mapping dữ liệu (SQL Server → Power BI)

Cả 04 bảng kiểm toán được nạp trực tiếp từ database `bi_warehouse` thông qua tham số `SqlServerHost = "127.0.0.1,1433"` (đồng bộ với `compose.yaml` gốc của nhánh `dev`).

> **Lưu ý thiết kế quan trọng (Date Isolation):** Bảng `Date` hiện hữu (`dds.dim_date`) chỉ chứa lịch năm **2016** của tập dữ liệu năng lượng ASHRAE, trong khi nhật ký chạy ETL ghi nhận thời gian thực thi hiện tại (UTC `DATETIME2(6)`). Vì vậy, các bảng Audit **không** nối vào `dds.dim_date` mà tự sinh cột `Run Date` (`type date`) và `Run Label` ngay trong Power Query M để đảm bảo lọc ngày và biểu đồ chuỗi lần chạy luôn chính xác.

### 1.1. Bảng ánh xạ nguồn SQL Server

| Bảng Semantic Model | Bảng SQL Server | Khóa chính | Mối quan hệ | Vai trò |
|---|---|---|---|---|
| **`Stage ETL Audit`** | `stage.stg_audit_log` | `Audit ID` (`audit_id`) | Nối `Run ID` ↔ `'Stage Run Control'[Run ID]` (Both directions) | Bảng trung tâm cho Dashboard `Audit Stage ETL` |
| **`Stage Run Control`** | `control.etl_run_log` | `Run ID` (`run_id`) | 1:1 logic với `Stage ETL Audit` qua `Run ID` | Bổ sung phễu dữ liệu (`source_rows`, `selected_rows`, `rejected_rows`), `lset`/`cet`, `source_files`, `failed_block` |
| **`ETL Watermark`** | `control.etl_watermark` | `Pipeline Name` (`pipeline_name`) | Độc lập (tránh sinh dòng blank cho full-load) | Giám sát tiến độ watermark `last_successful_extraction_time` của 3 pipeline incremental |
| **`DDS ETL Audit`** | `dds.dds_audit_log` | `Audit ID` (`audit_id`) | Độc lập (chứa 2 mức hạt `PIPELINE` và `MODEL`) | Bảng trung tâm cho Dashboard `Audit DDS ETL` |

### 1.2. Các cột dẫn xuất chuẩn hóa trong Power Query M

- **`Stage ETL Audit`**:
  - `Duration (Seconds)` = `Duration.TotalSeconds([finished_at] - [started_at])` (giữ độ chính xác thập phân cho các lần chạy dưới 1 giây).
  - `Run Date` = `DateTime.Date([started_at])`.
  - `Source Domain` = phân nhóm `Building` / `Energy (Train)` / `Weather` từ `pipeline_name`.
  - `Load Mode` = phân loại `Full Load` vs `Incremental` từ `pipeline_name`.
  - `Run Label` = `yy-MM-dd HH:mm:ss #<audit_id>` (sắp xếp theo `Audit ID` đảm bảo hiển thị rõ từng lần chạy dù chạy nhiều lần trong cùng một ngày).
  - `Run Short ID` = 8 ký tự đầu của `run_id`.
  - Hierarchy: **`Stage Pipeline Hierarchy`** (`Source Domain` → `Pipeline Name`).
- **`Stage Run Control`**:
  - `Failed Block Label` = chuẩn hóa `NULL`/rỗng thành `"None"` để slicer lọc sự cố theo Mage block sạch đẹp.
- **`ETL Watermark`**:
  - `Watermark Status` = phân biệt `"Initialized (Not Yet Run)"` (mốc seed `1900-01-01`) vs `"Active"`.
- **`DDS ETL Audit`**:
  - `Duration (Seconds)`, `Run Date`, `Run Short ID`, `Run Label` (`yy-MM-dd HH:mm:ss (<6-char-run-id>)`).
  - `Load Mode` = `Full Refresh` (`dds_full_refresh`) vs `Incremental` (`dds_incremental`).
  - `Model Layer` = `Pipeline Summary` (`audit_level = 'PIPELINE'`), `Data Quality (Reject)` (`target_schema = 'dq'`), `Fact (Incremental)` (`materialization = 'incremental'`), `Dimension (View)` (`materialization = 'view'`).
  - `Target Full Name` = `<target_schema>.<target_object>` (ví dụ `dds.fact_energy_hourly`, `dq.reject_train`), hoặc `pipeline_name` ở cấp `PIPELINE`.
  - Hierarchy: **`DDS Model Hierarchy`** (`Model Layer` → `Target Full Name`).

---

## 2. Dashboard 1 — `Audit Stage ETL` (Raw → Stage)

### 2.1. Yêu cầu phân tích
1. **Độ tin cậy vận hành (Run Health)**: Đếm tổng lượt chạy, tỷ lệ `SUCCESS` / `FAILED` / `RUNNING`, phát hiện ngay pipeline hoặc Mage block (`Failed Block`) hay gặp lỗi kèm thông báo lỗi chi tiết.
2. **Phễu dữ liệu nguồn → Stage (Ingestion Funnel)**: So sánh `Source Rows` → `Selected Rows` → `Loaded Rows` vs `Rejected Rows` theo từng nguồn (`Building`, `Energy (Train)`, `Weather`) để đánh giá tỷ lệ loại bỏ (`Stage Rejection Rate %`) và hiệu suất chọn delta (`Stage Selection Rate %`).
3. **Cơ chế ghi Insert vs Update**: Phân tách `Stage Inserted Rows` và `Stage Updated Rows` trên từng pipeline để xác minh Full Load (`updated_rows = 0`) so với Incremental Load (MERGE theo SHA-256 fingerprint).
4. **Hiệu năng & SLA**: Theo dõi `Stage Avg Duration (s)`, `Stage Max Duration (s)` và `Stage Throughput (Rows/s)` qua từng lượt chạy (Run-by-run Trend).
5. **Quản trị Watermark**: Quan sát trực tiếp mốc `LSET` (`last_successful_extraction_time`) và trạng thái kích hoạt của 3 pipeline incremental trong `control.etl_watermark`.
6. **Truy vết nhật ký (Audit Trail)**: Tra cứu nhanh mọi lần chạy gần nhất kèm đầy đủ số liệu nguồn/chọn/nạp/từ chối và thông điệp lỗi.

### 2.2. Hệ thống DAX Measures (`Stage ETL Audit`)

| Nhóm (Display Folder) | Measures chính |
|---|---|
| `1. Stage Run Health` | `Stage Total Runs`, `Stage Success Runs`, `Stage Failed Runs`, `Stage Running Runs`, `Stage Success Rate %`, `Stage Failure Rate %` |
| `2. Stage Volume & Write Mix` | `Stage Loaded Rows`, `Stage Inserted Rows`, `Stage Updated Rows`, `Stage Update Share %`, `Stage Insert Share %`, `Stage Avg Rows per Run` |
| `3. Stage Funnel & Quality` | `Stage Source Rows`, `Stage Selected Rows`, `Stage Rejected Rows`, `Stage Rejection Rate %`, `Stage Selection Rate %`, `Stage Load Efficiency %` |
| `4. Stage Performance & SLA` | `Stage Avg Duration (s)`, `Stage Max Duration (s)`, `Stage Total Duration (s)`, `Stage Throughput (Rows/s)`, `Stage Last Run Time` |
| `5. Watermark & UI Labels` | `Active Watermark Pipelines`, `Latest Watermark CET`, cùng 3 UI label measures ẩn |

### 2.3. Bố cục Canvas (`1600 × 900`, 22 Visuals)
- **Header (`y=16, h=58`)**: Tiêu đề trang + Badge `RAW → STAGE AUDIT`.
- **Left Sidebar (`x=20, w=248`)**: 6 Dropdown Slicers (`Pipeline Name`, `Source Domain`, `Load Mode`, `Run Status`, `Run Date`, `Failed Block`) + nút `Reset Filters` (`ClearAllSlicers`).
- **Row 1 — 6 KPI Cards (`y=86, h=92`)**: `Total Stage Runs`, `Success Rate`, `Loaded Rows`, `Rejected Rows`, `Avg Duration (s)`, `Throughput (Rows/s)`.
- **Row 2 — Ingestion & Quality (`y=190, h=248`)**:
  - `bar_stage_write_by_pipeline` (`stackedBarChart`): Inserted vs Updated Rows theo từng Pipeline.
  - `col_stage_funnel_by_domain` (`clusteredColumnChart`): Phễu `Source` / `Selected` / `Loaded` / `Rejected` theo `Source Domain`.
  - `donut_stage_status_mix` (`donutChart`): Cơ cấu trạng thái `SUCCESS` / `FAILED` / `RUNNING`.
- **Row 3 — Trend & Watermark (`y=450, h=208`)**:
  - `combo_stage_run_trend` (`lineClusteredColumnComboChart`): Xu hướng từng lần chạy (`Loaded Rows` dạng cột + `Duration (s)` dạng đường).
  - `table_stage_watermark` (`tableEx`): Trạng thái bảng `control.etl_watermark`.
- **Row 4 — Detailed Audit Trail (`y=670, h=214`)**:
  - `table_stage_audit_log` (`tableEx`): Nhật ký chi tiết kết hợp `stage.stg_audit_log` và `control.etl_run_log`, sắp xếp mới nhất lên đầu theo `Audit ID`.

---

## 3. Dashboard 2 — `Audit DDS ETL` (Stage → DDS)

### 3.1. Yêu cầu phân tích & Chống đếm trùng (`PIPELINE` vs `MODEL`)
Bảng `dds.dds_audit_log` lưu **01 dòng `audit_level = 'PIPELINE'`** (tổng hợp các model vật lý không phải view) cùng **11 dòng `audit_level = 'MODEL'`** (6 dimension views, 3 bảng reject ở schema `dq`, 2 incremental facts ở schema `dds`) cho mỗi `run_id`.

Để bảo đảm **tuyệt đối không đếm trùng (double counting)** và **không phát sinh cột `(Blank)`**:
- Các measure cấp **Pipeline** (`DDS Pipeline Runs`, `DDS Success Rate %`, `DDS Pipeline Loaded Rows`, `DDS Avg Pipeline Duration (s)`...) cố định `'DDS ETL Audit'[Audit Level] = "PIPELINE"` và dùng `REMOVEFILTERS` trên các cột cấp model để KPI tổng quan pipeline luôn ổn định khi người dùng lọc theo model/schema.
- Các measure cấp **Model** (`DDS Model Loaded Rows`, `DDS Model Inserted Rows`, `DDS Model Updated Rows`...) dùng `KEEPFILTERS('DDS ETL Audit'[Audit Level] = "MODEL")` để tự động loại trừ dòng `PIPELINE` khỏi tất cả biểu đồ theo model/layer/materialization.

Các trục phân tích chính:
1. **Sức khỏe Pipeline dbt**: Tổng lượt chạy `dds_full_refresh` & `dds_incremental`, tỷ lệ thành công, thời gian xử lý trung bình và thông lượng (`Rows/s`).
2. **Phân rã theo 11 Model & Tầng Warehouse**: So sánh khối lượng `Loaded` / `Inserted` / `Updated` của từng `target_schema.target_object` và theo `Model Layer` (`Dimension (View)`, `Fact (Incremental)`, `Data Quality (Reject)`).
3. **Biến động Fact qua SHA-256 Hash Diff**: Theo dõi riêng `DDS Fact Loaded Rows`, `DDS Fact Inserted Rows`, `DDS Fact Updated Rows` và `DDS Fact Update Share %` trên 2 bảng `dds.fact_energy_hourly` và `dds.fact_weather_hourly`.
4. **Giám sát Chất lượng Dữ liệu (DQ Quarantine)**: Đo lường `DDS Quarantine Rows` (tổng dòng đổ vào `dq.reject_building`, `dq.reject_train`, `dq.reject_weather`) và `DDS Quarantine Rate %`.
5. **Đối chiếu Full Refresh vs Incremental**: Ma trận (`pivotTable`) đối chiếu sản lượng từng tầng/model giữa `dds_full_refresh` và `dds_incremental`.
6. **Xu hướng Pipeline & Nhật ký chi tiết**: Theo dõi khối lượng nạp + thời lượng theo từng `run_id`, kèm bảng audit trail đầy đủ 16 cột nguồn.

### 3.2. Hệ thống DAX Measures (`DDS ETL Audit`)

| Nhóm (Display Folder) | Measures chính |
|---|---|
| `1. DDS Pipeline Health` | `DDS Pipeline Runs`, `DDS Success Runs`, `DDS Failed Runs`, `DDS Running Runs`, `DDS Success Rate %`, `DDS Pipeline Loaded Rows`, `DDS Pipeline Inserted Rows`, `DDS Pipeline Updated Rows`, `DDS Pipeline Update Share %` |
| `2. DDS Model Breakdown` | `DDS Models Audited`, `DDS Model Execution Count`, `DDS Model Loaded Rows`, `DDS Model Inserted Rows`, `DDS Model Updated Rows`, `DDS Dimension View Rows`, `DDS Fact Loaded Rows`, `DDS Fact Inserted Rows`, `DDS Fact Updated Rows`, `DDS Fact Update Share %` |
| `3. DDS Data Quality (Quarantine)` | `DDS Quarantine Rows`, `DDS Quarantine Rate %` |
| `4. DDS Performance & SLA` | `DDS Avg Pipeline Duration (s)`, `DDS Max Pipeline Duration (s)`, `DDS Total Pipeline Duration (s)`, `DDS Throughput (Rows/s)`, `DDS Last Run Time` |
| `5. DDS UI Labels` | 3 UI label measures ẩn |

### 3.3. Bố cục Canvas (`1600 × 900`, 23 Visuals)
- **Header (`y=16, h=58`)**: Tiêu đề trang + Badge `STAGE → DDS AUDIT`.
- **Left Sidebar (`x=20, w=248`)**: 7 Dropdown Slicers (`DDS Pipeline`, `Audit Level`, `Model Layer`, `Target Schema`, `Materialization`, `Run Status`, `Run Date`) + nút `Reset Filters`.
- **Row 1 — 6 KPI Cards (`y=86, h=92`)**: `DDS Pipeline Runs`, `Pipeline Success Rate`, `Materialized Rows`, `Fact Updated Rows`, `DQ Quarantine Rows`, `Avg Duration (s)`.
- **Row 2 — Model & Materialization (`y=190, h=248`)**:
  - `bar_dds_rows_by_model` (`clusteredBarChart`): `Loaded` / `Inserted` / `Updated` theo từng `Target Object`.
  - `col_dds_by_layer` (`clusteredColumnChart`): So sánh 3 tầng `Dimension (View)`, `Fact (Incremental)`, `Data Quality (Reject)`.
  - `donut_dds_materialization` (`donutChart`): Tỷ trọng số dòng theo `view` / `table` / `incremental`.
- **Row 3 — Trend & Matrix (`y=450, h=208`)**:
  - `combo_dds_run_trend` (`lineClusteredColumnComboChart`): Xu hướng các lần chạy DDS (`Pipeline Loaded Rows` dạng cột + `Duration (s)` dạng đường).
  - `matrix_dds_model_vs_pipeline` (`pivotTable`): Ma trận `Model Layer > Target Object` × `Pipeline Name` (`dds_full_refresh` vs `dds_incremental`).
- **Row 4 — Full Audit Trail (`y=670, h=214`)**:
  - `table_dds_audit_log` (`tableEx`): Bảng chi tiết toàn bộ bản ghi `PIPELINE` và `MODEL` từ `dds.dds_audit_log`, sắp xếp giảm dần theo `Audit ID`.

---

## 4. Hướng dẫn kiểm thử với Docker & Power BI Desktop

1. Khởi động Docker (`compose.yaml` chạy SQL Server trên `127.0.0.1:1433`):
   ```powershell
   docker compose up -d
   docker compose ps
   ```
2. Chạy các pipeline Stage (`building_full_load`, `train_full_load`, `weather_full_load`, và/hoặc bản `*_incremental`) và DDS (`dds_full_refresh`, `dds_incremental`) trên Mage UI (`http://localhost:6789`) để sinh dữ liệu vào `stage.stg_audit_log`, `control.etl_run_log`, `control.etl_watermark`, và `dds.dds_audit_log`.
3. Mở `powerbi/ASHRAE_Energy_Analytics.pbip` bằng **Power BI Desktop** và nhấn **Refresh** (kết nối tự động qua `SqlServerHost = "127.0.0.1,1433"`, DB `bi_warehouse`).
4. Chuyển sang 2 tab cuối: **`Audit Stage ETL`** và **`Audit DDS ETL`** để kiểm tra toàn bộ biểu đồ, bộ lọc và số liệu đối chiếu với `sql/Test_Demo_ETL.sql`.

File mã nguồn DAX tham chiếu đầy đủ được lưu tại [`powerbi/dax/etl_audit_measures.dax`](dax/etl_audit_measures.dax).
