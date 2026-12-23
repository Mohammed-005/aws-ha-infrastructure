resource "aws_launch_template" "app" {
  name_prefix   = "${var.project_name}-"
  image_id      = "ami-08db530dfbc390a60"
  instance_type = "t3.micro"
  iam_instance_profile {
    name = aws_iam_instance_profile.ec2.name
  }

  vpc_security_group_ids = [aws_security_group.ec2.id]

  tag_specifications {
    resource_type = "instance"

    tags = {
      Name = "${var.project_name}-app-server"
    }
  }
}
