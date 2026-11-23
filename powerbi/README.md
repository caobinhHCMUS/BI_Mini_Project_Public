# Power BI Semantic Model & DAX Measures (`feat/powerbi-3.4`)

Thư mục này chứa **Power BI Project (`.pbip`)**, Semantic Model định dạng TMDL, bộ **DAX Measures** mở rộng, **Hierarchies** đa chiều và cấu hình **03 trang Dashboard** (Overview, Diagnostic, Root Cause) kèm AI Hub được thiết kế cho Data Warehouse `bi_warehouse` (schema `dds` tạo bởi dbt ở thư mục `mage_project/dbt/ashrae_dw`).

---

## 1. Cấu trúc thư mục

```text
powerbi/
├── ASHRAE_Energy_Analytics.pbip                 # File mở trực tiếp bằng Power BI Desktop
├── VIDEO_RECORDING_SCRIPT.md                    # Kịch bản quay video demo Dashboard 1
├── VIDEO_RECORDING_SCRIPT_DASHBOARD_2.md        # Kịch bản quay video demo Dashboard 2
├── VIDEO_RECORDING_SCRIPT_DASHBOARD_3.md        # Kịch bản quay video demo Dashboard 3 (The "Why")
├── page3.pbix                                   # File PBIX nháp nhị phân Dashboard 3
├── ASHRAE_Energy_Analytics.Report/              # Report định dạng PBIR
│   ├── .platform
│   ├── definition.pbir
│   └── definition/
│       ├── version.json
│       ├── report.json
│       └── pages/
│           ├── pages.json                       # Khai báo thứ tự: Overview, Diagnostic, RootCause, AIAssistant
│           ├── Overview/page.json               # Trang 1: Tổng quan (Descriptive Analytics)
│           ├── Diagnostic/page.json             # Trang 2: Chi tiết & Chẩn đoán (Diagnostic Analytics)
│           ├── RootCause/page.json              # Trang 3: Tác động Thời tiết & Nguyên nhân gốc rễ (Root Cause Analytics)
│           └── AIAssistant/page.json            # Trang 4: Trợ lý AI Q&A & Smart Narrative
├── ASHRAE_Energy_Analytics.SemanticModel/       # Semantic Model định dạng TMDL
│   ├── .platform
│   ├── definition.pbism
│   └── definition/
│       ├── database.tmdl
│       ├── model.tmdl                           # Tắt Auto Date/Time (__PBI_TimeIntelligenceEnabled = 0)
│       ├── expressions.tmdl                     # Tham số SqlServerHost, SqlDatabaseName
│       ├── relationships.tmdl                   # 9 quan hệ Star Schema giữa Fact và Dim
│       └── tables/
│           ├── Date.tmdl                        # Date Table + Date Hierarchy
│           ├── Hour.tmdl
│           ├── Site.tmdl
│           ├── Meter.tmdl
│           ├── Temperature.tmdl
│           ├── Building.tmdl                    # Building Hierarchy + Building Age Era (Pre-1980)
│           ├── Energy Consumption.tmdl          # Chứa DAX measures năng lượng & tương quan thời tiết
│           └── Weather.tmdl                     # Chứa DAX measures thời tiết (Nhiệt độ, Gió)
├── dax/
│   └── ashrae_measures.dax                      # Tập hợp mã nguồn DAX để tham khảo / copy nhanh
└── README.md
```
│           ├── dim_temperature_band.tmdl
│           ├── dim_building.tmdl                # Building Hierarchy (Primary Use > Building ID)
│           ├── fact_energy_hourly.tmdl          # Chứa 12 DAX measures năng lượng & bất thường
│           └── fact_weather_hourly.tmdl         # Chứa 2 DAX measures thời tiết (Nhiệt độ, Tốc độ gió)
├── dax/
│   └── ashrae_measures.dax                      # Tập hợp mã nguồn DAX để tham khảo / copy nhanh
└── README.md
```

---

## 2. Bảng đối chiếu ánh xạ tên bảng & cột (Đề bài vs. Schema `dds` thực tế)

Mô hình DAX được ánh xạ trực tiếp sang tên bảng và cột thực tế của tầng `dds` trong `bi_warehouse`:

| Thành phần trong đề bài | Thành phần thực tế trong `dds` (`bi_warehouse`) | Ghi chú |
|---|---|---|
| `Fact_Meter_Reading` | `dds.fact_energy_hourly` | Bảng fact tiêu thụ năng lượng theo giờ |
| `Fact_Meter_Reading[meter_reading]` | `fact_energy_hourly[reading_raw]` | Chỉ số gốc của cả 4 loại meter (`0..3`); cột `reading_kwh_equivalent` chỉ có giá trị khi `meter_code = 0` và `site_id <> 0` |
| `Fact_Meter_Reading[building_id]` | `fact_energy_hourly[building_key]` | Surrogate key ánh xạ 1-1 với `dim_building[building_id]`; đếm trên bảng fact để phản ánh đúng ngữ cảnh lọc thời gian/thời tiết |
| `Dim_Meter[meter_type_id]` | `dim_meter[meter_code]` | `0 = Electricity`, `1 = Chilled water`, `2 = Steam`, `3 = Hot water` |
| `Dim_Building[square_feet]` | `dim_building[square_feet]` | Trùng tên cột giữa đề bài và `dds` |
| `Dim_Date[Date]` | `dim_date[full_date]` | Cột kiểu `date`; được đánh dấu là key của Date Table (`isKey`) |

---

## 3. Danh sách DAX Measures (14 Measures)

Toàn bộ các measure được khai báo trong [`fact_energy_hourly.tmdl`](ASHRAE_Energy_Analytics.SemanticModel/definition/tables/fact_energy_hourly.tmdl) và [`fact_weather_hourly.tmdl`](ASHRAE_Energy_Analytics.SemanticModel/definition/tables/fact_weather_hourly.tmdl), lưu bản tham chiếu tại [`dax/ashrae_measures.dax`](dax/ashrae_measures.dax):

### Nhóm 1: Base Measures (`1. Base Measures`)

| Measure | Công thức DAX | Định dạng | Mô tả |
|---|---|---|---|
| `Total_Energy` | `SUM(fact_energy_hourly[reading_raw])` | `#,##0.00` | Tổng năng lượng tiêu thụ nguyên thủy theo ngữ cảnh lọc hiện tại. |
| `Total_Buildings` | `DISTINCTCOUNT(fact_energy_hourly[building_key])` | `#,##0` | Số lượng tòa nhà duy nhất có phát sinh dữ liệu tiêu thụ trong ngữ cảnh đang chọn. |

### Nhóm 2: Building & Meter Analysis (`2. Building & Meter Analysis`)

| Measure | Công thức DAX | Định dạng | Mô tả |
|---|---|---|---|
| `Energy_Electricity` | `CALCULATE([Total_Energy], dim_meter[meter_code] = 0)` | `#,##0.00` | Tổng điện năng tiêu thụ (`Electricity`). |
| `Energy_Chilled_Water` | `CALCULATE([Total_Energy], dim_meter[meter_code] = 1)` | `#,##0.00` | Tổng năng lượng nước lạnh (`Chilled water`). |
| `Energy_Steam` | `CALCULATE([Total_Energy], dim_meter[meter_code] = 2)` | `#,##0.00` | Tổng năng lượng hơi nước (`Steam`). |
| `Energy_Hot_Water` | `CALCULATE([Total_Energy], dim_meter[meter_code] = 3)` | `#,##0.00` | Tổng năng lượng nước nóng (`Hot water`). |
| `EUI` | `DIVIDE([Total_Energy], SUM(dim_building[square_feet]))` | `#,##0.0000` | Cường độ tiêu thụ năng lượng trên mỗi sqft (Energy Use Intensity). |
| `Energy_Per_Building` | `DIVIDE([Total_Energy], [Total_Buildings])` | `#,##0.00` | Mức tiêu thụ trung bình trên mỗi tòa nhà đang chọn. |

### Nhóm 3: Time Intelligence (`3. Time Intelligence`)

| Measure | Công thức DAX | Định dạng | Mô tả |
|---|---|---|---|
| `Energy_Last_Month` | `CALCULATE([Total_Energy], DATEADD(dim_date[full_date], -1, MONTH))` | `#,##0.00` | Tổng năng lượng cùng kỳ tháng trước. |
| `MoM_Growth_%` | `DIVIDE([Total_Energy] - [Energy_Last_Month], [Energy_Last_Month])` | `0.00%` | Tỷ lệ tăng trưởng so với tháng trước (`+` là tăng tiêu thụ, `-` là tiết kiệm hơn). |

### Nhóm 4: Ratios & Quality (`4. Ratios`)

| Measure | Công thức DAX | Định dạng | Mô tả |
|---|---|---|---|
| `%_of_Total_Energy` | `DIVIDE([Total_Energy], CALCULATE([Total_Energy], REMOVEFILTERS(dim_building)))` | `0.00%` | Tỷ trọng % đóng góp tiêu thụ của nhóm tòa nhà đang chọn trên tổng toàn khu vực. |
| `Zero_Reading_Count` | `CALCULATE(COUNTROWS(fact_energy_hourly), fact_energy_hourly[zero_reading_flag] = 1)` | `#,##0` | Số lần ghi nhận chỉ số bằng 0 (phục vụ phân tích bất thường / downtime). |

### Nhóm 5: Weather Analysis (`5. Weather Analysis`)

| Measure | Công thức DAX | Định dạng | Mô tả |
|---|---|---|---|
| `Avg_Temperature` | `AVERAGE(fact_weather_hourly[air_temperature_c])` | `#,##0.0` | Nhiệt độ môi trường trung bình (°C). |
| `Avg_Wind_Speed` | `AVERAGE(fact_weather_hourly[wind_speed])` | `#,##0.0` | Tốc độ gió trung bình (m/s). |

---

## 4. Hierarchies phục vụ phân tích đa chiều (Yêu cầu 3.4.A)

1. **Date Hierarchy (trên bảng `dim_date`)**:
   - `Year` (`year_number`) → `Quarter` (`quarter_number`) → `Month` (`month_number`) → `Date` (`full_date`)
   - Cho phép người dùng drill-down / roll-up từ mức tổng quát theo năm, quý, tháng xuống đến từng ngày cụ thể trên các biểu đồ xu hướng.
2. **Building Hierarchy (trên bảng `dim_building`)**:
   - `Primary Use` (`primary_use`) → `Building ID` (`building_id`)
   - Cho phép drill-down từ nhóm công năng sử dụng (Education, Office, Lodging...) vào chi tiết từng tòa nhà cụ thể.

---

## 5. Bố cục 02 Trang Dashboard (Yêu cầu 3.4.B)

### Dashboard 1 – Overview (Descriptive Analytics)
- **Mục tiêu**: Cung cấp bức tranh toàn cảnh về tình hình tiêu thụ năng lượng, theo dõi các KPIs cốt lõi, cơ cấu năng lượng và xu hướng biến động theo thời gian.
- **Bố cục các visual**:
  1. *Hàng thẻ KPI (Top)*: `Total_Energy`, `Total_Buildings`, `EUI`, `MoM_Growth_%`.
  2. *Line Chart (Giữa trái)*: Xu hướng tiêu thụ năng lượng theo thời gian (`Date Hierarchy` & `Total_Energy`), hỗ trợ drill-down Year > Quarter > Month.
  3. *Donut / Bar Chart (Giữa phải)*: Cơ cấu tiêu thụ theo loại năng lượng (`dim_meter[meter_name]` & `Total_Energy`).
  4. *Bar Chart (Dưới trái)*: Top nhóm công năng tiêu thụ nhiều nhất (`dim_building[primary_use]` & `Total_Energy`).
  5. *Slicers (Bộ lọc đa chiều)*: Tháng (`dim_date[month_number]`), Loại năng lượng (`dim_meter[meter_name]`), Phân dải nhiệt độ (`dim_temperature_band[band_label]`).

### Dashboard 2 – Facility & Operational Profiling (Page 2)
- **Mục tiêu**: Phân tích chuyên sâu đặc điểm tòa nhà (diện tích, số tầng, năm xây dựng, mục đích sử dụng) và chuẩn đối sánh hiệu suất năng lượng (Energy Benchmarking). Hiển thị ở tab trang thứ 2 khi người dùng chuyển trang từ trang mặc định `Energy Overview`.
- **Thông số Canvas**: `1600 × 900 px` (16:9 Landscape, `FitToPage`), Sidebar trái 16% (`248px`), Main Content phải 84% (`1296px`).
- **Bố cục các vùng (Visuals)**:
  1. *Header (`y = 16, h = 62`)*: Tiêu đề `Facility & Operational Profiling — Building Characteristics & Energy Benchmarking` (`header_title`) và nhãn `ASHRAE 2016` (`header_badge`).
  2. *Left Sidebar – Global Filters (`x = 20, w = 248`)*:
     - Header `Filters` (`sidebar_header`)
     - Filter 1 – Site: `dim_site[site_id]` (`slicer_site`)
     - Filter 2 – Primary Use: `dim_building[primary_use]` (`slicer_primary_use`)
     - Filter 3 – Year Built: `dim_building[year_built]` (`slicer_year_built`)
     - Filter 4 – Building Area (sq ft): `dim_building[square_feet]` (`slicer_square_feet`)
     - Filter 5 – Analysis Period: `dim_date[full_date]` (`slicer_date_range`)
     - Filter 6 – Energy Type: `dim_meter[meter_name]` (`slicer_energy_type`)
     - Footer: `Reset Filters` (`btn_reset_filters`)
  3. *Row 1 – KPI Summary Cards (`y = 90, h = 100`)*:
     - `kpi_total_buildings`: `Total_Buildings`
     - `kpi_total_energy`: `Total_Energy` (`kWh equivalent`)
     - `kpi_overall_eui`: `Overall_EUI` (`kWh equivalent/sq ft`)
     - `kpi_floor_data_valid`: `Floor_Data_Valid_%` (`%`)
  4. *Row 2 – Building Exploration (`y = 204, h = 330`)*:
     - `scatter_energy_vs_size` (67% width): Scatter Plot phân tích `Building_Area_SqFt` (trục X) vs `Total_Energy` / `EUI` (trục Y), phân nhóm màu theo `dim_building[primary_use]`, chi tiết theo `dim_building[building_id]`, kèm đầy đủ Tooltip (`Selected_Site_ID`, `Selected_Year_Built`, `Selected_Floor_Count`, `EUI`, `Outlier_Building_Flag`).
     - `bar_high_eui_ranking` (33% width): Horizontal Bar Chart xếp hạng các tòa nhà có `EUI` cao nhất (`Building_EUI_Rank`, `Selected_Primary_Use`, `Total_Energy`, `Building_Area_SqFt`).
  5. *Row 3 – Building Benchmarking (`y = 548, h = 336`)*:
     - `bar_eui_by_primary_use` (33% width): Horizontal Bar Chart so sánh `EUI` theo `dim_building[primary_use]`, kèm tham chiếu `Overall_EUI`, `Total_Buildings`, `Total_Energy`, `Total_Floor_Area`.
     - `matrix_age_primary_use` (33% width): Matrix Heatmap phân tích `dim_building[age_group]` × `dim_building[primary_use]` theo `Average_Consumption`, `EUI`, `Total_Buildings`.
     - `bar_by_area_group`, `bar_by_floor_group`, `card_missing_floor_note` (34% width): So sánh theo nhóm diện tích (`Small`, `Medium`, `Large`), nhóm số tầng (`1-3`, `4-10`, `Over 10`) và ghi chú `Missing Floor Count: X%`.

---

### Dashboard 3 – The "Why" - Weather & Root Cause Analysis (Page 3)
- **Mục tiêu**: Trả lời câu hỏi *"Yếu tố ngoại cảnh nào làm thay đổi hành vi tiêu thụ của các tòa nhà?"* thông qua phân tích kết hợp Đa chiều giữa Đặc tính tòa nhà (Building) và Thời tiết (Weather).
- **Thông số Canvas**: `1600 × 900 px` (16:9 Landscape, `FitToPage`), Sidebar trái 16% (`256px`), Main Content phải 84% (`1304px`).
- **Bố cục các vùng (Visuals)**:
  1. *Header (`y = 16, h = 62`)*: Tiêu đề `Weather & Root Cause Analysis — Environmental Drivers & Consumption Dynamics` (`header_title`) và nhãn `Mục 3.4.C • Weather x Building` (`header_badge`).
  2. *Left Sidebar – Synced Filters (`x = 20, w = 256`)*:
     - Header `Filters (Synced from Page 2)` (`sidebar_header`)
     - Filter 1 – Building Type (Synced): `Building[Building Type]` (`slicer_primary_use`)
     - Filter 2 – Building Age Era: `Building[Building Age Era]` (`slicer_building_era`) - Hỗ trợ lọc nhanh `Pre-1980 (Older)` vs `1980 and Later (Modern)`.
     - Filter 3 – Year Built (Synced): `Building[Year Built]` (`slicer_year_built`)
     - Filter 4 – Meter Type: `Meter[Meter Name]` (`slicer_meter_type`)
     - Filter 5 – Temperature Band: `Temperature[Temperature Band]` (`slicer_temp_band`)
     - Footer: `Reset Filters` (`btn_reset_filters`)
  3. *Row 1 – Weather & Correlation KPI Cards (`y = 90, h = 96`)*:
     - `kpi_avg_energy`: `Average Hourly Energy`
     - `kpi_avg_temperature`: `Average Air Temperature`
     - `kpi_corr_wind`: `Correlation Energy vs Wind Speed` (Pearson $r$)
     - `kpi_corr_cloud`: `Correlation Energy vs Cloud Coverage` (Pearson $r$)
  4. *Row 2 – Core Visuals (`y = 200, h = 400`)*:
     - `heatmap_temp_vs_hour` (62% width): Matrix Heatmap 2 chiều giữa `Hour of Day` (0-23h) và `Temperature Band`, áp dụng Conditional Formatting đổi màu theo `Average Hourly Energy`. Minh chứng kịch bản: Khối Giáo dục ngốn điện đỉnh điểm vào **10h-14h** khi nhiệt độ **> 30°C**.
     - `bar_weather_correlation` (38% width): Clustered Bar Chart so sánh hệ số tương quan giữa Năng lượng với Nhiệt độ ngoài trời, Tốc độ gió và Độ che phủ mây.
  5. *Row 3 – Deep-Dive Sensitivity & Impact (`y = 616, h = 264`)*:
     - `bar_sensitivity_by_age` (50% width): Phân tích độ nhạy với gió theo `Building Age Era`. Minh chứng kịch bản: Tòa nhà cũ (Pre-1980) có hệ số tương quan gió cao hơn rõ rệt so với nhà mới do khe cửa hở làm lọt gió lạnh vào mùa đông.
     - `scatter_weather_impact` (50% width): Scatter Plot phân tích tác động của Nhiệt độ không khí lên mức tiêu thụ của từng loại năng lượng (Electricity, Steam, Chilled Water, Hot Water).

---

### Dashboard 6 & 7 – ETL Audit Dashboards (`Audit Stage ETL` & `Audit DDS ETL`)
- **`Audit Stage ETL` (`AuditStageETL`)**: Giám sát tiến trình nạp **Raw CSV → Stage** (`stage.stg_audit_log`, `control.etl_run_log`, `control.etl_watermark`), bao gồm độ tin cậy pipeline, phễu dữ liệu (`Source → Selected → Loaded / Rejected`), tỷ trọng `Insert` vs `Update`, hiệu năng (`Duration`, `Throughput`), trạng thái Watermark và bảng Audit Trail chi tiết.
- **`Audit DDS ETL` (`AuditDDSETL`)**: Giám sát tiến trình biến đổi **Stage → DDS/DQ** qua dbt (`dds.dds_audit_log`), tách bạch nghiêm ngặt `PIPELINE` vs `MODEL`, theo dõi biến động Fact qua SHA-256 hash diff, kiểm soát bản ghi cách ly `dq.reject_*`, ma trận đối chiếu `dds_full_refresh` vs `dds_incremental` và bảng Audit Trail chi tiết.
- Xem đặc tả đầy đủ (Data Mapping, 57 DAX Measures, bố cục 1600×900 và hướng dẫn kiểm thử) tại [ETL_AUDIT_DASHBOARDS_GUIDE.md](ETL_AUDIT_DASHBOARDS_GUIDE.md) và mã nguồn DAX tại [dax/etl_audit_measures.dax](dax/etl_audit_measures.dax).

---

## 6. Hướng dẫn mở và kết nối trong Power BI Desktop

1. Đảm bảo SQL Server (`bi_warehouse`) đang chạy và các pipeline `dds_full_refresh` / `dds_incremental` đã nạp xong các bảng trong schema `dds`.
2. Mở file `powerbi/ASHRAE_Energy_Analytics.pbip` bằng **Power BI Desktop**.
3. Nhấn **Refresh** để nạp dữ liệu từ `dds.*`, kiểm tra mục **Model view** (kiểm tra quan hệ và hierarchies) và thiết kế biểu đồ theo layout ở mục 5.
4. Xem hướng dẫn kịch bản quay video demo tại [VIDEO_RECORDING_SCRIPT.md](VIDEO_RECORDING_SCRIPT.md), [VIDEO_RECORDING_SCRIPT_DASHBOARD_2.md](VIDEO_RECORDING_SCRIPT_DASHBOARD_2.md), [VIDEO_RECORDING_SCRIPT_DASHBOARD_3.md](VIDEO_RECORDING_SCRIPT_DASHBOARD_3.md).
