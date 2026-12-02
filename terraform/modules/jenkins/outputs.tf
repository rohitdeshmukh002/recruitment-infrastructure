output "jenkins_instance_id" {
  description = "Jenkins EC2 instance ID"
  value       = aws_instance.jenkins.id
}

output "jenkins_private_ip" {
  description = "Private IP address of Jenkins EC2"
  value       = aws_instance.jenkins.private_ip
}

output "jenkins_ami_id" {
  description = "AMI used by Jenkins EC2"
  value       = aws_instance.jenkins.ami
}