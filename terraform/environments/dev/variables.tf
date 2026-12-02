variable "aws_region" {
  type    = string
  default = "ap-south-1"
}

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "project_name" {
  type    = string
  default = "recruitment"
}

variable "environment" {
  type    = string
  default = "dev"
}

variable "eks_public_access_cidrs" {
  description = "Trusted public IPv4 CIDRs allowed to access the EKS API"
  type        = list(string)
}