mock_provider "aws" {}

variables {
  project_name        = "test"
  vpc_id              = "vpc-123"
  public_subnet_id    = "subnet-public123"
  private_subnet_id   = "subnet-private123"
  internet_gateway_id = "igw-123"
  nat_gateway_id      = "nat-123"
}

run "public_route_table_di_qua_igw" {
  command = apply

  module {
    source = "./modules/route_tables"
  }

  assert {
    condition     = aws_route.public_internet.destination_cidr_block == "0.0.0.0/0" && aws_route.public_internet.gateway_id == "igw-123"
    error_message = "Public RT phải có route 0.0.0.0/0 -> Internet Gateway"
  }

  assert {
    condition     = aws_route_table_association.public.subnet_id == "subnet-public123" && aws_route_table_association.public.route_table_id == aws_route_table.public.id
    error_message = "Public RT phải được gắn với Public Subnet"
  }
}

run "private_route_table_di_qua_nat" {
  command = apply

  module {
    source = "./modules/route_tables"
  }

  assert {
    condition     = aws_route.private_nat.destination_cidr_block == "0.0.0.0/0" && aws_route.private_nat.nat_gateway_id == "nat-123"
    error_message = "Private RT phải có route 0.0.0.0/0 -> NAT Gateway"
  }

  assert {
    condition     = aws_route_table_association.private.subnet_id == "subnet-private123" && aws_route_table_association.private.route_table_id == aws_route_table.private.id
    error_message = "Private RT phải được gắn với Private Subnet"
  }
}
