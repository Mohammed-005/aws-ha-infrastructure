data "aws_caller_identity" "current" {}

resource "aws_s3_bucket" "ansible_transfers" {
  bucket = "${var.project_name}-ansible-transfers-${data.aws_caller_identity.current.account_id}-ap-southeast-2"

  tags = {
    Name    = "${var.project_name}-ansible-transfers"
    Purpose = "Ansible SSM file transfers"
  }
}

resource "aws_s3_bucket_public_access_block" "ansible_transfers" {
  bucket = aws_s3_bucket.ansible_transfers.id

  block_public_acls       = true
  ignore_public_acls      = true
  block_public_policy     = true
  restrict_public_buckets = true
}

resource "aws_vpc_endpoint" "s3" {
  vpc_id            = aws_vpc.main.id
  service_name      = "com.amazonaws.ap-southeast-2.s3"
  vpc_endpoint_type = "Gateway"

  route_table_ids = [
    aws_route_table.private.id
  ]

  tags = {
    Name = "${var.project_name}-s3-endpoint"
  }
}

resource "aws_s3_object" "nginx_common" {
  bucket = aws_s3_bucket.ansible_transfers.id
  key    = "nginx/nginx-common.deb"

  source = "${path.module}/../ansible/packages/nginx-common.deb"
  etag   = filemd5("${path.module}/../ansible/packages/nginx-common.deb")

  content_type = "application/vnd.debian.binary-package"
}

resource "aws_s3_object" "nginx" {
  bucket = aws_s3_bucket.ansible_transfers.id
  key    = "nginx/nginx.deb"

  source = "${path.module}/../ansible/packages/nginx.deb"
  etag   = filemd5("${path.module}/../ansible/packages/nginx.deb")

  content_type = "application/vnd.debian.binary-package"
}

resource "aws_s3_object" "website" {
  bucket = aws_s3_bucket.ansible_transfers.id
  key    = "nginx/index.html"

  source = "${path.module}/../ansible/index.html"
  etag   = filemd5("${path.module}/../ansible/index.html")

  content_type = "text/html"
}
