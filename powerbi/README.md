# Power BI Semantic Model & DAX Measures (`feat/powerbi-3.4`)

Thư mục này chứa **Power BI Project (`.pbip`)**, Semantic Model định dạng TMDL, bộ **DAX Measures** mở rộng (14 measures), **Hierarchies** đa chiều và cấu hình **02 trang Dashboard** (Overview & Diagnostic) được thiết kế cho Data Warehouse `bi_warehouse` (schema `dds` tạo bởi dbt ở thư mục `mage_project/dbt/ashrae_dw`).

---

## 1. Cấu trúc thư mục

```text
powerbi/
├── ASHRAE_Energy_Analytics.pbip                 # File mở trực tiếp bằng Power BI Desktop
├── VIDEO_RECORDING_SCRIPT.md                    # Kịch bản quay video demo tối giản (giải thích chi tiết các thành phần)
├── ASHRAE_Energy_Analytics.Report/              # Report định dạng PBIR
│   ├── .platform
│   ├── definition.pbir
│   └── definition/
│       ├── version.json
│       ├── report.json
│       └── pages/
│           ├── pages.json                       # Khai báo thứ tự 2 trang: Overview, Diagnostic
│           ├── Overview/page.json               # Trang 1: Tổng quan (Descriptive Analytics)
│           └── Diagnostic/page.json             # Trang 2: Chi tiết & Chẩn đoán (Diagnostic Analytics)
├── ASHRAE_Energy_Analytics.SemanticModel/       # Semantic Model định dạng TMDL
│   ├── .platform
│   ├── definition.pbism
│   └── definition/
│       ├── database.tmdl
│       ├── model.tmdl                           # Tắt Auto Date/Time (__PBI_TimeIntelligenceEnabled = 0)
│       ├── expressions.tmdl                     # Tham số SqlServerHost, SqlDatabaseName
│       ├── relationships.tmdl                   # 9 quan hệ Star Schema giữa Fact và Dim
│       └── tables/
│           ├── dim_date.tmdl                    # Date Table + Date Hierarchy (Year > Quarter > Month > Date)
│           ├── dim_hour.tmdl
│           ├── dim_site.tmdl
│           ├── dim_meter.tmdl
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

### Dashboard 2 – Detailed & Diagnostic Analytics
- **Mục tiêu**: Đi sâu tìm nguyên nhân biến động (nhiệt độ thời tiết, tòa nhà tiêu thụ đột biến, điểm bất thường bằng 0).
- **Bố cục các visual**:
  1. *Line and Clustered Column Chart (Top)*: Tương quan giữa `Total_Energy` (cột) và `Avg_Temperature` (đường) theo dải nhiệt độ / tháng để chứng minh thời tiết ảnh hưởng ra sao đến tải lạnh/nhiệt.
  2. *Decomposition Tree hoặc Matrix (Giữa)*: Phân rã tiêu thụ từ `Primary Use` → `Size Group` → `Building ID` với các chỉ số `Total_Energy`, `EUI`, `%_of_Total_Energy`.
  3. *Scatter Plot / Table (Dưới)*: Xếp hạng các tòa nhà có mức EUI cao nhất (bất thường tiêu hao điện trên diện tích) hoặc danh sách tòa nhà có `Zero_Reading_Count` lớn (nguy cơ lỗi cảm biến hoặc ngừng hoạt động).
  4. *Drill-through*: Cho phép click chuột phải từ Dashboard 1 để drill-through sang trang này nhằm soi kỹ một tòa nhà hoặc một địa điểm (Site).

---

## 6. Hướng dẫn mở và kết nối trong Power BI Desktop

1. Đảm bảo SQL Server (`bi_warehouse`) đang chạy và các pipeline `dds_full_refresh` / `dds_incremental` đã nạp xong các bảng trong schema `dds`.
2. Mở file `powerbi/ASHRAE_Energy_Analytics.pbip` bằng **Power BI Desktop**.
3. Nhấn **Refresh** để nạp dữ liệu từ `dds.*`, kiểm tra mục **Model view** (kiểm tra quan hệ và hierarchies) và thiết kế biểu đồ theo layout ở mục 5.
4. Xem hướng dẫn kịch bản quay video demo tại [VIDEO_RECORDING_SCRIPT.md](VIDEO_RECORDING_SCRIPT.md).
