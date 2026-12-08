# Implementation Report: Deploying a MERN Application through Terraform and Ansible

## 1. Objective
The objective is to deploy the TravelMemory MERN application on AWS by using Terraform
for repeatable infrastructure provisioning and Ansible for operating-system configuration,
database setup, and application deployment. The design follows the assignment's required
public and private subnet layout.

## 2. Application and technology stack
The supplied application repository is `UnpredictablePrashant/TravelMemory`. Its README
describes a React frontend, Node.js/Express backend, and MongoDB database. The documented
backend configuration uses `MONGO_URI`, `PORT`, and `CORS_ORIGIN`; the frontend uses
`REACT_APP_BACKEND_URL`. The API includes `/trip`, `/trip/:id`, `/uploads/:file`, and
`/health`.

Tools: AWS VPC, EC2, Internet Gateway, NAT Gateway, route tables, security groups,
IAM instance profile, Terraform, Ansible, Ubuntu 22.04, Node.js, NPM, PM2, Nginx,
MongoDB 7.0, Git.

## 3. Architecture and component interaction
1. A browser requests the public EC2 address over HTTP.
2. Nginx on the public EC2 serves the compiled React application from its build directory.
3. React sends API requests to the same origin under `/api`.
4. Nginx reverse-proxies `/api/` requests to the Express service on `127.0.0.1:3001`.
5. Express reads its MongoDB connection string from the backend `.env` file.
6. Express connects to MongoDB on the private EC2 over TCP 27017.
7. MongoDB authenticates the application account and reads/writes the `travelmemory` database.
8. The database server has no public IP. Its security group permits MongoDB and SSH only
   from the web server security group. The private subnet uses NAT for outbound updates.

## 4. Terraform implementation
Terraform creates:
- One VPC (`10.20.0.0/16`) with DNS support.
- One public subnet (`10.20.1.0/24`) and one private subnet (`10.20.2.0/24`).
- Internet Gateway and public route table with default route to the IGW.
- Elastic IP and NAT Gateway in the public subnet.
- Private route table with default route through the NAT Gateway.
- Public web EC2 and private database EC2 using Ubuntu 22.04.
- Web and database security groups with least-privilege ingress rules.
- EC2 IAM role, instance profile, and SSM messaging permissions.
- Outputs for public web IP and private database IP.

The SSH ingress CIDR is supplied by the operator as a `/32`. An existing EC2 key pair
must be provided. Terraform state and variable files containing actual values are excluded
from source control.

## 5. Ansible implementation
Ansible uses an inventory with the web host's public address and the database host's private
address. SSH ProxyJump routes database administration through the web host.

`site.yml` installs MongoDB, configures the network listener and enables authorization,
starts the service, and creates a least-privilege application user with read/write access
to the application database.

`deploy.yml` installs Git, Nginx, Node.js and PM2; clones the application; installs backend
and frontend dependencies; writes backend environment variables; builds React with
`REACT_APP_BACKEND_URL=/api`; starts Express with PM2; and configures Nginx to serve the
frontend and proxy API traffic.

## 6. Security controls
- SSH to the public EC2 is limited to the administrator's IP.
- The database EC2 is private and has no public IPv4 address.
- MongoDB port 27017 is only allowed from the web security group.
- Express port 3001 is not exposed by the web security group.
- MongoDB authorization is enabled and application credentials are stored using Ansible Vault.
- The backend environment file is permission-restricted.
- EBS root volumes are encrypted.
- IAM permissions are limited to the EC2 Systems Manager messaging actions used here.
- Private keys, state files, credentials and actual variable files must not be committed.

## 7. Deployment procedure
1. Configure AWS CLI and verify identity with `aws sts get-caller-identity`.
2. Edit `terraform/terraform.tfvars` with the key pair name and administrator `/32`.
3. Run `terraform init`, `terraform validate`, `terraform plan`, and `terraform apply`.
4. Copy Terraform outputs into the Ansible inventory.
5. Encrypt the MongoDB password with Ansible Vault.
6. Run the MongoDB playbook, then the application deployment playbook.
7. Browse to `http://WEB_PUBLIC_IP` and verify the API and health endpoint.
8. Capture genuine AWS console, terminal, and browser evidence.

## 8. Testing and validation
Expected checks:
- `terraform validate` succeeds before apply.
- Both EC2 instances reach the running state.
- Ansible ping succeeds for web and database (database via ProxyJump).
- `systemctl status mongod` reports active.
- `pm2 status` shows the backend process online.
- `curl http://localhost:3001/health` returns HTTP 200 when MongoDB is reachable.
- `curl http://localhost/api/trip` returns a JSON response.
- Browser displays the React application at the web public IP.
- MongoDB is not reachable from an arbitrary public host.

Record actual command output and screenshots in the submission. Do not mark tests as passed until they have been run.

## 9. Cost and limitations
A NAT Gateway is billed while provisioned and may incur data processing charges. EC2,
EBS, public IPv4/EIP and data transfer may also incur charges. Use a budget alert and
destroy resources after evidence collection. The example uses one availability zone and
one instance per tier; it is a learning deployment, not a highly available production
design. HTTPS requires a domain and TLS certificate/reverse-proxy configuration, which
are outside the explicit assignment requirements.

## 10. Conclusion
Terraform provides reproducible AWS networking and compute resources. Ansible configures
MongoDB and deploys the Node/React application. The private database tier, restricted
security groups, encrypted storage and managed credentials demonstrate basic cloud
security. The final live result must be verified and documented by the student in their AWS
account before submission.
