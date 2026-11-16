# KỊCH BẢN QUAY VIDEO DEMO POWER BI (MỤC 3.4.B)
## DASHBOARD 2: FACILITY & OPERATIONAL PROFILING (HỒ SƠ TÒA NHÀ & CHUẨN ĐỐI SÁNH HIỆU SUẤT NĂNG LƯỢNG)

- **Phạm vi video:** **3.4.B Dashboard 2 – Facility & Operational Profiling (Diagnostic Analytics & Energy Benchmarking)**.
  *(Dashboard 1 – Overview do thành viên khác trình bày ở video trước).*
- **Thời lượng tối ưu:** **3 phút – 3 phút 30 giây** (Súc tích, mạch lạc, nhấn mạnh kỹ năng chẩn đoán nguyên nhân và phát hiện Outliers).
- **Phần mềm quay đề xuất:** OBS Studio hoặc `Windows + G` (Xbox Game Bar), mic rõ ràng, độ phân giải màn hình 1080p.

---

## 1. BẢNG ĐỐI CHIẾU CÁC VÙNG TRÊN DASHBOARD 2 VS. TIÊU CHÍ CHẤM ĐIỂM

| Vùng trên Dashboard 2 | Visuals & Measures sử dụng | Tiêu chí đề bài & Ý nghĩa nghiệp vụ chuyên sâu |
|---|---|---|
| **Cột Sidebar bên trái (Global Filters)** | 6 Slicers: `site_id`, `primary_use`, `year_built`, `square_feet`, `date_range`, `energy_type` + Button `Reset Filters` | **Hỗ trợ lọc và phân tích theo nhiều chiều đặc tính vật lý**: Cho phép khoanh vùng theo vị trí địa lý, chủng loại công trình, diện tích và độ tuổi. |
| **Hàng 1: Thẻ tóm tắt KPIs (Top)** | 4 Cards: `Total_Buildings`, `Total_Energy`, `Overall_EUI`, `Floor_Data_Valid_%` | **Trình bày KPIs và Chất lượng dữ liệu**: Cung cấp đường chuẩn đối sánh hệ thống (`Overall_EUI`) và tỷ lệ dữ liệu hợp lệ minh bạch (`Floor_Data_Valid_%`). |
| **Hàng 2 Trái: Biểu đồ phân tán (Scatter Plot)** | `scatter_energy_vs_size`: X = `Building_Area_SqFt`, Y = `Total_Energy`, Details = `building_id`, Legend = `primary_use`, Tooltip = `Outlier_Building_Flag`, `EUI` | **Phát hiện điểm bất thường (Outlier Detection)**: Nhận diện ngay các tòa nhà "cá biệt" có diện tích nhỏ nhưng ngốn năng lượng khổng lồ. |
| **Hàng 2 Phải: Bảng xếp hạng EUI cao nhất** | `bar_high_eui_ranking`: X-axis `EUI`, Y-axis `Building ID`, Tooltip `Building_EUI_Rank` | **Phân tích chẩn đoán đối tượng ưu tiên**: Định danh chính xác mã tòa nhà nào đang lãng phí năng lượng nghiêm trọng nhất để cử kỹ sư bảo trì. |
| **Hàng 3 Trái: Chuẩn đối sánh theo công năng** | `bar_eui_by_primary_use`: X-axis `primary_use`, Y-axis `EUI`, so sánh với `Overall_EUI` | **Chuẩn đối sánh năng lượng (Energy Benchmarking)**: So sánh cường độ sử dụng năng lượng giữa các khối công năng (Education, Office, Healthcare,...). |
| **Hàng 3 Giữa: Ma trận Heatmap 2 chiều** | `matrix_age_primary_use`: Rows = `age_group`, Columns = `primary_use`, Values = `Average_Consumption`, `EUI` | **Phân tích tương quan đa chiều**: Đánh giá sự kết hợp giữa độ tuổi công trình (Historic, Pre-war, Modern) và công năng sử dụng. |
| **Hàng 3 Phải: Phân nhóm Quy mô & Số tầng** | `bar_by_area_group`, `bar_by_floor_group`, Card `Missing Floor Note` | **Phân tích đặc tính hình học**: So sánh sự khác biệt giữa nhà thấp tầng vs cao tầng, kèm ghi chú chất lượng dữ liệu khuyết thiếu. |

---

## 2. KỊCH BẢN THOẠI NGUYÊN VĂN CHI TIẾT THEO TỪNG GIÂY (VERBATIM SCRIPT)

### PHẦN 1: MỞ ĐẦU & MỤC TIÊU CỦA DASHBOARD 2 (0:00 – 0:35)

**[THAO TÁC MÀN HÌNH]:**
> Mở Power BI Desktop, click vào tab trang thứ 2 ở dưới cùng: **`Facility & Operational Profiling`**.
> Để chuột ở giữa màn hình bao quát bố cục 1600x900 chuẩn Landscape.

**[LỜI THOẠI ĐỌC NGUYÊN VĂN]:**
> *"Kính chào thầy cô và các bạn. Tiếp nối phần trình bày của bạn cùng nhóm về Semantic Model và Dashboard 1 Tổng quan vĩ mô, em xin phép trình bày **Dashboard 2: Facility & Operational Profiling** phục vụ **Phân tích chẩn đoán chuyên sâu (Diagnostic Analytics)** và **Chuẩn đối sánh hiệu suất năng lượng (Energy Benchmarking)**.
>
> *Nếu như Dashboard 1 trả lời câu hỏi 'Toàn hệ thống tiêu thụ bao nhiêu?', thì Dashboard 2 được thiết kế để giải quyết bài toán cốt lõi của người quản lý cơ sở vật chất: **'Tòa nhà nào đang tiêu thụ bất thường, tại sao, và các yếu tố vật lý như diện tích, số tầng, năm xây dựng ảnh hưởng thế nào đến hiệu suất sử dụng năng lượng?'**."*

---

### PHẦN 2: SIDEBAR BỘ LỌC TOÀN CỤC & 4 THẺ CHỈ SỐ KPI (0:35 – 1:15)

**[THAO TÁC MÀN HÌNH]:**
> 1. Rê chuột dọc theo thanh **Sidebar bên trái** (`Filters`):
>    - Chỉ chuột qua 6 bộ Slicers: `Site`, `Primary Use`, `Year Built`, `Building Area`, `Analysis Period`, và `Energy Type`.
> 2. Rê chuột qua **Hàng 1 chứa 4 thẻ KPI**:
>    - Thẻ `Total_Buildings`
>    - Thẻ `Total_Energy`
>    - Thẻ `Overall_EUI` (nhấn mạnh đây là đường chuẩn)
>    - Thẻ `Floor_Data_Valid_%`.

**[LỜI THOẠI ĐỌC NGUYÊN VĂN]:**
> *"Bố cục Dashboard 2 được tối ưu hóa theo tỷ lệ chuẩn 16:9:
>
> *- **Ở thanh Sidebar bên trái**: Em thiết lập 6 bộ Slicers toàn cục theo đúng đặc tính vật lý của công trình, cho phép nhà quản lý khoanh vùng nhanh theo khu vực Site, mục đích sử dụng, năm xây dựng, diện tích sàn và nguồn năng lượng.
> *- **Hàng trên cùng là 4 thẻ chỉ số KPI tổng hợp**: Bên cạnh Tổng số tòa nhà và Tổng tiêu thụ, hai chỉ số quan trọng nhất là **Overall EUI** – đóng vai trò là cột mốc chuẩn đối sánh trung bình toàn hệ thống; và **Floor Data Valid** đạt mức tỷ lệ hợp lệ minh bạch, giúp người xem nắm rõ độ tin cậy của tập dữ liệu."*

---

### PHẦN 3: PHÁT HIỆN ĐIỂM BẤT THƯỜNG (OUTLIERS) BẰNG SCATTER PLOT & BẢNG XẾP HẠNG EUI (1:15 – 2:15)

**[THAO TÁC MÀN HÌNH]:**
> 1. Rê chuột vào trung tâm biểu đồ **Scatter Plot** (`Building Area vs Total Energy`):
>    - Chỉ chuột vào trục X: Diện tích sàn (`Building Area SqFt`).
>    - Chỉ chuột vào trục Y: Tổng năng lượng tiêu thụ (`Total Energy`).
>    - Rê chuột vào một **chấm tròn nằm vọt lên cao phía góc trái** (điểm Outlier: diện tích nhỏ nhưng tiêu thụ cực cao) $\rightarrow$ Tooltip hiện lên đầy đủ thông tin: `Site ID`, `Year Built`, `Floor Count`, `EUI`, `Outlier_Building_Flag = Yes`.
> 2. Rê chuột sang biểu đồ thanh ngang bên cạnh: **`High EUI Ranking`**:
>    - Chỉ vào thanh xếp hạng đầu tiên có chỉ số EUI cao nhất.
>    - Click chọn thanh tòa nhà số 1 đó $\rightarrow$ Thấy toàn bộ Scatter plot và các thẻ KPI đồng bộ lọc chéo theo tòa nhà này. Click lại lần nữa để bỏ chọn.

**[LỜI THOẠI ĐỌC NGUYÊN VĂN]:**
> *"Trọng tâm chẩn đoán của trang nằm ở hàng thứ hai:
>
> *- **Đầu tiên là Biểu đồ phân tán (Scatter Plot)** kết hợp giữa Diện tích sàn trên trục X và Tổng năng lượng tiêu thụ trên trục Y. Mỗi chấm tròn đại diện cho một tòa nhà cụ thể, được phân nhóm màu theo công năng. 
> *Thông thường, tòa nhà diện tích càng lớn thì tiêu thụ càng nhiều. Tuy nhiên, biểu đồ này giúp em phát hiện ngay các **tòa nhà cá biệt (Outliers)** nằm lệch hẳn lên phía trên góc trái: Đây là những tòa nhà có diện tích rất khiêm tốn nhưng lại ngốn lượng năng lượng khổng lồ! Khi rê chuột vào điểm này, Tooltip hiển thị chi tiết mã tòa nhà, năm xây dựng, chỉ số EUI và cờ cảnh báo Outlier.*
>
> *- **Ngay bên cạnh là Bảng xếp hạng High EUI Ranking**: Biểu đồ thanh ngang này tự động xếp hạng Top các tòa nhà lãng phí năng lượng nhất hệ thống theo cường độ EUI, giúp nhà quản lý định danh chính xác mã tòa nhà cần đưa vào diện kiểm toán năng lượng khẩn cấp."*

---

### PHẦN 4: CHUẨN ĐỐI SÁNH NĂNG LƯỢNG & TƯƠNG QUAN ĐA CHIỀU (2:15 – 3:00)

**[THAO TÁC MÀN HÌNH]:**
> 1. Rê chuột xuống hàng thứ 3:
>    - Chỉ vào biểu đồ thanh **`EUI by Primary Use`** (so sánh độ dài các thanh công năng với đường Overall EUI).
> 2. Rê chuột sang biểu đồ ma trận Heatmap: **`Age Group x Primary Use Matrix`**:
>    - Chỉ vào các ô giao thoa có màu đậm (mức EUI hoặc tiêu thụ cao).
> 3. Rê chuột sang 2 biểu đồ thanh nhỏ: **`Average Consumption by Area Group`** và **`Floor Group`**, chỉ vào ghi chú `Missing Floor Note`.
> 4. Thao tác tương tác nhanh:
>    - Click chọn `Education` trên slicer `primary_use` ở Sidebar $\rightarrow$ Toàn bộ Scatter Plot, Bảng xếp hạng và Ma trận cập nhật riêng khối giáo dục.
>    - Click nút **`Reset Filters`** ở cuối Sidebar để đưa Dashboard về trạng thái ban đầu.

**[LỜI THOẠI ĐỌC NGUYÊN VĂN]:**
> *"Ở hàng dưới cùng là khu vực **Chuẩn đối sánh năng lượng (Energy Benchmarking)**:
>
> *- Biểu đồ **EUI by Primary Use** so sánh hiệu suất giữa các khối công năng đối chiếu với đường chuẩn Overall EUI, làm rõ khối Giáo dục và Dịch vụ ăn uống có suất tiêu hao trên một mét vuông sàn cao vượt trội so với khối Văn phòng.
> *- Bảng **Ma trận Heatmap 2 chiều** phân tích mối tương quan giữa Độ tuổi tòa nhà (`age_group`) và Công năng sử dụng. Số liệu chỉ ra các công trình xây dựng từ giai đoạn trước năm 1980 có mức EUI cao hơn rõ rệt do công nghệ cách nhiệt cũ kỹ.
> *- Hai biểu đồ phụ bên cạnh so sánh mức tiêu thụ theo Nhóm diện tích và Nhóm số tầng, đi kèm ghi chú chất lượng dữ liệu để minh bạch hóa tỷ lệ bản ghi khuyết thiếu số tầng.
> *- Khi em lọc thử nhóm `Education` trên Sidebar, toàn bộ hệ thống biểu đồ lập tức cô lập hồ sơ của riêng khối trường học; và em có thể bấm nút **Reset Filters** để khôi phục trạng thái ban đầu chỉ bằng một cú nhấp chuột."*

---

### PHẦN 5: TỔNG KẾT & KẾT THÚC (3:00 – 3:15)

**[THAO TÁC MÀN HÌNH]:**
> Để chuột nhìn toàn cảnh Dashboard 2 hoạt động mượt mà và kết thúc video.

**[LỜI THOẠI ĐỌC NGUYÊN VĂN]:**
> *"Như vậy, Dashboard 2 đã hoàn thành trọn vẹn nhiệm vụ phân tích chẩn đoán, chuyển hóa dữ liệu đo đạc kỹ thuật thành các thông tin hành động cụ thể cho ban quản lý tòa nhà.
>
> *Sự kết hợp giữa Dashboard 1 Tổng quan vĩ mô và Dashboard 2 Chẩn đoán đối sánh hồ sơ công trình đã giúp nhóm chúng em giải quyết trọn vẹn yêu cầu Mục 3.4 của môn học.*
>
> *Em xin chân thành cảm ơn thầy cô đã lắng nghe!"*
