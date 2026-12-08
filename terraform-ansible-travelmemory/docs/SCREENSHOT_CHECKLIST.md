# Screenshot / video evidence checklist

Capture your own screenshots after completing deployment. Suggested filenames:

1. `01-aws-cli-identity.png` — `aws sts get-caller-identity` (hide account details if sharing publicly).
2. `02-terraform-init-validate.png` — successful init and validate.
3. `03-terraform-apply.png` — apply completion.
4. `04-vpc-subnets.png` — VPC with public and private subnets.
5. `05-network-gateways-routes.png` — IGW, NAT Gateway, and route tables.
6. `06-ec2-instances.png` — web public EC2 and private database EC2.
7. `07-security-groups.png` — SSH `/32`, HTTP/HTTPS, DB ingress from web SG.
8. `08-ansible-ping.png` — Ansible connectivity to both hosts.
9. `09-mongodb-service.png` — `systemctl status mongod`.
10. `10-pm2-status.png` — backend PM2 process online.
11. `11-nginx-config-test.png` — `sudo nginx -t` successful.
12. `12-api-health.png` — successful `/health` and `/api/trip` checks.
13. `13-browser-app.png` — TravelMemory application loaded in browser.
14. `14-database-private-ip.png` — EC2 console showing database has no public IPv4.

Do not fabricate screenshots or expose passwords, private keys, tokens, or `.env` values.
