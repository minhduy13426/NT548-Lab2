variable "aws_region" {
  description = "AWS Region triển khai"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Tiền tố đặt tên tài nguyên"
  type        = string
  default     = "nt548-lab2-tf"
}

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  type    = string
  default = "10.0.1.0/24"
}

variable "private_subnet_cidr" {
  type    = string
  default = "10.0.2.0/24"
}

variable "availability_zone" {
  description = "AZ cho các subnet. Để trống = tự chọn AZ đầu tiên của region"
  type        = string
  default     = ""
}

variable "allowed_ssh_cidrs" {
  description = "Danh sách IP của bạn được phép SSH vào Public EC2, dạng [\"x.x.x.x/32\"] (BẮT BUỘC)"
  type        = list(string)

  validation {
    condition = length(var.allowed_ssh_cidrs) > 0 && alltrue([
      for c in var.allowed_ssh_cidrs : can(cidrhost(c, 0)) && c != "0.0.0.0/0"
    ])
    error_message = "allowed_ssh_cidrs phải có ít nhất 1 CIDR hợp lệ (vd \"1.2.3.4/32\") và KHÔNG được chứa 0.0.0.0/0."
  }
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}

variable "public_key_path" {
  description = "Đường dẫn tới SSH public key"
  type        = string
  default     = "~/.ssh/nt548-lab2.pub"
}

variable "private_extra_ports" {
  description = "Port TCP bổ sung mở cho Private EC2 từ Public EC2"
  type        = list(number)
  default     = []
}
