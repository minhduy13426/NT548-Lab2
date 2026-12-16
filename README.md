# NT548 Lab 2 — bản khởi đầu Câu 1

Nguồn nền tảng: DaoDuy226/NT548-Lab1 (ZIP nhóm cung cấp). Tham khảo phương pháp CI/CD: Huy99-gif/NT548-Lab1 và NT548-Lab2; báo cáo PDF 23 trang dùng để đối chiếu thao tác. Không thay thế module hạ tầng của nhóm. Bản này triển khai phần mã nguồn Câu 1; CloudFormation Lab 1 được giữ nguyên, chưa bổ sung CI/CD Câu 2 và ứng dụng Câu 3.

## 1. Chuẩn bị
- AWS Academy: Start Lab, kiểm tra ngân sách và Region được cấp. Không gửi credentials vào chat, không commit credentials.
- Tạo repo GitHub mới (private), nhánh main. Push thư mục dự án, không push file .zip.
- Tạo SSH key trên Windows: `ssh-keygen -t ed25519 -f "$HOME/.ssh/nt548-lab2"` (giữ private key trên máy).
- Lấy IP Internet của máy: `Invoke-RestMethod https://checkip.amazonaws.com`.
- Tạo S3 bucket riêng để chứa state trong Region đã chọn; bật Block all public access, versioning, mã hóa SSE-S3. Không dùng lại state Lab 1.
- Settings > Secrets and variables > Actions: secrets `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN` (AWS Details trong Learner Lab), `SSH_PUBLIC_KEY` (nội dung file .pub, không phải private key). Variables: `AWS_REGION`, `TF_STATE_BUCKET`, `ALLOWED_SSH_CIDRS` (JSON ví dụ `["203.0.113.25/32"]`, thay bằng IP thực).
- Settings > Environments: tạo `aws-lab`, nếu hỗ trợ thì cấu hình required reviewers.

## 2. Chạy Câu 1
Push/PR tự chạy validate, terraform test (mock provider) và Checkov. Checkov đang ở report mode giống PDF: kết quả FAILED vẫn được ghi nhận và không chặn deploy; cần đọc báo cáo, sửa hoặc giải thích từng lỗi trước khi apply. Không tuyên bố scan pass nếu có FAILED. Có thể bỏ `--soft-fail` sau khi xử lý lỗi.
Actions > Terraform CI/CD - Lab 2 > Run workflow > plan. Kiểm tra plan; chọn apply trong lần chạy riêng khi đã sẵn sàng. Workflow luôn lập plan mới trước apply, không lưu state hoặc plan dưới dạng artifact. Các token tạm có thể hết hạn: cập nhật đủ ba secrets trước mỗi phiên cần thiết.

## 3. Minh chứng
Chụp Learner Lab, danh sách secrets (chỉ tên), workflow validate/test, Checkov (kết quả thực), plan/apply, VPC resource map, route tables, NAT, EC2, security groups và kiểm thử SSH. SSH public: `ssh -i ~/.ssh/nt548-lab2 ec2-user@PUBLIC_IP`. SSH private qua bastion: `ssh -i ~/.ssh/nt548-lab2 -o ProxyCommand="ssh -i ~/.ssh/nt548-lab2 -W %h:%p ec2-user@PUBLIC_IP" ec2-user@PRIVATE_IP`. Thay IP từ output. Outputs SSH kế thừa Lab 1 có thể dùng đường dẫn key cũ; thay bằng key thực tế.

## 4. Dọn tài nguyên
Actions > Run workflow > destroy sau khi thu thập minh chứng; phải dùng đúng Region, bucket, biến và token còn hiệu lực. Kiểm tra AWS Console xác nhận NAT, EC2, EIP đã xóa. Không xóa bucket state trước khi destroy thành công. Nếu pipeline thất bại, kiểm tra state và tài nguyên còn lại trước khi thử lại.

## 5. Trạng thái kiểm thử
Chưa thực thi Terraform, Checkov hoặc AWS trong môi trường thật; cần xác nhận bằng kết quả Actions. Không có Flow Logs/KMS ngoài đề bài trong bản này để tránh tăng quyền và chi phí. README-LAB1.md lưu hướng dẫn gốc.
