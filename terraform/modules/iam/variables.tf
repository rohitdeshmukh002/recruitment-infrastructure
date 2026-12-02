variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "ecr_repository_arns" {
  type = list(string)
}

variable "ansible_transfer_bucket_arn" {
  description = "S3 bucket ARN used by Ansible SSM transfers"
  type        = string
}

variable "ansible_controller_user_name" {
  description = "Existing IAM user allowed to assume the Ansible controller role"
  type        = string
}