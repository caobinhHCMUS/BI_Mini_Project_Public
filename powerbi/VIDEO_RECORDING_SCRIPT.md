# KỊCH BẢN QUAY VIDEO DEMO POWER BI (MỤC 3.4)
## PHẦN CỦA BẠN: SEMANTIC MODEL & DASHBOARD 1 (ENERGY OVERVIEW)

- **Phạm vi video:** **3.4.A Semantic Model** + **3.4.B Dashboard 1 – Overview (Descriptive Analytics)**.
  *(Dashboard 2 – Diagnostic Analytics do thành viên khác trong nhóm phụ trách ở video riêng).*
- **Thời lượng tối ưu:** **2 phút 30 giây – 3 phút** (Ngắn gọn, súc tích, đi thẳng vào các tiêu chí chấm điểm).
- **Phần mềm quay đề xuất:** OBS Studio hoặc phím tắt `Windows + G` (Xbox Game Bar), mic rõ ràng, độ phân giải 1080p.

---

## 1. BẢNG ĐỐI CHIẾU THÀNH PHẦN DASHBOARD 1 VS. TIÊU CHÍ CHẤM ĐIỂM (CHEAT SHEET)

Trước khi quay, bạn nắm rõ bảng này để khi nói đến visual nào là nêu bật ngay tiêu chí đề bài:

| Thành phần trên Dashboard 1 | Visual Type & Measures sử dụng | Tiêu chí đề bài thỏa mãn | Ý nghĩa nghiệp vụ cần nói |
|---|---|---|---|
| **Hàng 4 thẻ KPI (Top)** | **Card Visuals**: `[Total_Energy]`, `[Total_Buildings]`, `[EUI]`, `[MoM_Growth_%]` | **Trình bày các KPIs quan trọng** | Cung cấp cái nhìn tức thì về quy mô tiêu thụ, số tòa nhà đang giám sát, hiệu suất năng lượng trên diện tích (`EUI`) và tốc độ tăng trưởng so với tháng trước (`MoM`). |
| **Biểu đồ đường xu hướng (Giữa trái)** | **Line Chart**: Trục X dùng `Date Hierarchy`, Trục Y dùng `[Total_Energy]` | **Phân tích xu hướng dữ liệu & Hierarchies** | Giúp theo dõi chu kỳ phụ tải; người dùng có thể bấm icon **Drill-down** từ Năm → Quý → Tháng → Ngày để soi chi tiết ngày cao điểm mùa hè. |
| **Biểu đồ tròn cơ cấu (Giữa phải)** | **Donut / Bar Chart**: Legend `meter_name`, Values `[Total_Energy]` | **Phân bố dữ liệu theo loại danh mục** | Minh họa tỷ trọng giữa 4 nguồn: Điện (`Electricity`), Nước lạnh (`Chilled water`), Hơi nước (`Steam`) và Nước nóng (`Hot water`). |
| **Biểu đồ cột theo công năng (Dưới trái)** | **Clustered Bar Chart**: Y-axis `primary_use`, X-axis `[Total_Energy]` | **Phân bố dữ liệu theo đối tượng** | Nhận diện nhóm đối tượng tiêu thụ lớn nhất (khối Giáo dục `Education` và Văn phòng `Office`). |
| **Bộ Slicers tương tác (Phải / Trên)** | **Slicers**: Tháng (`month_number`), Loại năng lượng (`meter_name`), Dải nhiệt độ (`band_label`) | **Hỗ trợ lọc và phân tích theo nhiều chiều** | Cho phép người dùng linh hoạt cắt lát dữ liệu theo thời gian, chủng loại và điều kiện môi trường. Mọi biểu đồ tự động phản hồi đồng bộ. |
| **Nhận diện biến động (Toàn trang)** | Thể hiện qua đỉnh nhọn trên Line chart và giá trị `MoM_Growth_%` | **Giúp nhận diện biến động/vấn đề đáng chú ý** | Chỉ ra đợt tăng vọt phụ tải vào mùa hè (Tháng 6 - Tháng 8) và mức tăng trưởng âm vào các tháng cuối năm, cảnh báo quản lý vận hành. |

---

## 2. KỊCH BẢN CHI TIẾT THEO TỪNG GIÂY (STORYBOARD & LỜI THOẠI MẪU)

### PHẦN 1: MỞ ĐẦU & SEMANTIC MODEL (0:00 – 1:10)
- **Thao tác màn hình:**
  1. Mở file `ASHRAE_Energy_Analytics.pbip` trên **Power BI Desktop**.
  2. Bấm vào tab **Model view** (biểu tượng sơ đồ quan hệ ở thanh công cụ bên trái).
  3. Phóng to sơ đồ trung tâm hiển thị 2 bảng Fact (`fact_energy_hourly`, `fact_weather_hourly`) và 6 bảng Dimension (`dim_date`, `dim_hour`, `dim_site`, `dim_meter`, `dim_temperature_band`, `dim_building`).
  4. Mở rộng bảng `dim_date` ở danh sách Fields bên phải: rê chuột chỉ vào `Date Hierarchy`.
  5. Mở rộng bảng `dim_building`: rê chuột chỉ vào `Building Hierarchy`.
  6. Mở rộng bảng `fact_energy_hourly`: rê chuột qua các Display Folder chứa các DAX Measures.

- **Lời thoại mẫu (Voiceover):**
  > *"Kính chào thầy cô và các bạn. Hôm nay em xin phép trình bày phần việc của em trong **Mục 3.4: Xây dựng ứng dụng Business Intelligence trên nền tảng Power BI** cho hệ thống dữ liệu năng lượng ASHRAE.*
  > *Phạm vi trình bày của em bao gồm **Semantic Model** và **Dashboard 1: Overview - Phân tích mô tả**. Dashboard 2 về Phân tích chẩn đoán sẽ do bạn cùng nhóm em trình bày ở video tiếp theo.*
  >
  > *Đầu tiên, về **3.4.A - Semantic Model**: Toàn bộ dữ liệu được nạp trực tiếp từ tầng DDS trong SQL Server `bi_warehouse`.*
  > *- Mô hình được tổ chức theo cấu trúc **Fact Constellation / Star Schema chuẩn mực**: Trung tâm là 2 Fact `fact_energy_hourly` và `fact_weather_hourly`, kết nối đến 6 Dimension xung quanh.*
  > *- Toàn bộ 9 quan hệ là chuẩn `1 - Nhiều`, chế độ lọc một chiều (`oneDirection`) giúp loại bỏ hoàn toàn các đường dẫn mơ hồ (ambiguous paths).*
  > *- Em đã xây dựng **2 Hierarchies đa chiều**: `Date Hierarchy` trên bảng Dim Date cho phép phân cấp Năm > Quý > Tháng > Ngày; và `Building Hierarchy` trên Dim Building từ Nhóm công năng xuống từng Tòa nhà.*
  > *- Hệ thống gồm **14 DAX Measures** được chuẩn hóa thành các thư mục rõ ràng: Base Measures, Phân tích chuyên sâu hệ thống tòa nhà, Time Intelligence so sánh tháng trước MoM, Tỷ trọng và Thời tiết."*

---

### PHẦN 2: DASHBOARD 1 – OVERVIEW (DESCRIPTIVE ANALYTICS) (1:10 – 2:35)
- **Thao tác màn hình:**
  1. Bấm sang tab **Report view**, chọn trang **Overview**.
  2. Rê chuột qua 4 Card KPI trên cùng (`Total Energy`, `Total Buildings`, `EUI`, `MoM Growth %`).
  3. Rê chuột vào Line Chart xu hướng: bấm icon **Drill-down** (mũi tên hướng xuống) trên thanh công cụ của biểu đồ từ Quý sang Tháng.
  4. Rê chuột sang Donut Chart cơ cấu năng lượng.
  5. Rê chuột xuống Bar Chart nhóm công năng tòa nhà.
  6. Demo tương tác: Bấm chọn lát cắt `Electricity` trên Donut Chart → Click chọn Tháng 7 trên Slicer thời gian. Toàn bộ visual đổi số liệu tức thì.

- **Lời thoại mẫu (Voiceover):**
  > *"Tiếp theo là **Dashboard 1: Energy Overview** phục vụ phân tích mô tả (Descriptive Analytics).*
  >
  > *Dashboard này đáp ứng trọn vẹn 4 yêu cầu của đề bài:*
  > *- **Thứ nhất, trình bày các KPIs cốt lõi:** Hàng thẻ trên cùng hiển thị Tổng năng lượng tiêu thụ (`Total_Energy`), Số lượng tòa nhà hoạt động (`Total_Buildings`), Cường độ tiêu thụ trên diện tích sàn (`EUI`), và Tỷ lệ tăng trưởng so với tháng trước (`MoM_Growth_%`). Nhờ đó người quản lý nắm bắt ngay hiện trạng vận hành tổng thể.*
  > *- **Thứ hai, phân tích xu hướng và phân bố dữ liệu:** Biểu đồ đường bên trái thể hiện xu hướng tiêu thụ. Nhờ Date Hierarchy, em có thể bấm **Drill-down** để đi sâu từ Quý xuống Tháng, thấy rất rõ nhu cầu tiêu thụ tăng vọt vào các tháng mùa hè. Bên cạnh đó, biểu đồ tròn thể hiện phân bố nguồn năng lượng, trong đó Điện và Nước lạnh chiếm tỷ trọng chi phối; còn biểu đồ cột cho thấy khối Giáo dục (Education) và Văn phòng (Office) là hai nhóm tiêu thụ lớn nhất.*
  > *- **Thứ ba, hỗ trợ lọc đa chiều:** Hệ thống Slicer cho phép lọc linh hoạt theo Tháng, Loại năng lượng và Dải nhiệt độ. Khi em chọn nguồn Electricity ở Tháng 7, toàn bộ hệ thống biểu đồ tự động lọc chéo tức thì.*
  > *- **Thứ tư, nhận diện biến động đáng chú ý:** Dashboard làm nổi bật đợt phụ tải tăng vọt vào mùa hè (tháng 6 đến tháng 8) với mức tăng trưởng MoM dương liên tục, cảnh báo nhà quản lý cần có kế hoạch điều tiết phụ tải giờ cao điểm."*

---

### PHẦN 3: KẾT LUẬN & CHUYỂN TIẾP (2:35 – 2:50)
- **Thao tác màn hình:**
  1. Rê chuột về tổng thể trang Dashboard 1.
  2. Bấm nhẹ sang tab tab trang `Diagnostic` (thấy trang đã được định hình sẵn cấu trúc) và kết thúc.

- **Lời thoại mẫu (Voiceover):**
  > *"Như vậy, phần Semantic Model và Dashboard 1 của em đã hoàn thành đầy đủ các yêu cầu về mô hình hóa, hierarchies, DAX measures và phân tích mô tả tổng quan, đồng thời chuẩn bị sẵn sàng dữ liệu cho Dashboard 2 về Phân tích chẩn đoán do bạn cùng nhóm em trình bày tiếp theo.*
  >
  > *Em xin cảm ơn thầy cô đã theo dõi!"*

---

## 3. CHECKLIST 3 BƯỚC THỰC HIỆN TRƯỚC KHI BẤM NÚT QUAY

1. **Khởi động SQL Server và nạp dữ liệu DDS:**
   - Mở PowerShell tại `D:\Science\Study\Technology\BI\BI_mini_project\BI_Mini_Project`:
     ```powershell
     docker compose up --build -d
     ```
   - Chạy các pipeline nạp dữ liệu trên Mage (`building_full_load`, `train_full_load`, `weather_full_load` và `dds_full_refresh`).
2. **Mở Power BI Desktop:**
   - Mở file `powerbi/ASHRAE_Energy_Analytics.pbip`.
   - Nhấn **Refresh** để dữ liệu nạp vào bộ nhớ RAM.
   - Bố trí các visual trên trang `Overview` đúng theo bảng ở Mục 1 (chỉ mất 2-3 phút kéo thả các trường và DAX measures có sẵn).
3. **Thử bấm nút Drill-down và Slicer 1 lần:**
   - Bấm thử Drill-down trên Line Chart và chọn Slicer để đảm bảo thao tác mượt mà, không bị vấp khi quay.
4. **Bấm Record và tự tin thuyết trình theo kịch bản trên!**
