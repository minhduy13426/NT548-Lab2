mock_provider "aws" {}

variables {
  project_name      = "test"
  vpc_id            = "vpc-123"
  allowed_ssh_cidrs = ["203.0.113.25/32"]
}

run "public_sg_chi_cho_ssh_tu_ip_cu_the" {
  command = apply

  module {
    source = "./modules/security_groups"
  }

  assert {
    condition     = alltrue([for r in aws_vpc_security_group_ingress_rule.public_ssh : r.from_port == 22 && r.to_port == 22 && r.ip_protocol == "tcp"])
    error_message = "Public SG chỉ được mở TCP port 22"
  }

  assert {
    condition     = length(aws_vpc_security_group_ingress_rule.public_ssh) == 1 && aws_vpc_security_group_ingress_rule.public_ssh["203.0.113.25/32"].cidr_ipv4 == "203.0.113.25/32"
    error_message = "Public SG phải chỉ cho phép SSH từ IP được chỉ định"
  }
}

run "public_sg_ho_tro_nhieu_ip" {
  command = apply

  module {
    source = "./modules/security_groups"
  }

  variables {
    allowed_ssh_cidrs = ["203.0.113.25/32", "198.51.100.7/32"]
  }

  assert {
    condition     = length(aws_vpc_security_group_ingress_rule.public_ssh) == 2
    error_message = "Mỗi IP được phép phải có 1 luật SSH riêng"
  }

  assert {
    condition     = toset([for r in aws_vpc_security_group_ingress_rule.public_ssh : r.cidr_ipv4]) == toset(["203.0.113.25/32", "198.51.100.7/32"])
    error_message = "Các luật SSH phải đúng danh sách IP được chỉ định"
  }
}

run "private_sg_chi_nhan_tu_public_sg" {
  command = apply

  module {
    source = "./modules/security_groups"
  }

  assert {
    condition     = aws_vpc_security_group_ingress_rule.private_ssh_from_public.referenced_security_group_id == aws_security_group.public_ec2.id
    error_message = "Private SG phải chỉ nhận SSH từ Public EC2 SG"
  }

  assert {
    condition     = aws_vpc_security_group_ingress_rule.private_ssh_from_public.cidr_ipv4 == null
    error_message = "Private SG không được mở theo CIDR"
  }

  assert {
    condition     = length(aws_vpc_security_group_ingress_rule.private_extra) == 0
    error_message = "Mặc định không mở thêm port nào cho Private SG"
  }
}

run "private_sg_mo_them_port_tu_public_sg" {
  command = apply

  module {
    source = "./modules/security_groups"
  }

  variables {
    private_extra_ports = [80]
  }

  assert {
    condition     = aws_vpc_security_group_ingress_rule.private_extra["80"].referenced_security_group_id == aws_security_group.public_ec2.id
    error_message = "Port bổ sung cũng chỉ được mở từ Public EC2 SG"
  }
}

run "tu_choi_ssh_tu_moi_noi" {
  command = plan

  module {
    source = "./modules/security_groups"
  }

  variables {
    allowed_ssh_cidrs = ["203.0.113.25/32", "0.0.0.0/0"]
  }

  expect_failures = [var.allowed_ssh_cidrs]
}
