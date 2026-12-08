# Ansible deployment

1. Copy `inventory.ini.example` to `inventory.ini`, replace the IPs and key path.
2. Put the real MongoDB application password in Ansible Vault; do not commit it:
   `ansible-vault encrypt_string 'A_LONG_RANDOM_PASSWORD' --name 'mongo_app_password'`
   Replace the placeholder in `group_vars/all.yml` with the generated YAML.
3. Run connectivity checks:
   `ansible all -i inventory.ini -m ping`
4. Configure MongoDB first:
   `ansible-playbook -i inventory.ini site.yml --ask-vault-pass`
5. Deploy frontend/backend:
   `ansible-playbook -i inventory.ini deploy.yml --ask-vault-pass`

The database is private. SSH reaches it through the public web EC2 using ProxyJump.
The web host serves the React production build with Nginx and proxies `/api/*` to
Express on localhost:3001. MongoDB port 27017 is never exposed to the internet.
