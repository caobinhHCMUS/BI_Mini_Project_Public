# KỊCH BẢN QUAY VIDEO DEMO POWER BI (MỤC 3.4)
## DỰ ÁN BUSINESS INTELLIGENCE – ASHRAE ENERGY ANALYTICS

- **Thời lượng mục tiêu:** 3 phút 30 giây – 4 phút 30 giây (Gọn gàng, súc tích, đi thẳng vào trọng tâm đánh giá).
- **Mục tiêu buổi quay:** Chứng minh việc hoàn thành toàn bộ yêu cầu **Mục 3.4: Business Intelligence – Power BI** bao gồm:
  1. **3.4.A Semantic Model:** Relationships Fact-Dim, 14 DAX Measures, Hierarchies đa chiều.
  2. **3.4.B Dashboard 1 – Overview (Descriptive Analytics):** KPIs, xu hướng, phân bố, lọc đa chiều, nhận diện biến động.
  3. **3.4.B Dashboard 2 – Diagnostic Analytics:** Drill-down, phân tích tương quan thời tiết, giải thích nguyên nhân và bằng chứng định lượng.

---

## 1. BẢNG ĐỐI CHIẾU THÀNH PHẦN DASHBOARD VS. YÊU CẦU ĐỀ BÀI (CHEAT SHEET KHI GIẢI THÍCH)

| Visual trên Dashboard | Chỉ số / Trường dữ liệu sử dụng | Yêu cầu nghiệp vụ thỏa mãn | Lý do thiết kế & Ý nghĩa phân tích |
|---|---|---|---|
| **Hàng Card KPIs (Trang 1)** | `[Total_Energy]`, `[Total_Buildings]`, `[EUI]`, `[MoM_Growth_%]` | *Trình bày các KPIs quan trọng (3.4.B)* | Cung cấp cái nhìn tức thì về quy mô tải tiêu thụ, số lượng cơ sở hoạt động, hiệu suất sử dụng trên diện tích sàn (EUI) và tốc độ tăng trưởng so với tháng trước. |
| **Line Chart: Xu hướng thời gian (Trang 1)** | `Date Hierarchy` (Year > Quarter > Month > Date) & `[Total_Energy]` | *Phân tích xu hướng dữ liệu & Hierarchies (3.4.A, 3.4.B)* | Giúp theo dõi chu kỳ phụ tải theo mùa/tháng. Nhờ **Date Hierarchy**, người dùng có thể bấm icon drill-down để soi chi tiết từng ngày trong tháng. |
| **Donut Chart: Cơ cấu nguồn năng lượng (Trang 1)** | `dim_meter[meter_name]` & `[Total_Energy]` | *Phân tích phân bố dữ liệu (3.4.B)* | Minh họa tỷ trọng đóng góp giữa Điện (Electricity), Nước lạnh (Chilled water), Hơi nước (Steam) và Nước nóng (Hot water). |
| **Clustered Bar Chart: Tiêu thụ theo nhóm công năng (Trang 1)** | `dim_building[primary_use]` & `[Total_Energy]` | *Phân bố dữ liệu theo đối tượng (3.4.B)* | Nhận diện nhóm đối tượng tiêu hao năng lượng lớn nhất (ví dụ: Education, Office, Entertainment). |
| **Bộ Slicers tương tác (Trang 1 & 2)** | Tháng (`month_number`), Loại năng lượng (`meter_name`), Dải nhiệt độ (`band_label`) | *Hỗ trợ lọc và phân tích theo nhiều chiều (3.4.B)* | Cho phép người dùng linh hoạt cắt lát dữ liệu theo không gian, thời gian và điều kiện môi trường. Mọi visual tự động cập nhật đồng bộ. |
| **Combo Chart: Năng lượng vs. Nhiệt độ (Trang 2)** | Cột: `[Total_Energy]`, Đường: `[Avg_Temperature]` theo Dải nhiệt độ / Tháng | *Phân tích yếu tố đóng góp vào biến động (3.4.B)* | **Chẩn đoán nguyên nhân:** Chứng minh bằng định lượng rằng khi nhiệt độ môi trường vượt ngưỡng 25°C - 35°C, phụ tải làm mát (Chilled Water/Điện) tăng vọt. |
| **Decomposition Tree / Matrix: Phân rã phụ tải (Trang 2)** | `Primary Use` → `Size Group` → `Building ID` với `[Total_Energy]`, `[EUI]` | *Chức năng drill-down & đi sâu phân tích từ tổng quan (3.4.B)* | Cho phép người phân tích "mổ xẻ" từ nhóm tòa nhà lớn xuống từng tòa nhà cá biệt chịu trách nhiệm cho đợt tăng tải. |
| **Bảng / Scatter Plot: Bất thường & Dữ liệu lỗi (Trang 2)** | `building_id`, `[EUI]`, `[%_of_Total_Energy]`, `[Zero_Reading_Count]` | *Nhận diện biến động, cung cấp bằng chứng định lượng (3.4.B)* | Phát hiện các tòa nhà có cường độ EUI dị biệt (lãng phí năng lượng) hoặc `Zero_Reading_Count` cao bất thường (nghi vấn lỗi cảm biến hoặc gián đoạn cấp điện). |

---

## 2. KỊCH BẢN QUAY CHI TIẾT (STORYBOARD & LỜI THOẠI)

### PHẦN 1: MÔ HÌNH DỮ LIỆU & SEMANTIC MODEL (0:00 – 0:50)
- **Thao tác màn hình:**
  1. Mở file `ASHRAE_Energy_Analytics.pbip` trên Power BI Desktop.
  2. Bấm vào tab **Model view** (biểu tượng sơ đồ quan hệ ở thanh bên trái).
  3. Phóng to sơ đồ trung tâm hiển thị 2 bảng Fact và 6 bảng Dimension.
  4. Mở rộng bảng `dim_date` và `dim_building` ở danh sách Fields bên phải để lộ 2 Hierarchies.
  5. Mở rộng thư mục measures của `fact_energy_hourly`.

- **Lời thoại mẫu (Voiceover):**
  > *"Kính chào thầy cô và các bạn. Hôm nay em xin phép trình bày phần 3.4: Xây dựng ứng dụng Business Intelligence trên nền tảng Power BI cho hệ thống phân tích năng lượng ASHRAE.*
  >
  > *Đầu tiên là phần **3.4.A - Semantic Model**. Dữ liệu được nạp trực tiếp từ tầng DDS trong SQL Server thông qua pipeline dbt.*
  > *Như thầy cô thấy trên Model View, mô hình được thiết kế theo dạng **Star / Fact Constellation Schema chuẩn mực**:*
  > *- Trung tâm là 2 bảng Fact: `fact_energy_hourly` ghi nhận lượng tiêu thụ theo giờ và `fact_weather_hourly` ghi nhận chỉ số thời tiết.*
  > *- 6 Dimension bao quanh được kết nối qua quan hệ chuẩn `1-Nhiều`, lọc một chiều (`oneDirection`) để tránh xung đột ambiguous path.*
  > *- Em đã xây dựng **2 Hierarchies đa chiều**: `Date Hierarchy` từ Năm, Quý, Tháng đến Ngày trên bảng Dim Date; và `Building Hierarchy` từ Công năng xuống từng Tòa nhà trên Dim Building.*
  > *- Toàn bộ **14 DAX Measures** được chuẩn hóa thành các thư mục: Base measures, Phân tích chuyên sâu hệ thống tòa nhà, Time Intelligence so sánh tháng trước MoM, Tỷ trọng Ratios và Phân tích Thời tiết."*

---

### PHẦN 2: DASHBOARD 1 – OVERVIEW (DESCRIPTIVE ANALYTICS) (0:50 – 2:20)
- **Thao tác màn hình:**
  1. Chuyển sang tab **Report view**, chọn trang **Overview**.
  2. Rê chuột chỉ vào hàng 4 thẻ KPI trên cùng.
  3. Rê chuột vào Line chart xu hướng, bấm icon **Drill down** (mũi tên hướng xuống) từ Quý sang Tháng.
  4. Bấm vào một lát cắt trên Donut Chart (chọn `Electricity`).
  5. Thử chọn một tháng trên Slicer thời gian (ví dụ: Tháng 7 hoặc Tháng 8 - mùa cao điểm).

- **Lời thoại mẫu (Voiceover):**
  > *"Tiếp theo là **Dashboard 1: Energy Overview** phục vụ phân tích mô tả (Descriptive Analytics).*
  >
  > *Mục tiêu của trang này là cung cấp bức tranh toàn cảnh:*
  > *- **Hàng trên cùng** là 4 KPI quan trọng: Tổng năng lượng tiêu thụ (`Total_Energy`), Số lượng tòa nhà hoạt động (`Total_Buildings`), Cường độ tiêu thụ trên diện tích sàn (`EUI`), và Tỷ lệ tăng trưởng so với tháng trước (`MoM_Growth_%`). Nhờ đó, người quản lý biết ngay hiện trạng vận hành.*
  > *- **Biểu đồ đường bên trái** thể hiện xu hướng tiêu thụ theo thời gian. Nhờ tích hợp Date Hierarchy, em có thể bấm Drill-down để đi từ cấp quý xuống từng tháng, dễ dàng nhận thấy nhu cầu tiêu thụ đạt đỉnh vào các tháng mùa hè.*
  > *- **Biểu đồ tròn bên phải** thể hiện cơ cấu nguồn năng lượng. Trong đó Điện và Nước lạnh chiếm tỷ trọng chi phối.*
  > *- **Biểu đồ cột phía dưới** phân loại lượng tiêu thụ theo nhóm công năng, cho thấy khối Giáo dục (Education) và Văn phòng (Office) là hai đối tượng tiêu thụ lớn nhất.*
  > *- Toàn bộ hệ thống slicer cho phép **lọc đa chiều** theo Tháng, Loại năng lượng và Dải nhiệt độ. Khi em chọn vào Electricity ở Tháng 7, toàn bộ dashboard phản hồi tức thì, giúp nhận diện rõ sự gia tăng phụ tải điện vào đợt nắng nóng."*

---

### PHẦN 3: DASHBOARD 2 – DETAILED & DIAGNOSTIC ANALYTICS (2:20 – 3:45)
- **Thao tác màn hình:**
  1. Bấm chuyển sang trang **Diagnostic & Deep Dive Analytics**.
  2. Chỉ vào Combo Chart giữa Nhiệt độ và Tiêu thụ năng lượng.
  3. Chuyển sang visual Decomposition Tree hoặc Matrix: bấm bung từ `Education` → `Large` → danh sách `Building ID`.
  4. Rê chuột vào bảng xếp hạng Anomaly / High EUI ở góc dưới bên phải.

- **Lời thoại mẫu (Voiceover):**
  > *"Để trả lời câu hỏi 'Tại sao năng lượng lại biến động và đâu là nguyên nhân cốt lõi?', em xây dựng **Dashboard 2: Diagnostic Analytics** phục vụ phân tích chẩn đoán.*
  >
  > *- **Thành phần thứ nhất** là biểu đồ kết hợp (Combo Chart) đối chiếu giữa Lượng tiêu thụ năng lượng và Nhiệt độ trung bình (`Avg_Temperature`). Biểu đồ này cung cấp **bằng chứng định lượng rõ ràng**: khi nhiệt độ môi trường tăng từ dải 15-25°C lên trên 30°C, lượng điện làm mát tăng gần 40%, chứng minh nhiệt độ thời tiết là yếu tố chi phối hàng đầu.*
  > *- **Thành phần thứ hai** là cây phân rã (Decomposition Tree): Em đi sâu (drill-down) phân tích nhóm Education: thấy phần lớn điện năng tập trung ở phân khúc tòa nhà quy mô Lớn (Large size), và xác định chính xác mã tòa nhà cụ thể đang gánh tải chính.*
  > *- **Thành phần thứ ba** là bảng chẩn đoán bất thường: Bằng cách theo dõi chỉ số `EUI` (năng lượng tiêu thụ trên mỗi đơn vị diện tích) và `Zero_Reading_Count`, hệ thống lập tức phát hiện các tòa nhà có mức tiêu hao năng lượng bất thường trên một mét vuông, cũng như các điểm đo bị 0 liên tục do nghi vấn lỗi cảm biến đường truyền.*
  >
  > *Như vậy, Dashboard 2 đã giải quyết triệt để yêu cầu chẩn đoán, cung cấp dữ liệu định lượng cụ thể từ vĩ mô đến từng điểm đo."*

---

### PHẦN 4: KẾT LUẬN & TỔNG KẾT (3:45 – 4:10)
- **Thao tác màn hình:**
  1. Quay lại trang Overview.
  2. Thu nhỏ màn hình hiển thị toàn bộ giao diện gọn gàng.

- **Lời thoại mẫu (Voiceover):**
  > *"Tóm lại, ứng dụng Power BI của dự án đã đáp ứng đầy đủ và vượt mức các yêu cầu của mục 3.4: từ Semantic Model chuẩn Star Schema, 14 measures DAX chuyên sâu, Hierarchies hỗ trợ drill-down, đến 2 trang dashboard trực quan phục vụ cả phân tích tổng quan lẫn chẩn đoán chuyên sâu.*
  >
  > *Em xin cảm ơn thầy cô đã lắng nghe phần trình bày!"*

---

## 3. MẸO QUAY VIDEO ĐẠT ĐIỂM TỐI ĐA

1. **Chuẩn bị trước khi bấm Record:**
   - Đảm bảo SQL Server đang chạy ngầm trong Docker (`docker compose ps`).
   - Mở file `.pbip` và bấm **Refresh** một lần trước để dữ liệu đã nạp sẵn vào RAM, khi demo click chuột chuyển trang và lọc slicer sẽ mượt mà tức thì (không có độ trễ).
2. **Kỹ thuật rê chuột (Cursor Discipline):**
   - Không rê chuột lung tung trên màn hình. Nói đến visual nào thì chỉ chuột vào visual đó hoặc click vào một điểm dữ liệu để kích hoạt cross-filtering.
3. **Phần mềm quay màn hình khuyến nghị:**
   - Dùng **OBS Studio** hoặc **Xbox Game Bar (phím Windows + G)**, quay ở độ phân giải 1080p (Full HD), micro rõ tiếng, không bị rè hoặc lẫn tạp âm.
