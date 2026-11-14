# Power BI Semantic Model & DAX Measures (`power-bi-dax`)

Thư mục này chứa **Power BI Project (`.pbip`)** cùng bộ **DAX Measures** được thiết kế cho Data Warehouse `bi_warehouse` (schema `dds` tạo bởi dbt ở thư mục `mage_project/dbt/ashrae_dw`).

---

## 1. Cấu trúc thư mục

```text
powerbi/
├── ASHRAE_Energy_Analytics.pbip                 # File mở trực tiếp bằng Power BI Desktop
├── ASHRAE_Energy_Analytics.Report/              # Report định dạng PBIR
│   ├── .platform
│   ├── definition.pbir
│   └── definition/
│       ├── version.json
│       ├── report.json
│       └── pages/
│           ├── pages.json
│           └── Overview/page.json
├── ASHRAE_Energy_Analytics.SemanticModel/       # Semantic Model định dạng TMDL
│   ├── .platform
│   ├── definition.pbism
│   └── definition/
│       ├── database.tmdl
│       ├── model.tmdl                           # Tắt Auto Date/Time (__PBI_TimeIntelligenceEnabled = 0)
│       ├── expressions.tmdl                     # Tham số SqlServerHost, SqlDatabaseName
│       ├── relationships.tmdl                   # Quan hệ Star Schema giữa Fact và Dim
│       └── tables/
│           ├── dim_date.tmdl                    # Đánh dấu Date Table (dataCategory: Time, isKey: full_date)
│           ├── dim_hour.tmdl
│           ├── dim_site.tmdl
│           ├── dim_meter.tmdl
│           ├── dim_temperature_band.tmdl
│           ├── dim_building.tmdl
│           ├── fact_energy_hourly.tmdl          # Chứa toàn bộ 10 DAX measures
│           └── fact_weather_hourly.tmdl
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

## 3. Danh sách DAX Measures (10 Measures)

Toàn bộ các measure được khai báo trong [`fact_energy_hourly.tmdl`](ASHRAE_Energy_Analytics.SemanticModel/definition/tables/fact_energy_hourly.tmdl) (chia vào 4 `displayFolder`) và lưu bản tham chiếu tại [`dax/ashrae_measures.dax`](dax/ashrae_measures.dax):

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
| `EUI` | `DIVIDE([Total_Energy], SUM(dim_building[square_feet]))` | `#,##0.0000` | Cường độ tiêu thụ năng lượng trên mỗi sqft (dùng 4 chữ số thập phân để thấy rõ giá trị theo giờ). |

### Nhóm 3: Time Intelligence (`3. Time Intelligence`)

| Measure | Công thức DAX | Định dạng | Mô tả |
|---|---|---|---|
| `Energy_Last_Month` | `CALCULATE([Total_Energy], DATEADD(dim_date[full_date], -1, MONTH))` | `#,##0.00` | Tổng năng lượng cùng kỳ tháng trước. |
| `MoM_Growth_%` | `DIVIDE([Total_Energy] - [Energy_Last_Month], [Energy_Last_Month])` | `0.00%` | Tỷ lệ tăng trưởng so với tháng trước (`+` là tăng tiêu thụ, `-` là tiết kiệm hơn). |

### Nhóm 4: Ratios (`4. Ratios`)

| Measure | Công thức DAX | Định dạng | Mô tả |
|---|---|---|---|
| `%_of_Total_Energy` | `DIVIDE([Total_Energy], CALCULATE([Total_Energy], REMOVEFILTERS(dim_building)))` | `0.00%` | Tỷ trọng % đóng góp tiêu thụ của nhóm tòa nhà đang chọn trên tổng toàn khu vực. |

---

## 4. Thiết kế mô hình dữ liệu & Lưu ý Time Intelligence

1. **Star Schema tránh ambiguous path**:
   - `fact_energy_hourly` nối trực tiếp đến 6 dimension: `dim_date`, `dim_hour`, `dim_building`, `dim_site`, `dim_meter`, `dim_temperature_band` (quan hệ `Many-to-One`, lọc một chiều `oneDirection`).
   - `fact_weather_hourly` nối trực tiếp đến `dim_date`, `dim_hour`, `dim_site`.
   - Không bật quan hệ trực tiếp `dim_building[site_key] -> dim_site[site_key]` để tránh xung đột đường dẫn (ambiguous path) với `fact_energy_hourly -> dim_site`.
2. **Đánh dấu Date Table**:
   - Bảng `dim_date` đã được cấu hình sẵn `dataCategory: Time` và cột `dim_date[full_date]` có thuộc tính `isKey` trong TMDL, đồng thời tắt Auto Date/Time (`__PBI_TimeIntelligenceEnabled = 0`).
   - Lưu ý vận hành: `dds.dim_date` hiện được sinh từ tập ngày có dữ liệu trong `stg_train` và `stg_weather`. Hàm `DATEADD(..., -1, MONTH)` trong DAX cho kết quả chính xác nhất khi dữ liệu nguồn phủ các ngày liên tục qua nhiều tháng (tránh bị khuyết ngày trong tháng).

---

## 5. Hướng dẫn mở và kết nối trong Power BI Desktop

1. Đảm bảo SQL Server (`bi_warehouse`) đang chạy và các pipeline `dds_full_refresh` / `dds_incremental` đã nạp xong các bảng/view trong schema `dds`.
2. Mở file `powerbi/ASHRAE_Energy_Analytics.pbip` bằng **Power BI Desktop** (phiên bản hỗ trợ PBIP/TMDL/PBIR).
3. Nếu cần đổi địa chỉ SQL Server (mặc định `127.0.0.1,1433` và database `bi_warehouse`):
   - Vào **Transform data → Edit parameters** để chỉnh `SqlServerHost` và `SqlDatabaseName`.
   - Khi được hỏi xác thực SQL Server, chọn tab **Database**, nhập `sa` và mật khẩu `SQLSERVER_PASSWORD` trong file `.env`.
4. Nhấn **Refresh** để nạp dữ liệu từ `dds.*`, kiểm tra mục **Model view** và tạo các biểu đồ trực quan từ 10 measure sẵn có trong `fact_energy_hourly`.
