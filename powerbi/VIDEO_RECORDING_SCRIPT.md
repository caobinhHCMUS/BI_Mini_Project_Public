# KỊCH BẢN QUAY VIDEO DEMO POWER BI (MỤC 3.4)
## DÀNH CHO: BÀI TOÁN DỮ LIỆU, SEMANTIC MODEL & DASHBOARD 1 (ENERGY OVERVIEW)

- **Phạm vi video:** **Giới thiệu Dataset Kaggle** + **3.4.A Semantic Model** + **3.4.B Dashboard 1 – Overview (Descriptive Analytics)**.
  *(Dashboard 2 – Diagnostic & Deep Dive Analytics do bạn cùng nhóm phụ trách ở video riêng).*
- **Thời lượng tối ưu:** **3 phút 30 giây – 4 phút** (Rõ ràng, khúc chiết, chuẩn từng tiêu chí chấm điểm của đề bài).
- **Phần mềm quay đề xuất:** OBS Studio hoặc phím tắt `Windows + G` (Xbox Game Bar), mic to rõ, độ phân giải 1080p.

---

## 1. BẢNG ĐỐI CHIẾU THÀNH PHẦN DASHBOARD 1 VS. TIÊU CHÍ CHẤM ĐIỂM

| Thành phần trên Dashboard 1 | Visual Type & Measures sử dụng | Tiêu chí đề bài thỏa mãn | Ý nghĩa thực tế cần nói (Dữ liệu Tháng 1/2016) |
|---|---|---|---|
| **Hàng 4 thẻ KPI (Top)** | **Card Visuals**: `[Total_Energy]`, `[Total_Buildings]`, `[EUI]`, `[MoM_Growth_%]` | **Trình bày các KPIs quan trọng** | Hiển thị ngay 4 chỉ số sinh tồn: Tổng tiêu thụ (**1.97 tỷ kWh/kBTU**), Quy mô quản lý (**1,429 tòa nhà**), Cường độ sử dụng năng lượng (**14.7331 EUI**), và Tăng trưởng tháng (**0.00%** cho tháng cơ sở). |
| **Biểu đồ đường xu hướng (Giữa trái)** | **Line Chart**: Trục X dùng `Date Hierarchy`, Trục Y dùng `[Total_Energy]` | **Phân tích xu hướng dữ liệu & Hierarchies (Drill-down / Roll-up)** | Theo dõi biến động tải hàng ngày. Điểm nhấn: Đợt tăng vọt bất thường vào ngày **07/01 - 09/01** (đạt đỉnh gần **200M**, gấp 4 lần ngày thường do đợt không khí lạnh cực đoan). Hỗ trợ nút $\uparrow$ / $\downarrow$ để Roll-up/Drill-down. |
| **Biểu đồ tròn cơ cấu (Giữa phải)** | **Donut Chart**: Legend `meter_name`, Values `[Total_Energy]` | **Phân bố dữ liệu theo loại danh mục** | Thể hiện cơ cấu 4 loại công tơ. Điểm nổi bật: Mùa đông tháng 1 làm nhu cầu sưởi bằng hơi nước (**Steam**) chiếm áp đảo **86.04% (1.69 tỷ)**, tiếp theo là Điện, Nước nóng và Nước lạnh. |
| **Biểu đồ thanh theo công năng (Dưới trái)** | **Clustered Bar Chart**: Y-axis `Building Hierarchy`, X-axis `[Total_Energy]` | **Phân bố dữ liệu theo đối tượng & Hierarchy** | Khối Giáo dục (**Education** - 1.4 tỷ) và Văn phòng (**Office** - 0.25 tỷ) tiêu thụ áp đảo vì các khu học xá đại học vận hành hệ thống lò hơi trung tâm khổng lồ. Hỗ trợ drill-down sâu vào từng mã tòa nhà (`building_id`). |
| **Bộ Slicers tương tác (Dưới phải)** | **Slicers**: Loại công tơ (`meter_name`), Dải nhiệt độ (`band_label`), Tháng (`month_number`) | **Hỗ trợ lọc và phân tích theo nhiều chiều** | Cho phép người dùng linh hoạt cắt lát dữ liệu trên mặt canvas. Khi click `Steam`, toàn bộ biểu đồ cập nhật đồng bộ để soi riêng hệ thống sưởi. |
| **Kiểm chứng Batch Load & DAX Time Intelligence** | Chọn `month_number = 2` trên Slicer | **Minh chứng kiến trúc DWH & DAX nâng cao** | Khi chọn Tháng 2: Thẻ `Total_Energy` là Blank và `MoM_Growth_%` chuyển sang `-100.00%`. Chứng minh: Dữ liệu đang ở pha Full Load ban đầu (Tháng 1), sẵn sàng cho Incremental Pipeline nạp tiếp theo; đồng thời chứng minh hàm DAX Time Intelligence `DATEADD` hoạt động chuẩn xác 100%. |

---

## 2. KỊCH BẢN CHI TIẾT THEO TỪNG GIÂY (STORYBOARD & LỜI THOẠI MẪU)

### PHẦN 0: GIỚI THIỆU ĐỀ TÀI & NGUỒN GỐC DỮ LIỆU KAGGLE (0:00 – 0:45)
- **Thao tác màn hình:**
  1. Mở sẵn trình duyệt ở trang Kaggle: [ASHRAE - Great Energy Predictor III](https://www.kaggle.com/competitions/ashrae-energy-prediction/data).
  2. Lướt nhanh qua các file dữ liệu: `train.csv` (hơn 20 triệu dòng dữ liệu đo đạc giờ), `building_metadata.csv` (1.449 tòa nhà), `weather_train.csv` (nhiệt độ, thời tiết 16 sites).
  3. Chuyển sang màn hình **Power BI Desktop**.

- **Lời thoại mẫu (Voiceover):**
  > *"Kính chào thầy cô và các bạn. Nhóm chúng em lựa chọn đề tài xây dựng hệ thống Business Intelligence giám sát và tối ưu hóa năng lượng cho các cụm tòa nhà thông minh, dựa trên bộ dữ liệu quy mô thực tế từ cuộc thi quốc tế **ASHRAE – Great Energy Predictor III** trên nền tảng Kaggle.*
  >
  > *Bài toán đặt ra là: Các khu học xá đại học và tổ hợp thương mại tiêu tốn hàng triệu USD mỗi năm cho 4 loại năng lượng: Điện, Hơi nước, Nước lạnh và Nước nóng. Thách thức của nhà quản lý vận hành là dữ liệu đo đạc theo giờ quá khổng lồ (hơn 20 triệu bản ghi), chịu tác động mạnh bởi thời tiết và công năng từng tòa nhà. Nhóm em đã xây dựng hệ thống Data Warehouse từ Staging, NDS đến DDS, và hôm nay em xin đại diện nhóm trình bày **Phần 3.4.A: Semantic Model** và **Phần 3.4.B: Dashboard 1 - Energy Overview (Phân tích mô tả)**. Dashboard 2 về Phân tích chẩn đoán sẽ do bạn cùng nhóm em trình bày ở video tiếp theo."*

---

### PHẦN 1: 3.4.A - SEMANTIC MODEL & CẤU TRÚC STAR SCHEMA (0:45 – 1:45)
- **Thao tác màn hình:**
  1. Trong Power BI Desktop, bấm vào icon **Model view** ở thanh bên trái (biểu tượng 3 bảng kết nối).
  2. Phóng to sơ đồ trung tâm hiển thị 2 bảng Fact (`fact_energy_hourly`, `fact_weather_hourly`) và 6 bảng Dimension (`dim_date`, `dim_hour`, `dim_site`, `dim_meter`, `dim_temperature_band`, `dim_building`).
  3. Rê chuột vào các đường nối quan hệ để thấy: Toàn bộ là chuẩn `1 - Many` (`1:*`), chiều lọc đơn hướng (`oneDirection`), không có quan hệ vòng lặp hay mơ hồ.
  4. Mở rộng bảng `dim_date` ở ngăn Data bên phải: chỉ chuột vào **`Date Hierarchy`** (gồm 4 cấp: *Year > Quarter > Month > Date*).
  5. Mở rộng bảng `dim_building`: chỉ chuột vào **`Building Hierarchy`** (*Primary Use > Building ID*).
  6. Mở rộng `fact_energy_hourly`: rê chuột qua các Display Folder chứa các DAX Measures: `[Total_Energy]`, `[EUI]`, `[MoM_Growth_%]`, `[Peak_Hourly_Energy]`,...

- **Lời thoại mẫu (Voiceover):**
  > *"Đầu tiên, về **Semantic Model**: Mô hình được nạp trực tiếp từ tầng DDS trong kho dữ liệu `bi_warehouse` trên SQL Server.*
  >
  > *- Mô hình được tổ chức theo kiến trúc **Fact Constellation chuẩn mực**: Trung tâm là 2 bảng Fact lưu trữ giao dịch theo từng giờ (`fact_energy_hourly` và `fact_weather_hourly`), liên kết chặt chẽ với 6 chiều không gian Dimension bao quanh.*
  > *- Toàn bộ 9 quan hệ đều đạt chuẩn **1 - Nhiều, lọc một chiều**, đảm bảo tính toàn vẹn và tối ưu hóa hiệu năng tính toán.*
  > *- Để phục vụ phân tích đa cấp, em đã thiết lập **2 Hierarchies**: `Date Hierarchy` trên bảng ngày cho phép đào sâu thời gian theo Năm, Quý, Tháng, Ngày; và `Building Hierarchy` trên bảng tòa nhà từ Nhóm công năng đi sâu xuống từng mã tòa nhà cụ thể.*
  > *- Về mặt phân tích, em đã định nghĩa hệ thống **14 DAX Measures**, từ các chỉ số đo lường cơ bản như Tổng năng lượng, cho đến các phép tính nâng cao như Cường độ sử dụng năng lượng trên diện tích sàn EUI và Time Intelligence so sánh tăng trưởng tháng MoM."*

---

### PHẦN 2: 3.4.B - DASHBOARD 1 – OVERVIEW & PHÂN TÍCH MÔ TẢ (1:45 – 3:15)
- **Thao tác màn hình:**
  1. Bấm sang tab **Report view**, chọn trang **Overview** (toàn bộ 4 Card KPI, 3 biểu đồ và 3 bộ slicer hiện rõ ràng).
  2. **Trình bày 4 KPI Cards:** Rê chuột lần lượt qua 4 thẻ:
     - `1.97bn Total_Energy`
     - `1,429 Total_Buildings`
     - `14.7331 EUI`
     - `0.00% MoM_Growth_%`
  3. **Thao tác Drill-down / Roll-up trên Line Chart:**
     - Rê chuột lên trên biểu đồ đường `Total_Energy by full_date`.
     - Chỉ vào góc trên bên phải của visual: các nút **$\uparrow$ (Drill Up / Roll up)** và **$\downarrow$ (Drill Down)** xuất hiện.
     - Bấm nút $\uparrow$ (Drill Up): biểu đồ gom nhóm từ Ngày lên Tháng (hiển thị cột Tháng 1).
     - Bấm nút $\downarrow\downarrow$ (Go to next level): biểu đồ đào sâu xuống từng ngày (Jan 01 - Jan 31).
     - Rê chuột chỉ vào đỉnh phụ tải nhọn hoắt ngày **07/01 - 09/01**: phụ tải vọt lên gần **200M** (gấp 4 lần bình thường).
  4. **Giải thích Donut Chart & Bar Chart:**
     - Donut Chart: Chỉ vào mảng màu tím sẫm khổng lồ chiếm **86.04%** của năng lượng Hơi nước (`Steam`).
     - Bar Chart: Khối Giáo dục `Education` chiếm áp đảo 1.4 tỷ.
  5. **Thao tác Slicer & Khám phá dữ liệu:**
     - Click chọn ô `Steam` trên slicer `meter_name`: Toàn bộ các visual biến đổi đồng bộ.
     - Click chọn ô `month_number = 2`:
       Thẻ KPI hiển thị `(Blank)` và `MoM_Growth_%` thành `-100.00%`.
       Bỏ chọn ô số 2 để quay lại Tháng 1 đầy đủ.

- **Lời thoại mẫu (Voiceover):**
  > *"Tiếp theo là **Dashboard 1: Energy Overview** phục vụ phân tích mô tả trực quan:*
  >
  > *Thứ nhất, về **Các chỉ số KPIs cốt lõi**: Hàng thẻ trên cùng giúp nhà quản lý nắm bắt ngay 4 con số sống còn trong tháng 1 năm 2016: Toàn hệ thống tiêu thụ **1.97 tỷ đơn vị năng lượng** trên quy mô **1.429 tòa nhà**, đạt chỉ số EUI trung bình là **14.7331**.*
  >
  > *Thứ hai, về **Khả năng Drill-down và Roll-up phân cấp**: Biểu đồ đường xu hướng sử dụng Date Hierarchy. Khi em bấm nút **Drill Up (mũi tên lên)**, dữ liệu tự động tổng hợp (Roll-up) lên cấp Tháng. Khi bấm **Drill Down (mũi tên xuống)**, hệ thống cho phép đào sâu xuống từng ngày trong tháng. Nhờ đó, em phát hiện ngay một đợt phụ tải bất thường vào ngày **07 đến 09 tháng 1**, khi mức tiêu thụ vọt lên gần **200 triệu đơn vị**, gấp 4 lần mức nền thông thường.*
  >
  > *Thứ ba, về **Cơ cấu và phân bố năng lượng**: Biểu đồ tròn giải thích nguyên nhân đợt tăng vọt: Vào mùa đông tháng 1, năng lượng Hơi nước (**Steam**) dùng để sưởi ấm chiếm tới **86.04% (1.69 tỷ)** toàn bộ hệ thống. Đồng thời biểu đồ cột cho thấy khối Giáo dục (**Education**) và Văn phòng (**Office**) là 2 nhóm tiêu thụ lớn nhất.*
  >
  > *Thứ tư, về **Tương tác Slicers và Kiến trúc Batch Load**: Khi em bấm chọn nguồn `Steam` trên Slicer, toàn bộ biểu đồ lọc chéo tức thì. Đặc biệt, theo thiết kế kiến trúc Data Warehouse của nhóm, dữ liệu hiện tại nạp theo lô khởi tạo Full Load Tháng 1 để sẵn sàng cho các tiến trình Incremental Load định kỳ. Khi em chọn thử Tháng 2 trên Slicer, thẻ tiêu thụ là Blank và tỷ lệ tăng trưởng MoM tự động tính là **-100%**, minh chứng rằng công thức Time Intelligence DAX của em hoạt động hoàn toàn chính xác!"*

---

### PHẦN 3: KẾT LUẬN & CHUYỂN TIẾP CHO BẠN (3:15 – 3:30)
- **Thao tác màn hình:**
  1. Rê chuột nhìn tổng quan Dashboard 1 đang hoạt động trơn tru.
  2. Bấm chuột nhẹ sang tab **Diagnostic & Deep Dive Analytics** (thấy đã sẵn sàng khung sườn cho Dashboard 2).

- **Lời thoại mẫu (Voiceover):**
  > *"Như vậy, em đã hoàn thành việc mô hình hóa Semantic Model chuẩn mực và xây dựng Dashboard 1 Overview đáp ứng đầy đủ tất cả các yêu cầu về KPI, phân tích xu hướng, Roll-up/Drill-down và bộ lọc tương tác.*
  >
  > *Dữ liệu đã sẵn sàng để bạn cùng nhóm em tiếp nối trình bày Dashboard 2 về Phân tích chẩn đoán chuyên sâu theo nhiệt độ và thời tiết ở video tiếp theo.*
  >
  > *Em xin chân thành cảm ơn thầy cô đã lắng nghe!"*

---

## 3. CẨM NANG KỸ THUẬT: HIỂU RÕ VÀ TRẢ LỜI CÂU HỎI KHI VẤN ĐÁP

### Câu hỏi 1: Slicer và Filter khác nhau thế nào? Dùng khi nào?
- **Slicer (Bộ cắt lát trực quan trên Canvas):**
  - Là visual người dùng nhìn thấy và bấm trực tiếp ngay trên trang báo cáo.
  - Mục đích: Dành cho **người dùng cuối (End-user / Manager)** tự do thao tác, cắt lọc dữ liệu theo ý muốn khi theo dõi báo cáo.
- **Filter (Bộ lọc trong Filters Pane bên phải):**
  - Nằm trong thanh công cụ bên phải, có 3 cấp: *Filters on this visual*, *Filters on this page*, *Filters on all pages*.
  - Mục đích: Dành cho **người thiết kế báo cáo (Developer / Author)** để áp đặt các điều kiện nghiệp vụ cố định (ví dụ: chỉ lấy năm 2016, loại bỏ các giá trị null/rác, hoặc lọc Top 10 tòa nhà cao nhất).

### Câu hỏi 2: Nút Drill-down / Roll-up ở đâu và hoạt động ra sao?
- Khi đưa chuột vào một Visual có chứa Hierarchy (ví dụ biểu đồ đường `line_energy_trend` đã được cấu hình `Date Hierarchy` gồm Năm > Quý > Tháng > Ngày):
  - Phía trên đầu visual sẽ xuất hiện 4 biểu tượng điều khiển:
    1. **$\uparrow$ (Drill Up / Roll-up):** Gom nhóm dữ liệu lên cấp cha cao hơn (từ Ngày lên Tháng, từ Tháng lên Quý/Năm).
    2. **$\downarrow$ (Click to turn on Drill Down):** Bật chế độ bấm vào 1 điểm/cột cụ thể để đi sâu vào riêng nhánh đó.
    3. **$\downarrow\downarrow$ (Go to next level):** Đồng loạt chuyển toàn bộ visual xuống cấp con tiếp theo.
    4. **$\pitchfork$ (Expand all down one level):** Mở rộng phân cấp (ví dụ: hiển thị "Tháng 1 - Ngày 01", "Tháng 1 - Ngày 02").
- Đối với biểu đồ cột `bar_building_use`: Đã gắn `Building Hierarchy` gồm `Primary Use` > `Building ID`. Khi bấm $\downarrow\downarrow$, bạn sẽ thấy từng tòa nhà cụ thể trong từng nhóm công năng.

### Câu hỏi 3: Vì sao tháng 2 đến 12 bị trống (Blank)?
- Vì tập dữ liệu gốc Kaggle có tới hơn 20 triệu dòng. Trong kiến trúc môn học (Mục 3.1 & 3.2), nhóm đã chia nhỏ dữ liệu thành các lô hàng tháng trong thư mục `data/energy_batches/`.
- Để phục vụ chấm điểm pha khởi tạo hệ thống (Baseline), nhóm đã thực hiện pipeline `train_full_load` cho lô tháng đầu tiên (`energy_2016-01.csv` với 1,7 triệu dòng).
- Các tháng từ 2 đến 12 được thiết kế dành cho pipeline nạp gia tăng định kỳ (`train_incremental`).
- Khi chọn Tháng 2 trên Slicer, thẻ `Total_Energy` trống và `MoM_Growth_%` ra đúng **-100.00%** chính là bằng chứng xác thực tuyệt đối rằng logic DAX `DATEADD(dim_date[full_date], -1, MONTH)` hoạt động hoàn hảo: (0 - 1.97bn) / 1.97bn = -100%.
