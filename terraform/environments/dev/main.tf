terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

# Configure the AWS Provider
provider "aws" {
  region = var.aws_region
}

module "vpc" {
  source = "../../modules/vpc"

  vpc_cidr     = var.vpc_cidr
  project_name = var.project_name
  environment  = var.environment
}

module "ecr" {
  source = "../../modules/ecr"

  project_name = var.project_name
  environment  = var.environment
}

module "iam" {
  source = "../../modules/iam"

  project_name        = var.project_name
  environment         = var.environment
  ecr_repository_arns = values(module.ecr.repository_arns)

  ansible_transfer_bucket_arn  = module.ansible_transfer.bucket_arn
  ansible_controller_user_name = "Rohit"
}

module "eks" {
  source = "../../modules/eks"

  project_name = var.project_name
  environment  = var.environment

  cluster_role_arn = module.iam.eks_cluster_role_arn
  node_role_arn    = module.iam.eks_node_role_arn

  private_subnet_ids  = module.vpc.private_subnet_ids
  public_access_cidrs = var.eks_public_access_cidrs

  vpc_cni_role_arn = module.iam.vpc_cni_role_arn
  ebs_csi_role_arn = module.iam.ebs_csi_role_arn

  depends_on = [module.iam]
}

module "jenkins" {
  source = "../../modules/jenkins"

  project_name = var.project_name
  environment  = var.environment

  subnet_id             = module.vpc.private_subnet_ids[0]
  security_group_id     = module.vpc.jenkins_security_group_id
  instance_profile_name = module.iam.jenkins_instance_profile_name

  instance_type    = "t3.micro"
  root_volume_size = 30

  depends_on = [
    module.iam,
    module.vpc
  ]
}

module "ansible_transfer" {
  source = "../../modules/ansible_transfer"

  project_name = var.project_name
  environment  = var.environment

  bucket_name = "recruitment-ansible-transfer-034971967372"
}