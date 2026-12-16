# Module Security Groups cho EC2

# ---- Public EC2 SG: chỉ cho SSH (22) từ (các) IP cụ thể ----
resource "aws_security_group" "public_ec2" {
  name        = "${var.project_name}-public-ec2-sg"
  description = "Allow SSH only from a specific IP"
  vpc_id      = var.vpc_id

  tags = merge(var.tags, { Name = "${var.project_name}-public-ec2-sg" })
}

# Mỗi IP được phép là một luật riêng (hỗ trợ mạng có nhiều IP đi ra, vd router 2 đường WAN)
resource "aws_vpc_security_group_ingress_rule" "public_ssh" {
  for_each = toset(var.allowed_ssh_cidrs)

  security_group_id = aws_security_group.public_ec2.id
  description       = "SSH from allowed IP ${each.value}"
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = each.value
}

resource "aws_vpc_security_group_egress_rule" "public_all" {
  security_group_id = aws_security_group.public_ec2.id
  description       = "Allow all outbound"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

# ---- Private EC2 SG: chỉ nhận kết nối từ các instance gắn Public EC2 SG ----
resource "aws_security_group" "private_ec2" {
  name        = "${var.project_name}-private-ec2-sg"
  description = "Allow SSH only from the public EC2 security group"
  vpc_id      = var.vpc_id

  tags = merge(var.tags, { Name = "${var.project_name}-private-ec2-sg" })
}

resource "aws_vpc_security_group_ingress_rule" "private_ssh_from_public" {
  security_group_id            = aws_security_group.private_ec2.id
  description                  = "SSH from public EC2 (bastion)"
  ip_protocol                  = "tcp"
  from_port                    = 22
  to_port                      = 22
  referenced_security_group_id = aws_security_group.public_ec2.id
}

# Các port bổ sung (nếu cần), cũng chỉ cho phép từ Public EC2 SG
resource "aws_vpc_security_group_ingress_rule" "private_extra" {
  for_each = toset([for p in var.private_extra_ports : tostring(p)])

  security_group_id            = aws_security_group.private_ec2.id
  description                  = "Port ${each.value} from public EC2"
  ip_protocol                  = "tcp"
  from_port                    = tonumber(each.value)
  to_port                      = tonumber(each.value)
  referenced_security_group_id = aws_security_group.public_ec2.id
}

resource "aws_vpc_security_group_egress_rule" "private_all" {
  security_group_id = aws_security_group.private_ec2.id
  description       = "Allow all outbound (via NAT Gateway)"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}
