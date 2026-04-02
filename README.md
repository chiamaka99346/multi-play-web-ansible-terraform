# Ansible + Terraform Multi-Playbook Web Deployment

A complete infrastructure-as-code and configuration management solution that automates the deployment of nginx web servers on AWS using Terraform and Ansible.

## 📋 Project Overview

This project demonstrates a modern DevOps workflow combining:
- **Terraform**: Infrastructure provisioning on AWS (VPC, subnets, security groups, EC2 instances)
- **Ansible**: Configuration management and web server deployment across multiple playbooks

The deployment creates a scalable web infrastructure with automated nginx setup and static content deployment.

---

## 🏗️ Project Structure

```
.
├── README.md                    # This file
├── main.tf                      # Main Terraform configuration
├── variables.tf                 # Terraform variables and defaults
├── outputs.tf                   # Terraform output values
├── terraform.tfvars             # Terraform variable overrides
├── terraform.tfstate            # Terraform state file (generated)
├── terraform.tfstate.backup     # Terraform state backup (generated)
├── site.yml                     # Ansible master playbook (3 plays)
├── inventory.ini                # Ansible inventory with host groupings
└── files/
    └── index.html               # Static HTML content to deploy
```

---

## 📋 Prerequisites

Before you begin, ensure you have the following installed and configured:

### Required Tools
- **Terraform** (v1.0+): [Install Terraform](https://learn.hashicorp.com/tutorials/terraform/install-cli)
- **Ansible** (v2.9+): `pip install ansible`
- **AWS CLI** (v2+): [Install AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html)
- **SSH Key Pair**: Generated locally for EC2 access

### AWS Prerequisites
- Active AWS account with appropriate permissions
- AWS credentials configured locally (`~/.aws/credentials` or environment variables)
- EU-North-1 region availability (or modify `aws_region` in `terraform.tfvars`)

### Local Machine Requirements
- Python 3.6+ (for Ansible)
- SSH client installed
- Bash or compatible shell

---

## 🔧 Configuration Setup

### Step 1: Generate SSH Key Pair

If you don't have an Ed25519 SSH key, generate one:

```bash
ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519 -N ""
```

This creates:
- `~/.ssh/id_ed25519` (private key)
- `~/.ssh/id_ed25519.pub` (public key)

### Step 2: Create AWS Key Pair

Import your public key to AWS:

```bash
aws ec2 import-key-pair \
  --key-name ansible-lab-key \
  --public-key-material file://~/.ssh/id_ed25519.pub \
  --region eu-north-1
```

> **Note**: The key name must match the `key_name` variable in `terraform.tfvars`

### Step 3: Configure AWS Credentials

Ensure your AWS credentials are set up:

```bash
aws configure
```

Or set environment variables:
```bash
export AWS_ACCESS_KEY_ID=your_access_key
export AWS_SECRET_ACCESS_KEY=your_secret_key
export AWS_DEFAULT_REGION=eu-north-1
```

### Step 4: Install Dependencies

Install Python dependencies for Ansible:

```bash
pip install ansible boto3 botocore
```

---

## 🚀 Deployment Guide

### Step 1: Initialize Terraform

Initialize Terraform working directory:

```bash
terraform init
```

This downloads required AWS provider plugins.

### Step 2: Review Infrastructure Plan

Preview the resources that will be created:

```bash
terraform plan
```

**Expected output**: Shows creation of:
- 1 VPC
- 1 Subnet
- 1 Internet Gateway
- 1 Route Table
- 1 Security Group
- 4 EC2 instances (web1, web2, app1, db1)

### Step 3: Apply Terraform Configuration

Create the AWS infrastructure:

```bash
terraform apply
```

When prompted, type `yes` to confirm.

**This step**:
- Creates all AWS resources
- Generates `terraform.tfstate` file
- Outputs public IP addresses

**Sample output**:
```
Outputs:

public_ips = [
  "16.170.7.20",
  "13.53.71.157",
  "13.50.246.1",
  "13.51.45.75",
]

ssh_access_commands = [
  "ssh -i ~/.ssh/id_ed25519 ubuntu@16.170.7.20",
  "ssh -i ~/.ssh/id_ed25519 ubuntu@13.53.71.157",
  "ssh -i ~/.ssh/id_ed25519 ubuntu@13.50.246.1",
  "ssh -i ~/.ssh/id_ed25519 ubuntu@13.51.45.75",
]
```

### Step 4: Update Ansible Inventory

Update `inventory.ini` with the actual public IPs from Terraform output:

```ini
[web]
16.170.7.20
13.53.71.157

[app]
13.50.246.1

[db]
13.51.45.75

[all:vars]
ansible_user=ubuntu
ansible_ssh_private_key_file=~/.ssh/id_ed25519
ansible_ssh_common_args='-o StrictHostKeyChecking=no'
```

### Step 5: Test Ansible Connectivity

Verify Ansible can reach all hosts:

```bash
ansible all -i inventory.ini -m ping
```

**Expected output**:
```
16.170.7.20 | SUCCESS => {
    "changed": false,
    "ping": "pong"
}
13.53.71.157 | SUCCESS => {
    "changed": false,
    "ping": "pong"
}
...
```

> **Troubleshooting**: If ping fails, wait 30-60 seconds for EC2 instances to fully boot and ensure security group allows SSH (port 22).

### Step 6: Execute Ansible Playbook

Deploy nginx and the website:

```bash
ansible-playbook -i inventory.ini site.yml
```

This runs three Ansible plays:

**Play 1: Install & Configure Web Server**
- Installs nginx package
- Starts and enables nginx service

**Play 2: Deploy Static Content**
- Copies `files/index.html` to `/var/www/html/index.html`
- Sets correct permissions
- Reloads nginx to serve new content

**Play 3: Verify Deployment**
- Runs from localhost (control machine)
- Checks each web server returns HTTP 200 status
- Confirms successful deployment

**Expected output**:
```
PLAY [Install and configure nginx] ****

TASK [Install nginx] ****
changed: [16.170.7.20]
changed: [13.53.71.157]

...

PLAY [Deploy static website content] ****

TASK [Copy index.html to web server] ****
changed: [16.170.7.20]
changed: [13.53.71.157]
notify: Reload nginx

...

PLAY [Verify website is accessible] ****

TASK [Check each web server returns HTTP 200] ****
ok: [localhost] => (item=16.170.7.20)
ok: [localhost] => (item=13.53.71.157)
```

---

## ✅ Verification

### Test Web Server Access

Visit your web servers in a browser or use curl:

```bash
curl http://16.170.7.20
curl http://13.53.71.157
```

You should receive the HTML content from `files/index.html`.

### SSH into Web Servers

Manually verify nginx installation:

```bash
ssh -i ~/.ssh/id_ed25519 ubuntu@16.170.7.20
sudo systemctl status nginx
curl localhost
```

---

## 🧹 Cleanup

To avoid AWS charges, destroy all resources:

```bash
terraform destroy
```

When prompted, type `yes` to confirm deletion of all AWS resources.

**This step**:
- Terminates all EC2 instances
- Deletes VPC and subnets
- Removes security groups and internet gateway
- Maintains local files for future redeployment

---

## 📝 Configuration Reference

### Terraform Variables (`terraform.tfvars`)

| Variable | Default | Description |
|----------|---------|-------------|
| `aws_region` | `eu-north-1` | AWS region for resources |
| `key_name` | `ansible-lab-key` | EC2 key pair name |

**Modify these** in `terraform.tfvars` before deployment to change AWS region or access via different key.

### Ansible Variables (`inventory.ini`)

| Variable | Description |
|----------|-------------|
| `ansible_user` | SSH user (ubuntu for AWS AMI) |
| `ansible_ssh_private_key_file` | Path to private SSH key |
| `ansible_ssh_common_args` | SSH options (disable host key checking) |

---

## 🔐 Security Considerations

⚠️ **Important**: This configuration is for educational purposes. For production:

1. **Restrict SSH/HTTP**: Modify security group CIDR blocks from `0.0.0.0/0` to specific IPs
2. **Use HTTPS**: Deploy SSL certificates and configure nginx for HTTPS
3. **Key Management**: Store SSH keys securely (AWS Secrets Manager, HashiCorp Vault)
4. **IAM Roles**: Create restrictive IAM policies instead of using full credentials
5. **VPC**: Implement proper network segmentation and subnets
6. **State File**: Store `terraform.tfstate` in remote backend (S3 + DynamoDB)

---

## 🐛 Troubleshooting

### Issue: Terraform apply fails with permission denied

**Solution**: Verify AWS credentials are configured:
```bash
aws sts get-caller-identity
```

### Issue: Ansible ping fails with "Permission denied"

**Solution**: 
1. Verify SSH key is in `~/.ssh/` directory
2. Check key permissions: `chmod 600 ~/.ssh/id_ed25519`
3. Wait 60 seconds for EC2 instances to fully initialize
4. Verify security group allows SSH (port 22)

### Issue: "No module named 'boto3'"

**Solution**: Install Python AWS dependencies:
```bash
pip install boto3 botocore
```

### Issue: Nginx deploy hangs or fails

**Solution**:
1. Check connectivity: `ansible all -i inventory.ini -m ping`
2. Verify instance is running: `ssh -i ~/.ssh/id_ed25519 ubuntu@<IP>`
3. Check internet access on instance for apt packages
4. Rerun playbook: `ansible-playbook -i inventory.ini site.yml -v`

### Issue: Website returns 403 Forbidden

**Solution**: Verify file permissions on web server:
```bash
ssh -i ~/.ssh/id_ed25519 ubuntu@<IP>
ls -la /var/www/html/index.html
sudo cat /var/www/html/index.html
```

---

## 📚 Architecture Diagram

```
┌─────────────────────────────────────────────────────────────┐
│                     AWS Account                              │
│  ┌──────────────────────────────────────────────────────┐   │
│  │              VPC (10.0.0.0/16)                       │   │
│  │  ┌────────────────────────────────────────────────┐  │   │
│  │  │      Subnet (10.0.1.0/24)                      │  │   │
│  │  │  ┌──────────────┐  ┌──────────────┐            │  │   │
│  │  │  │   EC2: web1  │  │   EC2: web2  │            │  │   │
│  │  │  │   nginx      │  │   nginx      │            │  │   │
│  │  │  │ 16.170.7.20  │  │ 13.53.71.157 │            │  │   │
│  │  │  └──────────────┘  └──────────────┘            │  │   │
│  │  │  ┌──────────────┐  ┌──────────────┐            │  │   │
│  │  │  │  EC2: app1   │  │   EC2: db1   │            │  │   │
│  │  │  │ 13.50.246.1  │  │ 13.51.45.75  │            │  │   │
│  │  │  └──────────────┘  └──────────────┘            │  │   │
│  │  └────────────────────────────────────────────────┘  │   │
│  │                                                       │   │
│  │  Security Group: allow-ssh-http                      │   │
│  │  - Ingress: 22 (SSH), 80 (HTTP)                     │   │
│  │  - Egress: All traffic                              │   │
│  └──────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────┘
         ↑
         │ (Terraform provisions)
         │
    ┌────────────────┐
    │  Your Machine  │
    │ ┌────────────┐ │
    │ │ Terraform  │ │ (Step 1-3)
    │ │ Playbooks  │ │ Create infrastructure
    │ └────────────┘ │
    │ ┌────────────┐ │
    │ │  Ansible   │ │ (Step 5-6)
    │ │ Playbooks  │ │ Configure servers
    │ └────────────┘ │
    └────────────────┘
```

---

## 🔄 Workflow Summary

```
1. SSH Key Setup          → Generate/import key pair to AWS
2. Terraform Init        → Initialize Terraform
3. Terraform Plan        → Review infrastructure changes
4. Terraform Apply       → Create AWS resources
5. Update Inventory      → Add EC2 public IPs to inventory.ini
6. Ansible Ping Test     → Verify connectivity
7. Ansible Playbook      → Deploy nginx + website
8. Verification          → Test web servers
9. Access Website        → curl or browser
10. Cleanup (optional)   → terraform destroy
```

---

## 📞 Support & Next Steps

### Learn More
- [Terraform AWS Provider Docs](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [Ansible Documentation](https://docs.ansible.com/)
- [AWS VPC Documentation](https://docs.aws.amazon.com/vpc/)

### Extend This Project
- Add SSL/TLS certificates with Let's Encrypt
- Implement CI/CD pipeline with GitHub Actions
- Add monitoring with CloudWatch
- Use Terraform remote state on S3
- Create additional playbooks for database setup
- Implement auto-scaling groups

---

## 📄 License

This project is provided as-is for educational purposes.

---

**Happy Deploying! 🚀**
