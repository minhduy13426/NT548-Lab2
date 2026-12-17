# NT548 - Lab 2: Infrastructure as Code & CI/CD

## 1. Giới thiệu

Repository chứa mã nguồn và cấu hình thực hành Lab 2 môn NT548, tập trung vào Infrastructure as Code (IaC), tự động hóa CI/CD, kiểm thử hạ tầng, bảo mật mã nguồn và triển khai ứng dụng Microservices.

Hạ tầng được kế thừa và phát triển từ Lab 1 của nhóm.

## 2. Nội dung thực hành

| Câu | Nội dung | Công nghệ | Trọng số |
|---|---|---|---|
| 1 | Terraform CI/CD | Terraform, GitHub Actions, Checkov | 3 điểm |
| 2 | CloudFormation CI/CD | AWS CodeCommit, CodeBuild, CodePipeline, cfn-lint, Taskcat, EventBridge | 3 điểm |
| 3 | Microservices CI/CD | Jenkins, Docker, Kubernetes, SonarQube, Trivy | 4 điểm |

## 3. Cấu trúc Repository

```text
NT548-Lab2/
|-- .github/
|   `-- workflows/
|       `-- terraform.yml
|-- terraform/
|   |-- modules/
|   |   |-- vpc/
|   |   |-- nat_gateway/
|   |   |-- route_tables/
|   |   |-- security_groups/
|   |   `-- ec2/
|   |-- tests/
|   |-- backend.tf
|   |-- main.tf
|   |-- variables.tf
|   |-- outputs.tf
|   |-- versions.tf
|   `-- terraform.tfvars.example
|-- cloudformation/
|   |-- modules/
|   |-- ci/
|   |   |-- iam/
|   |   |-- codebuild-project.json
|   |   |-- codepipeline.json
|   |   |-- eventbridge-pattern.json
|   |   `-- eventbridge-targets.json
|   |-- main.yaml
|   |-- deploy.sh
|   |-- destroy.sh
|   `-- requirements-ci.txt
|-- microservices/
|   |-- frontend/
|   |-- product/
|   |-- order/
|   |-- k8s/
|   |-- Jenkinsfile
|   |-- sonar-project.properties
|   `-- README.md
|-- tests/
|   `-- verify_infra.sh
|-- .taskcat.yml
|-- buildspec.yml
|-- README-LAB1.md
`-- README.md
```

## 4. Câu 1 - Terraform CI/CD

### 4.1. Kiến trúc hạ tầng

- AWS Region: us-east-1.
- Một Availability Zone.
- VPC: 10.0.0.0/16.
- Public Subnet: 10.0.1.0/24.
- Private Subnet: 10.0.2.0/24.
- Hai EC2 t3.micro sử dụng Amazon Linux 2023.
- Internet Gateway và NAT Gateway.
- Public và Private Route Tables.
- Security Groups kiểm soát truy cập SSH.
- Terraform Remote State lưu trữ trên Amazon S3.

### 4.2. Quy trình CI/CD

```mermaid
flowchart TD
    A[GitHub Push or Pull Request] --> B[GitHub Actions]
    B --> C[Terraform Validate]
    C --> D[Terraform Test]
    D --> E[Checkov Security Scan]
    E --> F[Manual Terraform Plan]
    F --> G[Manual Terraform Apply]
    G --> H[AWS Infrastructure]
    H --> I[Infrastructure Verification]
    I --> J[Manual Terraform Destroy]
```

### 4.3. Cấu hình GitHub Actions

Secrets:

- AWS_ACCESS_KEY_ID
- AWS_SECRET_ACCESS_KEY
- AWS_SESSION_TOKEN
- SSH_PUBLIC_KEY

Variables:

- AWS_REGION
- TF_STATE_BUCKET
- ALLOWED_SSH_CIDRS

Không đưa AWS Credentials, SSH Private Key hoặc Terraform State vào GitHub.

### 4.4. Hướng dẫn thực hiện

1. Chuẩn bị AWS Credentials còn hiệu lực.
2. Tạo S3 Bucket dành riêng cho Terraform State.
3. Cấu hình GitHub Actions Secrets và Variables.
4. Push mã nguồn để chạy Validate, Test và Checkov.
5. Chọn Run workflow với action plan.
6. Kiểm tra kế hoạch triển khai.
7. Chạy action apply.
8. Kiểm tra hạ tầng trên AWS.
9. Kiểm thử SSH và kết nối Internet.
10. Chạy action destroy sau khi hoàn tất.

### 4.5. Kết quả thực nghiệm

- Terraform Validate thành công.
- Terraform Test thành công.
- Checkov thực hiện quét bảo mật và xuất báo cáo.
- Terraform Plan xác định 22 tài nguyên cần tạo.
- Terraform Apply triển khai thành công 22 tài nguyên.
- SSH Public EC2 thành công.
- SSH Private EC2 thông qua Public EC2 thành công.
- Private EC2 truy cập Internet qua NAT Gateway.
- Terraform Destroy xóa thành công 22 tài nguyên.

Checkov sử dụng chế độ báo cáo soft-fail. Các phát hiện bảo mật được ghi nhận và không được xem là đã xử lý hoàn toàn chỉ vì Pipeline thành công.

## 5. Câu 2 - AWS CloudFormation CI/CD

### 5.1. Kiến trúc hạ tầng

- AWS Region: ap-southeast-2.
- Availability Zone: ap-southeast-2a.
- VPC: 10.1.0.0/16.
- Public Subnet: 10.1.1.0/24.
- Private Subnet: 10.1.2.0/24.
- Hai EC2 t3.micro.
- Internet Gateway.
- NAT Gateway và Elastic IP.
- Route Tables và Security Groups.
- CloudFormation Nested Stacks.

Root Stack quản lý năm Nested Stacks:

- VpcStack.
- SecurityGroupsStack.
- NatGatewayStack.
- RouteTablesStack.
- Ec2Stack.

### 5.2. Kiến trúc CI/CD

```mermaid
flowchart TD
    A[Developer Git Push] --> B[AWS CodeCommit]
    B --> C[Amazon EventBridge]
    C --> D[AWS CodePipeline]
    D --> E[AWS CodeBuild]
    E --> F[cfn-lint]
    F --> G[CloudFormation Package]
    G --> H[Taskcat Integration Test]
    H --> I[Taskcat Cleanup]
    I --> J[Manual Approval]
    J --> K[AWS CloudFormation Deploy]
    K --> L[AWS Infrastructure]
```

Amazon S3 được sử dụng để lưu trữ Pipeline Artifacts, CloudFormation Templates đã đóng gói và báo cáo kiểm thử.

### 5.3. Các dịch vụ AWS

| Dịch vụ | Vai trò |
|---|---|
| CodeCommit | Quản lý mã nguồn CloudFormation |
| CodeBuild | Kiểm tra template và thực thi Taskcat |
| CodePipeline | Điều phối quy trình CI/CD |
| CloudFormation | Triển khai hạ tầng |
| EventBridge | Tự động kích hoạt Pipeline khi Push |
| Amazon S3 | Lưu trữ Artifacts |
| IAM | Phân quyền giữa các dịch vụ |
| CloudWatch Logs | Lưu nhật ký thực thi |

### 5.4. Kiểm tra CloudFormation

Cài đặt công cụ:

```bash
pip install -r cloudformation/requirements-ci.txt
```

Kiểm tra template:

```bash
cfn-lint -r ap-southeast-2 -i W3002 \
  -t cloudformation/main.yaml cloudformation/modules/*.yaml
```

Cảnh báo W3002 được loại trừ do template sử dụng đường dẫn Nested Stack tương đối trước khi thực hiện CloudFormation Package.

CodeBuild thực hiện đóng gói template vào S3 trước khi chạy Taskcat.

### 5.5. Quy trình triển khai

1. Chuẩn bị AWS Account và Region phù hợp.
2. Tạo CodeCommit Repository.
3. Chuẩn bị S3 Artifact Bucket và EC2 Key Pair.
4. Tạo IAM Roles và Policies.
5. Cấu hình CodeBuild từ buildspec.yml.
6. Cấu hình CodePipeline.
7. Cấu hình EventBridge Rule và Target.
8. Push mã nguồn hoặc khởi chạy Pipeline thủ công.
9. Thực hiện cfn-lint và Taskcat.
10. Phê duyệt Manual Approval.
11. Triển khai CloudFormation Stack.
12. Kiểm thử và dọn dẹp hạ tầng.

Các file JSON trong cloudformation/ci chứa cấu hình thực nghiệm của nhóm. Khi tái sử dụng cần thay Account ID, Region, Bucket, ARN và các tham số phù hợp.

### 5.6. Kết quả thực nghiệm

| Hạng mục | Kết quả |
|---|---|
| cfn-lint | Passed |
| Taskcat Integration Test | Passed |
| CodeBuild | Succeeded |
| CodePipeline lần 1 | Succeeded |
| CloudFormation Root và Nested Stacks | 6/6 CREATE_COMPLETE |
| Public EC2 SSH | Passed |
| Private EC2 SSH | Passed |
| Private EC2 Internet Access | HTTP/2 200 |
| NAT Gateway Verification | Passed |
| Automatic Trigger | CloudWatchEvent |
| CodeBuild lần 2 | Succeeded |
| Taskcat Cleanup lần 2 | Completed |
| Pipeline lần 2 | Stopped intentionally |

Lần chạy thứ hai được tự động kích hoạt khi Push mã nguồn lên CodeCommit. Sau khi cfn-lint và Taskcat thành công, Pipeline được chủ động dừng tại Manual Approval để tránh triển khai lại hạ tầng.

EventBridge Rule đã được tắt sau khi kiểm thử.

### 5.7. Dọn dẹp tài nguyên

```bash
aws cloudformation delete-stack \
  --stack-name nt548-lab2-cfn \
  --region ap-southeast-2

aws cloudformation wait stack-delete-complete \
  --stack-name nt548-lab2-cfn \
  --region ap-southeast-2
```

Kết quả thực nghiệm:

- Root Stack và năm Nested Stacks: DELETE_COMPLETE.
- EC2 Instances: terminated.
- NAT Gateways: deleted.
- Elastic IP: đã giải phóng.
- Taskcat Test Stacks: đã xóa.

Các dịch vụ CI/CD, S3 và nhật ký được giữ lại để đối chiếu minh chứng. Cần kiểm tra chi phí và dọn dẹp các dịch vụ còn lại khi không sử dụng.

## 6. Câu 3 - Microservices CI/CD

### 6.1. Kiến trúc ứng dụng

Ứng dụng minh họa hệ thống quản lý sản phẩm và đặt hàng gồm ba Microservices độc lập:

- Frontend Service: giao diện người dùng.
- Product Service: cung cấp danh sách sản phẩm.
- Order Service: tiếp nhận yêu cầu đặt hàng.

```mermaid
flowchart LR
    A[User Browser] --> B[Frontend Service]
    B --> C[Product Service]
    B --> D[Order Service]
```

Mỗi Service có mã nguồn Python, Unit Tests, Dockerfile và cấu hình triển khai Kubernetes riêng.

Ứng dụng được xây dựng nhằm minh họa quy trình CI/CD, không phải hệ thống thương mại điện tử hoàn chỉnh và chưa có lưu trữ đơn hàng lâu dài.

### 6.2. Công nghệ sử dụng

- Python và Flask.
- GitHub.
- Jenkins.
- Docker.
- Kubernetes và Minikube.
- SonarQube.
- Trivy.
- Pytest và Coverage.

### 6.3. Jenkins Pipeline

```mermaid
flowchart TD
    A[Checkout] --> B[Unit Test and Coverage]
    B --> C[SonarQube Analysis]
    C --> D[Quality Gate]
    D --> E[Release SonarQube Resources]
    E --> F[Docker Build]
    F --> G[Trivy Security Scan]
    G --> H[Start Kubernetes]
    H --> I[Load Docker Images]
    I --> J[Kubernetes Deploy]
    J --> K[Smoke Test]
```

Jenkins sử dụng Windows Agent để thực hiện các bước kiểm thử, build Docker Images và triển khai lên Minikube.

### 6.4. Cấu hình Jenkins

- Pipeline Name: NT548-Microservices-CICD.
- SCM: Git.
- Branch: main.
- Script Path: microservices/Jenkinsfile.
- Agent Label: windows.
- SonarQube Project Key: nt548-lab2-microservices.
- SonarQube Credential ID: sonarqube-token.

Không lưu Jenkins Agent Secret hoặc SonarQube Token trong Repository.

### 6.5. Kết quả kiểm thử

| Service | Unit Tests | Coverage |
|---|---|---|
| Product | 2/2 Passed | 100% |
| Order | 3/3 Passed | 100% |
| Frontend | 4/4 Passed | 85% |
| Tổng cộng | 9/9 Passed | 91.3% |

Kết quả phân tích SonarQube:

- Quality Gate: Passed.
- Overall Coverage: 91.3%.
- Code Duplication: 0%.
- Reliability Rating: A.
- Maintainability Rating: A.
- Security Rating: D, còn phát hiện cần xử lý.

Kết quả Trivy:

- Ba Docker Images được quét.
- Mỗi Image ghi nhận 60 phát hiện mức HIGH.
- Không phát hiện mức CRITICAL trong lần quét thực nghiệm.
- Trivy sử dụng chế độ báo cáo, không chặn triển khai.

Kết quả quét không đồng nghĩa ứng dụng hoàn toàn không có lỗ hổng bảo mật.

### 6.6. Triển khai Kubernetes

Ba Deployment được triển khai từ thư mục microservices/k8s:

- frontend.yaml
- product.yaml
- order.yaml

Kiểm tra trạng thái:

```bash
kubectl --context=minikube get deployments
kubectl --context=minikube get pods
kubectl --context=minikube get services
```

Truy cập ứng dụng:

```bash
kubectl --context=minikube port-forward deployment/frontend 8082:5000
```

Mở trình duyệt:

http://127.0.0.1:8082

### 6.7. Kết quả triển khai

- Unit Tests thành công.
- SonarQube Analysis thành công.
- Quality Gate Passed.
- Build thành công ba Docker Images.
- Trivy Security Scan đã thực hiện.
- Ba Microservices hoạt động trên Kubernetes.
- Smoke Test được thực hiện.
- Frontend hiển thị danh sách sản phẩm.
- Chức năng đặt hàng hoạt động.
- Tối ưu tài nguyên và Health Probes của Frontend để tăng độ ổn định.

### 6.8. Dừng môi trường thực hành

Sau khi hoàn thành kiểm thử:

```bash
minikube stop
docker stop nt548-jenkins
```

Nếu SonarQube vẫn đang chạy:

```bash
docker stop nt548-sonarqube
```

Giữ lại Docker Volumes nếu cần tiếp tục sử dụng Jenkins và SonarQube.

## 7. Tổng kết

| Nội dung | Kết quả |
|---|---|
| Terraform CI/CD | Hoàn thành triển khai và kiểm thử |
| CloudFormation CI/CD | Hoàn thành triển khai và kiểm thử |
| Microservices CI/CD | Hoàn thành triển khai và kiểm thử |
| Automatic Trigger | Đã kiểm thử thành công |
| AWS Infrastructure Cleanup | Hoàn thành |
| Source Code Management | GitHub và AWS CodeCommit |

Lab 2 minh họa quy trình tự động hóa từ quản lý mã nguồn, kiểm thử, phân tích bảo mật, đóng gói đến triển khai hạ tầng và ứng dụng.

Các cấu hình được xây dựng phục vụ thực hành. Khi sử dụng trong môi trường Production cần tiếp tục hoàn thiện IAM Least Privilege, quản lý Secrets, Security Gates, giám sát, lưu trữ dữ liệu và khả năng phục hồi hệ thống.

## 8. Tài liệu tham khảo

- Terraform: https://developer.hashicorp.com/terraform
- GitHub Actions: https://docs.github.com/actions
- Checkov: https://www.checkov.io/
- AWS CloudFormation: https://docs.aws.amazon.com/cloudformation/
- AWS CodePipeline: https://docs.aws.amazon.com/codepipeline/
- AWS CodeBuild: https://docs.aws.amazon.com/codebuild/
- Amazon EventBridge: https://docs.aws.amazon.com/eventbridge/
- Taskcat: https://github.com/aws-ia/taskcat
- Jenkins: https://www.jenkins.io/doc/
- Docker: https://docs.docker.com/
- Kubernetes: https://kubernetes.io/docs/
- SonarQube: https://docs.sonarsource.com/
- Trivy: https://trivy.dev/
- Source Lab 1: https://github.com/DaoDuy226/NT548-Lab1
- Tham khảo phương pháp CI/CD: https://github.com/Huy99-gif/NT548-Lab2