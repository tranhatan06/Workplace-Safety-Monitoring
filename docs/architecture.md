# Kiến trúc hệ thống — Workplace Safety Monitoring (PPE Detection)

## 1. Tổng quan bài toán & Mục tiêu thiết kế

Hệ thống **Workplace Safety Monitoring: Detecting Personal Protective Equipment (PPE)** tự động kiểm tra việc trang bị đồ bảo hộ lao động (**mũ bảo hộ**, **khẩu trang**, **găng tay**) từ hình ảnh công trường theo từng khu vực (`area-A`, `area-B`, `area-C`), lưu trữ lịch sử vi phạm, gửi cảnh báo email tức thời và hiển thị thống kê trên dashboard web.

### Ràng buộc môi trường AWS Academy Learner Lab
Mọi quyết định thiết kế đều tuân thủ nghiêm ngặt giới hạn của AWS Academy Learner Lab:
- **Region:** `us-east-1` (chỉ được phép dùng `us-east-1` hoặc `us-west-2`).
- **IAM:** Không tạo IAM User hay IAM Role mới; toàn bộ dịch vụ/Lambda dùng sẵn `arn:aws:iam::<ACCOUNT_ID>:role/LabRole`.
- **Chi phí & Phiên làm việc:** Ngân sách giới hạn và credential tạm thời (~4 giờ/phiên) -> ưu tiên **100% Serverless** (trả tiền theo lượt gọi, chi phí idle ~0 USD) và có script `cleanup.sh` dọn dẹp tài nguyên sau mỗi phiên.
- **Gắn nhãn bắt buộc (Tagging):** Mọi tài nguyên đều gắn 2 tag:
  - `Project = PPE-Safety-Monitoring`
  - `Owner = 24110324`

---

## 2. Sơ đồ kiến trúc tổng thể

> Các phiên bản sơ đồ lưu trong thư mục `/docs`:
> - Hình ảnh PNG (đính kèm báo cáo): [architecture-diagram.png](./architecture-diagram.png)
> - Mã nguồn Mermaid: [architecture-diagram.mmd](./architecture-diagram.mmd)
> - File chỉnh sửa Draw.io: [architecture-diagram.drawio](./architecture-diagram.drawio)

```mermaid
flowchart LR
    subgraph SIM["1. Nguồn ảnh giả lập Camera"]
        EB["Amazon EventBridge\n(hoặc Script Local)"]
        LSIM["AWS Lambda\nsimulator"]
        EB -->|Trigger định kỳ / thủ công| LSIM
    end

    subgraph AWS["AWS Cloud (Region: us-east-1 | Role: LabRole)"]
        subgraph S3BOX["Amazon S3 Bucket: ppe-safety-monitoring-ACCOUNT-us-east-1"]
            IN["incoming/{area_id}/\nẢnh mới từ camera"]
            PROC["processed/\nMetadata / ảnh đã xử lý"]
            DASH["dashboard/\nWeb tĩnh HTML/JS/Chart.js"]
        end

        LDET["AWS Lambda\ndetect_ppe (Python 3.12)"]
        REK["Amazon Rekognition\nDetectProtectiveEquipment\n(HEAD / FACE / HAND_COVER)"]
        DDB[("Amazon DynamoDB\nTable: ppe-violations\nPK: area_id | SK: timestamp\nGSI: event-date-index")]
        SNS["Amazon SNS\nTopic: ppe-safety-alerts"]
        APIGW["Amazon API Gateway\nGET /stats\nGET /violations?area=..."]
        LAPI["AWS Lambda\napi_stats (Python 3.12)"]
        CW["Amazon CloudWatch\nLogs, Metrics, Alarms"]
    end

    EMAIL["Email quản lý an toàn\n(SNS Subscription)"]
    USER["Trình duyệt người dùng\n(Dashboard thống kê)"]

    LSIM -->|PutObject| IN
    IN -->|S3 ObjectCreated Event| LDET
    LDET -->|DetectProtectiveEquipment| REK
    REK -->|JSON kết quả PPE| LDET
    LDET -->|PutItem vi phạm / kết quả| DDB
    LDET -->|Lưu kết quả JSON| PROC
    LDET -->|Publish khi có vi phạm| SNS
    SNS -->|Gửi Email cảnh báo| EMAIL

    USER -->|Mở giao diện| DASH
    USER -->|HTTPS API + CORS| APIGW
    APIGW --> LAPI
    LAPI -->|Query theo area / GSI date| DDB

    LDET -.->|Structured JSON Logs| CW
    LAPI -.->|Structured JSON Logs| CW
    LSIM -.->|Structured JSON Logs| CW
```

---

## 3. Vai trò từng dịch vụ AWS & Lý do lựa chọn

| Dịch vụ AWS | Vai trò trong hệ thống | Lý do lựa chọn (so với phương án thay thế) |
|---|---|---|
| **Amazon S3** | Lưu ảnh đầu vào (`incoming/`), kết quả sau xử lý (`processed/`) và giao diện tĩnh (`dashboard/`); phát sự kiện `ObjectCreated` để kích hoạt xử lý ảnh. | Độ bền 11 số 9, chi phí rất thấp, tích hợp native với S3 Event Notification -> Lambda và Rekognition đọc trực tiếp từ S3 (không cần tải file vào bộ nhớ Lambda). |
| **AWS Lambda** | Chạy 3 hàm serverless: `simulator` (giả lập camera), `detect_ppe` (xử lý ảnh & gọi Rekognition), `api_stats` (truy vấn thống kê). | Không cần quản trị EC2, chi phí bằng 0 khi không có request, dễ đóng gói bằng Python `boto3`, sử dụng trực tiếp `LabRole` có sẵn. |
| **Amazon Rekognition** | Gọi API `DetectProtectiveEquipment` để nhận diện người và kiểm tra `HEAD_COVER` (mũ), `FACE_COVER` (khẩu trang), `HAND_COVER` (găng tay) kèm độ tin cậy (confidence). | Dịch vụ AI/ML được quản lý sẵn, độ chính xác cao cho bài toán PPE mà không cần thuê GPU EC2 (vượt giới hạn Learner Lab) hay tự huấn luyện mô hình từ đầu. |
| **Amazon DynamoDB** | Lưu lịch sử kiểm tra và vi phạm PPE theo khu vực (`area_id`) và thời gian (`timestamp`). | Serverless NoSQL, chế độ `PAY_PER_REQUEST` không phát sinh phí cố định khi nhàn rỗi, truy vấn nhanh theo khu vực và theo ngày qua GSI, hỗ trợ TTL tự xóa dữ liệu cũ. |
| **Amazon SNS** | Gửi email cảnh báo ngay khi phát hiện công nhân thiếu đồ bảo hộ. | Tích hợp trực tiếp với Lambda qua `sns:Publish`, cơ chế pub/sub dễ mở rộng sang SMS/Slack/SQS mà không sửa logic xử lý chính. |
| **Amazon API Gateway** | Cung cấp REST/HTTP API công khai có kiểm soát (`GET /stats`, `GET /violations?area=...`) cho dashboard. | Hỗ trợ HTTPS mặc định, cấu hình CORS và throttling chống gọi quá tải, kết nối trực tiếp vào Lambda `api_stats`. |
| **EventBridge / Local Script** | Kích hoạt `simulator` định kỳ để giả lập luồng ảnh từ camera công trường. | Tách rời cơ chế lập lịch khỏi logic xử lý ảnh. Trong Learner Lab có thể tắt lịch khi không demo hoặc chạy script local để tiết kiệm chi phí. |
| **Amazon CloudWatch** | Thu thập log JSON từ Lambda, theo dõi lỗi và cảnh báo khi số vi phạm bất thường (triển khai chi tiết ở Giai đoạn 3). | Tích hợp sẵn với Lambda và API Gateway, không cần cài đặt agent. |

---

## 4. Luồng dữ liệu chi tiết (Data Flow)

### Luồng A — Thu nhận ảnh, phát hiện PPE và cảnh báo vi phạm
1. **Giả lập camera:** `lambda_simulator` (hoặc script local) chọn ảnh mẫu thuộc một khu vực (`area-A`, `area-B`, hoặc `area-C`) và tải lên S3 với khóa:
   `incoming/<area_id>/<YYYYMMDDTHHMMSSZ>_<image_id>.jpg`
2. **Kích hoạt xử lý:** S3 phát sự kiện `s3:ObjectCreated:*` cho prefix `incoming/`, tự động gọi `lambda_detect_ppe`.
3. **Phân tích AI/ML:** `lambda_detect_ppe` kiểm tra định dạng tệp hợp lệ (`.jpg`, `.jpeg`, `.png`), sau đó gọi `rekognition.detect_protective_equipment` với:
   - `Image={"S3Object": {"Bucket": bucket, "Name": key}}`
   - `SummarizationAttributes={"MinConfidence": 80, "RequiredEquipmentTypes": ["FACE_COVER", "HAND_COVER", "HEAD_COVER"]}`
4. **Tính toán vi phạm:** Lambda duyệt danh sách `Persons` từ phản hồi Rekognition:
   - Đếm tổng số người (`person_count`).
   - Với mỗi người, kiểm tra từng loại PPE bắt buộc (`HEAD_COVER`, `FACE_COVER`, `HAND_COVER`) có được phát hiện trên bộ phận tương ứng (`HEAD`, `FACE`, `LEFT_HAND`/`RIGHT_HAND`) với confidence đạt ngưỡng hay không.
   - Tổng hợp số người vi phạm, số lượt thiếu từng loại thiết bị, độ tin cậy trung bình.
5. **Lưu trữ:** Ghi bản ghi vào DynamoDB bảng `ppe-violations` và lưu bản sao JSON kết quả vào prefix `processed/` trên S3.
6. **Cảnh báo:** Nếu có ít nhất 1 vi phạm (`violation_count > 0`), Lambda gọi `sns.publish` gửi thông điệp chứa: khu vực (`area_id`), thời gian, số người vi phạm, chi tiết thiếu loại PPE nào và đường dẫn ảnh S3 (presigned URL hoặc S3 URI).

### Luồng B — Truy vấn thống kê và hiển thị Dashboard
1. Người dùng truy cập giao diện tĩnh Dashboard (HTML/JS + Chart.js).
2. Frontend gửi yêu cầu HTTPS tới API Gateway:
   - `GET /stats` (có thể kèm `?date=YYYY-MM-DD`): tổng hợp vi phạm theo khu vực, theo loại PPE thiếu và theo khung giờ.
   - `GET /violations?area=area-A&limit=20`: liệt kê chi tiết các sự kiện vi phạm mới nhất của khu vực.
3. API Gateway chuyển yêu cầu đến `lambda_api_stats`.
4. `lambda_api_stats` truy vấn DynamoDB (dùng `Query` trên Partition Key `area_id` hoặc GSI `event-date-index`) và trả về JSON có header CORS hợp lệ.

---

## 5. Thiết kế chi tiết tài nguyên nền tảng (Giai đoạn 1)

### 5.1. Amazon S3 Bucket
- **Quy ước đặt tên:** `ppe-safety-monitoring-<ACCOUNT_ID>-<REGION>`
  *(Ghép `<ACCOUNT_ID>` động từ `aws sts get-caller-identity` để đảm bảo duy nhất toàn cầu mà không hardcode Account ID vào source code).*
- **Cấu trúc Prefix:**
  - `incoming/area-A/`, `incoming/area-B/`, `incoming/area-C/`: vùng nhận ảnh mới từ camera giả lập.
  - `processed/`: lưu kết quả phân tích JSON (và ảnh tham chiếu nếu cần).
  - `dashboard/`: chứa file tĩnh giao diện thống kê (Giai đoạn 3).
- **Bảo mật nền tảng:**
  - Bật mặc định mã hóa phía server **SSE-S3 (`AES256`)**.
  - Bật **Block Public Access** cho bucket trong Giai đoạn 1 (ở Giai đoạn 3 sẽ cân nhắc chỉ mở đọc tĩnh cho dashboard hoặc phục vụ an toàn theo phạm vi Learner Lab cho phép).

### 5.2. Amazon DynamoDB Table
- **Tên bảng:** `ppe-violations`
- **Chế độ tính phí:** `PAY_PER_REQUEST` (On-Demand) — tối ưu chi phí cho đồ án có lưu lượng thấp và không liên tục.
- **Mã hóa:** Mặc định AWS-owned KMS key (encryption at rest luôn bật).
- **Khóa chính (Primary Key):**
  - Partition Key (`HASH`): `area_id` (`S`) — phân vùng theo khu vực công trường (`area-A`, `area-B`, `area-C`).
  - Sort Key (`RANGE`): `timestamp` (`S`) — định dạng `YYYY-MM-DDTHH:MM:SS.ffffffZ#<short_id>` giúp sắp xếp đúng thứ tự thời gian và tránh ghi đè nếu nhiều ảnh cùng giây.
- **Global Secondary Index (GSI):** `event-date-index`
  - Partition Key (`HASH`): `event_date` (`S`, định dạng `YYYY-MM-DD`)
  - Sort Key (`RANGE`): `timestamp` (`S`)
  - Projection: `ALL`
  - **Lý do dùng GSI:** API `GET /stats` cần thống kê toàn công trường theo ngày/giờ trên tất cả các `area_id`. Nếu chỉ có khóa chính `(area_id, timestamp)`, ta phải `Scan` toàn bảng hoặc chạy nhiều `Query` nối tiếp. Nhờ `event-date-index`, chỉ cần 1 lệnh `Query` theo `event_date` là lấy đủ dữ liệu ngày đó.
- **Cấu trúc thuộc tính mẫu của một Item:**

```json
{
  "area_id": "area-A",
  "timestamp": "2026-12-18T09:15:00.123456Z#a1b2c3",
  "event_date": "2026-12-18",
  "event_hour": "09",
  "image_id": "a1b2c3",
  "s3_bucket": "ppe-safety-monitoring-<ACCOUNT_ID>-us-east-1",
  "s3_key": "incoming/area-A/20261218T091500Z_a1b2c3.jpg",
  "person_count": 2,
  "compliant_count": 1,
  "violation_count": 1,
  "has_violation": true,
  "missing_head_cover": 1,
  "missing_face_cover": 1,
  "missing_hand_cover": 0,
  "missing_types": ["HEAD_COVER", "FACE_COVER"],
  "avg_confidence": 94.65,
  "details": [
    {
      "person_id": 1,
      "missing": ["HEAD_COVER", "FACE_COVER"]
    }
  ]
}
```

### 5.3. Amazon SNS Topic
- **Tên Topic:** `ppe-safety-alerts`
- **Subscription:** Giao thức `email`, địa chỉ lấy từ biến môi trường `ALERT_EMAIL` (nhóm cần bấm xác nhận link **Confirm subscription** trong email nhận được từ AWS).
- **Lý do tách biến môi trường:** Không đưa trực tiếp địa chỉ email hoặc Account ID vào script/code để dễ tái sử dụng và bảo vệ thông tin.

---

## 6. Kiểm tra hạn chế AWS Learner Lab & Phương án dự phòng

AWS Academy Learner Lab áp dụng một số giới hạn quyền trên `LabRole` và chính sách SCP. Script `scripts/check_lab_limits.sh` được thiết kế để kiểm thử sớm ở Giai đoạn 1 với từng dịch vụ:

| Dịch vụ / API kiểm tra | Rủi ro thường gặp trong Learner Lab | Phương án dự phòng tuân thủ ràng buộc |
|---|---|---|
| `rekognition:DetectProtectiveEquipment` | Hiếm khi bị chặn ở `us-east-1`; đôi khi bị giới hạn ở region khác. | Chuyển sang `us-west-2` hoặc kiểm tra fallback `detect-labels` (báo giảng viên nếu PPE API bị chặn). |
| `events` / EventBridge Scheduler | Một số bản Learner Lab hạn chế `scheduler:CreateSchedule` nhưng cho phép EventBridge Rules (`events:PutRule`). | Dùng **EventBridge Rule (`rate(5 minutes)`)** thay cho Scheduler, hoặc dùng script local `scripts/run_simulator_local.sh` để giả lập camera định kỳ tiết kiệm ngân sách. |
| `apigatewayv2` (HTTP API) vs `apigateway` (REST API) | Một số cấu hình Lab chỉ mở một trong hai hoặc giới hạn custom domain. | Kiểm tra cả `apigatewayv2` và `apigateway` trong `check_lab_limits.sh`; ưu tiên API nào được cấp quyền sẵn với `execute-api` URL mặc định. |
| `s3` Public Website Hosting | Một số lab chặn `PutBucketPolicy` public ở mức account. | Nếu bị chặn public bucket policy, chạy dashboard tĩnh local kết nối trực tiếp tới API Gateway HTTPS (hoặc dùng S3 presigned URL), giữ S3 Block Public Access bật hoàn toàn. |
| `iam:CreateRole` | **Luôn bị cấm** theo đề bài và chính sách Learner Lab. | Tuyệt đối không tạo IAM role/user; mọi lệnh tạo Lambda/SAM đều chỉ định `--role arn:aws:iam::<ACCOUNT_ID>:role/LabRole`. |
