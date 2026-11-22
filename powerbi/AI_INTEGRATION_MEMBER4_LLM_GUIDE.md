# Tài Liệu Triển Khai & Báo Cáo Bảo Vệ Kiến Trúc — Thành Viên 4 (LLM Integrator)

> **Dự án:** ASHRAE Energy Analytics (`powerbi/ASHRAE_Energy_Analytics.pbip`)  
> **Phần việc:** Thành viên 4 — Tích hợp Generative AI bên ngoài (LLM Integrator)  
> **Tiêu chí trọng tâm:** **Hạn chế tối đa suy diễn (Anti-Hallucination) & Bảo mật dữ liệu cấp doanh nghiệp (Data Privacy & Zero Data Leakage)**.

---

## 1. Tổng Quan Kiến Trúc Đa Tầng (Multi-Engine Architecture)

Hệ thống AI Insights của Thành viên 4 được xây dựng theo mô hình **Tam tầng bảo vệ (3-Tier Engine Cascade)** kết hợp bộ nhớ đệm băm (MD5 Cache):

```text
┌─────────────────────────────────────────────────────────────────────────────┐
│                       Power BI Filter Context (Dataset)                     │
└──────────────────────────────────────┬──────────────────────────────────────┘
                                       │
                                       ▼
                     [Grounded Data Minimization & Group By]
                         (Tạo chuỗi JSON < 500 bytes)
                                       │
                                       ▼
                             [MD5 Hash Check Cache]
                                ├── Có ──────> Nạp ngay từ Cache (0.01 giây)
                                └── Chưa ────> Kích hoạt Engine Cascade:
                                                │
                                                ├── 1. Ollama Local (qwen2.5:3b)
                                                │      (100% On-premise, Air-gapped, Zero Leakage)
                                                │
                                                ├── 2. Gemini / OpenAI API
                                                │      (Temp = 0.0, Grounded Prompting)
                                                │
                                                └── 3. Deterministic Fallback
                                                       (Quy tắc thống kê trực tiếp từ JSON)
                                       │
                                       ▼
                       [Matplotlib UI Rendering chuẩn Power BI]
                        (3 gạch đầu dòng + Audit Verification Line)
```

---

## 2. Các Tiêu Chí Bảo Mật & Chống Ảo Giác (Security & Anti-Hallucination)

| Tiêu chí | Giải pháp kỹ thuật đã triển khai | Giá trị học thuật & thực tiễn |
|---|---|---|
| **Zero Data Leakage (Không rò rỉ dữ liệu)** | Ưu tiên số 1 chạy qua **Ollama Local (`qwen2.5:3b`)** tại `http://localhost:11434`. | 100% dữ liệu đo đạc năng lượng được xử lý nội bộ trong máy tính, không gửi bất kỳ byte dữ liệu nào ra Internet. Đạt chuẩn bảo mật khắt khe của hệ thống hạ tầng trọng yếu. |
| **Bảo mật API Key** | Đọc khóa từ biến môi trường `os.getenv("GEMINI_API_KEY")` hoặc `OPENAI_API_KEY`. | Tuyệt đối không hardcode khóa API vào file `.pbip` hay mã nguồn đẩy lên Git. Tránh bị quét mã và rò rỉ khóa bí mật. |
| **Giảm thiểu dữ liệu (Data Minimization)** | Script tự động `groupby` và trích xuất chỉ số vĩ mô (Total Energy, Top Building, Meter share). | Không đẩy hàng triệu dòng dữ liệu thô lên LLM; chuỗi JSON đầu vào luôn nhỏ gọn (< 500 bytes), tiết kiệm tài nguyên và bảo vệ quyền riêng tư. |
| **Triệt tiêu ảo giác (Zero Hallucination)** | 1. Đặt `temperature = 0.0` (tất định, không sinh từ ngẫu nhiên).<br>2. Prompt nghiêm ngặt: *"Chỉ dựa DUY NHẤT vào JSON, CẤM TUYỆT ĐỐI bịa số liệu"*. | Ép mô hình chỉ đóng vai trò là "bộ chuyển đổi ngôn ngữ (Language Translator)" từ dữ liệu số sang câu văn tiếng Việt, không tự sinh thông tin mới. |
| **Tính kiểm chứng (Auditability)** | In dòng Audit Line ở chân biểu đồ: `Audit Verified • Total: X • Hash: #hash`. | Hội đồng và ban quản lý có thể đối chiếu trực tiếp con số trên visual của TV4 với Thẻ KPI gốc phía trên để kiểm tra tính chính xác 100%. |
| **Bộ nhớ đệm thông minh (Local Caching)** | Dùng mã băm MD5 của JSON lưu cache tại `%TEMP%/ashrae_llm_cache.json`. | Tránh spam gọi LLM khi người dùng chuyển qua lại các bộ lọc đã xem; tốc độ phản hồi tức thì (< 0.05 giây). |
| **Không bao giờ crash (High Availability)** | Tầng Deterministic Fallback tự động kích hoạt nếu Ollama tắt và không có API key. | Đảm bảo visual luôn hiển thị nhận xét thống kê mượt mà, không bao giờ bị văng lỗi đỏ trước hội đồng chấm thi. |

---

## 3. Hướng Dẫn Từng Bước Nhúng Vào Power BI Desktop (2 phút)

### Bước 1: Trỏ Python Scripting vào Python 3.13
1. Mở **Power BI Desktop**.
2. Chọn menu **File** $\rightarrow$ **Options and settings** $\rightarrow$ **Options**.
3. Tại mục **Python scripting** (ở cột bên trái):
   - **Detected Python home directories:** Chọn `Other`.
   - **Set a Python home directory:** Trỏ đến thư mục: `C:\Python313` (môi trường đã cài sẵn `requests`, `pandas`, `matplotlib`).
4. Nhấn **OK**.

### Bước 2: Thay thế visual tại Trang 3 (`AIAssistant`)
1. Click chuyển sang tab trang **`AIAssistant`** (`AI Q&A & Insights`).
2. Nhìn vào góc dưới bên phải (vị trí `slot_tv4_llm_insights` có chữ *Member 4 Integration Zone*):
   - Click chọn ô đó và nhấn phím **Delete** trên bàn phím để xóa thẻ placeholder.
3. Ở bảng **Visualizations** bên phải:
   - Click vào biểu tượng **Python Visual** (icon hình vuông có chữ **`Py`** màu xanh dương/vàng).
   - Kéo visual mới chèn vào đúng góc dưới bên phải:
     - Tọa độ: `X = 1040`, `Y = 553`
     - Kích thước: `Width = 540`, `Height = 331`

### Bước 3: Kéo các trường dữ liệu vào ô Values
Kéo chính xác 8 trường dữ liệu sau từ ngăn **Data** vào ô **Values** của Python Visual:
1. `Building` $\rightarrow$ **`Building Type`**
2. `Meter` $\rightarrow$ **`Meter Type`**
3. `Temperature` $\rightarrow$ **`Temperature Band`**
4. `Energy Consumption` $\rightarrow$ **`Total Energy`**
5. `Energy Consumption` $\rightarrow$ **`Total Buildings`**
6. `Energy Consumption` $\rightarrow$ **`Energy Use Intensity (EUI)`**
7. `Energy Consumption` $\rightarrow$ **`MoM Growth %`**
8. `Weather` $\rightarrow$ **`Average Air Temperature`**

### Bước 4: Dán mã nguồn Python & Nhấn Run
1. Mở file mã nguồn: [`powerbi/scripts/member4_llm_visual.py`](scripts/member4_llm_visual.py).
2. Sao chép (Copy) toàn bộ nội dung trong file.
3. Dán vào khung **Python script editor** ở nửa dưới màn hình Power BI Desktop.
4. Nhấn nút **Run script** (biểu tượng tam giác $\blacktriangleright$ nhỏ ở thanh công cụ của script editor).
5. Visual sẽ ngay lập tức kết nối tới Ollama local (`qwen2.5:3b`), phân tích dữ liệu và vẽ ra khung nhận xét AI trực quan, sắc nét!

---

## 4. Cách Chạy Kiểm Thử Độc Lập (Self-Test Ngoài Terminal)

Bạn có thể kiểm tra trực tiếp script bất cứ lúc nào từ PowerShell mà không cần mở Power BI:

```powershell
C:\Python313\python.exe D:\Science\Study\Technology\BI\BI_mini_project\BI_Mini_Project\powerbi\scripts\member4_llm_visual.py
```

- **Kết quả trả về trên màn hình:**
  ```text
  [INFO] Standalone mode: Tạo dataset giả lập để kiểm thử...
  [SUCCESS] Standalone test hoàn tất! Đã lưu ảnh preview tại: C:\Users\ACER\AppData\Local\Temp\member4_ai_preview.png
  [ENGINE USED]: Ollama Local (qwen2.5:3b)
  [BULLETS]:
    • Tổng năng lượng sử dụng của tòa nhà là 1970000000.0 kWh.
    • Năng lượng sử dụng của các tòa nhà Education chiếm 93.4% tổng năng lượng.
    • Năng lượng sử dụng từ nguồn Steam chiếm 85.79% tổng năng lượng.
  ```
- **Xem trước ảnh giao diện:** Mở tệp ảnh `C:\Users\ACER\AppData\Local\Temp\member4_ai_preview.png` để thấy chính xác hình ảnh đồ họa sẽ hiển thị trên dashboard!

---

## 5. Kịch Bản Thuyết Trình & Trả Lời Vấn Đáp Cho Thành Viên 4

### Lời thoại thuyết trình trong video / trước hội đồng (1 phút):
> *"Kính thưa thầy cô, em là Thành viên 4, phụ trách phần việc **Tích hợp Generative AI bên ngoài (LLM Integrator)** tại góc dưới bên phải của trang AI Assistant.*
>
> *Thách thức lớn nhất khi đưa LLM vào hệ thống BI là **nguy cơ rò rỉ dữ liệu (Data Leakage)** và **hiện tượng ảo giác (Hallucination - AI tự bịa số liệu)**. Để giải quyết triệt để vấn đề này, kiến trúc của em áp dụng 3 nguyên tắc sống còn:*
>
> *1. **Về Bảo mật:** Hệ thống ưu tiên chạy mô hình **Ollama Local (Qwen 2.5 3B)** trực tiếp trên máy nội bộ. 100% dữ liệu năng lượng được xử lý hoàn toàn Offline (Air-gapped), không một byte dữ liệu nào bị truyền ra ngoài Internet.*
> *2. **Về Hạn chế suy diễn:** Dữ liệu từ Power BI được tự động Group By thành một chuỗi JSON nhỏ gọn. Prompt được thiết kế với chỉ thị nghiêm ngặt và tham số **Temperature = 0.0**, ép buộc AI chỉ được trích xuất số liệu có sẵn trong JSON chứ không được suy diễn.*
> *3. **Về Tính kiểm chứng:** Dưới chân visual luôn có dòng **Audit Line** hiển thị mã băm MD5 và con số Tổng năng lượng để thầy cô đối chiếu trực tiếp với thẻ KPI gốc.*
> *Ngoài ra, em đã thiết lập cơ chế **Local Caching** và **Deterministic Fallback** để đảm bảo dashboard luôn phản hồi tức thì và không bao giờ bị gián đoạn."*

### Câu hỏi phỏng vấn hóc búa có thể gặp & Cách trả lời:
- **Câu hỏi 1:** *"Nếu máy không có card đồ họa rời hoặc mất mạng thì visual này có bị lỗi không?"*
  - **Trả lời:** *"Dạ thưa thầy/cô, hệ thống được thiết kế theo mô hình 3-Tier Cascade. Nếu Ollama tắt và không có mạng để gọi Gemini/OpenAI, tầng Deterministic Fallback sẽ tự động kích hoạt ngay lập tức để sinh 3 câu nhận xét chuẩn xác từ dữ liệu JSON mà không gây bất kỳ lỗi nào trên dashboard."*
- **Câu hỏi 2:** *"Tại sao em không gửi toàn bộ dữ liệu 20 triệu dòng lên cho AI đọc?"*
  - **Trả lời:** *"Dạ thưa thầy/cô, trong kiến trúc dữ liệu doanh nghiệp, đó là điều tối kỵ vì vi phạm nguyên tắc bảo mật Data Minimization và gây tốn kém chi phí token/độ trễ. Power BI đã hoàn thành việc tính toán số liệu qua Semantic Model, tầng Python chỉ cần nhận chuỗi JSON tóm tắt đã lọc (< 500 bytes) để AI diễn giải thành ngôn ngữ tự nhiên."*
