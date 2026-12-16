# Integration test cấp root: ghép tất cả module (mock provider, không tạo tài nguyên thật)
mock_provider "aws" {
  mock_data "aws_availability_zones" {
    defaults = {
      names = ["us-east-1a", "us-east-1b"]
    }
  }

  mock_data "aws_ssm_parameter" {
    defaults = {
      value = "ami-0123456789abcdef0"
    }
  }
}

variables {
  allowed_ssh_cidrs = ["203.0.113.25/32"]
  public_key_path   = "tests/fixtures/dummy_key.pub"
}

run "toan_bo_ha_tang_ghep_dung" {
  command = apply

  assert {
    condition     = output.vpc_id != "" && output.public_subnet_id != output.private_subnet_id
    error_message = "VPC/Subnet chưa được tạo đúng"
  }

  assert {
    condition     = output.nat_gateway_id != "" && output.internet_gateway_id != ""
    error_message = "Thiếu NAT Gateway hoặc Internet Gateway"
  }

  assert {
    condition     = output.public_route_table_id != output.private_route_table_id
    error_message = "Public và Private phải dùng 2 Route Table riêng"
  }

  assert {
    condition     = output.allowed_ssh_cidrs == "203.0.113.25/32"
    error_message = "allowed_ssh_cidrs không được truyền đúng"
  }
}

run "tu_choi_mo_ssh_cho_toan_internet" {
  command = plan

  variables {
    allowed_ssh_cidrs = ["0.0.0.0/0"]
  }

  expect_failures = [var.allowed_ssh_cidrs]
}
