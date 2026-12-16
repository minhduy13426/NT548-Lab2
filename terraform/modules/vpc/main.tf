# Module VPC: VPC + Public/Private Subnet + Internet Gateway + Default Security Group

resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(var.tags, { Name = "${var.project_name}-vpc" })
}

# Public Subnet: instance trong subnet này tự nhận Public IP
resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.this.id
  cidr_block              = var.public_subnet_cidr
  availability_zone       = var.availability_zone
  map_public_ip_on_launch = false

  tags = merge(var.tags, { Name = "${var.project_name}-public-subnet", Tier = "public" })
}

# Private Subnet: không cấp Public IP, ra Internet qua NAT Gateway
resource "aws_subnet" "private" {
  vpc_id                  = aws_vpc.this.id
  cidr_block              = var.private_subnet_cidr
  availability_zone       = var.availability_zone
  map_public_ip_on_launch = false

  tags = merge(var.tags, { Name = "${var.project_name}-private-subnet", Tier = "private" })
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = merge(var.tags, { Name = "${var.project_name}-igw" })
}

# Default Security Group của VPC: Terraform "nhận quản lý" SG mặc định do AWS tạo
# và thiết lập lại luật một cách tường minh:
#   - Inbound : chỉ cho phép lưu lượng giữa các tài nguyên cùng gắn SG này (self)
#   - Outbound: cho phép mọi lưu lượng đi ra
# Không có luật nào mở cho Internet => tài nguyên lỡ gắn nhầm SG này vẫn an toàn.
resource "aws_default_security_group" "this" {
  vpc_id = aws_vpc.this.id

  ingress {
    description = "Allow all traffic from resources in this SG"
    protocol    = "-1"
    from_port   = 0
    to_port     = 0
    self        = true
  }

  egress {
    description = "Allow all outbound traffic"
    protocol    = "-1"
    from_port   = 0
    to_port     = 0
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, { Name = "${var.project_name}-default-sg" })
}
