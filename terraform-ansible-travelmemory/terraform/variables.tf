variable "aws_region" { description = "AWS region"; type = string; default = "ap-south-1" }
variable "project_name" { type = string; default = "travelmemory" }
variable "vpc_cidr" { type = string; default = "10.20.0.0/16" }
variable "public_subnet_cidr" { type = string; default = "10.20.1.0/24" }
variable "private_subnet_cidr" { type = string; default = "10.20.2.0/24" }
variable "availability_zone" { type = string; default = "ap-south-1a" }
variable "instance_type" { type = string; default = "t3.micro" }
variable "key_name" { description = "Existing EC2 key pair name"; type = string }
variable "admin_cidr" { description = "Your public IPv4 CIDR, e.g. 203.0.113.10/32"; type = string }
variable "root_volume_size" { type = number; default = 16 }
