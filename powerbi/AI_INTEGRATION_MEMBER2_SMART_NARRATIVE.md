# Thành viên 2 - Smart Narrative (DAX, không gọi API ngoài)

## Phạm vi

Phần này triển khai bản tóm tắt điều hành tự động trên trang `AIAssistant` của Power BI. Nội dung chỉ dùng Semantic Model, DAX và Dynamic Value trong PBIR. Không có mã gọi Gemini/OpenAI, API key, HTTP request, prompt hoặc cache; các hạng mục đó thuộc Thành viên 4.

Custom Narrative hiện đại được lưu trong PBIR dưới dạng `textbox` có Dynamic Value. Dynamic Value liên kết với measure `Smart Narrative Summary`, nhờ đó toàn bộ câu chữ và số liệu cập nhật theo filter context mà không cần dịch vụ bên ngoài.

## Các câu hỏi nghiệp vụ được tóm tắt

1. Phạm vi hiện tại là toàn hệ thống hay một tòa nhà cụ thể?
2. Tổng tiêu thụ, trung bình theo ngày và EUI là bao nhiêu?
3. Tiêu thụ tăng/giảm thế nào theo MoM và YoY?
4. Meter Type và Building Type nào đóng góp lớn nhất?
5. Nếu không có dữ liệu hoặc không có kỳ so sánh thì cần hiển thị thông báo nào?

## DAX Measures đã bổ sung

Tất cả nằm trong bảng `Energy Consumption`, display folder `7. AI Narrative Measures`:

| Measure | Vai trò |
|---|---|
| `Daily Average Energy` | Tổng năng lượng chia cho số ngày thực có reading trong filter context. |
| `Energy Last Year` | Năng lượng cùng kỳ năm trước bằng `SAMEPERIODLASTYEAR`. |
| `YoY Growth %` | Tỷ lệ tăng/giảm so với cùng kỳ; trả blank nếu không có baseline. |
| `MoM Trend Text` | Câu tiếng Việt cho tăng/giảm/không đổi/tháng cơ sở/không có dữ liệu. |
| `YoY Trend Text` | Câu tiếng Việt; ghi rõ `N/A` cho năm cơ sở 2016. |
| `Active Scope Label` | Hiển thị `Building Name (Building Type)` khi chỉ còn một tòa nhà, ngược lại hiển thị số tòa nhà. |
| `Top Meter Type` | Meter Type có Total Energy cao nhất, có tie-break xác định. |
| `Top Building Type` | Building Type có Total Energy cao nhất, có tie-break xác định. |
| `Smart Narrative Summary` | Ghép thành ba đoạn tóm tắt động và xử lý filter context rỗng. |

File DAX tham khảo `powerbi/dax/ashrae_measures.dax` đã được đồng bộ với TMDL.

## Visual đã triển khai

- Trang: `AIAssistant` (`AI Q&A & Insights`).
- Slot giữ nguyên: `slot_tv2_smart_narrative`.
- Vị trí: `x=1040`, `y=206`, `width=540`, `height=331`.
- Placeholder `card` đã được thay bằng Custom Narrative-compatible `textbox`.
- Dynamic Value `Executive Summary` liên kết trực tiếp đến `Energy Consumption[Smart Narrative Summary]`.
- Visual tự động phản hồi các slicer Building, Meter, Date, Site và Temperature Band theo filter context của model.
- `slot_tv4_llm_insights` không bị sửa.

## Kết quả kiểm thử dòng lệnh khi bàn giao

```text
MEMBER2_SMART_NARRATIVE_TESTS_OK measures=9 paragraphs=3 visual=textbox
```

Các kiểm tra bao gồm:

- đủ 9 measures và không trùng tên;
- mọi measure ở đúng display folder và có lineage tag riêng;
- visual đúng slot, tọa độ và kích thước;
- Dynamic Value và selector liên kết đúng `Smart Narrative Summary`;
- có xử lý một tòa nhà, MoM baseline, YoY baseline 2016 và filter context rỗng;
- không có mã/token tích hợp API ngoài trong phần TV2.

Kiểm tra cú pháp TMDL bằng TOM `TmdlSerializer.DeserializeDatabaseFromFolder` và kiểm tra PBIR bằng CLI Microsoft `powerbi-report-author validate` được thực hiện trong quá trình bàn giao. Toàn report hiện có một số lỗi validation tồn tại từ trước ở các visual ngoài phạm vi TV2; visual `slot_tv2_smart_narrative` không phát sinh diagnostic nào.

## Ca kiểm thử chức năng khi có Power BI runtime và dữ liệu

Các ca sau đã được thiết kế trong DAX nhưng cần Power BI runtime có dữ liệu để đánh giá kết quả số thực tế:

1. Không lọc: đối chiếu Total Energy, Total Buildings, EUI và MoM với bốn KPI phía trên.
2. Chọn `Building 1099`: kiểm tra scope đổi thành `Building 1099 (Education)` và các chỉ số/top meter cập nhật.
3. Chọn `Meter Type = Electricity` và `Building Type = Office`: không xuất hiện blank/NaN không thân thiện.
4. Chọn khoảng thời gian không có reading: hiển thị câu `Không có dữ liệu năng lượng trong phạm vi bộ lọc hiện tại.`
5. Ngữ cảnh năm 2016: YoY hiển thị `N/A` vì không có dữ liệu cùng kỳ 2015.

