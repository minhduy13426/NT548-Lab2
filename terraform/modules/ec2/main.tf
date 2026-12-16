# Module EC2: Key Pair + Public instance (bastion) + Private instance

# AMI Amazon Linux 2023 mới nhất, lấy từ SSM Parameter Store công khai của AWS
data "aws_ssm_parameter" "al2023" {
  name = var.ami_ssm_parameter
}

resource "aws_key_pair" "this" {
  key_name   = "${var.project_name}-key"
  public_key = var.public_key

  tags = var.tags
}

resource "aws_instance" "public" {
  ami                         = data.aws_ssm_parameter.al2023.value
  instance_type               = var.instance_type
  ebs_optimized               = true
  subnet_id                   = var.public_subnet_id
  vpc_security_group_ids      = [var.public_sg_id]
  key_name                    = aws_key_pair.this.key_name
  associate_public_ip_address = true

  # Bảo mật: bắt buộc IMDSv2
  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  # Bảo mật: mã hoá ổ đĩa gốc
  root_block_device {
    volume_type = "gp3"
    volume_size = 8
    encrypted   = true
  }

  tags = merge(var.tags, { Name = "${var.project_name}-public-ec2", Role = "bastion" })
}

resource "aws_instance" "private" {
  ami                         = data.aws_ssm_parameter.al2023.value
  instance_type               = var.instance_type
  ebs_optimized               = true
  subnet_id                   = var.private_subnet_id
  vpc_security_group_ids      = [var.private_sg_id]
  key_name                    = aws_key_pair.this.key_name
  associate_public_ip_address = false

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 8
    encrypted   = true
  }

  tags = merge(var.tags, { Name = "${var.project_name}-private-ec2", Role = "private" })
}
