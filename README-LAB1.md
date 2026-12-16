# NT548 – Bài tập thực hành 01
## Dùng Terraform và CloudFormation để quản lý và triển khai hạ tầng AWS

Repo này triển khai **cùng một kiến trúc** bằng 2 công cụ IaC:

- **Terraform**: thư mục [`terraform/`](terraform/), 5 module
- **CloudFormation**: thư mục [`cloudformation/`](cloudformation/), 5 nested stack

```
                          Internet
                             │
                    ┌────────┴────────┐
                    │ Internet Gateway│
                    └────────┬────────┘
┌─ VPC 10.0.0.0/16 ──────────┼──────────────────────────────────────────┐
│                            │                                          │
│  ┌─ Public Subnet 10.0.1.0/24 ───────────────────────────────┐        │
│  │   Public RT: 0.0.0.0/0 → IGW                              │        │
│  │                                                           │        │
│  │   [Public EC2 / Bastion]          [NAT Gateway + EIP]     │        │
│  │    SG: SSH 22 chỉ từ IP của bạn          ▲                │        │
│  └──────────┬───────────────────────────────┼────────────────┘        │
│             │ SSH (22)                      │                         │
│  ┌─ Private Subnet 10.0.2.0/24 ─────────────┼────────────────┐        │
│  │   Private RT: 0.0.0.0/0 → NAT Gateway ───┘                │        │
│  │                                                           │        │
│  │   [Private EC2]  (không có Public IP)                     │        │
│  │    SG: SSH 22 chỉ từ Public EC2 SG                        │        │
│  └───────────────────────────────────────────────────────────┘        │
│  Default Security Group: chỉ cho phép lưu lượng nội bộ (self)          │
└───────────────────────────────────────────────────────────────────────┘
```

## 1. Cấu trúc thư mục

```
.
├── terraform/
│   ├── versions.tf               # Terraform/provider version, cấu hình provider
│   ├── variables.tf              # Biến đầu vào
│   ├── main.tf                   # Root module: ghép các module
│   ├── outputs.tf
│   ├── terraform.tfvars.example
│   ├── modules/
│   │   ├── vpc/                  # VPC, Public/Private Subnet, IGW, Default SG
│   │   ├── nat_gateway/          # Elastic IP + NAT Gateway
│   │   ├── route_tables/         # Public RT (→IGW), Private RT (→NAT)
│   │   ├── security_groups/      # Public EC2 SG, Private EC2 SG
│   │   └── ec2/                  # Key pair, Public EC2, Private EC2
│   └── tests/                    # Unit test `terraform test` (mock provider)
├── cloudformation/
│   ├── main.yaml                 # Root stack gọi các nested stack
│   ├── modules/
│   │   ├── vpc.yaml
│   │   ├── nat-gateway.yaml
│   │   ├── route-tables.yaml
│   │   ├── security-groups.yaml
│   │   └── ec2.yaml
│   ├── deploy.sh                 # lint → import key → package → deploy
│   └── destroy.sh
└── tests/
    └── verify_infra.sh           # Test case kiểm tra hạ tầng thật (dùng cho cả 2 công cụ)
```

| Yêu cầu đề bài | Terraform | CloudFormation |
|---|---|---|
| VPC, Subnets, IGW, Default SG (3đ) | `modules/vpc` | `modules/vpc.yaml` |
| Route Tables (2đ) | `modules/route_tables` | `modules/route-tables.yaml` |
| NAT Gateway (1đ) | `modules/nat_gateway` | `modules/nat-gateway.yaml` |
| EC2 (2đ) | `modules/ec2` | `modules/ec2.yaml` |
| Security Groups (2đ) | `modules/security_groups` | `modules/security-groups.yaml` |

## 2. Chuẩn bị (macOS)

```bash
# Công cụ
brew tap hashicorp/tap
brew install hashicorp/tap/terraform awscli
pip3 install cfn-lint          # tuỳ chọn, để kiểm tra cú pháp CloudFormation

terraform -version             # cần >= 1.7
aws --version
```

**Cấu hình AWS credentials**

- Tài khoản AWS thường: `aws configure` (nhập Access Key, Secret Key, region `us-east-1`).
- **AWS Academy Learner Lab**: bấm *Start Lab* → *AWS Details* → *Show* ở mục AWS CLI, copy toàn bộ khối
  `[default] aws_access_key_id=... aws_secret_access_key=... aws_session_token=...` vào `~/.aws/credentials`.
  Credentials này hết hạn sau mỗi phiên lab, cần copy lại khi bắt đầu phiên mới. Dùng region `us-east-1`.

```bash
aws sts get-caller-identity    # kiểm tra đã đăng nhập đúng tài khoản
```

**Tạo SSH key dùng cho EC2**

```bash
ssh-keygen -t ed25519 -f ~/.ssh/nt548-lab1 -N ""
# tạo ra ~/.ssh/nt548-lab1 (private, giữ bí mật) và ~/.ssh/nt548-lab1.pub (public)
```

**Lấy IP public của bạn** (chỉ IP này được SSH vào Public EC2):

```bash
for i in 1 2 3 4 5 6; do curl -s https://checkip.amazonaws.com; sleep 2; done
```

Nếu IP in ra **đổi qua lại** (router có 2 đường WAN / load balancing), hãy liệt kê tất cả IP
trong `allowed_ssh_cidrs`, ví dụ `["117.5.142.43/32", "14.191.220.201/32"]`.
`deploy.sh` của CloudFormation tự phát hiện tối đa 2 IP.

## 3. Triển khai bằng Terraform

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# sửa allowed_ssh_cidrs = ["<IP_của_bạn>/32"]

terraform init                 # tải provider AWS
terraform fmt -check -recursive
terraform validate
terraform test                 # chạy 19 unit test bằng mock provider (không tạo tài nguyên, không tốn tiền)
terraform plan -out tfplan
terraform apply tfplan         # ~3-5 phút (chủ yếu chờ NAT Gateway)
terraform output
```

Kiểm tra hạ tầng thật (chạy ở thư mục gốc repo):

```bash
cd ..
./tests/verify_infra.sh terraform
```

SSH thử bằng tay:

```bash
terraform -chdir=terraform output -raw ssh_public_instance    # in ra lệnh SSH vào Public EC2
terraform -chdir=terraform output -raw ssh_private_instance   # in ra lệnh SSH vào Private EC2 qua bastion
```

Xoá hạ tầng:

```bash
terraform -chdir=terraform destroy
```

## 4. Triển khai bằng CloudFormation

CloudFormation chia module bằng **nested stack**. Template con phải nằm trên S3 nên script dùng
`aws cloudformation package` để upload `modules/*.yaml` lên một bucket S3 rồi mới `deploy`.

```bash
./cloudformation/deploy.sh                 # tự lấy IP của bạn, import key pair, tạo bucket, deploy
./tests/verify_infra.sh cloudformation     # chạy test case
./cloudformation/destroy.sh                # xoá stack
CLEANUP_ALL=1 ./cloudformation/destroy.sh  # xoá cả key pair và bucket S3
```

Có thể đổi cấu hình bằng biến môi trường, ví dụ:

```bash
AWS_REGION=us-east-1 STACK_NAME=nt548-lab1-cfn ALLOWED_SSH_CIDR=1.2.3.4/32 ./cloudformation/deploy.sh
```

> Terraform dùng VPC `10.0.0.0/16`, CloudFormation dùng `10.1.0.0/16` nên có thể chạy song song.
> Tuy vậy nên triển khai, kiểm tra, xoá lần lượt từng bên để tiết kiệm chi phí.

## 5. Test cases

### 5.1 Unit test Terraform (`terraform test`, mock provider)

| File | Kiểm tra |
|---|---|
| `tests/vpc.tftest.hcl` | CIDR + DNS của VPC; public subnet cấp Public IP; private subnet không cấp; IGW gắn vào VPC; Default SG chỉ cho phép self; CIDR sai bị từ chối |
| `tests/nat_gateway.tftest.hcl` | NAT nằm trong public subnet, dùng EIP, loại public |
| `tests/route_tables.tftest.hcl` | Public RT 0.0.0.0/0 → IGW + gắn public subnet; Private RT 0.0.0.0/0 → NAT + gắn private subnet |
| `tests/security_groups.tftest.hcl` | Public SG chỉ mở 22 từ IP chỉ định; hỗ trợ nhiều IP; Private SG chỉ nhận từ Public SG; port bổ sung cũng chỉ từ Public SG; từ chối `0.0.0.0/0` |
| `tests/ec2.tftest.hcl` | Public EC2 ở public subnet có Public IP; Private EC2 ở private subnet không có Public IP; IMDSv2; ổ đĩa mã hoá |
| `tests/main.tftest.hcl` | Ghép đủ các module; từ chối `allowed_ssh_cidrs` chứa `0.0.0.0/0` |

### 5.2 Test hạ tầng thật (`tests/verify_infra.sh`)

| Mã | Dịch vụ | Test case |
|---|---|---|
| TC01 | VPC | VPC `available`, bật DNS hostnames |
| TC02 | Subnet | Public subnet thuộc VPC, tự cấp Public IP |
| TC03 | Subnet | Private subnet thuộc VPC, không cấp Public IP |
| TC04 | Internet Gateway | IGW gắn vào VPC, trạng thái `available` |
| TC05 | Default SG | Thuộc VPC, không mở inbound theo CIDR nào |
| TC06 | NAT Gateway | `available`, nằm trong public subnet, có Elastic IP |
| TC07 | Public RT | 0.0.0.0/0 → IGW, gắn public subnet |
| TC08 | Private RT | 0.0.0.0/0 → NAT (active), gắn private subnet |
| TC09 | Public EC2 SG | Chỉ mở TCP 22, đúng danh sách IP chỉ định, không có 0.0.0.0/0 |
| TC10 | Private EC2 SG | SSH chỉ từ Public EC2 SG, không mở theo CIDR |
| TC11 | Public EC2 | running, đúng subnet, có Public IP, đúng SG |
| TC12 | Private EC2 | running, đúng subnet, **không** có Public IP, đúng SG, IMDSv2 |
| TC13 | Kết nối | SSH từ máy bạn vào Public EC2 thành công |
| TC14 | Kết nối | SSH vào Private EC2 **thông qua** Public EC2 thành công |
| TC15 | Kết nối | Private EC2 truy cập Internet, IP đi ra đúng bằng IP của NAT Gateway |

Bỏ qua các test SSH: `SKIP_SSH=1 ./tests/verify_infra.sh terraform`.

## 6. Các biện pháp bảo mật đã áp dụng

- Public EC2 chỉ mở **SSH 22 từ đúng các IP của bạn** (`/32`); cấu hình `0.0.0.0/0` bị chặn bằng `validation` (Terraform) và `Rules` (CloudFormation).
- Private EC2 **không có Public IP**, chỉ nhận SSH từ Security Group của Public EC2 (tham chiếu SG thay vì CIDR).
- Vào Private EC2 bằng **ProxyCommand/ProxyJump**, private key **không** bị copy lên bastion.
- Private EC2 ra Internet một chiều qua NAT Gateway, Internet không thể chủ động kết nối vào.
- Default SG không mở inbound cho bất kỳ CIDR nào.
- EC2 bắt buộc **IMDSv2** và **mã hoá ổ đĩa gốc (EBS)**.
- `.gitignore` loại trừ state, tfvars, private key.

## 7. Chi phí

NAT Gateway và Elastic IP **tính tiền theo giờ** kể cả khi không dùng. Luôn chạy
`terraform destroy` / `./cloudformation/destroy.sh` sau khi làm xong và chụp hình báo cáo.

## 8. Lỗi thường gặp

| Lỗi | Cách xử lý |
|---|---|
| `ExpiredToken` / `InvalidClientTokenId` | Credentials Learner Lab hết hạn, copy lại vào `~/.aws/credentials` |
| `Permission denied (publickey)` | Sai đường dẫn key; kiểm tra `chmod 600 ~/.ssh/nt548-lab1` |
| SSH bị timeout vào Public EC2 | IP của bạn đã đổi hoặc mạng có nhiều IP đi ra → chạy lệnh checkip vài lần, cập nhật `allowed_ssh_cidrs` rồi `apply`/`deploy` lại |
| `InvalidKeyPair.Duplicate` | Key pair đã tồn tại từ lần trước: `aws ec2 delete-key-pair --key-name nt548-lab1-tf-key` |
| `Unsupported instance type` | Đổi `instance_type` sang `t2.micro` |
| Stack CloudFormation `ROLLBACK_COMPLETE` | Xem lỗi ở tab *Events* trên Console, chạy `destroy.sh` rồi deploy lại |
