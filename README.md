# AWS High Availability Infrastructure

A hands-on AWS infrastructure project built using **Terraform, Ansible, Amazon EC2 Auto Scaling, Application Load Balancer, and AWS Systems Manager**.

The project demonstrates how to provision a multi-AZ AWS environment and configure private EC2 instances without exposing them directly to the internet.

## Architecture

- Custom VPC with CIDR `10.0.0.0/16`
- Six subnets distributed across two Availability Zones
- Public subnets for the Application Load Balancer
- Private subnets for application EC2 instances
- Dedicated database subnets
- Internet Gateway and public routing
- Application Load Balancer with HTTP listener
- EC2 Auto Scaling Group with minimum 1, desired 2 and maximum 2 instances
- IAM instance profile with Systems Manager permissions
- SSM and ssmmessages VPC interface endpoints
- S3 Gateway VPC endpoint
- S3 bucket for Ansible SSM file transfers
- Nginx configured through Ansible

## Technologies Used

| Technology | Purpose |
|---|---|
| Terraform | AWS infrastructure provisioning |
| AWS | Cloud infrastructure |
| EC2 | Application servers |
| Application Load Balancer | Traffic distribution |
| Auto Scaling | Instance capacity management |
| VPC | Network isolation |
| IAM | Access management |
| Systems Manager | Private instance management |
| S3 | Ansible file transfer support |
| Ansible | Server configuration |
| Nginx | Web server |
| AWS CLI | AWS resource verification |

## Traffic Flow

1. Users access the public Application Load Balancer.
2. The ALB forwards HTTP traffic to the target group on port 8080.
3. The target group distributes requests across private EC2 instances.
4. Nginx serves the application page.
5. The `/health` endpoint returns HTTP 200 for health checks.

## Server Configuration

Ansible configures Nginx on private EC2 instances using AWS Systems Manager.

The playbook:

- Transfers local Nginx Debian packages to the instances.
- Installs Nginx using offline packages.
- Configures Nginx to listen on port 8080.
- Deploys the website.
- Creates a `/health` endpoint.
- Ensures Nginx is enabled and running.

## Repository Structure

```text
aws-ha-infrastructure/
├── ansible/
│   ├── packages/              # Local packages (not committed)
│   ├── nginx.yml
│   ├── index.html
│   ├── server-a.html
│   └── server-b.html
├── terraform/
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
├── ansible.cfg
├── aws_ec2-example.yml
├── inventory.ini.example
└── .gitignore
```

## Prerequisites

- AWS account and configured AWS CLI credentials
- Terraform
- Ansible
- `amazon.aws` Ansible collection
- AWS Systems Manager Session Manager plugin
- Appropriate IAM permissions
- Local Nginx Debian packages compatible with the target Ubuntu version

## Configuration

Clone the repository:

```bash
git clone <YOUR_REPOSITORY_URL>
cd aws-ha-infrastructure
```

Prepare the dynamic inventory configuration:

```bash
cp aws_ec2-example.yml aws_ec2.yml
```

Edit `aws_ec2.yml` and configure your own S3 transfer bucket name.

Install the required Ansible collection:

```bash
ansible-galaxy collection install amazon.aws
```

Place the required Nginx packages in:

```text
ansible/packages/
```

## Infrastructure Deployment

Initialize Terraform:

```bash
cd terraform
terraform init
```

Review the planned changes:

```bash
terraform plan
```

Provision the infrastructure only when you are ready and have reviewed the expected AWS costs:

```bash
terraform apply
```

## Ansible Configuration

From the project root, verify the playbook:

```bash
ansible-playbook --syntax-check ansible/nginx.yml
```

Discover EC2 instances using the dynamic inventory:

```bash
ansible-inventory -i aws_ec2.yml --graph
```

Run the configuration playbook:

```bash
ansible-playbook -i aws_ec2.yml ansible/nginx.yml
```

## Validation

Verify the target group health in AWS and test the application through the ALB DNS name:

```bash
curl -i http://<ALB_DNS_NAME>/health
```

Expected health response:

```text
HTTP 200
healthy
```

## Security Considerations

- Application EC2 instances are deployed in private subnets.
- EC2 inbound application traffic is restricted to the ALB security group.
- Systems Manager is used instead of exposing SSH access.
- IAM instance profiles provide instance permissions.
- S3 public access is blocked for the Ansible transfer bucket.
- Terraform state, local inventory files, credentials and local packages are excluded from Git.

## Current Scope and Limitations

- The ALB has an HTTP listener; HTTPS listener and certificate configuration are not included.
- Database subnets and an RDS security group are provisioned, but an RDS database instance is not part of this implementation.
- Private subnet NAT-based internet access is not configured.
- Nginx packages are supplied locally for offline installation.
- AWS resources used during the lab have been destroyed to avoid ongoing charges.

## Cleanup

When running your own deployment, remove provisioned resources after testing:

```bash
cd terraform
terraform destroy
```

Review the destroy plan and confirm that all billable resources have been removed.

---

**Project Focus:** AWS Cloud Infrastructure | Terraform | Ansible | High Availability | DevOps
