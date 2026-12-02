output "vpc_id" {
  description = "ID of the recruitment VPC"
  value       = aws_vpc.main.id
}

output "vpc_cidr_block" {
  description = "CIDR block of the recruitment VPC"
  value       = aws_vpc.main.cidr_block
}

output "vpc_arn" {
  description = "ARN of the recruitment VPC"
  value       = aws_vpc.main.arn
}

output "alb_security_group_id" {
  description = "ID of the ALB security group"
  value       = aws_security_group.alb.id
}

output "private_subnet_ids" {
  description = "Private subnet IDs for EKS worker nodes"
  value = [
    aws_subnet.private_1.id,
    aws_subnet.private_2.id
  ]
}

output "public_subnet_ids" {
  description = "Public subnet IDs for internet-facing load balancers"
  value = [
    aws_subnet.public_1.id,
    aws_subnet.public_2.id
  ]
}

output "jenkins_security_group_id" {
  description = "Security group ID for Jenkins EC2"
  value       = aws_security_group.jenkins.id
}