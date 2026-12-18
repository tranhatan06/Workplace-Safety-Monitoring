# Workplace Safety Monitoring — Detecting PPE on AWS

Đồ án môn **Cloud Computing (đợt 2, HK1 2026–2027)** — Trường Đại học Sư phạm Kỹ thuật TP.HCM (HCMUTE).  
- **Giảng viên hướng dẫn:** Huỳnh Xuân Phụng  
- **Nhóm sinh viên:** `24110324` (Trưởng nhóm), `24110260`  
- **Môi trường triển khai:** AWS Academy Learner Lab (`us-east-1`, IAM `LabRole`)

## 1. Giới thiệu
Hệ thống tự động kiểm tra trang bị bảo hộ lao động (**mũ bảo hộ `HEAD_COVER`**, **khẩu trang `FACE_COVER`**, **găng tay `HAND_COVER`**) từ luồng ảnh giả lập camera công trường theo từng khu vực (`area-A`, `area-B`, `area-C`):

`Camera Simulator -> S3 (incoming/) -> Lambda (detect_ppe) -> Amazon Rekognition PPE -> DynamoDB + SNS Email Alert -> API Gateway -> Dashboard thống kê`

Xem chi tiết thiết kế tại [docs/architecture.md](docs/architecture.md) và sơ đồ [docs/architecture-diagram.png](docs/architecture-diagram.png).

## 2. Cấu trúc thư mục
```text
.
├── infra/                  # Script / template khởi tạo hạ tầng AWS (dùng LabRole)
│   └── init_foundation.sh  # Khởi tạo S3, DynamoDB, SNS và gắn tag bắt buộc
├── src/                    # Mã nguồn các hàm Lambda và Dashboard
│   ├── lambda_detect_ppe/  # (Giai đoạn 2) Xử lý ảnh S3 -> Rekognition -> DynamoDB + SNS
│   ├── lambda_simulator/   # (Giai đoạn 2) Giả lập camera công trường
│   ├── lambda_api_stats/   # (Giai đoạn 3) API thống kê vi phạm
│   └── dashboard/          # (Giai đoạn 3) Giao diện web tĩnh + Chart.js
├── data/                   # Ảnh mẫu test theo khu vực (area-A, area-B, area-C) & probe
├── scripts/                # Script vận hành: kiểm tra Lab, deploy, test, cleanup
│   ├── common.sh           # Tải .env, kiểm tra region, lấy Account ID động
│   ├── check_lab_limits.sh # Kiểm tra sớm quyền/hạn chế dịch vụ trên Learner Lab
│   ├── deploy.sh           # Triển khai toàn bộ (mở rộng dần qua các giai đoạn)
│   ├── test.sh             # Kiểm thử tài nguyên và API
│   └── cleanup.sh          # Dọn sạch tài nguyên sau phiên làm việc
├── docs/                   # Kiến trúc, sơ đồ, báo cáo tuần, AI_USAGE, worklog, cost, bằng chứng
├── .env.example            # Mẫu biến môi trường (KHÔNG commit .env thật)
└── .gitignore              # Loại trừ credential, .env, file tạm và build artifacts
```

## 3. Ràng buộc AWS Academy Learner Lab
- **Region:** chỉ `us-east-1` (mặc định) hoặc `us-west-2`.
- **IAM:** KHÔNG tạo IAM User/Role mới; chỉ dùng `arn:aws:iam::<ACCOUNT_ID>:role/LabRole`.
- **Tags bắt buộc trên mọi resource:** `Project=PPE-Safety-Monitoring`, `Owner=24110324`.
- **Bảo mật credential:** KHÔNG bao giờ commit `~/.aws/credentials`, session token, Account ID hay `.env`.
- **Tiết kiệm chi phí:** Chạy `./scripts/cleanup.sh` sau khi kết thúc phiên làm việc/chụp bằng chứng.

## 4. Hướng dẫn chạy lại từ đầu (Giai đoạn 1 — Nền tảng)

### Bước 1: Chuẩn bị môi trường trên máy cá nhân
1. Cài đặt **AWS CLI v2** (`aws --version`) và mở terminal Bash (Linux/macOS hoặc Git Bash/WSL trên Windows).
2. Khởi động AWS Academy Learner Lab -> chọn **AWS Details** -> **AWS CLI: Show** -> dán nội dung vào `~/.aws/credentials`.
3. Clone repo và tạo file cấu hình cục bộ `.env`:
   ```bash
   git clone https://github.com/tranhatan06/Workplace-Safety-Monitoring.git
   cd Workplace-Safety-Monitoring
   cp .env.example .env
   ```
   Kiểm tra lại biến `ALERT_EMAIL` và `AWS_REGION=us-east-1` trong `.env`.

### Bước 2: Kiểm tra hạn chế dịch vụ của Learner Lab
```bash
./scripts/check_lab_limits.sh
```
Script sẽ kiểm tra `sts get-caller-identity`, `LabRole`, `rekognition detect-protective-equipment`, `s3`, `dynamodb`, `sns`, `lambda`, `apigateway`/`apigatewayv2`, `events`/`scheduler`, `cloudwatch logs`.

### Bước 3: Khởi tạo tài nguyên nền tảng (S3, DynamoDB, SNS)
```bash
./infra/init_foundation.sh
```
*(Hoặc chạy `./scripts/deploy.sh` để chạy cả kiểm tra lẫn khởi tạo).*

Sau khi chạy xong, mở hộp thư email đã cấu hình trong `ALERT_EMAIL` và bấm **Confirm subscription** trong email từ AWS Notifications.

### Bước 4: Kiểm thử tài nguyên nền tảng
```bash
./scripts/test.sh
# Tuỳ chọn: gửi thử 1 email cảnh báo SNS sau khi đã Confirm subscription
./scripts/test.sh --publish-sns
```

### Bước 5: Dọn dẹp tài nguyên sau phiên làm việc
```bash
./scripts/cleanup.sh
```

## 5. Tài liệu dự án
- Kiến trúc hệ thống: [docs/architecture.md](docs/architecture.md)
- Báo cáo tuần: [docs/weekly/week-1.md](docs/weekly/week-1.md)
- Nhật ký sử dụng AI: [docs/AI_USAGE.md](docs/AI_USAGE.md)
- Nhật ký làm việc nhóm: [docs/worklog.md](docs/worklog.md)
- Theo dõi chi phí: [docs/cost.md](docs/cost.md)