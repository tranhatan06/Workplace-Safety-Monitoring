## Báo cáo tuần 1
**Đề tài:** Workplace Safety Monitoring: Detecting PPE  
**Thành viên:** 24110324 (Trưởng nhóm), 24110260  
**Thời gian:** 04/12/2026 đến 11/12/2026

### 1. Mục tiêu của tuần
Theo kế hoạch 4 tuần của đề tài:
- Nghiên cứu các dịch vụ AWS bắt buộc cho bài toán: Amazon Rekognition (`DetectProtectiveEquipment`), AWS Lambda, Amazon S3, Amazon DynamoDB, Amazon SNS, Amazon API Gateway và Amazon CloudWatch.
- Thiết kế kiến trúc tổng thể hệ thống serverless, luồng dữ liệu và schema lưu trữ tuân thủ ràng buộc AWS Academy Learner Lab (`us-east-1`, sử dụng sẵn `LabRole`, không tạo IAM User/Role).
- Vẽ sơ đồ kiến trúc hệ thống (xuất được hình ảnh PNG và lưu mã nguồn sơ đồ).
- Khởi tạo cấu trúc kho mã nguồn GitHub, cấu hình `.gitignore`, tạo tài nguyên nền tảng trên AWS (S3 bucket với các prefix `incoming/`, `processed/`, `dashboard/`; DynamoDB bảng `ppe-violations` kèm GSI; SNS topic `ppe-safety-alerts`), gắn tag bắt buộc (`Project=PPE-Safety-Monitoring`, `Owner=24110324`) và kiểm tra sớm các giới hạn dịch vụ của Learner Lab.

### 2. Công việc đã hoàn thành
- **Khởi tạo kho mã nguồn & quy chuẩn bảo mật:**
  - Tổ chức đầy đủ cấu trúc thư mục (`/infra`, `/src`, `/data`, `/scripts`, `/docs`) trên nhánh `main` của repo `tranhatan06/Workplace-Safety-Monitoring`.
  - Tạo `.gitignore` chặn tuyệt đối các tệp nhạy cảm (`.env`, `*.pem`, `.aws/`, `credentials`, `.aws-sam/`, `*.zip`) và `.env.example` để không hardcode Account ID hay thông tin nhạy cảm vào Git.
  - Viết `README.md` hướng dẫn chạy lại toàn bộ quy trình từ đầu.
- **Nghiên cứu dịch vụ & thiết kế kiến trúc:**
  - Hoàn thiện tài liệu `docs/architecture.md`: phân tích vai trò và lý do chọn từng dịch vụ AWS, luồng dữ liệu thu nhận/phát hiện PPE và luồng thống kê dashboard, phương án dự phòng nếu Learner Lab hạn chế dịch vụ.
  - Thiết kế lưu trữ:
    - **Amazon S3:** Bucket đặt tên động `ppe-safety-monitoring-<ACCOUNT_ID>-us-east-1`, chia 3 prefix `incoming/` (`area-A`, `area-B`, `area-C`), `processed/`, `dashboard/`, bật mã hóa SSE-S3 (`AES256`) và Block Public Access.
    - **Amazon DynamoDB:** Bảng `ppe-violations` chế độ `PAY_PER_REQUEST`, Partition Key `area_id`, Sort Key `timestamp`, Global Secondary Index `event-date-index` (`event_date`, `timestamp`) phục vụ truy vấn thống kê theo ngày/giờ trên toàn công trường mà không cần `Scan`.
    - **Amazon SNS:** Topic `ppe-safety-alerts` đăng ký nhận cảnh báo qua email (`ALERT_EMAIL`).
  - Vẽ và xuất sơ đồ kiến trúc dưới 3 định dạng: `docs/architecture-diagram.png`, `docs/architecture-diagram.mmd` (Mermaid) và `docs/architecture-diagram.drawio` (Draw.io XML).
- **Tự động hóa khởi tạo nền tảng & kiểm tra Learner Lab (tuân thủ `LabRole`, không tạo IAM):**
  - `scripts/common.sh`: tự động kiểm tra region hợp lệ (`us-east-1`/`us-west-2`) và lấy Account ID động qua `aws sts get-caller-identity`.
  - `scripts/check_lab_limits.sh`: kiểm thử sớm `LabRole`, `rekognition detect-protective-equipment` (với ảnh probe `data/probe/probe_blank.jpg`), `s3`, `dynamodb`, `sns`, `lambda`, `apigateway`/`apigatewayv2`, `events`/`scheduler` và `cloudwatch logs`.
  - `infra/init_foundation.sh`: script idempotent khởi tạo S3, DynamoDB, SNS, bật mã hóa, Block Public Access và gắn đủ tag `Project=PPE-Safety-Monitoring`, `Owner=24110324`.
  - `scripts/test.sh` & `scripts/cleanup.sh`: kiểm thử xác minh tài nguyên nền tảng và dọn dẹp sạch tài nguyên (làm rỗng S3 trước khi xóa) sau phiên làm việc.
  - Ghi nhận nhật ký công việc (`docs/worklog.md`), khai báo AI (`docs/AI_USAGE.md`) và bảng theo dõi chi phí (`docs/cost.md`).

> *(Lưu ý trước khi nộp: sinh viên chạy `./scripts/check_lab_limits.sh`, `./infra/init_foundation.sh`, `./scripts/test.sh` trên AWS Learner Lab thật, chụp đủ ảnh bằng chứng rồi cập nhật xác nhận kết quả thực tế nếu có phát sinh hạn chế).*

### 3. Phân công và số giờ
| Thành viên | Vai trò/Công việc | Số giờ |
|---|---|---:|
| 24110324 (Trưởng nhóm) | Nghiên cứu dịch vụ AWS, thiết kế kiến trúc & sơ đồ, khởi tạo repo Git, triển khai script nền tảng S3/DynamoDB/SNS trên Learner Lab và chụp bằng chứng. | *(sinh viên tự điền, tối thiểu 8 giờ)* |
| 24110260 | Nghiên cứu thiết kế schema DynamoDB + GSI, chuẩn hóa cấu trúc dữ liệu mẫu `/data`, chạy kiểm thử xác minh (`test.sh`), kiểm tra tag/bảo mật và tổng hợp báo cáo tuần 1. | *(sinh viên tự điền, tối thiểu 8 giờ)* |

### 4. Bằng chứng
Thư mục lưu bằng chứng: `docs/evidence/week1/` (mỗi ảnh chụp AWS Console/CLI hiển thị rõ Account ID, Region `us-east-1` và thời gian):
- [x] `docs/architecture-diagram.png` — Sơ đồ kiến trúc tổng thể hệ thống.
- [ ] `docs/evidence/week1/01-check-lab-limits.png` — Kết quả chạy `./scripts/check_lab_limits.sh` kèm `date`, Account ID, Region `us-east-1`.
- [ ] `docs/evidence/week1/02-init-foundation-cli.png` — Kết quả chạy `./infra/init_foundation.sh`.
- [ ] `docs/evidence/week1/03-s3-console.png` — S3 Console hiển thị bucket, 3 prefix (`incoming/`, `processed/`, `dashboard/`) và Tags.
- [ ] `docs/evidence/week1/04-dynamodb-console.png` — DynamoDB Console hiển thị bảng `ppe-violations`, khóa chính, GSI `event-date-index` và Tags.
- [ ] `docs/evidence/week1/05-sns-console.png` — SNS Console hiển thị topic `ppe-safety-alerts`, Subscription `Confirmed` và Tags.
- [ ] `docs/evidence/week1/06-test-foundation.png` — Kết quả chạy `./scripts/test.sh`.

*(Đánh dấu `[x]` sau khi sinh viên chụp đủ ảnh thực tế trên AWS Learner Lab).*

### 5. Khó khăn và cách giải quyết
- **Giới hạn IAM trên AWS Academy Learner Lab:** Không được phép tạo IAM User/Role mới. Nhóm thiết kế toàn bộ script sử dụng sẵn `arn:aws:iam::<ACCOUNT_ID>:role/LabRole` và lấy `ACCOUNT_ID` động từ `aws sts get-caller-identity` thay vì hardcode.
- **Credential tạm thời (~4 giờ/phiên) và giới hạn ngân sách:** Đã cấu hình `.gitignore` loại trừ hoàn toàn `.env` và credentials, chọn kiến trúc 100% serverless (DynamoDB `PAY_PER_REQUEST`, không dùng EC2 cố định) và viết sẵn `scripts/cleanup.sh` dọn sạch tài nguyên sau mỗi phiên.
- **Khác biệt API S3 theo Region:** Tại `us-east-1`, lệnh `aws s3api create-bucket` không chấp nhận tham số `LocationConstraint=us-east-1`. Script `infra/init_foundation.sh` đã rẽ nhánh xử lý riêng cho `us-east-1` và `us-west-2`.
- **Rủi ro hạn chế một số API trong Learner Lab (như EventBridge Scheduler hoặc S3 Public Policy):** Đã xây dựng `scripts/check_lab_limits.sh` để kiểm tra sớm ngay từ Tuần 1 và chuẩn bị phương án dự phòng trong `docs/architecture.md`.

### 6. Khai báo sử dụng AI
- **Câu hỏi khai báo AI trên hệ thống:** Chọn **Có**.
- **Phần AI hỗ trợ (Antigravity):** Hỗ trợ rà soát cấu trúc repo, phác thảo tài liệu kiến trúc (`docs/architecture.md`), vẽ sơ đồ kiến trúc, sinh khung các script AWS CLI (`check_lab_limits.sh`, `init_foundation.sh`, `test.sh`, `cleanup.sh`) và định dạng mẫu báo cáo tuần.
- **Phần sinh viên tự thực hiện và kiểm chứng:** Xác định yêu cầu đề bài và tham số cấu hình, tự thiết lập credential AWS Learner Lab, trực tiếp chạy triển khai & kiểm thử trên tài khoản AWS thật, xác nhận email SNS, đối chiếu từng dịch vụ trên AWS Console, chụp ảnh bằng chứng và nắm rõ ý nghĩa từng câu lệnh/cấu hình để giải thích khi vấn đáp. Chi tiết lưu tại `docs/AI_USAGE.md`.

### 7. Kế hoạch tuần tới (Tuần 2)
- Xây dựng và triển khai AWS Lambda `detect_ppe` (Python 3.12, `boto3`, dùng `LabRole`) kích hoạt bởi sự kiện S3 `ObjectCreated` trên `incoming/`.
- Tích hợp `rekognition.detect_protective_equipment` kiểm tra `HEAD_COVER`, `FACE_COVER`, `HAND_COVER`, tính vi phạm theo từng người, ghi DynamoDB và gửi cảnh báo SNS khi có vi phạm.
- Xây dựng Lambda `simulator` (hoặc script giả lập camera theo EventBridge/local) tải ảnh mẫu cho các khu vực `area-A`, `area-B`, `area-C`.
- Bổ sung xử lý lỗi (ảnh không có người, sai định dạng, retry) và log JSON có cấu trúc; viết kịch bản kiểm thử từng thành phần vào `scripts/test.sh` và hoàn thiện báo cáo Tuần 2.
