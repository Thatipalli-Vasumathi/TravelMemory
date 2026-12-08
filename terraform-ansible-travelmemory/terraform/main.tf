data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]
  filter { name = "name"; values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"] }
  filter { name = "virtualization-type"; values = ["hvm"] }
}

resource "aws_vpc" "main" {
  cidr_block = var.vpc_cidr
  enable_dns_support = true
  enable_dns_hostnames = true
  tags = { Name = "${var.project_name}-vpc" }
}
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id
  tags = { Name = "${var.project_name}-igw" }
}
resource "aws_subnet" "public" {
  vpc_id = aws_vpc.main.id
  cidr_block = var.public_subnet_cidr
  availability_zone = var.availability_zone
  map_public_ip_on_launch = true
  tags = { Name = "${var.project_name}-public-subnet" }
}
resource "aws_subnet" "private" {
  vpc_id = aws_vpc.main.id
  cidr_block = var.private_subnet_cidr
  availability_zone = var.availability_zone
  tags = { Name = "${var.project_name}-private-subnet" }
}
resource "aws_eip" "nat" { domain = "vpc"; depends_on = [aws_internet_gateway.igw] }
resource "aws_nat_gateway" "nat" {
  allocation_id = aws_eip.nat.id
  subnet_id = aws_subnet.public.id
  depends_on = [aws_internet_gateway.igw]
  tags = { Name = "${var.project_name}-nat" }
}
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id
  route { cidr_block = "0.0.0.0/0"; gateway_id = aws_internet_gateway.igw.id }
  tags = { Name = "${var.project_name}-public-rt" }
}
resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main.id
  route { cidr_block = "0.0.0.0/0"; nat_gateway_id = aws_nat_gateway.nat.id }
  tags = { Name = "${var.project_name}-private-rt" }
}
resource "aws_route_table_association" "public" {
  subnet_id = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}
resource "aws_route_table_association" "private" {
  subnet_id = aws_subnet.private.id
  route_table_id = aws_route_table.private.id
}

resource "aws_security_group" "web" {
  name = "${var.project_name}-web-sg"
  description = "Public web host; SSH restricted to administrator"
  vpc_id = aws_vpc.main.id
  ingress { description = "SSH from admin IP"; from_port = 22; to_port = 22; protocol = "tcp"; cidr_blocks = [var.admin_cidr] }
  ingress { description = "HTTP"; from_port = 80; to_port = 80; protocol = "tcp"; cidr_blocks = ["0.0.0.0/0"] }
  ingress { description = "HTTPS"; from_port = 443; to_port = 443; protocol = "tcp"; cidr_blocks = ["0.0.0.0/0"] }
  egress { from_port = 0; to_port = 0; protocol = "-1"; cidr_blocks = ["0.0.0.0/0"] }
  tags = { Name = "${var.project_name}-web-sg" }
}
resource "aws_security_group" "database" {
  name = "${var.project_name}-db-sg"
  description = "MongoDB only reachable from web host; SSH via web host"
  vpc_id = aws_vpc.main.id
  ingress { description = "SSH from web host"; from_port = 22; to_port = 22; protocol = "tcp"; security_groups = [aws_security_group.web.id] }
  ingress { description = "MongoDB from web host"; from_port = 27017; to_port = 27017; protocol = "tcp"; security_groups = [aws_security_group.web.id] }
  egress { from_port = 0; to_port = 0; protocol = "-1"; cidr_blocks = ["0.0.0.0/0"] }
  tags = { Name = "${var.project_name}-db-sg" }
}

resource "aws_iam_role" "ec2" {
  name = "${var.project_name}-ec2-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17",
    Statement = [{ Effect = "Allow", Principal = { Service = "ec2.amazonaws.com" }, Action = "sts:AssumeRole" }]
  })
}
resource "aws_iam_role_policy" "ssm" {
  name = "${var.project_name}-ssm-policy"
  role = aws_iam_role.ec2.id
  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [{ Effect = "Allow", Action = ["ssm:UpdateInstanceInformation","ssmmessages:CreateControlChannel","ssmmessages:CreateDataChannel","ssmmessages:OpenControlChannel","ssmmessages:OpenDataChannel"], Resource = "*" }]
  })
}
resource "aws_iam_instance_profile" "ec2" {
  name = "${var.project_name}-instance-profile"
  role = aws_iam_role.ec2.name
}

resource "aws_instance" "web" {
  ami = data.aws_ami.ubuntu.id
  instance_type = var.instance_type
  subnet_id = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.web.id]
  key_name = var.key_name
  iam_instance_profile = aws_iam_instance_profile.ec2.name
  associate_public_ip_address = true
  user_data = <<-EOF
    #!/bin/bash
    set -eux
    apt-get update
    apt-get install -y python3 python3-apt
  EOF
  root_block_device { volume_size = var.root_volume_size; volume_type = "gp3"; encrypted = true }
  tags = { Name = "${var.project_name}-web" }
}
resource "aws_instance" "database" {
  ami = data.aws_ami.ubuntu.id
  instance_type = var.instance_type
  subnet_id = aws_subnet.private.id
  vpc_security_group_ids = [aws_security_group.database.id]
  key_name = var.key_name
  iam_instance_profile = aws_iam_instance_profile.ec2.name
  associate_public_ip_address = false
  root_block_device { volume_size = var.root_volume_size; volume_type = "gp3"; encrypted = true }
  tags = { Name = "${var.project_name}-database" }
}
