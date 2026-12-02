variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "subnet_id" {
  description = "Private subnet ID for Jenkins EC2"
  type        = string
}

variable "security_group_id" {
  description = "Jenkins security group ID"
  type        = string
}

variable "instance_profile_name" {
  description = "IAM instance profile for Jenkins EC2"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type for Jenkins"
  type        = string
  default     = "t3.micro"
}

variable "root_volume_size" {
  description = "Jenkins EC2 root volume size in GB"
  type        = number
  default     = 30
}