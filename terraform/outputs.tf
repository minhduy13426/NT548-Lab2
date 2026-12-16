output "vpc_id" {
  value = module.vpc.vpc_id
}

output "public_subnet_id" {
  value = module.vpc.public_subnet_id
}

output "private_subnet_id" {
  value = module.vpc.private_subnet_id
}

output "internet_gateway_id" {
  value = module.vpc.internet_gateway_id
}

output "default_security_group_id" {
  value = module.vpc.default_security_group_id
}

output "nat_gateway_id" {
  value = module.nat_gateway.nat_gateway_id
}

output "nat_public_ip" {
  value = module.nat_gateway.nat_public_ip
}

output "public_route_table_id" {
  value = module.route_tables.public_route_table_id
}

output "private_route_table_id" {
  value = module.route_tables.private_route_table_id
}

output "public_ec2_sg_id" {
  value = module.security_groups.public_ec2_sg_id
}

output "private_ec2_sg_id" {
  value = module.security_groups.private_ec2_sg_id
}

output "allowed_ssh_cidrs" {
  description = "Các IP được phép SSH, nối bằng dấu phẩy"
  value       = join(",", var.allowed_ssh_cidrs)
}

output "public_instance_id" {
  value = module.ec2.public_instance_id
}

output "public_instance_public_ip" {
  value = module.ec2.public_instance_public_ip
}

output "private_instance_id" {
  value = module.ec2.private_instance_id
}

output "private_instance_private_ip" {
  value = module.ec2.private_instance_private_ip
}

output "ssh_public_instance" {
  description = "Lệnh SSH vào Public EC2"
  value       = "ssh -i ~/.ssh/nt548-lab2 ec2-user@${module.ec2.public_instance_public_ip}"
}

output "ssh_private_instance" {
  description = "Lệnh SSH vào Private EC2 thông qua Public EC2 (ProxyJump, không cần copy private key lên bastion)"
  value       = "ssh -i ~/.ssh/nt548-lab2 -o ProxyCommand=\"ssh -i ~/.ssh/nt548-lab2 -W %h:%p ec2-user@${module.ec2.public_instance_public_ip}\" ec2-user@${module.ec2.private_instance_private_ip}"
}

output "aws_region" {
  value = var.aws_region
}
