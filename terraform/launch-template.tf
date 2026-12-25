resource "aws_launch_template" "app" {
  name_prefix   = "${var.project_name}-"
  image_id      = "ami-0c0ff5db1493c6f15"
  instance_type = "t3.micro"

  iam_instance_profile {
    name = aws_iam_instance_profile.ec2.name
  }

  vpc_security_group_ids = [aws_security_group.ec2.id]


  user_data = base64encode(
    templatefile("${path.module}/scripts/user-data.sh", {
      bucket_name = aws_s3_bucket.ansible_transfers.bucket
    })
  )

  tag_specifications {
    resource_type = "instance"

    tags = {
      Name = "${var.project_name}-app-server"
    }
  }
}
