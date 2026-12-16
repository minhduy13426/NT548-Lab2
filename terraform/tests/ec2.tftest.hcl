mock_provider "aws" {
  mock_data "aws_ssm_parameter" {
    defaults = {
      value = "ami-0123456789abcdef0"
    }
  }
}

variables {
  project_name      = "test"
  public_key        = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPG+1DJPoO+eoC+SKsBh6sVhsH5S+0j8nvQ5psT6+9Uh test"
  public_subnet_id  = "subnet-public123"
  private_subnet_id = "subnet-private123"
  public_sg_id      = "sg-public123"
  private_sg_id     = "sg-private123"
}

run "public_ec2_trong_public_subnet_co_public_ip" {
  command = apply

  module {
    source = "./modules/ec2"
  }

  assert {
    condition     = aws_instance.public.subnet_id == "subnet-public123" && aws_instance.public.associate_public_ip_address == true
    error_message = "Public EC2 phải ở Public Subnet và có Public IP"
  }

  assert {
    condition     = contains(aws_instance.public.vpc_security_group_ids, "sg-public123")
    error_message = "Public EC2 phải gắn Public EC2 SG"
  }
}

run "private_ec2_trong_private_subnet_khong_public_ip" {
  command = apply

  module {
    source = "./modules/ec2"
  }

  assert {
    condition     = aws_instance.private.subnet_id == "subnet-private123" && aws_instance.private.associate_public_ip_address == false
    error_message = "Private EC2 phải ở Private Subnet và KHÔNG có Public IP"
  }

  assert {
    condition     = contains(aws_instance.private.vpc_security_group_ids, "sg-private123")
    error_message = "Private EC2 phải gắn Private EC2 SG"
  }
}

run "ec2_bat_imdsv2_va_ma_hoa_o_dia" {
  command = apply

  module {
    source = "./modules/ec2"
  }

  assert {
    condition     = aws_instance.public.metadata_options[0].http_tokens == "required" && aws_instance.private.metadata_options[0].http_tokens == "required"
    error_message = "EC2 phải bắt buộc IMDSv2"
  }

  assert {
    condition     = aws_instance.public.root_block_device[0].encrypted && aws_instance.private.root_block_device[0].encrypted
    error_message = "Ổ đĩa gốc phải được mã hoá"
  }

  assert {
    condition     = aws_instance.public.ami == "ami-0123456789abcdef0"
    error_message = "EC2 phải dùng AMI lấy từ SSM Parameter"
  }
}
