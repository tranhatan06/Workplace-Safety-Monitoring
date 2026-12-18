# Dữ liệu ảnh mẫu (`/data`)

Thư mục này chứa ảnh công trường dùng để kiểm thử pipeline phát hiện đồ bảo hộ lao động (PPE: mũ bảo hộ, khẩu trang, găng tay).

## Quy ước tổ chức thư mục
```text
data/
├── area-A/     # Ảnh mẫu khu vực A (ví dụ: khu thi công thô)
├── area-B/     # Ảnh mẫu khu vực B (ví dụ: khu hàn/cơ khí)
├── area-C/     # Ảnh mẫu khu vực C (ví dụ: khu kho bãi/vận chuyển)
└── probe/      # Ảnh nhỏ dùng cho script kiểm tra API Rekognition ở Giai đoạn 1
```

## Nguồn ảnh hợp lệ
- Ảnh công khai (Creative Commons / Unsplash / Pexels / dataset công khai về PPE) ghi rõ nguồn trong báo cáo.
- Hoặc ảnh tự chụp giả lập (đội/không đội mũ bảo hộ, đeo/không đeo khẩu trang, mang/không mang găng tay).
- Kích thước khuyến nghị: định dạng `.jpg` hoặc `.png`, dung lượng < 5 MB (giới hạn Rekognition DetectProtectiveEquipment là 5 MB nếu truyền bytes trực tiếp, 15 MB nếu đọc từ S3), giữ nhỏ (~100–500 KB) để tiết kiệm băng thông và thời gian xử lý.

> **Lưu ý tiết kiệm ngân sách AWS Learner Lab:** Chỉ giữ một tập nhỏ ảnh đại diện (6–12 ảnh) trong Giai đoạn 2–4 để kiểm thử đủ các trường hợp (đủ PPE, thiếu mũ, thiếu khẩu trang, thiếu găng tay, ảnh không có người, ảnh lỗi).
