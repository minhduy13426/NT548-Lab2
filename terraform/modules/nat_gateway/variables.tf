variable "project_name" {
  type = string
}

variable "public_subnet_id" {
  description = "ID của Public Subnet chứa NAT Gateway"
  type        = string
}

variable "tags" {
  type    = map(string)
  default = {}
}
