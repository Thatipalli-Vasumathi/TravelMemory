output "web_public_ip" { description = "Public IPv4 address of the web/application EC2"; value = aws_instance.web.public_ip }
output "web_public_dns" { value = aws_instance.web.public_dns }
output "web_private_ip" { value = aws_instance.web.private_ip }
output "database_private_ip" { description = "Private IP of MongoDB EC2"; value = aws_instance.database.private_ip }
output "vpc_id" { value = aws_vpc.main.id }
