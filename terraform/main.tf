# Root module: ghép các module thành hạ tầng hoàn chỉnh
#
#   Internet
#      │
#   [IGW] ── Public RT ── Public Subnet ── Public EC2 (bastion) ── NAT Gateway
#                                                                      │
#                         Private RT (0.0.0.0/0 → NAT) ── Private Subnet ── Private EC2

data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  az = var.availability_zone != "" ? var.availability_zone : data.aws_availability_zones.available.names[0]
}

module "vpc" {
  source = "./modules/vpc"

  project_name        = var.project_name
  vpc_cidr            = var.vpc_cidr
  public_subnet_cidr  = var.public_subnet_cidr
  private_subnet_cidr = var.private_subnet_cidr
  availability_zone   = local.az
}

module "nat_gateway" {
  source = "./modules/nat_gateway"

  project_name     = var.project_name
  public_subnet_id = module.vpc.public_subnet_id

  # NAT Gateway cần Internet Gateway đã gắn vào VPC
  depends_on = [module.vpc]
}

module "route_tables" {
  source = "./modules/route_tables"

  project_name        = var.project_name
  vpc_id              = module.vpc.vpc_id
  public_subnet_id    = module.vpc.public_subnet_id
  private_subnet_id   = module.vpc.private_subnet_id
  internet_gateway_id = module.vpc.internet_gateway_id
  nat_gateway_id      = module.nat_gateway.nat_gateway_id
}

module "security_groups" {
  source = "./modules/security_groups"

  project_name        = var.project_name
  vpc_id              = module.vpc.vpc_id
  allowed_ssh_cidrs   = var.allowed_ssh_cidrs
  private_extra_ports = var.private_extra_ports
}

module "ec2" {
  source = "./modules/ec2"

  project_name      = var.project_name
  instance_type     = var.instance_type
  public_key        = file(pathexpand(var.public_key_path))
  public_subnet_id  = module.vpc.public_subnet_id
  private_subnet_id = module.vpc.private_subnet_id
  public_sg_id      = module.security_groups.public_ec2_sg_id
  private_sg_id     = module.security_groups.private_ec2_sg_id

  # Private EC2 cần route qua NAT sẵn sàng để cài gói/cập nhật khi khởi động
  depends_on = [module.route_tables]
}
