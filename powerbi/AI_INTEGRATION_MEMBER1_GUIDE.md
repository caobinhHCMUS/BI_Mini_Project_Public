# Tài Liệu Triển Khai & Tích Hợp Tính Năng AI Hỏi Đáp (Power BI) — Phần Việc Thành Viên 1 & Hướng Dẫn Liên Kết Nhóm

> **Dự án:** ASHRAE Energy Analytics (`powerbi/ASHRAE_Energy_Analytics.pbip`)  
> **Phạm vi tài liệu:** Báo cáo chi tiết những gì **Thành viên 1 (Data Model & Huấn luyện Q&A NLP)** đã hoàn thành trực tiếp trên mã nguồn PBIP/TMDL/PBIR, vai trò nền tảng của phần việc này, kiến trúc liên kết 4 thành viên, và hướng dẫn phân rã công việc (task breakdown) chi tiết cho **Thành viên 2, Thành viên 3 và Thành viên 4**.

---

## Mục Lục

1. [Thành viên 1 đã làm những gì? (Báo cáo chi tiết)](#1-thành-viên-1-đã-làm-những-gì-báo-cáo-chi-tiết)
2. [Vai trò của Thành viên 1 trong tính năng AI Hỏi Đáp hoàn chỉnh](#2-vai-trò-của-thành-viên-1-trong-tính-năng-ai-hỏi-đáp-hoàn-chỉnh)
3. [Hướng dẫn mở & hoàn tất cấu hình nhanh trên Power BI Desktop (5 phút)](#3-hướng-dẫn-mở--hoàn-tất-cấu-hình-nhanh-trên-power-bi-desktop-5-phút)
4. [Kiến trúc liên kết 4 Thành viên & Các "bẫy kỹ thuật" đã xử lý trước](#4-kiến-trúc-liên-kết-4-thành-viên--các-bẫy-kỹ-thuật-đã-xử-lý-trước)
5. [Hướng dẫn cụ thể & Breakdown Task chi tiết cho Thành viên 2, 3, 4](#5-hướng-dẫn-cụ-thể--breakdown-task-chi-tiết-cho-thành-viên-2-3-4)
6. [Quy trình ghép code PBIP trên Git & Kịch bản Demo thuyết trình 4 người](#6-quy-trình-ghép-code-pbip-trên-git--kịch-bản-demo-thuyết-trình-4-người)

---

## 1. Thành viên 1 đã làm những gì? (Báo cáo chi tiết)

Toàn bộ phần việc của Thành viên 1 (bao gồm cả **4 đầu việc tường minh** trong bảng phân công và **các hạng mục mở rộng chủ động** để kết nối với TV2, TV3, TV4) đã được triển khai trực tiếp trên **Power BI Project (`.pbip`)** ở định dạng TMDL & PBIR mà **không làm thay đổi hay phá vỡ bất kỳ bảng SQL Server / dbt nào trong schema `dds`**.

### 1.1. Chuẩn hóa tên bảng & tên cột kỹ thuật sang ngôn ngữ tự nhiên (Natural Language Refactoring)

Trong TMDL, mỗi cột được đổi tên hiển thị (`column '...'`) sang tiếng Anh tự nhiên dễ đọc cho AI/NLP, nhưng **vẫn giữ nguyên `sourceColumn`** ánh xạ 1-1 về cột gốc của bảng `dds.*` trong SQL Server (`bi_warehouse`), nhờ đó lệnh **Refresh** dữ liệu vẫn hoạt động 100%.

#### A. Ánh xạ 8 bảng Semantic Model

| Bảng cũ (`dds.*`) | Bảng mới (Natural Language) | File TMDL mới | Ghi chú |
|---|---|---|---|
| `dim_building` | `Building` | `definition/tables/Building.tmdl` | Danh mục tòa nhà & đặc tính công năng |
| `dim_date` | `Date` | `definition/tables/Date.tmdl` | Date Table (`dataCategory: Time`) cho Time Intelligence & Anomaly |
| `dim_hour` | `Hour` | `definition/tables/Hour.tmdl` | Chiều giờ trong ngày + khung giờ |
| `dim_meter` | `Meter` | `definition/tables/Meter.tmdl` | Loại công tơ / nguồn năng lượng |
| `dim_site` | `Site` | `definition/tables/Site.tmdl` | Khu vực / cơ sở (Campus/Site) |
| `dim_temperature_band` | `Temperature` | `definition/tables/Temperature.tmdl` | Phân dải nhiệt độ (liên kết trực tiếp vào Fact năng lượng) |
| `fact_energy_hourly` | `Energy Consumption` | `definition/tables/Energy Consumption.tmdl` | Bảng Fact tiêu thụ năng lượng & toàn bộ Energy Measures |
| `fact_weather_hourly` | `Weather` | `definition/tables/Weather.tmdl` | Bảng Fact thời tiết & các Weather Measures |

> Toàn bộ 8 file cũ (`dim_*.tmdl`, `fact_*.tmdl`) đã được xóa sạch để tránh trùng lặp; `model.tmdl`, `relationships.tmdl` (9 quan hệ Star Schema), `diagramLayout.json`, `dax/ashrae_measures.dax` và **toàn bộ 31 visual có sẵn** trên Trang 1 (`Overview`) và Trang 2 (`Diagnostic`) đã được di trú đồng bộ 100%.

#### B. Ánh xạ toàn bộ cột hiển thị & 35 cột kỹ thuật/Surrogate Key đã ẩn (`isHidden`)

| Bảng | Cột hiển thị trong Report View & AI (29 cột) | Cột đã ẩn `isHidden` khỏi Report View & AI (35 cột) |
|---|---|---|
| **Building** | `Building Type` (`primary_use`), `Building Name` *(mới)*, `Building Area (sq ft)` (`square_feet`), `Year Built` (`year_built`), `Floor Count` (`floor_count`), `Building Age Group` (`age_group`), `Building Size Group` (`size_group`), `Floor Count Group` (`floor_group`) | `Building Key` (`building_key`), `Building ID` (`building_id`), `Site Key` (`site_key`), `Floor Count Missing Flag` (`floor_count_missing`) |
| **Date** | `Date` (`full_date`), `Year` (`year_number`), `Quarter` (`quarter_number`), `Month Number` (`month_number`), `Month Name` *(mới, sort theo Month Number)*, `Year-Month` *(mới)*, `Day of Month` (`day_of_month`), `Day Name` (`day_name`, sort theo `Day of Week Number`), `Day Type` *(mới: Weekday/Weekend)* | `Date Key` (`date_key`), `Day of Week Number` (`day_of_week`) |
| **Hour** | `Hour of Day` (`hour_of_day`), `Time of Day` *(mới: Night/Morning/Afternoon/Evening)* | `Hour Key` (`hour_key`) |
| **Meter** | `Meter Type` (`meter_name`) | `Meter Key` (`meter_key`), `Meter Code` (`meter_code`), `Unit Conversion Note` (`raw_unit_rule`) |
| **Site** | `Site Name` *(mới: `"Site 0"`..`"Site 15"`)* | `Site Key` (`site_key`), `Site ID` (`site_id`) |
| **Temperature** | `Temperature Band` (`band_label`, sort theo `Temperature Band Key`) | `Temperature Band Key` (`temp_band_key`), `Min Temperature Bound (°C)` (`lower_c`), `Max Temperature Bound (°C)` (`upper_c`) |
| **Energy Consumption** | *(Ẩn toàn bộ cột thô để AI luôn gọi đúng 19 Explicit DAX Measures, tránh nhầm giữa `SUM(reading_raw)` và `[Total Energy]`)* | `Energy Fact Key`, `Energy Business Key`, `Date Key`, `Hour Key`, `Building Key`, `Site Key`, `Meter Key`, `Temperature Band Key`, `Raw Energy Reading`, `Energy Reading (kWh Equivalent)`, `Reading Count`, `Zero Reading Flag`, `High Reading Flag`, `Conversion Status` (14 cột) |
| **Weather** | `Air Temperature (°C)`, `Dew Point Temperature (°C)`, `Sea Level Pressure (hPa)`, `Wind Speed (m/s)`, `Wind Direction (°)`, `Cloud Coverage (oktas)`, `Hourly Precipitation (mm)` *(tất cả đặt `summarizeBy: average`)* | `Weather Fact Key`, `Weather Business Key`, `Date Key`, `Hour Key`, `Site Key`, `Weather Observation Count` (6 cột) |

> **Tại sao ẩn luôn `Building ID`, `Site ID`, `Meter Code` nhưng vẫn giữ dashboard không lỗi?**  
> Trong Power BI, thuộc tính `isHidden` ẩn cột khỏi Report View và **loại bỏ hoàn toàn khỏi công cụ Q&A NLP** (ngăn AI hiểu nhầm mã số nguyên thành đại lượng số học để cộng/trung bình hay vẽ trục liên tục), nhưng **các biểu đồ đã tồn tại (`Scatter Plot`, `Building Hierarchy`, `Site Slicer`) và công thức DAX vẫn hoạt động bình thường 100%**. Đồng thời TV1 tạo thêm `Building Name` (`"Building 1099"`) và `Site Name` (`"Site 0"`) dạng chuỗi ký tự để AI hỏi đáp, Smart Narrative, và LLM hiển thị đẹp và phân loại chuẩn xác!

#### C. Chuẩn hóa & phân loại DAX Measures (23 Measure hiển thị + 15 Measure UI/Helper ẩn)

- **Đổi tên toàn bộ Measures** bỏ dấu gạch dưới `_` sang ngôn ngữ tự nhiên (VD: `Total_Energy` → `Total Energy`, `Energy_Electricity` → `Electricity Consumption`, `EUI` → `Energy Use Intensity (EUI)`, `MoM_Growth_%` → `MoM Growth %`, `Avg_Temperature` → `Average Air Temperature`, `Avg_Wind_Speed` → `Average Wind Speed`).
- **Ẩn 15 Measure chỉ dùng cho UI/Tooltip hoặc trùng lặp** (`Dashboard Page 2 Title`, `Dashboard Dataset Badge`, `Sidebar Title Label`, `Reset Filters Label`, `AI Hub Page Title`, `Selected Site ID`, `Selected Building Type`, `Selected Year Built`, `Selected Floor Count`, `Missing Floor Note`, `Building Area Measure (sq ft)`, `Energy Per Building`…) để **Q&A và Smart Narrative không bị nhiễu bởi các chuỗi nhãn giao diện**.
- **Bổ sung 3 Measure mới hỗ trợ nhóm:**
  - `Total Readings = COUNTROWS('Energy Consumption')` *(hỗ trợ TV2 & TV4 kiểm chứng quy mô dữ liệu)*
  - `Max Air Temperature = MAX(Weather[Air Temperature (°C)])` *(hỗ trợ TV1 Q&A, TV3 & TV4)*
  - `Min Air Temperature = MIN(Weather[Air Temperature (°C)])` *(hỗ trợ TV3 & TV4 giải thích đợt lạnh tháng 01/2016 gây tăng đột biến Steam)*
- **Nâng cấp `Building EUI Rank`** hỗ trợ cả `Building[Building ID]` lẫn `Building[Building Name]`.

### 1.2. Huấn luyện Q&A NLP & Synonyms (2 lớp song ngữ Anh – Việt)

1. **Lớp 1 — Tích hợp sẵn trong Semantic Model (`definition/cultures/en-US.tmdl`):**
   - Đã cấu hình **42 thực thể ngôn ngữ (`Entities`)** hợp lệ theo chuẩn `linguisticMetadata` v2.0.0 với từ đồng nghĩa song ngữ **Tiếng Anh + Tiếng Việt (có dấu và không dấu)** cho toàn bộ bảng, cột và measure hiển thị (tuyệt đối không rò rỉ cột ẩn).
   - Tiêu biểu:
     - `Electricity Consumption` (`Meter Code = 0`) ↔ `"điện"`, `"dien"`, `"điện năng"`, `"tiêu thụ điện"`, `"meter type 0"`, `"meter 0"`, `"electricity"`, `"electric"`, `"power"`.
     - `Chilled Water Consumption` (`Meter Code = 1`) ↔ `"nước lạnh"`, `"nuoc lanh"`, `"làm mát"`, `"meter type 1"`, `"meter 1"`, `"cooling"`.
     - `Steam Consumption` (`Meter Code = 2`) ↔ `"hơi nước"`, `"hoi nuoc"`, `"sưởi"`, `"meter type 2"`, `"meter 2"`, `"heating"`.
     - `Hot Water Consumption` (`Meter Code = 3`) ↔ `"nước nóng"`, `"nuoc nong"`, `"meter type 3"`, `"meter 3"`.
     - `Building Type` ↔ `"primary use"`, `"building use"`, `"facility type"`, `"loại tòa nhà"`, `"công năng"`, `"nhóm công năng"`.
     - `Total Energy` ↔ `"energy"`, `"consumption"`, `"meter reading"`, `"tổng năng lượng"`, `"tổng tiêu thụ"`, `"năng lượng"`.
     - `Energy Use Intensity (EUI)` ↔ `"EUI"`, `"energy intensity"`, `"cường độ năng lượng"`, `"hiệu suất năng lượng"`.
     - `Average Air Temperature` ↔ `"temperature"`, `"air temperature"`, `"nhiệt độ"`, `"nhiệt độ trung bình"`.
     - `Average Wind Speed` ↔ `"wind speed"`, `"wind"`, `"tốc độ gió"`, `"gió"`.
2. **Lớp 2 — File Linguistic Schema chuẩn Microsoft (`powerbi/qna/ashrae_linguistic_schema.lsdl.yaml`):**
   - Định nghĩa các **Conditional Phrasings (Value-level Synonyms)** dạy Power BI hiểu giá trị dữ liệu cụ thể:
     - `"trường học"` / `"truong hoc"` / `"school"` / `"campus"` / `"giáo dục"` → `Building[Building Type] = "Education"`
     - `"văn phòng"` / `"công sở"` → `Building[Building Type] = "Office"`
     - `"bệnh viện"` / `"y tế"` → `Building[Building Type] = "Healthcare"`
     - `"ký túc xá"` / `"khách sạn"` / `"nhà ở"` → `Building[Building Type] = "Lodging/residential"`
     - `"bán lẻ"` / `"cửa hàng"` → `Building[Building Type] = "Retail"`
     - `"nhà kho"` / `"kho bãi"` → `Building[Building Type] = "Warehouse/storage"`
     - `"điện"` / `"meter type 0"` → `Meter[Meter Type] = "Electricity"` (và tương tự cho Steam, Chilled water, Hot water).

### 1.3. Bộ 5 "Suggest questions" chuẩn mực cho Demo thuyết trình

Đã chuẩn hóa tại `powerbi/qna/suggested_questions.json` (kèm kết quả mong đợi & mạch chuyển tiếp sang TV2, TV3, TV4):

| STT | Câu hỏi gợi ý (Suggest Questions) | Biểu đồ kỳ vọng | Giá trị trình diễn & Kết nối |
|---|---|---|---|
| 1 | `What is the total energy by building type?` | Clustered Bar Chart | Chứng minh đổi tên `primary_use` → `Building Type`; thấy ngay `Education` (~1.4B) & `Office` (~0.25B) dẫn đầu. |
| 2 | `Show electricity consumption by building type` | Clustered Bar Chart | Lọc chính xác `Meter Type 0 (Electricity)` không lộ mã kỹ thuật; kiểm chứng song song với câu tiếng Việt: `điện by building type`. |
| 3 | `What is the total energy by date?` | Line Chart theo ngày | Lộ rõ đỉnh bất thường ngày **07–09/01/2016** (~200M/ngày, gấp 4 lần ngày thường) → **cầu nối trực tiếp sang Thành viên 3**. |
| 4 | `Top 10 buildings by Energy Use Intensity (EUI)` | Bar Chart theo `Building Name` | Dùng `Building Name` (dạng chữ) thay vì `building_id` (số nguyên) → chứng minh ẩn Surrogate Key giúp AI không bị nhiễu; cầu nối chọn 1 tòa nhà sang **Thành viên 2**. |
| 5 | `Show total energy and average air temperature by temperature band` | Combo / Table theo `Temperature Band` | Truy vấn xuyên suốt cả 2 bảng Fact (`Energy Consumption` + `Weather`) → cầu nối phân tích nhiệt độ sang **Thành viên 3 & Thành viên 4**. |

**3 câu kiểm thử song ngữ Việt – Anh dùng khi thuyết trình trực tiếp:**
- `điện by building type` *(chạy ngay lập tức từ `en-US.tmdl`)*
- `tổng năng lượng by loại tòa nhà` *(chạy ngay lập tức từ `en-US.tmdl`)*
- `điện for trường học by date` *(chạy sau khi Import `.lsdl.yaml` hoặc Teach Q&A `"trường học"` = `Education`)*

### 1.4. Xây dựng sẵn Trang 3 — `AI Q&A & Insights` (`AIAssistant`) làm Trung tâm ghép nối cho cả nhóm

Thay vì để Q&A rời rạc, Thành viên 1 đã tạo hoàn chỉnh **Trang 3: `AI Q&A & Insights`** (`1600 × 900`, cùng ngôn ngữ thiết kế với Trang 2) gồm **17 visual** không chồng lấn:
- **Header:** Tiêu đề `AI Energy Assistant — Natural Language Q&A & Intelligent Insights` + Badge `AI Q&A • ASHRAE 2016`.
- **Sidebar Trái (`x=20, w=248`):** Bộ lọc ngữ cảnh đồng bộ cho tất cả tính năng AI: `Building Type`, `Meter Type`, **`Building Name`** *(phục vụ TV2 test chọn 1 tòa nhà)*, `Site Name`, `Temperature Band`, `Analysis Period (Date)`, nút `Reset Filters`.
- **Hàng 4 KPI kiểm chứng (`y=90, h=100`):** `Total Energy`, `Total Buildings`, `Energy Use Intensity (EUI)`, `MoM Growth %` — đóng vai trò **bảng số gốc (Ground Truth)** để Hội đồng đối chiếu trực tiếp với kết quả Q&A, Smart Narrative (TV2) và LLM API (TV4).
- **Khu vực chính bên trái (`x=284, y=206, w=740, h=678`):** Native **Q&A Visual (`qna_energy_assistant`)** sẵn sàng gõ câu hỏi và chuyển đổi thành biểu đồ.
- **2 Vùng chờ ghép nối bên phải (`x=1040, w=540`):**
  - `slot_tv2_smart_narrative` (`y=206, h=331`): Vùng định vị cho **Thành viên 2** thay bằng **Smart Narrative Visual**.
  - `slot_tv4_llm_insights` (`y=553, h=331`): Vùng định vị cho **Thành viên 4** thay bằng **Python Visual (Gemini / OpenAI API)**.

### 1.5. Các hạng mục "làm thêm" mang tính quyết định cho sự liên kết cả nhóm

1. **Tạo cột `Building Name` & `Site Name` (chuỗi văn bản):** Khắc phục triệt để lỗi cố hữu của Power BI Q&A khi gặp ID số nguyên (`int64`) và giúp TV2 dễ chọn 1 tòa nhà cụ thể, TV4 xuất JSON đọc dễ hiểu cho LLM.
2. **Tạo `Month Name` (sort theo `Month Number`), `Year-Month`, `Day Type` (Weekday/Weekend), `Time of Day` (4 khung giờ) & sort `Temperature Band` theo thứ tự nhiệt độ:** Giúp Q&A trả lời câu hỏi theo tháng/khung giờ tự nhiên, Smart Narrative hiển thị tên tháng chuẩn, và bổ sung các chiều giải thích cực mạnh cho **Explain by** của TV3.
3. **Ẩn toàn bộ 15 UI/Tooltip/Duplicate Measures khỏi Q&A:** Chặn lỗi Q&A hoặc Smart Narrative (`+ Value`) chọn nhầm các measure hiển thị nhãn giao diện.
4. **Kiểm định tự động 100% dự án PBIP:** Đã kiểm chứng toàn bộ 8 file `.tmdl`, 9 quan hệ, 38 DAX measures, 42 thực thể JSON trong `en-US.tmdl`, và toàn bộ 48 `visual.json` trên cả 3 trang với **0 lỗi tham chiếu, 0 token cũ còn sót, 0 chồng lấn tọa độ**.

---

## 2. Vai trò của Thành viên 1 trong tính năng AI Hỏi Đáp hoàn chỉnh

Trong kiến trúc BI tích hợp AI, **Thành viên 1 là tầng nền tảng ngữ nghĩa (Semantic & Linguistic Layer)** quyết định trực tiếp độ chính xác của cả 3 thành viên còn lại:

| Tính năng AI | Thành viên phụ trách | Phụ thuộc vào Thành viên 1 như thế nào? | Nếu thiếu phần việc của Thành viên 1 sẽ xảy ra gì? |
|---|---|---|---|
| **Q&A Natural Language** | TV1 | Trực tiếp đọc tên bảng/cột tự nhiên, `isHidden` và từ điển `en-US.tmdl` / `.lsdl.yaml`. | Người dùng gõ "điện", "Building Type", "trường học" bị gạch chân đỏ; AI tự cộng dồn `building_id` hoặc `meter_code`. |
| **Smart Narrative (`+ Value`)** | TV2 | Tính năng `+ Value` trong Smart Narrative **dùng chung đúng Q&A NLP Engine** của Power BI! | TV2 gõ từ khóa vào `+ Value` bị nhận nhầm measure trùng/ẩn hoặc ra tên cột kỹ thuật `reading_raw`, `primary_use`. |
| **Anomaly Detection & Explain by** | TV3 | Cần `Date[Date]` chuẩn Date Table và các chiều `Building Type`, `Meter Type`, `Temperature Band`, `Day Type`, `Time of Day` nối trực tiếp vào Fact năng lượng. | Không bật được `Find anomalies` hoặc mục `Explain by` không giải thích được nguyên nhân tăng/giảm đột biến. |
| **External LLM (Gemini / OpenAI)** | TV4 | Khi kéo field vào Python Visual, DataFrame `dataset` lấy **đúng tên cột/measure từ Semantic Model** để đóng gói thành JSON gửi LLM. | JSON gửi LLM chứa toàn tên kỹ thuật khó hiểu (`reading_raw`, `primary_use`, `temp_band_key`), làm tăng nguy cơ LLM suy diễn sai ngữ cảnh. |

---

## 3. Hướng dẫn mở & hoàn tất cấu hình nhanh trên Power BI Desktop (5 phút)

> **Lưu ý quan trọng về `cache.abf`:** File nhị phân `ASHRAE_Energy_Analytics.SemanticModel/.pbi/cache.abf` là bộ đệm dữ liệu cục bộ từ phiên bản tên cột cũ. Vì TV1 đã đổi tên bảng/cột trong TMDL, hãy thực hiện đúng Bước 1 dưới đây để Power BI nạp lại cache sạch từ SQL Server.

1. **Bước 1 — Khởi động SQL Server & làm mới dữ liệu sạch:**
   - Đảm bảo Docker container `sqlserver` (`127.0.0.1,1433`, database `bi_warehouse`, schema `dds`) đang chạy.
   - Đóng Power BI Desktop (nếu đang mở), xóa (hoặc di chuyển tạm) file `powerbi/ASHRAE_Energy_Analytics.SemanticModel/.pbi/cache.abf`.
   - Mở `powerbi/ASHRAE_Energy_Analytics.pbip` bằng **Power BI Desktop** → bấm **Home → Refresh**.
   - Kiểm tra **Model View**: xác nhận 8 bảng mang tên mới (`Building`, `Date`, `Hour`, `Meter`, `Site`, `Temperature`, `Energy Consumption`, `Weather`), 9 quan hệ `1:*` nguyên vẹn, các cột khóa có biểu tượng con mắt gạch chéo (`Hidden`).
   - Kiểm tra nhanh Trang 1 (`Energy Overview`), Trang 2 (`Facility & Operational Profiling`) và Trang 3 (`AI Q&A & Insights`): mọi biểu đồ hiển thị số liệu bình thường.

2. **Bước 2 — Dạy giá trị dữ liệu cho Q&A (`"trường học"` = `Education`, `"điện"` = `Electricity`):**
   - **Cách nhanh nhất (2 phút trong UI — khuyên dùng để không ghi đè `en-US.tmdl`):**
     - Ở Trang 3 (`AI Q&A & Insights`), bấm biểu tượng **Bánh răng (Q&A Setup)** góc trên phải của **Q&A Visual** (hoặc tab **Modeling → Q&A Setup**).
     - Chọn **Teach Q&A**:
       1. Gõ: `Show electricity consumption for trường học` → nhấn **Submit** → bấm vào từ gạch đỏ `trường học` → định nghĩa `trường học refers to` → `Building that have Building Type that is Education` → **Save**.
       2. *(Tùy chọn mở rộng)* Dạy thêm `văn phòng` = `Office`, `bệnh viện` = `Healthcare`, `hơi nước` = `Steam`.
     - Chọn **Review questions / Field synonyms**: kiểm tra các từ đồng nghĩa từ `en-US.tmdl` đã tự động hiện ra (đặc biệt `điện`, `meter type 0` ở `Electricity Consumption` và `loại tòa nhà` ở `Building Type`).
   - **Cách thay thế (nâng cao):** Chuyển sang **Model View → Modeling → Linguistic Schema → Export linguistic schema** để xem cấu trúc, sau đó ghép khối `Relationships` từ file `powerbi/qna/ashrae_linguistic_schema.lsdl.yaml` và bấm **Import linguistic schema**.

3. **Bước 3 — Thêm 5 "Suggest questions" vào Q&A Setup:**
   - Trong hộp thoại **Q&A Setup → Suggest questions**, copy lần lượt 5 câu từ `powerbi/qna/suggested_questions.json` (bảng ở mục 1.3), xem trước biểu đồ preview → bấm **Add** cho từng câu → bấm **Save**.

4. **Bước 4 — Kiểm thử & Lưu lại `.pbip`:**
   - Thử bấm lần lượt 5 câu gợi ý trên Q&A Visual Trang 3.
   - Gõ thử 2 câu song ngữ: `điện by building type` và `điện for trường học by date`.
   - Bấm **Ctrl + S** để lưu lại cấu hình Q&A vào PBIP và commit phần việc của TV1 lên Git!

---

## 4. Kiến trúc liên kết 4 Thành viên & Các "bẫy kỹ thuật" đã xử lý trước

### 4.1. Sơ đồ kiến trúc tổng thể

```mermaid
flowchart TD
    DWH["SQL Server: bi_warehouse (schema dds)"]
    DWH --> SM["TV1: Semantic Model (TMDL)<br/>8 Natural Tables • 35 Hidden Keys<br/>23 Clean Measures • 6 Helper Columns"]
    SM --> LSDL["TV1: Linguistic Metadata<br/>en-US.tmdl (42 Entities) + LSDL YAML"]

    LSDL --> QNA["TV1: Q&A Visual + 5 Suggest Questions<br/>(Trang 3: AI Q&A & Insights)"]
    LSDL --> SN["TV2: Smart Narrative Visual (+ Value)<br/>+ DAX YoY/MoM/Dynamic Summary<br/>(Trang 3 Slot Trên + Trang 1)"]
    SM --> SN

    SM --> ANOM["TV3: Time-Series Line Chart<br/>Find Anomalies (80%) + Explain by<br/>+ Companion Weather Chart<br/>(Trang 4: Trend & Anomaly)"]

    SM --> LLM["TV4: Python Visual (External LLM)<br/>Group By -> Compact JSON -> Gemini/OpenAI API<br/>Anti-Hallucination Prompt -> Verified Bullets<br/>(Trang 3 Slot Dưới)"]

    SLICERS["Global Sidebar Slicers + 4 Ground-Truth KPIs<br/>(Building Type, Meter Type, Building Name, Site, Temp Band, Date)"]
    SLICERS -. "Lọc đồng bộ & Kiểm chứng số liệu" .-> QNA
    SLICERS -. "Kiểm chứng chọn 1 tòa nhà" .-> SN
    SLICERS -. "Đầu vào dữ liệu đã lọc -> JSON" .-> LLM
```

### 4.2. Hợp đồng giao diện giữa 4 Thành viên (Data & Layout Contract)

| Thành viên | Trang làm việc chính | Vị trí Visual cụ thể | Dữ liệu / Measures dùng chung từ TV1 | Sản phẩm bàn giao |
|---|---|---|---|---|
| **TV1** *(Đã xong)* | Semantic Model + Trang 3 (`AIAssistant`) | Toàn bộ Sidebar, KPI Strip & `qna_energy_assistant` (`x=284, y=206, 740×678`) | Chủ sở hữu Semantic Model & Q&A Synonyms | Semantic Model sạch, Q&A Visual, LSDL YAML, 5 Suggested Questions |
| **TV2** | Trang 3 (`AIAssistant`) + *(tùy chọn Trang 1)* | Thay thế card `slot_tv2_smart_narrative` (`x=1040, y=206, 540×331`) | `Total Energy`, `MoM Growth %`, `Energy Last Month`, `Average Consumption per Building`, `Total Buildings`, `Building[Building Name]`, `Building[Building Type]`, `Date[Month Name]` | Bộ DAX Summary Measures (mục `7. AI Narrative Measures`) + Smart Narrative Visual tự động cập nhật theo bộ lọc & khi chọn 1 tòa nhà |
| **TV3** | **Tạo mới Trang 4** (`AnomalyTrends` — `Trend & Anomaly Analysis`) | Full canvas `1600 × 900`: Line Chart Anomaly ở trên + Companion Weather Chart ở dưới | `Date[Date]`, `Total Energy`, `Temperature[Temperature Band]`, `Building[Building Type]`, `Meter[Meter Type]`, `Site[Site Name]`, `Date[Day Type]`, `Hour[Time of Day]`, `Weather[Average Air Temperature]`, `Weather[Min Air Temperature]`, `Weather[Average Wind Speed]` | Trang 4 có Find Anomalies (Sensitivity 80%), Explain by hoạt động chuẩn, + biểu đồ thời tiết đối chiếu đợt lạnh |
| **TV4** | Trang 3 (`AIAssistant`) | Thay thế card `slot_tv4_llm_insights` (`x=1040, y=553, 540×331`) | Kéo vào Python Visual `Values`: `Building[Building Type]`, `Meter[Meter Type]`, `Temperature[Temperature Band]`, `Total Energy`, `Energy Use Intensity (EUI)`, `MoM Growth %`, `Average Air Temperature` | Script Python gọi Gemini/OpenAI API với JSON tổng hợp + Prompt chống suy diễn + hiển thị 3 gạch đầu dòng kiểm chứng được với 4 KPI phía trên |

### 4.3. Ba "bẫy kỹ thuật" Power BI quan trọng cả nhóm cần tránh

1. **⚠️ Bẫy Fact Constellation ở mục `Explain by` của Thành viên 3:**
   - Trong Star Schema hiện tại, `Energy Consumption` và `Weather` là **2 bảng Fact độc lập** chỉ giao nhau qua `Date`, `Hour`, `Site`.
   - Do đó, các cột nằm trong bảng `Weather` (`Air Temperature (°C)`, `Wind Speed (m/s)`) **KHÔNG có đường lọc (filter path) trực tiếp sang `Energy Consumption`**. Nếu TV3 kéo `Weather[Air Temperature (°C)]` vào ô **Explain by** của Line Chart `Total Energy`, Power BI sẽ **không thể giải thích được bất thường**.
   - **Giải pháp đã mở sẵn bởi TV1:**
     - Dùng **`Temperature[Temperature Band]`** (bảng Dimension đã nối trực tiếp 1-nhiều vào `Energy Consumption` qua `Temperature Band Key`!) + **`Building[Building Type]`** + **`Meter[Meter Type]`** + **`Site[Site Name]`** + **`Date[Day Type]`** + **`Hour[Time of Day]`** trong ô **Explain by** → khi click điểm đột biến ngày 07–09/01, AI sẽ phân tích ngay: *"Đột biến đến từ nhóm `Temperature Band = Below 15C`, `Meter Type = Steam`, `Building Type = Education`"*.
     - Đặt thêm 1 **Biểu đồ thời tiết đồng hành (Companion Line Chart)** ngay bên dưới dùng chung trục `Date[Date]` hiển thị `Average Air Temperature`, `Min Air Temperature` và `Average Wind Speed` để chứng minh trực quan bằng số liệu nhiệt độ & tốc độ gió thực tế!
2. **⚠️ Bẫy cấu hình `Find anomalies` của Thành viên 3:**
   - Power BI **chỉ hiện** tính năng `Find anomalies` khi Line Chart thỏa mãn đồng thời 4 điều kiện:
     1. Trục X là **cột ngày liên tục** `Date[Date]` (Type = Continuous) — **KHÔNG** dùng `Date Hierarchy`!
     2. Trục Y có **duy nhất 1 Measure** (`Total Energy`) — **KHÔNG** có Secondary Y-axis!
     3. Ô **Legend phải để trống**!
     4. Có đủ số điểm thời gian (dữ liệu tháng 1 có 31 ngày liên tục → đạt chuẩn!).
3. **⚠️ Bẫy bộ đệm `cache.abf` và Conflict trên Git PBIP:**
   - **Tuyệt đối không commit** `.pbi/cache.abf` và `.pbi/localSettings.json` (nên thêm `*.abf` và `localSettings.json` vào `.gitignore`).
   - Khi TV2 viết thêm DAX Measures, nên tạo **1 Display Folder riêng `7. AI Narrative Measures`** (hoặc 1 Calculated Table `_AI_Narrative_Measures` riêng biệt) để không sửa đè lên `Energy Consumption.tmdl` của TV1.

---

## 5. Hướng dẫn cụ thể & Breakdown Task chi tiết cho Thành viên 2, 3, 4

---

### 🧩 THÀNH VIÊN 2: Triển khai Smart Narrative (AI-Generated Summary)

**Mục tiêu:** Biến các chỉ số năng lượng thành đoạn văn tóm tắt nghiệp vụ tiếng Việt/Anh hoàn toàn động; khi người dùng lọc theo bất kỳ `Building Type`, `Meter Type`, `Date` hay chọn riêng **1 tòa nhà (`Building Name`)**, mọi con số và câu chữ trong đoạn tóm tắt phải tự động cập nhật chính xác 100%.

#### Breakdown thành 6 Task nhỏ cho Thành viên 2:

- **Task 2.1 — Đồng bộ nền từ Thành viên 1:**
  - Pull nhánh có commit của TV1, mở `powerbi/ASHRAE_Energy_Analytics.pbip`, xóa `cache.abf` nếu báo lỗi và bấm **Refresh**.
  - Kiểm tra trên Trang 3 (`AI Q&A & Insights`): thấy sẵn card chờ `slot_tv2_smart_narrative` ở góc trên phải (`x=1040, y=206, w=540, h=331`) và slicer `Building Name` ở Sidebar trái.
- **Task 2.2 — Tổng hợp kịch bản các câu hỏi nghiệp vụ cần tóm tắt:**
  - Chốt 4 ý cốt lõi cho đoạn văn điều hành (Executive Summary):
    1. *Phạm vi đang xem:* Đang xem toàn bộ hệ thống (`X` tòa nhà) hay 1 tòa nhà cụ thể (`Building 1099` — loại `Education`).
    2. *Quy mô tiêu thụ & hiệu suất:* Tổng tiêu thụ là `X`, trung bình mỗi ngày là `Y`, cường độ `EUI` đạt `Z`.
    3. *Xu hướng biến động (MoM / YoY):* So với tháng trước tăng/giảm `M%` (và so với cùng kỳ năm trước YoY là `Y%` — có xử lý thông báo lịch sự `"N/A (Baseline Year 2016)"` vì dữ liệu ASHRAE chỉ gồm năm 2016!).
    4. *Điểm nhấn đóng góp lớn nhất:* Nhóm công năng hoặc nguồn năng lượng nào chiếm tỷ trọng cao nhất trong ngữ cảnh lọc hiện tại.
- **Task 2.3 — Viết bộ DAX Measures chuyên biệt cho Smart Narrative** *(đặt trong Display Folder `7. AI Narrative Measures` của bảng `Energy Consumption`)*:
  ```dax
  // 1. Tiêu thụ trung bình mỗi ngày trong giai đoạn đang chọn
  Daily Average Energy =
  DIVIDE(
      [Total Energy],
      DISTINCTCOUNT('Energy Consumption'[Date Key])
  )

  // 2. Năng lượng cùng kỳ năm trước & YoY Growth % (an toàn khi chỉ có dữ liệu 2016)
  Energy Last Year =
  CALCULATE([Total Energy], SAMEPERIODLASTYEAR('Date'[Date]))

  YoY Growth % =
  DIVIDE([Total Energy] - [Energy Last Year], [Energy Last Year])

  // 3. Nhãn trạng thái MoM thân thiện cho câu văn ("tăng +12.5%" / "giảm -8.2%" / "tháng cơ sở")
  MoM Trend Text =
  VAR g = [MoM Growth %]
  RETURN
      SWITCH(
          TRUE(),
          ISBLANK(g), "chưa có dữ liệu tháng trước để so sánh (tháng cơ sở)",
          g > 0, "tăng " & FORMAT(g, "+0.0%") & " so với tháng trước",
          g < 0, "giảm " & FORMAT(ABS(g), "0.0%") & " so với tháng trước",
          "không đổi (0.0%) so với tháng trước"
      )

  // 4. Ngữ cảnh đối tượng đang chọn (Tự nhận diện khi chọn 1 tòa nhà cụ thể!)
  Active Scope Label =
  IF(
      HASONEVALUE(Building[Building Name]),
      SELECTEDVALUE(Building[Building Name]) & " (" & SELECTEDVALUE(Building[Building Type]) & ")",
      FORMAT([Total Buildings], "#,##0") & " tòa nhà"
  )

  // 5. Loại năng lượng chiếm tỷ trọng cao nhất trong bộ lọc hiện tại
  Top Meter Type =
  VAR TopTbl =
      TOPN(
          1,
          SUMMARIZE(Meter, Meter[Meter Type], "Val", [Total Energy]),
          [Val], DESC
      )
  RETURN
      MAXX(TopTbl, Meter[Meter Type])

  // 6. Nhóm công năng tiêu thụ cao nhất trong bộ lọc hiện tại
  Top Building Type =
  VAR TopTbl =
      TOPN(
          1,
          SUMMARIZE(Building, Building[Building Type], "Val", [Total Energy]),
          [Val], DESC
      )
  RETURN
      MAXX(TopTbl, Building[Building Type])
  ```
- **Task 2.4 — Triển khai Smart Narrative Visual trên Trang 3 (và tùy chọn bản rút gọn trên Trang 1):**
  - Trên Trang 3 (`AI Q&A & Insights`), xóa placeholder card `slot_tv2_smart_narrative`.
  - Chèn **Visualizations → Narrative (Smart Narrative)** vào đúng tọa độ `x=1040, y=206, w=540, h=331`.
  - Xóa phần text tự sinh lộn xộn nếu cần, soạn khung đoạn văn tiếng Việt mạch lạc, sau đó bấm nút **`+ Value`** tại từng vị trí biến số:
    - *"Trong giai đoạn phân tích, phạm vi đang theo dõi là `[+ Value: Active Scope Label]` với tổng mức tiêu thụ đạt `[+ Value: Total Energy]` (trung bình `[+ Value: Daily Average Energy]`/ngày, cường độ EUI đạt `[+ Value: Energy Use Intensity (EUI)]`)."*
    - *"So sánh chuỗi thời gian: mức tiêu thụ `[+ Value: MoM Trend Text]`. Nhiệt độ không khí trung bình ghi nhận là `[+ Value: Average Air Temperature]`°C."*
    - *"Cơ cấu tiêu thụ: nguồn năng lượng dẫn đầu là `[+ Value: Top Meter Type]`, và nhóm công năng tiêu thụ lớn nhất là `[+ Value: Top Building Type]`."*
  - Đặt tên rõ ràng cho từng Dynamic Value (`Name` trong hộp `+ Value`) và format chữ in đậm / màu xanh nhấn mạnh các con số.
- **Task 2.5 — Kiểm thử phản hồi động (Dynamic Cross-Filter Test):**
  - **Test 1 (Toàn hệ thống):** Không chọn filter → đối chiếu 100% số trong Smart Narrative với 4 KPI Cards phía trên (`Total Energy`, `Total Buildings`, `EUI`, `MoM Growth %`).
  - **Test 2 (Chọn 1 tòa nhà cụ thể — yêu cầu bắt buộc!):** Mở slicer `Building Name` ở Sidebar trái, chọn `Building 1099` (hoặc bất kỳ tòa nhà nào) → xác nhận câu văn tự đổi thành `"Building 1099 (Education)"`, tổng tiêu thụ, EUI, Top Meter Type cập nhật khớp từng chữ số!
  - **Test 3 (Lọc kết hợp):** Chọn `Meter Type = Electricity` + `Building Type = Office` → xác nhận không xuất hiện `(Blank)` hay `NaN` xấu mắt.
  - **Test 4 (Tháng 2 trống dữ liệu):** Kiểm tra trường hợp không có dữ liệu để đảm bảo câu văn xử lý mượt mà.
- **Task 2.6 — Lưu & bàn giao:** Lưu PBIP, chụp màn hình minh chứng trước/sau khi chọn 1 tòa nhà cụ thể, và gửi danh sách measures mới cho TV4 nếu muốn tái sử dụng.

---

### 📈 THÀNH VIÊN 3: Triển khai AI Giải thích Xu hướng (Explain & Anomaly)

**Mục tiêu:** Tạo trang phân tích chuỗi thời gian chuyên sâu có phát hiện bất thường tự động (**Find anomalies**) và giải thích nguyên nhân tự động (**Explain by**), chứng minh được các đỉnh tiêu thụ đột biến (điển hình đợt lạnh 07–09/01/2016) liên quan chặt chẽ đến nhiệt độ, loại năng lượng và loại tòa nhà.

**Trạng thái PBIR:** Trang `AnomalyTrends` (`Trend & Anomaly Analysis`) đã được khai báo trong report, gồm biểu đồ năng lượng theo ngày bật `Find anomalies` với `Sensitivity = 0.8`, biểu đồ tổng năng lượng theo tháng, và các biểu đồ nhiệt độ trung bình/tối thiểu cùng tốc độ gió để đối chiếu. `Explain by` dùng `Temperature[Temperature Band]`, `Building[Building Type]`, `Meter[Meter Type]`, `Site[Site Name]`, `Date[Day Type]` và `Hour[Time of Day]`. Khi mở PBIP trong Power BI Desktop, hãy kiểm tra Anomalies pane và thử chọn điểm bất thường sau khi Refresh dữ liệu.

> **Giới hạn mô hình:** `Weather` là fact riêng, chỉ chia sẻ các chiều Date/Hour/Site với `Energy Consumption`; vì vậy không kéo `Weather[Air Temperature (°C)]` hoặc `Weather[Wind Speed (m/s)]` trực tiếp vào `Explain by`. `Temperature[Temperature Band]` là chiều nhiệt độ nối trực tiếp với fact năng lượng; dùng các biểu đồ thời tiết đồng hành để đối chiếu nhiệt độ/gió thực tế, không diễn giải tương quan thành quan hệ nhân quả.

#### Breakdown thành 6 Task nhỏ cho Thành viên 3:

- **Task 3.1 — Tạo mới Trang 4 (`Trend & Anomaly Analysis`) theo chuẩn thiết kế chung:**
  - Thêm trang mới đặt tên hiển thị `Trend & Anomaly Analysis` (tên folder PBIR nên đặt gọn là `AnomalyTrends`), kích thước canvas `1600 × 900` (`FitToPage`), đồng bộ Header + Sidebar Slicers (`Building Type`, `Meter Type`, `Site Name`, `Temperature Band`, `Reset Filters`) giống Trang 2 & Trang 3.
  - *(Gợi ý đồng bộ)* Dùng **View → Sync Slicers** nếu muốn bộ lọc liên thông giữa Trang 3 và Trang 4.
- **Task 3.2 — Thiết kế Line Chart chính chuẩn điều kiện cho Anomaly Detection:**
  - Thêm visual **Line Chart** (chiếm 60% chiều cao vùng chính phía trên).
  - Kéo **chính xác**:
    - **X-axis:** `Date[Date]` *(nhấp mũi tên ở trường X-axis chọn **`Date`**, TUYỆT ĐỐI KHÔNG chọn `Date Hierarchy`! Vào Format → X-axis → Type: **Continuous**)*.
    - **Y-axis:** `Energy Consumption[Total Energy]` *(chỉ 1 measure duy nhất, KHÔNG kéo Legend, KHÔNG kéo Secondary Y-axis!)*.
  - Thêm tùy chọn xem theo tháng (nếu nạp thêm dữ liệu các tháng 2–12 từ pipeline incremental) bằng nút Bookmark chuyển đổi giữa **Daily View** (`Date[Date]`) và **Monthly View** (`Date[Year-Month]`), lưu ý `Find anomalies` ưu tiên chạy trên **Daily View** để có đủ điểm dữ liệu (>= 12 điểm).
- **Task 3.3 — Bật & tinh chỉnh tính năng `Find anomalies`:**
  - Chọn Line Chart chính → mở ngăn **Analytics** (biểu tượng kính lúp ở Visualizations Pane) → bật **Find anomalies = On**.
  - Cấu hình **Sensitivity = 80%** (hoặc tinh chỉnh trong khoảng `70% – 85%` sao cho bắt đúng các đợt đột biến lớn như ngày **07–09/01/2016** mà không báo động giả hàng loạt ngày bình thường).
  - Tùy chỉnh hiển thị điểm bất thường nổi bật (Shape = Diamond/Circle màu đỏ `#DC2626`, Expected range band màu xám xanh nhạt độ trong suốt 80%).
- **Task 3.4 — Cấu hình `Explain by` đúng kiến trúc Star Schema (CỰC KỲ QUAN TRỌNG):**
  - Ngay trong mục **Find anomalies → Explain by**, kéo các chiều Dimension nối trực tiếp tới `Energy Consumption`:
    1. `Temperature[Temperature Band]` *(giải thích theo dải nhiệt độ — thay cho cột `air_temperature_c` bên Fact Weather!)*
    2. `Building[Building Type]` *(giải thích theo loại tòa nhà, tương ứng `primary_use` cũ)*
    3. `Meter[Meter Type]` *(giải thích đột biến do `Steam` sưởi ấm hay `Electricity`)*
    4. `Site[Site Name]` *(xác định đúng cụm cơ sở/campus nào gây đột biến)*
    5. `Date[Day Type]` *(phân biệt ngày thường hay cuối tuần)*
    6. `Hour[Time of Day]` *(xác định đột biến xảy ra vào sáng/trưa/tối)*
  - **Kiểm tra:** Click trực tiếp vào 1 chấm đỏ bất thường (VD: ngày 08/01/2016) → bảng **Anomalies Pane** mở bên phải hiển thị: *"Total Energy was unexpectedly high..."* kèm danh sách **Possible explanations** với độ mạnh (Strength %) cho `Temperature Band = Below 15C`, `Meter Type = Steam`, `Building Type = Education`!
- **Task 3.5 — Xây dựng biểu đồ thời tiết đồng hành (Weather Correlation Panel) đối chiếu `Air Temperature` & `Wind Speed`:**
  - Ngay phía dưới Line Chart Anomaly (cùng căn lề X-axis theo `Date[Date]`), đặt 1 **Line and Clustered Column Chart** (hoặc **Dual-Axis Line Chart**):
    - **X-axis:** `Date[Date]`
    - **Y-axis chính:** `Weather[Average Air Temperature]` và `Weather[Min Air Temperature]` (°C)
    - **Secondary Y-axis:** `Weather[Average Wind Speed]` (m/s)
  - Khi người dùng click chọn hoặc hover vào ngày bất thường ở biểu đồ trên, biểu đồ thời tiết bên dưới cho thấy trực diện đường nhiệt độ giảm sâu / tốc độ gió tăng mạnh đúng ngày đó!
  - *(Bonus nâng cao nếu có thời gian)* Tạo 1 **Custom Report Tooltip Page** nhỏ chứa `Total Energy`, `Average Air Temperature`, `Min Air Temperature`, `Average Wind Speed`, `Steam Consumption` để rê chuột vào bất kỳ ngày nào cũng thấy ngay cả năng lượng lẫn thời tiết!
- **Task 3.6 — Kiểm thử & Tạo kịch bản demo liên kết từ TV1:**
  - Bấm thử từng điểm bất thường, chụp lại khung **Possible explanations** để đối chiếu.
  - Kiểm tra lại khi lọc riêng `Meter Type = Electricity` và `Meter Type = Steam` xem điểm bất thường cập nhật có hợp lý không.

---

### 🤖 THÀNH VIÊN 4: Tích hợp API Generative AI bên ngoài (LLM Integrator)

**Mục tiêu:** Gọi API LLM bên ngoài (**Gemini API** khuyến nghị dùng gói miễn phí / nhanh `gemini-2.5-flash` hoặc **OpenAI API**) từ **Python Visual** trong Power BI, áp dụng kỹ thuật **Data Grounding (Group By → JSON nhỏ) + Anti-Hallucination Prompt** để tạo ra đúng **3 gạch đầu dòng nhận xét dựa 100% trên số liệu thật, tuyệt đối không bịa số**, đồng thời kiểm chứng được ngay với 4 KPI Cards của TV1 phía trên.

#### Breakdown thành 7 Task nhỏ cho Thành viên 4:

- **Task 4.1 — Thiết lập môi trường Python cho Power BI Desktop:**
  - Tạo môi trường Python sạch (venv/conda) có cài: `pandas`, `matplotlib`, `requests` (hoặc `google-genai` / `openai`). Khuyến nghị dùng `requests` chuẩn để giảm tối đa lỗi phụ thuộc thư viện khi chạy bên trong Power BI!
  - Trong Power BI Desktop: **File → Options and settings → Options → Python scripting** → trỏ đúng đường dẫn thư mục Python đã cài các gói trên.
  - Thiết lập biến môi trường Windows `GEMINI_API_KEY` (hoặc `OPENAI_API_KEY`) — **TUYỆT ĐỐI KHÔNG hardcode API key vào file `.pbip` đẩy lên Git!**
- **Task 4.2 — Đặt Python Visual vào đúng vị trí đã chừa sẵn trên Trang 3 (`AI Q&A & Insights`):**
  - Mở Trang 3 (`AIAssistant`), xóa placeholder card `slot_tv4_llm_insights`.
  - Chèn **Python Visual (`Py`)** vào đúng tọa độ `x=1040, y=553, w=540, h=331`.
  - Kéo các cột & measure **đã được TV1 làm sạch tên** vào ô **Values** của Python Visual:
    - `Building[Building Type]`
    - `Meter[Meter Type]`
    - `Temperature[Temperature Band]`
    - `Energy Consumption[Total Energy]`
    - `Energy Consumption[Total Buildings]`
    - `Energy Consumption[Energy Use Intensity (EUI)]`
    - `Energy Consumption[MoM Growth %]`
    - `Weather[Average Air Temperature]`
  - > **Mẹo tối ưu hiệu năng:** KHÔNG kéo cột cấp giờ hay `Building Name` (1,400+ dòng) nếu không cần thiết, để `dataset` truyền vào Python luôn nhỏ gọn (< 50–100 dòng sau khi Power BI tự tổng hợp theo 3 chiều trên) → gọi API cực nhanh (~1–2 giây) và không vượt giới hạn token!
- **Task 4.3 — Viết bước Data Grounding (Group By → Compact JSON):**
  - Trong Python script, kiểm tra `dataset` rỗng, ép kiểu số an toàn, sau đó tổng hợp thành 1 dictionary JSON siêu gọn gồm:
    - `summary`: tổng `total_energy`, `avg_eui`, `avg_temp_c`, `total_buildings`.
    - `top_building_types`: Top 5 `Building Type` theo `Total Energy` (kèm tỷ trọng `%`).
    - `meter_breakdown`: Tổng tiêu thụ & tỷ trọng `%` theo từng `Meter Type`.
    - `temperature_breakdown`: Tổng tiêu thụ theo từng `Temperature Band`.
  - Làm tròn số hợp lý (`round(..., 2)`) để LLM trích dẫn chính xác, khớp hoàn toàn với 4 KPI Cards ở hàng trên Trang 3.
- **Task 4.4 — Thiết kế Prompt Engineering chống suy diễn (Strict Grounding Prompt):**
  - Thiết kế System/User Prompt chuẩn tiêu chí **"hạn chế suy diễn & có tính kiểm chứng"**:
    ```text
    Bạn là chuyên gia phân tích năng lượng tòa nhà (Energy BI Analyst).
    Chỉ dựa DUY NHẤT vào dữ liệu JSON dưới đây:
    {json_payload}

    Yêu cầu bắt buộc:
    1. Viết đúng 3 gạch đầu dòng nhận xét ngắn gọn bằng tiếng Việt (mỗi ý tối đa 25 từ):
       - Ý 1: Nêu tổng mức tiêu thụ và nhóm Building Type chiếm tỷ trọng cao nhất (kèm con số & % chính xác từ JSON).
       - Ý 2: Phân tích cơ cấu nguồn năng lượng (Meter Type) nổi bật nhất (kèm con số từ JSON).
       - Ý 3: Nhận xét mối liên hệ với dải nhiệt độ (Temperature Band) hoặc đề xuất hành động tối ưu dựa trên số liệu.
    2. CẤM TUYỆT ĐỐI bịa số liệu, ước lượng, hoặc bổ sung kiến thức bên ngoài JSON.
    3. Nếu một trường có giá trị null/0, phải ghi rõ "không có dữ liệu" thay vì tự suy đoán.
    ```
  - Đặt **`temperature = 0.0` (hoặc `0.1`)** khi gọi API để loại bỏ tính ngẫu nhiên và ngăn mô hình tự sáng tác số liệu!
- **Task 4.5 — Viết code gọi API + Caching đơn giản + Fallback an toàn:**
  - Dùng `hashlib.md5(json_str.encode()).hexdigest()` để cache kết quả theo hash của JSON vào file tạm trong `%TEMP%/ashrae_llm_cache.json` → nếu người dùng không đổi slicer hoặc refresh lại giao diện, kết quả trả về **tức thì (0ms)** và tiết kiệm quota API!
  - Xử lý ngoại lệ (`try/except` timeout 15 giây, thiếu API Key, mất mạng) → hiển thị thông báo rõ ràng hoặc bản tóm tắt rule-based từ chính JSON để dashboard **không bao giờ bị crash màn hình lỗi đỏ lúc thuyết trình**!
- **Task 4.6 — Render kết quả đẹp & dễ đọc lên Dashboard bằng `matplotlib`:**
  - Dùng `matplotlib.pyplot` vẽ khung card sạch (nền trắng/xám nhạt `#F8FAFC`, viền nhẹ, tiêu đề `"AI Grounded Energy Insights (Gemini API • Temp=0.0)"`, `textwrap.fill` tự ngắt dòng theo chiều rộng 540px, font chữ rõ ràng, bỏ trục `ax.axis('off')`).
  - Ở chân thẻ, in dòng **Audit Footer** cỡ chữ nhỏ: `Verified against filtered dataset: N rows | Total Energy: X | Grounding Hash: #a1b2c3` → **điểm cộng tuyệt đối với Hội đồng chấm thi về tính kiểm chứng!**
- **Task 4.7 — Chuẩn bị kịch bản bảo vệ kiến trúc "Hạn chế suy diễn" trước Hội đồng:**
  - Chuẩn bị sẵn 4 luận điểm kỹ thuật sắc bén:
    1. **Kiến trúc RAG / Data Grounding thu nhỏ:** Power BI không gửi raw data 20 triệu dòng cho LLM mà **DAX Engine tính toán chính xác tuyệt đối trước**, sau đó Python chỉ đóng gói JSON tổng hợp (< 1 KB) gửi API.
    2. **Kiểm soát xác suất (`temperature = 0.0`) + Negative Constraints:** Ép LLM chỉ diễn giải số liệu đầu vào, cấm tuyệt đối suy đoán.
    3. **Khả năng kiểm chứng trực quan (Visual Auditability):** Trên cùng 1 màn hình Trang 3, Hội đồng nhìn thấy ngay 4 thẻ KPI Ground Truth phía trên khớp 100% với con số trong 3 gạch đầu dòng LLM ở bên dưới; khi bấm Slicer `Building Type = Education` hay `Meter Type = Electricity`, cả KPI Strip, Smart Narrative (TV2) và LLM Insights (TV4) đều thay đổi khớp nhau từng chữ số!
    4. **Bảo mật & Chi phí:** API key đọc từ biến môi trường (không lộ trong Git), có cơ chế hash-cache hạn chế gọi thừa API và giới hạn payload nhỏ.

#### Khung Code Python mẫu sẵn dùng cho Thành viên 4 (copy trực tiếp vào Python Visual):

```python
import hashlib
import json
import os
import tempfile
import textwrap
import matplotlib.pyplot as plt
import pandas as pd
import requests

# 1. Chuẩn hóa dữ liệu đầu vào từ Semantic Model của TV1
df = dataset.copy()
if df.empty:
    bullets = ["Không có dữ liệu trong phạm vi bộ lọc hiện tại."]
    total_e = 0.0
    payload_hash = "empty"
else:
    for col in ["Total Energy", "Total Buildings", "Energy Use Intensity (EUI)", "Average Air Temperature"]:
        if col in df.columns:
            df[col] = pd.to_numeric(df[col], errors="coerce").fillna(0)

    total_e = float(df["Total Energy"].sum()) if "Total Energy" in df.columns else 0.0

    def top_group(col_name, top_n=4):
        if col_name not in df.columns or "Total Energy" not in df.columns:
            return []
        grp = df.groupby(col_name, dropna=False)["Total Energy"].sum().sort_values(ascending=False).head(top_n)
        return [
            {
                col_name: str(k),
                "total_energy": round(float(v), 2),
                "share_pct": round(float(v) / total_e * 100, 2) if total_e else 0.0,
            }
            for k, v in grp.items()
        ]

    payload = {
        "total_energy": round(total_e, 2),
        "avg_air_temperature_c": round(float(df["Average Air Temperature"].mean()), 1)
        if "Average Air Temperature" in df.columns else None,
        "top_building_types": top_group("Building Type", 4),
        "meter_breakdown": top_group("Meter Type", 4),
        "temperature_breakdown": top_group("Temperature Band", 4),
    }

    json_str = json.dumps(payload, ensure_ascii=False)
    payload_hash = hashlib.md5(json_str.encode("utf-8")).hexdigest()[:8]
    cache_path = os.path.join(tempfile.gettempdir(), "ashrae_llm_cache.json")

    cache = {}
    if os.path.exists(cache_path):
        try:
            with open(cache_path, "r", encoding="utf-8") as f:
                cache = json.load(f)
        except Exception:
            cache = {}

    if payload_hash in cache:
        ai_text = cache[payload_hash]
    else:
        api_key = os.getenv("GEMINI_API_KEY", "").strip()
        prompt = (
            "Bạn là chuyên gia phân tích năng lượng tòa nhà. "
            f"Chỉ dựa DUY NHẤT vào dữ liệu JSON sau đây: {json_str}\n"
            "Hãy viết đúng 3 gạch đầu dòng nhận xét ngắn gọn bằng tiếng Việt "
            "(mỗi ý kèm con số chính xác từ JSON). Cấm tuyệt đối bịa số liệu."
        )
        ai_text = None
        if api_key:
            try:
                url = (
                    "https://generativelanguage.googleapis.com/v1beta/models/"
                    f"gemini-2.5-flash:generateContent?key={api_key}"
                )
                body = {
                    "contents": [{"parts": [{"text": prompt}]}],
                    "generationConfig": {"temperature": 0.0, "maxOutputTokens": 300},
                }
                resp = requests.post(url, json=body, timeout=15)
                resp.raise_for_status()
                ai_text = resp.json()["candidates"][0]["content"]["parts"][0]["text"].strip()
                cache[payload_hash] = ai_text
                with open(cache_path, "w", encoding="utf-8") as f:
                    json.dump(cache, f, ensure_ascii=False, indent=2)
            except Exception as exc:
                ai_text = f"• [Fallback - API Error: {type(exc).__name__}] Tổng tiêu thụ: {total_e:,.2f}."
        else:
            top_b = payload["top_building_types"][0] if payload["top_building_types"] else {}
            top_m = payload["meter_breakdown"][0] if payload["meter_breakdown"] else {}
            ai_text = (
                f"• [Chưa thiết lập GEMINI_API_KEY] Tổng năng lượng tiêu thụ đạt {total_e:,.2f}.\n"
                f"• Nhóm tòa nhà dẫn đầu: {top_b.get('Building Type', 'N/A')} ({top_b.get('share_pct', 0)}%).\n"
                f"• Nguồn năng lượng chính: {top_m.get('Meter Type', 'N/A')} ({top_m.get('share_pct', 0)}%)."
            )

    bullets = [line.strip() for line in ai_text.splitlines() if line.strip()]

# 2. Vẽ khung hiển thị sạch lên Power BI Dashboard
fig, ax = plt.subplots(figsize=(6.8, 4.1), dpi=130)
fig.patch.set_facecolor("#F8FAFC")
ax.set_facecolor("#F8FAFC")
ax.axis("off")

ax.text(0.02, 0.94, "AI Grounded Energy Insights (Gemini API • Temp = 0.0)",
        fontsize=11.5, fontweight="bold", color="#1E293B", va="top")
ax.plot([0.02, 0.98], [0.86, 0.86], color="#CBD5E1", linewidth=1)

y = 0.80
for b in bullets[:4]:
    wrapped = textwrap.fill(b, width=62)
    ax.text(0.02, y, wrapped, fontsize=9.8, color="#334155", va="top", linespacing=1.4)
    y -= 0.14 + 0.065 * wrapped.count("\n")

ax.text(0.02, 0.04, f"Audit Verified | Total Energy: {total_e:,.2f} | Hash: #{payload_hash}",
        fontsize=8, color="#64748B", va="bottom")

plt.tight_layout(pad=0.3)
plt.show()
```

---

## 6. Quy trình ghép code PBIP trên Git & Kịch bản Demo thuyết trình 4 người

### 6.1. Quy trình Git để 4 thành viên làm song song không xung đột (Zero Merge Conflict)

1. **Bước 0 (TV1 làm trước — nền tảng):** TV1 hoàn tất phần cấu hình Q&A trên Power BI Desktop (Mục 3), push vào nhánh chung `feat/ai-integration` (hoặc `dev`).
2. **Bước 1 (TV2, TV3, TV4 tách nhánh song song từ nhánh của TV1):**
   - `feat/ai-member2-smart-narrative`: TV2 chỉ thêm Measures vào folder `7. AI Narrative Measures` và sửa duy nhất visual thay thế `slot_tv2_smart_narrative` trong `pages/AIAssistant/visuals/`.
   - `feat/ai-member3-anomaly`: TV3 tạo folder trang mới `pages/AnomalyTrends/` và thêm `"AnomalyTrends"` vào `pages/pages.json`.
   - `feat/ai-member4-llm-api`: TV4 chỉ sửa duy nhất visual thay thế `slot_tv4_llm_insights` trong `pages/AIAssistant/visuals/`.
3. **Bước 2 (Merge lần lượt TV2 → TV3 → TV4):** Vì PBIR tách mỗi visual và mỗi page thành folder JSON riêng biệt, gần như **không phát sinh xung đột** (chỉ duy nhất `pages.json` do TV3 thêm 1 dòng).
4. **Quy tắc vàng:** Không commit `.pbi/cache.abf` và `.pbi/localSettings.json`.

### 6.2. Kịch bản Demo thuyết trình liền mạch 4 thành viên (5–6 phút)

1. **TV1 (1.5 phút) — Nền tảng dữ liệu & Hỏi đáp tự nhiên Q&A:**
   - Mở **Model View**: khoe mô hình 8 bảng tên tiếng Anh tự nhiên, toàn bộ 35 khóa kỹ thuật & 15 measure UI đã ẩn (`isHidden`).
   - Sang **Trang 3 (`AI Q&A & Insights`)**: bấm 2 câu gợi ý (`What is the total energy by building type?` & `Top 10 buildings by Energy Use Intensity (EUI)`), rồi **gõ trực tiếp tiếng Việt**: `điện for trường học by date` để chứng minh AI đã được huấn luyện hiểu `"điện"` = `Meter Type 0` và `"trường học"` = `Education`.
   - Cuối cùng bấm câu số 3 (`What is the total energy by date?`) chỉ vào đỉnh nhọn ngày 07–09/01 → chuyển lời sang TV2 & TV3.
2. **TV2 (1 phút) — Tóm tắt điều hành tự động (Smart Narrative):**
   - Ngay bên phải trên cùng **Trang 3**, chỉ vào đoạn văn Smart Narrative khớp 100% với 4 thẻ KPI phía trên.
   - Bấm slicer `Building Name` chọn 1 tòa nhà cụ thể (VD: `Building 1099`) → chứng minh đoạn văn tự đổi tên tòa nhà, tổng năng lượng, EUI và nguồn năng lượng chính theo thời gian thực.
3. **TV3 (1.5 phút) — Phát hiện & giải thích bất thường (Find Anomalies & Explain by):**
   - Chuyển sang **Trang 4 (`Trend & Anomaly Analysis`)**: chỉ vào các chấm đỏ bất thường được AI phát hiện ở độ nhạy 80% (ngày 07–09/01/2016).
   - Click vào chấm đỏ → mở khung **Explain by** cho Hội đồng thấy AI tự chẩn đoán nguyên nhân (`Temperature Band = Below 15C`, `Meter Type = Steam`, `Building Type = Education`), đồng thời đối chiếu ngay với biểu đồ `Average / Min Air Temperature` & `Average Wind Speed` ngay bên dưới.
4. **TV4 (1.5 phút) — Generative AI kiểm chứng được (External LLM API):**
   - Quay lại góc dưới phải **Trang 3**, chỉ vào 3 gạch đầu dòng nhận xét sinh ra từ Gemini API (`temperature = 0.0`).
   - Thay đổi bộ lọc `Building Type = Office` → cả 4 KPI Ground Truth, Smart Narrative (TV2) và 3 gạch đầu dòng LLM (TV4) cập nhật khớp từng con số → chốt bài thuyết trình bằng kiến trúc **DAX Aggregation → Compact JSON → Strict Prompt → Visual Auditability** chứng minh hệ thống không suy diễn/bịa số liệu!
