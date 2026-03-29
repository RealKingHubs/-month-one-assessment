# TechCorp Web Infrastructure Deployment – Month 1 Assessment

## Project Overview
This repository contains the full Terraform configuration for TechCorp's new 3-tier web application. As a Junior Cloud Engineer, I’ve built this to ensure high availability, secure network isolation, and automated server bootstrapping.

The architecture separates the public-facing Load Balancer and Bastion host from the private Web and Database layers, following AWS best practices for security and scalability.

### Key Architecture Features:
*   **High Availability:** Multi-AZ deployment across US-East-1a and 1b.
*   **Security:** Private subnets for Web and DB servers with no direct internet ingress.
*   **Administrative Access:** A hardened Bastion Host (Jump Box) with SSH restricted to my specific IP.
*   **Scalability:** An Application Load Balancer (ALB) handling health checks and traffic distribution.

---

## Prerequisites
*   **Terraform:** version `1.14.5` or higher.
*   **AWS CLI:** Configured with an IAM user having `AdministratorAccess`.
*   **SSH Key Pair:** An existing `.pem` key (e.g., `techcorp-key`).
*   **Your Public IP:** Required for the Bastion security group ingress.

---

## Project Structure
```text
month-one-assessment/
├── main.tf                 # Core VPC, Subnets, SG, EC2, and ALB logic
├── variables.tf            # Input variables with descriptions
├── outputs.tf              # Connection details (ALB URL, Bastion IP, Private IPs)
├── terraform.tfvars.example # Template for your local values
├── user_data/
│   ├── web_server_setup.sh # Apache setup and Instance ID display
│   └── db_server_setup.sh  # PostgreSQL installation and configuration
├── evidence/               # Screenshots of successful deployment
├── terraform.tfstate       # The exported state file
└── README.md               # You are here!



# Deployment Steps

### 1. Configure Variables
Create your `terraform.tfvars` from the example:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Update `my_ip` and `key_name` with your actual details.

### 2. Initialize & Build

```bash
terraform init
terraform apply -auto-approve
```

---

## Critical Troubleshooting: The "502 Bad Gateway" Mystery

During the initial deployment, I faced a major roadblock: the Application Load Balancer (ALB) was throwing **502 Bad Gateway** errors, and the Target Groups showed the instances as **"Unhealthy."**

### My Troubleshooting Journey

1. **Network Audit:** I verified all Security Groups allowed Port 80 from the ALB, and confirmed the NAT Gateways were routing traffic for the private subnets.
2. **Manual Verification:** I SSHed into the Bastion and jumped to the Web Server to confirm Apache was active. It was, but the `index.html` was not displaying the Instance ID.
3. **The Breakthrough:** I discovered the issue was the **Instance Metadata Service (IMDS)**. My original script used IMDSv1, but the instances were configured (by default or security policy) to require **IMDSv2**.

### The Solution

Because IMDSv2 requires a session token, the original `curl` command was failing. I updated the `user_data` script to first fetch a token before querying the metadata:

```bash
# IMDSv2 Token-based Metadata Retrieval
TOKEN=$(curl -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")
INSTANCE_ID=$(curl -H "X-aws-ec2-metadata-token: $TOKEN" -s http://169.254.169.254/latest/meta-data/instance-id)
```

Once I applied this change, the health checks turned green, and the ALB successfully displayed the web pages.

---

## Verifying the Setup

### Web Access (ALB)

Paste the `load_balancer_url` from the Terraform output into your browser.

> **Verification:** Refresh the page. You should see the Instance ID change, proving the Load Balancer is successfully toggling between instances in different AZs.

### SSH Access (Role-Based)

1. **Bastion:** `ssh -i "your-key.pem" ec2-user@<Bastion_Public_IP>`
2. **Web Tier:** From Bastion, run `ssh webuser@<Web_Private_IP>`
3. **Database Tier:** From Bastion, run `ssh dbuser@<Web_Private_IP>`
4. **Postgres Shell:** On the DB server, run `sudo -u postgres psql`

---

## Cleanup

To stop ongoing AWS charges:

```bash
terraform destroy -auto-approve
```