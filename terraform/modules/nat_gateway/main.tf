# Module NAT Gateway: Elastic IP + NAT Gateway đặt trong Public Subnet

resource "aws_eip" "nat" {
  domain = "vpc"

  tags = merge(var.tags, { Name = "${var.project_name}-nat-eip" })
}

resource "aws_nat_gateway" "this" {
  allocation_id     = aws_eip.nat.id
  subnet_id         = var.public_subnet_id
  connectivity_type = "public"

  tags = merge(var.tags, { Name = "${var.project_name}-nat-gw" })
}
