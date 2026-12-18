# Khai báo sử dụng AI / LLM (`docs/AI_USAGE.md`)

Tài liệu này ghi nhận trung thực các phần có sử dụng công cụ AI/LLM hỗ trợ trong quá trình thực hiện đồ án và phần sinh viên tự kiểm chứng, chạy thực tế trên AWS Academy Learner Lab.

> **Nguyên tắc:** Mọi tài nguyên AWS đều được sinh viên tự triển khai, chạy kiểm thử thực tế trên tài khoản AWS Academy Learner Lab của nhóm, tự chụp bằng chứng và nắm vững để giải thích từng đoạn code/cấu hình khi vấn đáp.

## Nhật ký theo giai đoạn

| Giai đoạn | Công cụ AI hỗ trợ | Nội dung AI hỗ trợ | Phần sinh viên tự thực hiện & kiểm chứng | Trạng thái kiểm chứng |
|---|---|---|---|---|
| **Giai đoạn 1 (Tuần 1)** | Antigravity (AI Coding Assistant) | - Gợi ý cấu trúc thư mục repo và `.gitignore`.<br>- Phác thảo tài liệu kiến trúc `docs/architecture.md`, thiết kế schema DynamoDB (PK `area_id`, SK `timestamp`, GSI `event-date-index`) và sơ đồ kiến trúc (Mermaid, Draw.io, PNG).<br>- Viết khung script bash `scripts/common.sh`, `scripts/check_lab_limits.sh`, `infra/init_foundation.sh`, `scripts/test.sh`, `scripts/cleanup.sh` tuân thủ ràng buộc `LabRole`, region `us-east-1`, gắn tag.<br>- Tạo mẫu khung `docs/weekly/week-1.md`, `docs/worklog.md`, `docs/cost.md`. | - Xác nhận yêu cầu đề bài, email nhận SNS, region và lịch trình.<br>- Tự cấu hình credential AWS Learner Lab trên máy cá nhân.<br>- Tự chạy `check_lab_limits.sh`, `init_foundation.sh`, `test.sh`, `cleanup.sh` trên AWS thật.<br>- Tự xác nhận SNS subscription trong email.<br>- Tự đọc hiểu từng lệnh AWS CLI, đối chiếu kết quả trên AWS Console và chụp ảnh bằng chứng lưu vào `docs/evidence/week1/`.<br>- Tự điền số giờ làm việc thực tế của từng thành viên. | Chờ sinh viên chạy & xác nhận trên AWS Learner Lab |
| **Giai đoạn 2 (Tuần 2)** | *(Sẽ cập nhật ở Giai đoạn 2)* | | | Chưa thực hiện |
| **Giai đoạn 3 (Tuần 3)** | *(Sẽ cập nhật ở Giai đoạn 3)* | | | Chưa thực hiện |
| **Giai đoạn 4 (Tuần 4)** | *(Sẽ cập nhật ở Giai đoạn 4)* | | | Chưa thực hiện |
| **Giai đoạn 5 (Nghiên cứu)** | *(Sẽ cập nhật ở Giai đoạn 5)* | | | Chưa thực hiện |

## Ghi chú cho form nộp báo cáo tuần
Khi nộp báo cáo tuần có sử dụng hỗ trợ trên, chọn đáp án **"Có"** ở câu hỏi *"Bạn có dùng LLM/AI code/AI agent hỗ trợ công việc tuần này không?"* và giữ nguyên mục khai báo chi tiết trong báo cáo tuần.
