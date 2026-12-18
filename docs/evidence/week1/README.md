# Bằng chứng Tuần 1 (`docs/evidence/week1/`)

Lưu ảnh chụp màn hình / kết quả CLI của Tuần 1 tại thư mục này.
**Yêu cầu bắt buộc trên mọi ảnh bằng chứng:**
- Thấy rõ **AWS Account ID** (góc trên bên phải Console hoặc output `aws sts get-caller-identity`).
- Thấy rõ **Region** (`us-east-1`).
- Thấy rõ **thời gian chụp** (đồng hồ hệ thống hoặc lệnh `date -u` / `date` trong terminal).

## Danh sách ảnh cần chụp ở Giai đoạn 1
1. `01-check-lab-limits.png`: Terminal chạy `./scripts/check_lab_limits.sh` kèm `date`, thấy Account ID, Region `us-east-1`, xác nhận `LabRole` tồn tại và các dịch vụ Rekognition / S3 / DynamoDB / SNS / Lambda / API Gateway / EventBridge hoạt động.
2. `02-init-foundation-cli.png`: Terminal chạy `./infra/init_foundation.sh` thành công, tạo S3 bucket, DynamoDB table, SNS topic và gắn tag `Project=PPE-Safety-Monitoring`, `Owner=24110324`.
3. `03-s3-console.png`: AWS Console > S3 > Bucket `ppe-safety-monitoring-<ACCOUNT_ID>-us-east-1` hiển thị 3 prefix (`incoming/`, `processed/`, `dashboard/`) và tab Properties > Tags.
4. `04-dynamodb-console.png`: AWS Console > DynamoDB > Bảng `ppe-violations` hiển thị Partition key `area_id`, Sort key `timestamp`, GSI `event-date-index`, và Tags.
5. `05-sns-console.png`: AWS Console > SNS > Topic `ppe-safety-alerts` hiển thị Subscription email ở trạng thái `Confirmed` và Tags.
6. `06-test-foundation.png`: Terminal chạy `./scripts/test.sh` xác nhận toàn bộ tài nguyên nền tảng và tags hợp lệ.
