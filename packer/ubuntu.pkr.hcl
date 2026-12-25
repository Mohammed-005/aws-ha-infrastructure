packer {
  required_plugins {
    amazon = {
      source  = "github.com/hashicorp/amazon"
      version = "~> 1.8.4"
    }
  }
}

variable "region" {
  type    = string
  default = "ap-southeast-2"
}

variable "source_ami" {
  type    = string
  default = "ami-08db530dfbc390a60"
}

variable "my_ip_cidr" {
  type        = string
  description = "Your public IP address in CIDR notation"
}

source "amazon-ebs" "ubuntu" {
  region        = var.region
  source_ami    = var.source_ami
  instance_type = "t3.micro"

  ssh_username = "ubuntu"

  subnet_id                   = "subnet-099c04bd0f46b9898"
  associate_public_ip_address = true

  temporary_security_group_source_cidrs = [
    var.my_ip_cidr
  ]

  ami_name        = "aws-ha-ubuntu-24-04-{{timestamp}}"
  ami_description = "Ubuntu 24.04 image prepared for AWS HA infrastructure"

  launch_block_device_mappings {
    device_name           = "/dev/sda1"
    volume_size           = 12
    volume_type           = "gp3"
    delete_on_termination = true
  }

  tags = {
    Project     = "aws-ha-infrastructure"
    ManagedBy   = "Packer"
    Environment = "learning"
  }
}

build {
  name    = "aws-ha-ubuntu"
  sources = ["source.amazon-ebs.ubuntu"]

  provisioner "shell" {
    script = "scripts/setup.sh"
  }
}
