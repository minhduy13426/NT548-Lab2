mock_provider "aws" {}

variables {
  project_name     = "test"
  public_subnet_id = "subnet-public123"
}

run "nat_gateway_nam_trong_public_subnet_va_co_eip" {
  command = apply

  module {
    source = "./modules/nat_gateway"
  }

  assert {
    condition     = aws_nat_gateway.this.subnet_id == "subnet-public123"
    error_message = "NAT Gateway phải nằm trong Public Subnet"
  }

  assert {
    condition     = aws_nat_gateway.this.allocation_id == aws_eip.nat.id
    error_message = "NAT Gateway phải dùng Elastic IP được tạo"
  }

  assert {
    condition     = aws_nat_gateway.this.connectivity_type == "public"
    error_message = "NAT Gateway phải là loại public"
  }

  assert {
    condition     = aws_eip.nat.domain == "vpc"
    error_message = "Elastic IP phải thuộc domain vpc"
  }
}
