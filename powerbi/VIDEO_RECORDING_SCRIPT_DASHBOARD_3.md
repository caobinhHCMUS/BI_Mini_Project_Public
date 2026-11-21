# KỊCH BẢN QUAY VIDEO DEMO POWER BI (MỤC 3.4.C)
## DASHBOARD 3: THE "WHY" - WEATHER & ROOT CAUSE ANALYSIS (PHÂN TÍCH TÁC ĐỘNG THỜI TIẾT & NGUYÊN NHÂN GỐC RỄ)

- **Phạm vi video:** **3.4.C Dashboard 3 – The "Why" - Weather & Root Cause Analysis**.
  *(Dashboard 1 – Overview do Member 1 và Dashboard 2 – Diagnostic do Member 2 trình bày ở các video trước).*
- **Thời lượng tối ưu:** **3 phút – 3 phút 30 giây** (Khúc chiết, mạch lạc, nhấn mạnh kỹ năng tìm nguyên nhân gốc rễ và phân tích tương quan ngoại cảnh).
- **Phần mềm quay đề xuất:** OBS Studio hoặc phím tắt `Windows + G` (Xbox Game Bar), mic to rõ, độ phân giải màn hình 1080p (1600x900 canvas chuẩn).

---

## 1. BẢNG ĐỐI CHIẾU CÁC VÙNG TRÊN DASHBOARD 3 VS. TIÊU CHÍ ĐỀ BÀI

| Vùng trên Dashboard 3 | Visuals & Measures sử dụng | Tiêu chí đề bài & Kịch bản nghiệp vụ chuyên sâu |
|---|---|---|
| **Cột Sidebar bên trái (Synced Slicers)** | 5 Slicers: `Building Type`, `Building Age Era` (Pre-1980 vs Modern), `Year Built`, `Meter Type`, `Temperature Band` + Button `Reset Filters` | **Bộ lọc đồng bộ (Synced Slicers)**: Kế thừa và đồng bộ hóa toàn bộ trạng thái lọc từ Trang 2 (Loại tòa nhà, Năm xây dựng) sang Trang 3 mà người dùng không cần chọn lại. |
| **Hàng 1: Thẻ tóm tắt KPIs (Top)** | 4 Cards: `Average Hourly Energy`, `Average Air Temperature`, `Correlation Energy vs Wind Speed`, `Correlation Energy vs Cloud Coverage` | **Trình bày KPIs và Hệ số tương quan vĩ mô**: Cung cấp mức tải giờ trung bình, nhiệt độ nền và 2 hệ số tương quan Pearson ($r$) với Tốc độ gió và Độ che phủ mây. |
| **Hàng 2 Trái: Biểu đồ Heatmap (Bản đồ nhiệt)** | `heatmap_temp_vs_hour`: Trục X = `Hour of Day` (0-23h), Trục Y = `Temperature Band` (Below 15C, 15-25C, 25-35C, 35C+), Values = `Average Hourly Energy` | **Bản đồ nhiệt (Heatmap Matrix)**: Kết hợp hai chiều Giờ x Dải nhiệt độ. Khi lọc `Building Type = Education`, lập tức định vị điểm nóng cực đại vào khung **10h-14h** khi nhiệt độ vượt quá **30°C**. |
| **Hàng 2 Phải: Ma trận Tương quan Thời tiết** | `bar_weather_correlation`: Clustered Bar so sánh 3 hệ số tương quan: `Corr vs Outdoor Temp`, `Corr vs Wind Speed`, `Corr vs Cloud Coverage` | **Biểu đồ tương quan (Correlation Analysis)**: Đo lường mức độ nhạy cảm của mức tiêu thụ năng lượng đối với từng yếu tố khí tượng, tự động thích ứng theo bộ lọc tòa nhà. |
| **Hàng 3 Trái: So sánh Độ nhạy gió theo Độ tuổi** | `bar_sensitivity_by_age`: X-axis = `Building Age Era` (Pre-1980 vs Modern), Y-axis = `Correlation Energy vs Wind Speed` | **Kịch bản kiểm chứng Tòa nhà cũ (trước 1980)**: Chứng minh công trình cũ nhạy cảm với tốc độ gió hơn công trình mới do tổn thất nhiệt qua khe hở cửa sổ vào mùa lạnh. |
| **Hàng 3 Phải: Tác động Nhiệt độ lên từng loại Năng lượng** | `scatter_weather_impact`: X-axis = `Air Temperature (°C)`, Y-axis = `Average Hourly Energy`, Legend = `Meter Type` | **Phân tích động lực tiêu thụ theo loại công tơ**: Chỉ ra điện năng vọt lên ở nhiệt độ cao (điều hòa làm mát), trong khi hơi nước/nước nóng vọt lên ở nhiệt độ âm (sưởi ấm). |

---

## 2. KỊCH BẢN THOẠI NGUYÊN VĂN CHI TIẾT THEO TỪNG GIÂY (VERBATIM SCRIPT)

### PHẦN 1: MỞ ĐẦU & NHIỆM VỤ CỦA DASHBOARD 3 (0:00 – 0:35)

**[THAO TÁC MÀN HÌNH]:**
> Mở Power BI Desktop, click vào tab trang thứ 3: **`Weather & Root Cause Analysis`**.
> Để chuột bao quát bố cục màn hình 1600x900 chuẩn Landscape.

**[LỜI THOẠI ĐỌC NGUYÊN VĂN]:**
> *"Kính chào thầy cô và các bạn. Tiếp nối Dashboard 1 về Tổng quan vĩ mô và Dashboard 2 về Chẩn đoán hồ sơ công trình, em xin đại diện nhóm trình bày **Trang 3: The 'Why' - Weather & Root Cause Analysis (Phân tích Tác động Thời tiết & Nguyên nhân gốc rễ)**.
>
> *Nếu như hai trang trước trả lời cho câu hỏi 'Tiêu thụ bao nhiêu?' và 'Tòa nhà nào tiêu thụ nhiều?', thì Trang 3 được thiết kế để giải quyết câu hỏi mang tính quyết định nhất trong quản trị năng lượng: **'Yếu tố ngoại cảnh nào làm thay đổi hành vi tiêu thụ của các tòa nhà, và sự kết hợp giữa đặc tính công trình với điều kiện khí hậu tạo ra những biến động bất thường như thế nào?'**."*

---

### PHẦN 2: BỘ LỌC ĐỒNG BỘ (SYNCED SLICERS) & 4 KPI NGOẠI CẢNH (0:35 – 1:15)

**[THAO TÁC MÀN HÌNH]:**
> 1. Rê chuột dọc theo thanh **Sidebar bên trái**:
>    - Chỉ vào các slicer: `Building Type`, `Building Age Era`, `Year Built`, `Meter Type`, `Temperature Band`.
>    - Bật mí tính năng: Các slicer này đã được cấu hình **Synced Slicers** đồng bộ 100% với Trang 2.
> 2. Rê chuột qua **4 thẻ KPI ở hàng đầu tiên**:
>    - `Average Hourly Energy` (Mức tiêu thụ trung bình mỗi giờ)
>    - `Average Air Temperature` (Nhiệt độ ngoài trời trung bình)
>    - `Correlation with Wind Speed` (Hệ số tương quan Pearson với Tốc độ gió)
>    - `Correlation with Cloud Coverage` (Hệ số tương quan với Độ che phủ mây)

**[LỜI THOẠI ĐỌC NGUYÊN VĂN]:**
> *"Đầu tiên, về khả năng điều hướng liền mạch, toàn bộ các bộ lọc cốt lõi ở thanh Sidebar bên trái gồm Loại tòa nhà và Năm xây dựng đều được **đồng bộ hóa (Synced Slicers)** trực tiếp từ Trang 2 sang Trang 3. Khi người quản lý đang soi một cụm tòa nhà ở Trang 2 và chuyển sang Trang 3, toàn bộ ngữ cảnh phân tích được giữ nguyên mà không cần thao tác lại.
>
> *Ở hàng trên cùng là 4 thẻ chỉ số tổng hợp: Bên cạnh mức tiêu thụ trung bình và nhiệt độ nền, mô hình sử dụng công thức DAX nâng cao để tính toán tức thời **hai hệ số tương quan Pearson ($r$)** giữa mức tải với Tốc độ gió và Độ che phủ mây. Đây là các tham số định lượng trực tiếp mức độ nhạy cảm của hệ thống trước thời tiết."*

---

### PHẦN 3: BẢN ĐỒ NHIỆT (HEATMAP) & KỊCH BẢN TÒA NHÀ GIÁO DỤC (1:15 – 2:05)

**[THAO TÁC MÀN HÌNH]:**
> 1. Rê chuột vào **Biểu đồ Heatmap (Bản đồ nhiệt)** ở khu vực trung tâm bên trái:
>    - Trục hoành (Columns): Các khung giờ trong ngày từ **0h đến 23h**.
>    - Trục tung (Rows): Các dải nhiệt độ từ **Dưới 15°C**, **15-25°C**, **25-35°C** đến **Trên 35°C**.
>    - Màu sắc hiển thị mức tiêu thụ bằng thang màu gradient (Xanh nhạt $\to$ Vàng $\to$ Đỏ đậm).
> 2. **Thực hiện Kịch bản 1:**
>    - Trên Slicer `Building Type`, click chọn **`Education`** (Khối Giáo dục).
>    - Quan sát Heatmap lập tức cập nhật lại: Các ô ở dải nhiệt độ cao **25°C - 35°C** và khung giờ **10h - 14h** chuyển sang màu cam và đỏ rực rỡ!
>    - Rê chuột vào ô `11h` - `25C to below 35C` để hiển thị tooltip mức tiêu thụ đỉnh vọt lên cao.

**[LỜI THOẠI ĐỌC NGUYÊN VĂN]:**
> *"Điểm nhấn trực quan trọng tâm của trang là **Biểu đồ Heatmap (Bản đồ nhiệt 2 chiều)** kết hợp giữa Giờ trong ngày trên trục X và Dải nhiệt độ môi trường trên trục Y. Màu sắc mỗi ô thể hiện mức tiêu thụ năng lượng trung bình.
>
> *Bây giờ, em xin minh họa **Kịch bản thực tế số 1**: Em chọn Loại tòa nhà là **`Education` (Khối Giáo dục)**.
> *Ngay lập tức, Heatmap cập nhật đồng bộ và chỉ ra một quy luật rất rõ ràng: Các khu giảng đường và trường học ngốn năng lượng khủng khiếp nhất vào khung giờ từ **10h đến 14h trưa**, đặc biệt là khi nhiệt độ ngoài trời vượt ngưỡng **30°C**. Lý do là đây là khung giờ cao điểm sinh viên lên lớp, kết hợp nhiệt độ môi trường gay gắt buộc hệ thống điều hòa không khí trung tâm phải vận hành hết 100% công suất làm mát!"*

---

### PHẦN 4: HỆ SỐ TƯƠNG QUAN & KỊCH BẢN TÒA NHÀ CŨ TRƯỚC 1980 (2:05 – 2:55)

**[THAO TÁC MÀN HÌNH]:**
> 1. Rê chuột sang biểu đồ bên phải: **`Weather Drivers Correlation`**:
>    - Chỉ vào thanh hệ số tương quan với Nhiệt độ, Tốc độ gió và Độ che phủ mây.
> 2. Rê chuột xuống biểu đồ góc dưới bên trái: **`Wind Sensitivity by Building Era`**:
>    - So sánh hai cột: `Pre-1980 (Older)` vs `1980 and Later (Modern)`.
> 3. **Thực hiện Kịch bản 2:**
>    - Trên Slicer `Building Age Era`, click chọn **`Pre-1980 (Older)`**.
>    - Chỉ chuột vào cột hệ số tương quan với Tốc độ gió: Hệ số vọt lên mức dương rõ rệt so với nhóm tòa nhà mới.
>    - Bỏ chọn để quay lại toàn bộ.

**[LỜI THOẠI ĐỌC NGUYÊN VĂN]:**
> *"Tiếp theo là **Biểu đồ tương quan (Correlation Matrix)** và **Kịch bản kiểm chứng số 2**: Mối quan hệ giữa Tuổi thọ công trình và Tốc độ gió.
>
> *Khi em chọn Slicer nhóm tòa nhà **`Pre-1980 (Công trình cũ xây dựng trước năm 1980)`**: Biểu đồ phân tích độ nhạy bên dưới cho thấy một hiện tượng vật lý thú vị: **Tòa nhà cũ có hệ số tương quan với Tốc độ gió cao hơn vượt trội so với các tòa nhà hiện đại!**
> *Về mặt kỹ thuật công trình, điều này giải thích một nguyên nhân gốc rễ: Các tòa nhà xây trước năm 1980 thường sử dụng hệ thống cửa sổ đơn và gioăng cao su đã lão hóa, tạo ra các khe hở làm **lọt gió lạnh (Infiltration)** vào mùa đông. Gió thổi càng mạnh thì hơi lạnh xâm nhập càng nhiều, ép hệ thống sưởi phải tăng tải để bù nhiệt. Đây là bằng chứng xác thực giúp ban quản lý ưu tiên ngân sách nâng cấp cách nhiệt cho các tòa nhà cũ."*

---

### PHẦN 5: TỔNG KẾT & KẾT THÚC (2:55 – 3:20)

**[THAO TÁC MÀN HÌNH]:**
> 1. Click nút **`Reset Filters`** ở góc dưới Sidebar: Toàn bộ Dashboard khôi phục về trạng thái tổng thể.
> 2. Rê chuột qua biểu đồ phân tán **`Air Temp vs Energy Impact`** ở góc dưới bên phải để chốt lại bức tranh toàn diện.

**[LỜI THOẠI ĐỌC NGUYÊN VĂN]:**
> *"Chỉ với một nút bấm **Reset Filters**, Dashboard lập tức hoàn tác về trạng thái ban đầu.
>
> *Tóm lại, Trang 3 đã trả lời trọn vẹn câu hỏi **The 'Why'**: Bằng cách kết hợp linh hoạt giữa Bản đồ nhiệt theo giờ, Hệ số tương quan khí tượng và Bộ lọc đồng bộ theo đặc tính công trình, chúng ta không chỉ giám sát số liệu mà đã tìm ra chính xác **nguyên nhân gốc rễ** khiến năng lượng bị lãng phí.
>
> *Em xin cảm ơn thầy cô và các bạn đã chú ý theo dõi phần trình bày của nhóm chúng em!"*
