# Theo dõi & Tối ưu chi phí AWS (`docs/cost.md`)

> **Nguyên tắc:** Mọi số liệu chi phí thực tế phải lấy từ AWS Learner Lab / AWS Billing & Cost Explorer của tài khoản nhóm. Các mục chưa đo thực tế được ghi là **`chưa đo`**.

## 1. Bảng ghi nhận chi phí thực tế theo giai đoạn

| Giai đoạn / Phiên | Ngày chạy | Dịch vụ sử dụng | Số lượt gọi / Dung lượng thực tế | Chi phí thực tế (USD) | Đã chạy `cleanup.sh`? |
|---|---|---|---|---|---|
| Giai đoạn 1 (Tuần 1) | *chưa đo* | S3, DynamoDB (On-Demand), SNS, Rekognition (1 probe) | *chưa đo* | *chưa đo* | *chưa đo* |
| Giai đoạn 2 (Tuần 2) | *chưa đo* | + Lambda (`detect_ppe`, `simulator`), Rekognition PPE | *chưa đo* | *chưa đo* | *chưa đo* |
| Giai đoạn 3 (Tuần 3) | *chưa đo* | + API Gateway, Lambda (`api_stats`), CloudWatch | *chưa đo* | *chưa đo* | *chưa đo* |
| Giai đoạn 4 (Tuần 4) | *chưa đo* | Kiểm thử End-to-End & Demo | *chưa đo* | *chưa đo* | *chưa đo* |
| Giai đoạn 5 (Nghiên cứu) | *chưa đo* | Thử nghiệm thiếu sáng Rekognition PPE | *chưa đo* | *chưa đo* | *chưa đo* |
| **Tổng cộng cuối đợt** | | | | **chưa đo** | |

## 2. Nguyên tắc thiết kế tối ưu chi phí (đã áp dụng từ Giai đoạn 1)
- **Serverless 100%:** Không chạy EC2 24/7 trong Phase 1 -> chi phí khi nhàn rỗi bằng 0.
- **DynamoDB On-Demand (`PAY_PER_REQUEST`):** Không tốn phí RCU/WCU cố định khi nhóm không test.
- **S3 SSE-S3 (`AES256`):** Mã hóa phía server miễn phí, tránh phí API key của KMS Customer Managed Key.
- **Dọn dẹp sau phiên:** `scripts/cleanup.sh` tự động xóa sạch object trước khi xóa bucket, bảng DynamoDB và SNS topic sau khi chụp xong bằng chứng.

*(Phần ước tính chi phí chi tiết theo số ảnh/ngày, TTL DynamoDB, S3 Lifecycle và số liệu Billing thực tế sẽ được hoàn thiện ở Giai đoạn 4).*
