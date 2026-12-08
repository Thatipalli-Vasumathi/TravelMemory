# TravelMemory: Terraform + Ansible on AWS

Infrastructure-as-code assignment for deploying the supplied MERN application:
https://github.com/UnpredictablePrashant/TravelMemory

## Architecture

Browser -> Internet Gateway -> public EC2 (Nginx + React build + Express/Node.js)
-> private EC2 (MongoDB). The public subnet has an Internet Gateway route. The
private subnet uses a NAT Gateway for outbound package downloads. MongoDB accepts
connections only from the web instance security group.

## Prerequisites

- AWS account and configured billing alerts
- AWS CLI v2, Terraform >= 1.5, Ansible, Git, OpenSSH
- Existing EC2 key pair in the selected region
- Your current public IPv4 address in CIDR form (`x.x.x.x/32`)

## 1. Configure AWS

```bash
aws configure
aws sts get-caller-identity
```

Use an IAM identity with permissions to create VPC, subnet, route, NAT/EIP,
security groups, EC2, IAM role/profile and related resources. Avoid root credentials.

## 2. Provision infrastructure

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# Edit key_name and admin_cidr. Never commit terraform.tfvars.
terraform init
terraform fmt -recursive
terraform validate
terraform plan
terraform apply
terraform output
```

Record `web_public_ip` and `database_private_ip`. Terraform state contains infrastructure
metadata and should be treated as sensitive; do not commit state files.

## 3. Configure Ansible

```bash
cd ../ansible
cp inventory.ini.example inventory.ini
# Replace IPs and PEM path. The DB host uses SSH ProxyJump through web.
chmod 600 ~/.ssh/YOUR_KEY.pem
ansible all -i inventory.ini -m ping
```

Encrypt the database password using Ansible Vault and replace the placeholder in
`group_vars/all.yml`. Then run:

```bash
ansible-playbook -i inventory.ini site.yml --ask-vault-pass
ansible-playbook -i inventory.ini deploy.yml --ask-vault-pass
```

Open `http://WEB_PUBLIC_IP`. Check `http://WEB_PUBLIC_IP/health` and the `/api/trip`
endpoint. The source project's README defines the API endpoints and environment
variables; this configuration uses port 3001 and the React build-time variable
`REACT_APP_BACKEND_URL=/api`.

## 4. Verification

```bash
ssh -i ~/.ssh/YOUR_KEY.pem ubuntu@WEB_PUBLIC_IP
pm2 status
pm2 logs travelmemory-backend
curl -i http://localhost:3001/health
curl -i http://localhost/health
curl -i http://localhost/api/trip
```

On database host (via SSH ProxyJump):
```bash
ssh -i ~/.ssh/YOUR_KEY.pem -J ubuntu@WEB_PUBLIC_IP ubuntu@DATABASE_PRIVATE_IP
sudo systemctl status mongod
sudo ss -lntp | grep 27017
```

## 5. Cleanup (important)

NAT Gateways and Elastic IPs can incur ongoing charges. When finished and after
saving evidence, run:

```bash
cd terraform
terraform destroy
```

Review the plan carefully before confirming. This deletes the AWS resources.

## Security notes

- SSH on the public instance is limited to your IPv4 `/32`.
- The database instance has no public IP; SSH and MongoDB are allowed only from
  the web instance security group.
- Application traffic reaches Express through Nginx; port 3001 is not internet-open.
- MongoDB authorization is enabled; use a long unique password in Ansible Vault.
- IAM role is limited to Systems Manager messaging/instance registration actions.
- Do not commit private keys, `.env`, `terraform.tfstate`, `terraform.tfvars`,
  inventory containing private details, or vault passwords.

## Deliverables

- `terraform/`: Terraform infrastructure code and example variables
- `ansible/`: MongoDB and application playbooks
- `docs/IMPLEMENTATION_REPORT.md`: detailed report and architecture
- `docs/SCREENSHOT_CHECKLIST.md`: evidence checklist

**Important:** This repository contains deployment automation, not proof of a live
deployment. Run it in your own AWS account and capture your own screenshots.
