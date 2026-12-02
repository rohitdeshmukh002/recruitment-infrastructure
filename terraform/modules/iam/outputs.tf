output "jenkins_role_arn" {
  description = "Jenkins IAM role ARN"
  value       = aws_iam_role.jenkins.arn
}

output "jenkins_instance_profile_name" {
  description = "Jenkins EC2 instance profile name"
  value       = aws_iam_instance_profile.jenkins.name
}

output "vpc_cni_role_arn" {
  description = "IAM role ARN for EKS VPC CNI Pod Identity"
  value       = aws_iam_role.vpc_cni.arn
}

output "ebs_csi_role_arn" {
  description = "IAM role ARN for EBS CSI Pod Identity"
  value       = aws_iam_role.ebs_csi.arn
}

output "ansible_s3_policy_arn" {
  value = aws_iam_policy.ansible_s3_access.arn
}

output "eks_cluster_role_arn" {
  description = "IAM role ARN for EKS control plane"
  value       = aws_iam_role.eks_cluster.arn
}

output "eks_node_role_arn" {
  description = "IAM role ARN for EKS worker nodes"
  value       = aws_iam_role.eks_node.arn
}

output "ansible_controller_role_arn" {
  description = "IAM role assumed by the local Ansible controller"
  value       = aws_iam_role.ansible_controller.arn
}