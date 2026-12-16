variable "project_name" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "allowed_ssh_cidrs" {
  description = "Danh sách IP được phép SSH vào Public EC2, dạng [\"x.x.x.x/32\"]"
  type        = list(string)

  validation {
    condition = length(var.allowed_ssh_cidrs) > 0 && alltrue([
      for c in var.allowed_ssh_cidrs : can(cidrhost(c, 0)) && c != "0.0.0.0/0"
    ])
    error_message = "allowed_ssh_cidrs phải có ít nhất 1 CIDR hợp lệ và KHÔNG được chứa 0.0.0.0/0."
  }
}

variable "private_extra_ports" {
  description = "Các port TCP bổ sung mở cho Private EC2 (chỉ từ Public EC2), ví dụ [80]"
  type        = list(number)
  default     = []
}

variable "tags" {
  type    = map(string)
  default = {}
}
