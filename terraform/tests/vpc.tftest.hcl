# Unit test cho module VPC — chạy bằng mock provider, KHÔNG tạo tài nguyên thật, KHÔNG tốn tiền.
mock_provider "aws" {}

variables {
  project_name        = "test"
  vpc_cidr            = "10.0.0.0/16"
  public_subnet_cidr  = "10.0.1.0/24"
  private_subnet_cidr = "10.0.2.0/24"
  availability_zone   = "us-east-1a"
}

run "vpc_tao_dung_cidr_va_bat_dns" {
  command = apply

  module {
    source = "./modules/vpc"
  }

  assert {
    condition     = aws_vpc.this.cidr_block == "10.0.0.0/16"
    error_message = "VPC CIDR sai"
  }

  assert {
    condition     = aws_vpc.this.enable_dns_hostnames && aws_vpc.this.enable_dns_support
    error_message = "VPC phải bật DNS support và DNS hostnames"
  }
}

run "public_subnet_cap_public_ip" {
  command = apply

  module {
    source = "./modules/vpc"
  }

  assert {
    condition     = aws_subnet.public.map_public_ip_on_launch == false
    error_message = "Public subnet must not automatically assign public IPs"
  }

  assert {
    condition     = aws_subnet.public.cidr_block == "10.0.1.0/24" && aws_subnet.public.vpc_id == aws_vpc.this.id
    error_message = "Public subnet sai CIDR hoặc không thuộc VPC"
  }
}

run "private_subnet_khong_cap_public_ip" {
  command = apply

  module {
    source = "./modules/vpc"
  }

  assert {
    condition     = aws_subnet.private.map_public_ip_on_launch == false
    error_message = "Private subnet KHÔNG được cấp Public IP"
  }

  assert {
    condition     = aws_subnet.private.cidr_block == "10.0.2.0/24" && aws_subnet.private.vpc_id == aws_vpc.this.id
    error_message = "Private subnet sai CIDR hoặc không thuộc VPC"
  }
}

run "internet_gateway_gan_vao_vpc" {
  command = apply

  module {
    source = "./modules/vpc"
  }

  assert {
    condition     = aws_internet_gateway.this.vpc_id == aws_vpc.this.id
    error_message = "Internet Gateway chưa gắn vào VPC"
  }
}

run "default_security_group_khong_mo_internet" {
  command = apply

  module {
    source = "./modules/vpc"
  }

  assert {
    condition     = aws_default_security_group.this.vpc_id == aws_vpc.this.id
    error_message = "Default SG không thuộc VPC"
  }

  assert {
    condition     = alltrue([for r in aws_default_security_group.this.ingress : r.self && try(length(r.cidr_blocks), 0) == 0])
    error_message = "Default SG chỉ được cho phép inbound từ chính nó (self), không mở CIDR"
  }
}

run "vpc_cidr_khong_hop_le_bi_tu_choi" {
  command = plan

  module {
    source = "./modules/vpc"
  }

  variables {
    vpc_cidr = "not-a-cidr"
  }

  expect_failures = [var.vpc_cidr]
}
