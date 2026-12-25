# AWS High Availability Infrastructure

A hands-on AWS infrastructure project demonstrating multi-AZ application hosting, automated EC2 provisioning, custom AMI creation, and instance replacement using **Terraform, Packer, AWS Auto Scaling, Application Load Balancer, and AWS Systems Manager**.

The application instances run in private subnets. Users access the application through a public Application Load Balancer, while EC2 instances use Systems Manager instead of requiring publicly exposed SSH access.

## Architecture

### High-level design

```mermaid
flowchart TB
    U[Users] --> ALB[Application Load Balancer]

    subgraph VPC["AWS VPC - 10.0.0.0/16"]
        subgraph Public["Public Subnets - AZ A and AZ B"]
            ALB
        end

        subgraph Private["Private Application Subnets"]
            ASG[EC2 Auto Scaling Group]
            EC2A[EC2 Instance - AZ A]
            EC2B[EC2 Instance - AZ B]
            ASG --> EC2A
            ASG --> EC2B
        end

        ALB --> TG[Target Group - Port 8080]
        TG --> EC2A
        TG --> EC2B

        S3EP[S3 Gateway Endpoint]
        SSMEP[SSM Interface Endpoints]
        EC2A --> S3EP
        EC2B --> S3EP
        EC2A --> SSMEP
        EC2B --> SSMEP
    end

    S3[S3 - Nginx Packages and Website]
    S3EP --> S3
```

### Network design

- Custom VPC with CIDR `10.0.0.0/16`.
- Six subnets distributed across two Availability Zones.
- Two public subnets for the Application Load Balancer.
- Two private application subnets for EC2 instances.
- Two dedicated database subnets.
- Internet Gateway and public route table.
- Private application route table without a NAT Gateway.
- S3 Gateway VPC endpoint.
- Systems Manager interface endpoints for private instance management.

### Application traffic flow

1. Users send HTTP requests to the public ALB.
2. The ALB forwards requests to the target group on port `8080`.
3. The target group distributes traffic across private EC2 instances.
4. Nginx serves the website.
5. The `/health` endpoint returns HTTP 200 for ALB health checks.

## Technologies Used

| Technology | Purpose |
|---|---|
| Terraform | Infrastructure provisioning |
| Packer | Custom Ubuntu AMI creation |
| AWS VPC | Network isolation |
| EC2 | Application servers |
| Auto Scaling Group | Instance replacement and capacity management |
| Application Load Balancer | Application traffic distribution |
| IAM | Instance permissions |
| AWS Systems Manager | Private instance management |
| S3 | Nginx packages and website storage |
| User Data | EC2 first-boot configuration |
| Ansible | Optional server configuration management |
| Nginx | Web server |
| AWS CLI | AWS resource management and verification |

## Custom AMI with Packer

Packer builds a custom Ubuntu 24.04 AMI that prepares the instance with the tools needed during startup.

The image preparation script:

- Updates Ubuntu package repositories.
- Installs required system packages.
- Installs AWS CLI version 2.
- Enables the Snap service.
- Installs and starts the Amazon SSM Agent.
- Removes temporary installation files and package caches.

The resulting AMI is used by the Terraform launch template.

Build the image from the repository root:

```bash
cd packer

packer init ubuntu.pkr.hcl

packer validate \
  -var 'my_ip_cidr=YOUR_PUBLIC_IP/32' \
  ubuntu.pkr.hcl

packer build \
  -var 'my_ip_cidr=YOUR_PUBLIC_IP/32' \
  ubuntu.pkr.hcl
```

Replace `YOUR_PUBLIC_IP/32` with your own public IP in CIDR notation.

**Important:** The Packer template contains a source AMI and subnet ID that are specific to the original environment. Update these values for your own AWS account and region. Packer also uses a temporary security group and SSH access restricted to the configured IP.

After building, update `image_id` in `terraform/launch-template.tf` with the newly created AMI ID before deploying.

## EC2 Bootstrap with User Data

The launch template supplies the EC2 User Data script:

`terraform/scripts/user-data.sh`

When an instance launches, the script:

1. Verifies that AWS CLI is available.
2. Downloads the Nginx Debian packages from S3.
3. Installs Nginx using the downloaded packages.
4. Downloads the website from S3.
5. Retrieves instance ID and Availability Zone using IMDSv2.
6. Adds instance information to the website.
7. Configures Nginx to listen on port `8080`.
8. Creates the `/health` endpoint.
9. Enables and restarts Nginx.
10. Tests the Nginx configuration and local health endpoint.

The EC2 instance IAM role provides the required `s3:GetObject` permission for the Nginx objects.

The script writes its output to:

```text
/var/log/user-data.log
```

This approach allows newly launched or replacement instances to configure themselves without requiring a manual Ansible run.

## Auto Scaling and Load Balancer

The Auto Scaling Group is configured with:

| Setting | Value |
|---|---|
| Minimum capacity | 2 |
| Desired capacity | 2 |
| Maximum capacity | 2 |
| Instance type | t3.micro |
| Application subnets | Private AZ A and AZ B |
| Health check type | ELB |
| Health check grace period | 300 seconds |

The ALB target group uses:

- Protocol: HTTP
- Application port: `8080`
- Health check path: `/health`
- Expected status code: `200`
- Health check interval: 30 seconds

The ASG uses the latest launch template version. When an instance is terminated without reducing desired capacity, Auto Scaling launches a replacement instance.

## Private Instance Management with Systems Manager

The EC2 instances use an IAM instance profile with:

`AmazonSSMManagedInstanceCore`

The infrastructure includes Systems Manager interface endpoints for:

- `ssm`
- `ssmmessages`

An S3 Gateway endpoint provides private access to S3 through the private route table.

This design supports private instance management and S3 access without requiring SSH access or a NAT Gateway.

## Ansible Configuration Management

The repository also contains an Ansible playbook:

`ansible/nginx.yml`

Ansible is retained as an optional configuration-management workflow. It can configure Nginx, deploy website files, and manage the web server through the AWS Systems Manager connection plugin.

The current automated EC2 launch workflow uses Packer and User Data instead of depending on Ansible to configure every replacement instance.

The repository includes:

- Dynamic inventory example: `aws_ec2-example.yml`
- Static inventory example: `inventory.ini.example`
- Ansible configuration: `ansible.cfg`
- Nginx playbook: `ansible/nginx.yml`

## Repository Structure

```text
aws-ha-infrastructure/
├── ansible/
│   ├── packages/                 # Local Nginx packages (not committed)
│   ├── nginx.yml
│   ├── index.html
│   ├── server-a.html
│   └── server-b.html
│
├── packer/
│   ├── scripts/
│   │   └── setup.sh
│   └── ubuntu.pkr.hcl
│
├── terraform/
│   ├── scripts/
│   │   └── user-data.sh
│   ├── alb.tf
│   ├── autoscaling.tf
│   ├── iam.tf
│   ├── internet-gateway.tf
│   ├── launch-template.tf
│   ├── providers.tf
│   ├── route-tables.tf
│   ├── s3-ansible.tf
│   ├── security-groups.tf
│   ├── subnets.tf
│   ├── variables.tf
│   ├── vpc-endpoints.tf
│   └── vpc.tf
│
├── ansible.cfg
├── aws_ec2-example.yml
├── inventory.ini.example
├── .gitignore
└── README.md
```

## Prerequisites

- AWS account and configured AWS CLI credentials.
- Terraform.
- Packer.
- Ansible (for the optional Ansible workflow).
- `amazon.aws` Ansible collection.
- AWS Systems Manager Session Manager plugin (for local Session Manager access).
- Appropriate AWS IAM permissions.
- Nginx Debian packages compatible with the target Ubuntu version.

## Deployment

### 1. Clone the repository

```bash
git clone <YOUR_REPOSITORY_URL>
cd aws-ha-infrastructure
```

### 2. Build the custom AMI

Follow the Packer instructions above and record the resulting AMI ID.

Update the AMI ID in:

```text
terraform/launch-template.tf
```

Also verify that the Packer source AMI, subnet, and region match your environment.

### 3. Prepare local Nginx packages

Place the required Debian packages in:

```text
ansible/packages/
```

The Terraform S3 configuration uploads these packages and the website to the S3 bucket during deployment.

The local packages are excluded from Git.

### 4. Initialize Terraform

```bash
terraform -chdir=terraform init
```

### 5. Validate and review

```bash
terraform -chdir=terraform validate

terraform -chdir=terraform plan
```

Review the planned resources and expected AWS costs before proceeding.

### 6. Deploy

```bash
terraform -chdir=terraform apply
```

After deployment, verify the Auto Scaling Group, target group health, and ALB DNS name.

## Validation and Testing

The project was tested using the following checks:

- Verified that the custom AMI was used by the launch template.
- Verified EC2 User Data completed successfully.
- Verified Nginx installation and service startup.
- Verified the local `/health` endpoint returned `healthy`.
- Verified both application instances registered as healthy targets.
- Verified the application was accessible through the ALB.
- Terminated one ASG instance without reducing desired capacity.
- Verified Auto Scaling launched a replacement instance.
- Verified the replacement instance became healthy.
- Polled the ALB `/health` endpoint during the replacement test: 34 requests returned HTTP 200, with no failed requests observed during that test.

Example health check:

```bash
curl -i http://<ALB_DNS_NAME>/health
```

Expected response:

```text
HTTP 200
healthy
```

## Security Considerations

- Application instances run in private subnets.
- Application traffic is allowed from the ALB security group on port `8080`.
- SSH access is not required for normal EC2 management.
- Systems Manager uses an EC2 IAM instance profile.
- S3 public access is blocked for the transfer bucket.
- EC2 permissions are scoped to the required Nginx S3 objects.
- IMDSv2 is used to retrieve EC2 instance metadata.
- Terraform state, plan files, local inventory, credentials, and local packages are excluded from Git.
- Packer's temporary SSH access is restricted to the configured public IP.

## Current Scope and Limitations

- The ALB currently uses an HTTP listener; HTTPS and certificate configuration are not included.
- Database subnets exist, but no RDS database instance is deployed.
- NAT Gateway-based internet access is not configured.
- Nginx packages are supplied locally and uploaded to S3.
- The Packer AMI ID and source environment settings must be updated when building for another environment.
- Packer-created AMIs and their snapshots may need separate cleanup because they are not managed by the Terraform configuration.

## Cleanup

After testing, destroy the Terraform-managed infrastructure:

```bash
terraform -chdir=terraform destroy
```

Review the destroy plan before confirming.

Also check for resources that may not be managed by Terraform, particularly Packer-created AMIs and their associated EBS snapshots. Remove them separately only when you have confirmed they are no longer needed.

Check the AWS console and billing dashboard for any remaining billable resources.

---

**Project Focus:** AWS Cloud Infrastructure | Terraform | Packer | Ansible | EC2 Auto Scaling | Application Load Balancer | AWS Systems Manager | DevOps
