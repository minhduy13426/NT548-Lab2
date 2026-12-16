variable "project_name" {
  description = "Tiền tố đặt tên cho tài nguyên"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block của VPC"
  type        = string

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "vpc_cidr phải là CIDR hợp lệ, ví dụ 10.0.0.0/16."
  }
}

variable "public_subnet_cidr" {
  description = "CIDR block của Public Subnet"
  type        = string
}

variable "private_subnet_cidr" {
  description = "CIDR block của Private Subnet"
  type        = string
}

variable "availability_zone" {
  description = "Availability Zone đặt các subnet"
  type        = string
}

variable "tags" {
  description = "Tag dùng chung"
  type        = map(string)
  default     = {}
}
