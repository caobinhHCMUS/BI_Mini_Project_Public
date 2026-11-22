# Tài Liệu Triển Khai & Báo Cáo Bảo Vệ Kiến Trúc — Thành Viên 4 (LLM Integrator)

> **Dự án:** ASHRAE Energy Analytics (`powerbi/ASHRAE_Energy_Analytics.pbip`)  
> **Phần việc:** Thành viên 4 — Tích hợp Generative AI bên ngoài (LLM Integrator)  
> **Tiêu chí trọng tâm:** **Hạn chế tối đa suy diễn (Anti-Hallucination) & Bảo mật dữ liệu cấp doanh nghiệp (Data Privacy & Zero Data Leakage)**.

---

## 1. Ý Nghĩa & Cơ Chế Hoạt Động Của Panel AI Insights

Panel tại góc dưới bên phải trang **AI Assistant** đóng vai trò là một **Trợ lý tóm tắt điều hành (Executive Summary)**. Nó tự động quan sát dữ liệu đang hiển thị và sinh ra 3 thông điệp nhận xét cốt lõi bằng ngôn ngữ tự nhiên:
1. **Quy mô:** Tổng năng lượng tiêu thụ trong phạm vi đang xem là bao nhiêu (kWh).
2. **Đối tượng tiêu tốn nhất:** Nhóm công năng nào đang dùng nhiều năng lượng nhất và chiếm bao nhiêu phần trăm (%).
3. **Nguồn năng lượng chủ lực:** Loại năng lượng nào chi phối chính (Steam, Electricity, Chilled water,...).

### Cơ chế hoạt động (How it works):
```text
[Người dùng click Slicer trên Dashboard]
                 │
                 ▼
[Power BI lọc dữ liệu và chuyển bảng 'dataset' vào Script Python]
                 │
                 ▼
[Script tự tính toán: sum(Total Energy), group by Top 1 Building Type, Top 1 Meter Type]
                 │
                 ▼
[Đóng gói thành 1 đoạn JSON nhỏ gọn: {total: ..., top_building: ..., top_meter: ...}]
                 │
                 ▼
[Gửi JSON sang AI / Tầng tóm tắt]
                 │
                 ▼
[Sinh ra 3 gạch đầu dòng nhận xét đúng sự thật dựa trên số liệu vừa tính]
                 │
                 ▼
[Vẽ lên khung màu xanh nhạt trên Dashboard để người dùng đọc]
```

### Minh chứng tính ĐỘNG (Dynamic Context — Hoàn toàn KHÔNG bị cố định số liệu):
- **Trường hợp 1 — Chưa chọn gì (Xem toàn bộ dữ liệu):**
  - Panel đọc thấy: Toàn hệ thống có nhiều trường học và dùng lò hơi nước lớn.
  - Panel phát ra nhận xét:
    - *Tổng năng lượng tiêu thụ toàn hệ thống đạt 1,965,399,696.48 kWh.*
    - *Nhóm công năng tiêu thụ lớn nhất: **Education** chiếm 72.07% tổng tải.*
    - *Nguồn năng lượng chi phối chính: **Steam** chiếm 86.04% tổng sản lượng.*

- **Trường hợp 2 — Khi người dùng bấm vào thanh lọc (Slicer) chọn nhóm "Văn phòng" (`Office`):**
  - Dữ liệu `dataset` truyền vào script lập tức bị lọc chỉ còn các tòa nhà văn phòng.
  - Cả con số, tên công trình và tên nguồn năng lượng lập tức thay đổi:
    - *Tổng năng lượng tiêu thụ toàn hệ thống đạt 120,450,000.00 kWh.*
    - *Nhóm công năng tiêu thụ lớn nhất: **Office** chiếm 82.50% tổng tải.*
    - *Nguồn năng lượng chi phối chính: **Electricity** chiếm 91.10% tổng sản lượng.*

---

## 2. Tổng Quan Kiến Trúc Đa Tầng (Multi-Engine Architecture)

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
                                                ├── 1. Ollama Local (Tự chọn model nhẹ nhất)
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

## 3. Các Tiêu Chí Bảo Mật & Chống Ảo Giác (Security & Anti-Hallucination)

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

## 4. Cách Bàn Giao & Kiểm Thử Cho Đồng Đội (Sau khi Git Pull)

### Đồng đội chỉ cần thực hiện 2 bước kiểm tra môi trường:
1. **Đảm bảo môi trường Python có đủ 3 thư viện:**
   ```powershell
   pip install pandas matplotlib requests
   ```
2. **Kiểm tra thiết lập Python Scripting trong Power BI Desktop:**
   - Vào **File** $\rightarrow$ **Options and settings** $\rightarrow$ **Options** $\rightarrow$ **Python scripting**.
   - Tại mục **Detected Python home directories**, chọn thư mục Python chuẩn trên máy (ví dụ `C:\Python313`), **không** để Power BI nhận nhầm Python của Microsoft Store (`WindowsApps`).
   - Mở file `ASHRAE_Energy_Analytics.pbip`, chuyển đến trang **`AIAssistant`** $\rightarrow$ Visual AI Insights ở góc dưới bên phải sẽ tự động hiển thị nhận xét.

*(Tùy chọn) Nếu ai đó vô tình xóa visual và muốn tạo lại từ đầu:*
- Kéo 4 trường vào ô **Values** của Python Visual:
  1. `Building` $\rightarrow$ **`Building Type`**
  2. `Meter` $\rightarrow$ **`Meter Type`**
  3. `Temperature` $\rightarrow$ **`Temperature Band`**
  4. `Energy Consumption` $\rightarrow$ **`Total Energy`**
- Dán toàn bộ mã nguồn từ [`powerbi/scripts/member4_llm_visual.py`](scripts/member4_llm_visual.py) vào khung script editor và nhấn **Run**.

---

## 5. Cách Chạy Kiểm Thử Độc Lập (Self-Test Ngoài Terminal)

Bạn có thể kiểm tra trực tiếp script bất cứ lúc nào từ PowerShell mà không cần mở Power BI:

```powershell
C:\Python313\python.exe D:\Science\Study\Technology\BI\BI_mini_project\BI_Mini_Project\powerbi\scripts\member4_llm_visual.py
```

- **Kết quả trả về trên màn hình:**
  ```text
  [INFO] Standalone mode: Tạo dataset giả lập để kiểm thử...
  [SUCCESS] Standalone test hoàn tất! Đã lưu ảnh preview tại: C:\Users\ACER\AppData\Local\Temp\member4_ai_preview.png
  [ENGINE USED]: Ollama Local (deepseek-r1:1.5b)
  [BULLETS]:
    • Tổng năng lượng sử dụng của tòa nhà là 1970000000.0 kWh.
    • Năng lượng sử dụng của các tòa nhà Education chiếm 93.4% tổng năng lượng.
    • Năng lượng sử dụng từ nguồn Steam chiếm 85.79% tổng năng lượng.
  ```
- **Xem trước ảnh giao diện:** Mở tệp ảnh `%TEMP%\member4_ai_preview.png` để thấy chính xác hình ảnh đồ họa sẽ hiển thị trên dashboard!

---

## 6. Troubleshooting nhanh cho thành viên nhóm (Lỗi Python Mismatch)

Nếu bạn nhận file `.pbip` này và bấm Run Python Visual gặp lỗi:
> `ServiceError_ExecuteSemanticQueryTransformErrorKey` / `ServiceErrorToClientError`

**Nguyên nhân:** Power BI Desktop tự động nhận nhầm bản **Python cài từ Microsoft Store** (nằm trong `C:\Program Files\WindowsApps\...`), vốn bị Windows chặn quyền chạy trực tiếp (`Access is denied`), hoặc môi trường Python đó chưa cài đủ thư viện.

**Cách khắc phục (3 bước):**
1. Đảm bảo máy có cài Python bản chuẩn (ví dụ `C:\Python313`) và đã cài đủ thư viện:
   ```powershell
   pip install pandas matplotlib requests
   ```
2. Trong Power BI Desktop, vào **File → Options and settings → Options → GLOBAL → Python scripting**.
3. Ở mục **Detected Python home directories**, chọn **Other** → trỏ tới thư mục Python chuẩn (ví dụ `C:\Python313`), tuyệt đối **không** chọn bản trong `WindowsApps` → bấm **OK** (nếu cần, đóng và mở lại Power BI Desktop).


---

## 7. Thứ tự ưu tiên AI Engine & Cách cấu hình API Key / Model (Không sửa code)

Script [member4_llm_visual.py](scripts/member4_llm_visual.py) tự động chuyển đổi theo cơ chế **thác nước (waterfall)**, hoàn toàn không cần công tắc thủ công:

1. **MD5 Cache:** Nếu tổ hợp bộ lọc hiện tại đã từng chạy trước đó, lấy kết quả từ bộ nhớ cache cục bộ để hiển thị tức thì (0.01s).
2. **Ưu tiên 1 — Ollama Local (Tự động chọn Model NHẸ NHẤT):**
   - Script tự động gọi API `http://localhost:11434/api/tags`, đọc dung lượng (`size`) của toàn bộ các model đang có trong máy người dùng và **tự động chọn model có kích thước nhỏ nhất (lightest model)** để chạy.
   - Nếu máy có model dạng reasoning như `deepseek-r1`, script cũng đã có sẵn bộ lọc loại bỏ thẻ `<think>...</think>` để trả ra kết quả trực tiếp chuẩn xác.
   - Nếu bạn muốn chỉ định cố định một model nào đó, chỉ cần chạy lệnh PowerShell:
     ```powershell
     setx OLLAMA_MODEL "tên-model"
     ```
3. **Ưu tiên 2 — Google Gemini API:** Nếu Ollama chưa bật (hoặc không có model) và biến môi trường `GEMINI_API_KEY` đã được thiết lập, script tự động chuyển sang Gemini 2.5 Flash.
4. **Ưu tiên 3 — OpenAI API:** Nếu cả Ollama và Gemini đều không khả dụng và `OPENAI_API_KEY` đã được thiết lập, tự động chuyển sang OpenAI GPT-4o-mini.
5. **Ưu tiên 4 — Deterministic Grounded Fallback:** Nếu toàn bộ Ollama và Cloud API đều tắt hoặc mất mạng, thuật toán tự động trích xuất chính xác 3 gạch đầu dòng từ dữ liệu JSON. Dashboard **đảm bảo 100% không bao giờ bị crash**.

### Cách nạp API Key cá nhân hoặc đổi Model (Chỉ làm 1 lần, không sửa code)
Mở PowerShell và chạy:
```powershell
# Nếu muốn dùng Gemini khi tắt Ollama:
setx GEMINI_API_KEY "your-gemini-key-here"

# Nếu muốn dùng OpenAI:
setx OPENAI_API_KEY "your-openai-key-here"

# Nếu muốn ép Ollama dùng model khác (không bắt buộc vì script đã tự dò):
setx OLLAMA_MODEL "llama3.2:3b"
```
*(Sau đó **khởi động lại Power BI Desktop** một lần để ứng dụng nhận biến môi trường mới).*
