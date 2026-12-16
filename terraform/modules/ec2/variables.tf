variable "project_name" {
  type = string
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}

variable "ami_ssm_parameter" {
  description = "SSM parameter chứa AMI ID"
  type        = string
  default     = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

variable "public_key" {
  description = "Nội dung SSH public key (ssh-ed25519 ... hoặc ssh-rsa ...)"
  type        = string
}

variable "public_subnet_id" {
  type = string
}

variable "private_subnet_id" {
  type = string
}

variable "public_sg_id" {
  type = string
}

variable "private_sg_id" {
  type = string
}

variable "tags" {
  type    = map(string)
  default = {}
}
