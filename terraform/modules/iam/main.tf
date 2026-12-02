# Jenkins EC2 Trust Policy
data "aws_iam_policy_document" "jenkins_assume_role" {
  statement {
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }

    actions = ["sts:AssumeRole"]
  }
}

resource "aws_iam_role" "jenkins" {
  name               = "${var.project_name}-${var.environment}-jenkins-role"
  assume_role_policy = data.aws_iam_policy_document.jenkins_assume_role.json
}

data "aws_iam_policy_document" "jenkins_ecr" {
  statement {
    effect = "Allow"

    actions = [
      "ecr:GetAuthorizationToken"
    ]

    resources = ["*"]
  }

  statement {
    effect = "Allow"

    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:InitiateLayerUpload",
      "ecr:UploadLayerPart",
      "ecr:CompleteLayerUpload",
      "ecr:PutImage"
    ]

    resources = var.ecr_repository_arns
  }
}


resource "aws_iam_policy" "jenkins_ecr" {
  name        = "${var.project_name}-${var.environment}-jenkins-ecr-policy"
  description = "Allow Jenkins to push Docker images to project ECR repositories"

  policy = data.aws_iam_policy_document.jenkins_ecr.json
}

resource "aws_iam_role_policy_attachment" "jenkins_ecr" {
  role       = aws_iam_role.jenkins.name
  policy_arn = aws_iam_policy.jenkins_ecr.arn
}

resource "aws_iam_instance_profile" "jenkins" {
  name = "${var.project_name}-${var.environment}-jenkins-profile"
  role = aws_iam_role.jenkins.name
}

resource "aws_iam_role" "eks_cluster" {
  name               = "${var.project_name}-${var.environment}-eks-cluster-role"
  assume_role_policy = data.aws_iam_policy_document.eks_cluster_assume_role.json
}

resource "aws_iam_role_policy_attachment" "eks_cluster" {
  role = aws_iam_role.eks_cluster.name

  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
}

# EKS Worker Node Trust Policy
data "aws_iam_policy_document" "eks_node_assume_role" {
  statement {
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }

    actions = ["sts:AssumeRole"]
  }
}

resource "aws_iam_role" "eks_node" {
  name               = "${var.project_name}-${var.environment}-eks-node-role"
  assume_role_policy = data.aws_iam_policy_document.eks_node_assume_role.json
}

resource "aws_iam_role_policy_attachment" "eks_node_worker" {
  role = aws_iam_role.eks_node.name

  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
}

resource "aws_iam_role_policy_attachment" "eks_node_ecr" {
  role = aws_iam_role.eks_node.name

  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryPullOnly"
}

# EKS Cluster Trust Policy
data "aws_iam_policy_document" "eks_cluster_assume_role" {
  statement {
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["eks.amazonaws.com"]
    }

    actions = ["sts:AssumeRole"]
  }
}

# Trust policy for EKS Pod Identity
data "aws_iam_policy_document" "vpc_cni_assume_role" {
  statement {
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["pods.eks.amazonaws.com"]
    }

    actions = [
      "sts:AssumeRole",
      "sts:TagSession"
    ]
  }
}

# Dedicated IAM role for VPC CNI
resource "aws_iam_role" "vpc_cni" {
  name               = "${var.project_name}-${var.environment}-vpc-cni-role"
  assume_role_policy = data.aws_iam_policy_document.vpc_cni_assume_role.json
}

# Attach VPC CNI permissions
resource "aws_iam_role_policy_attachment" "vpc_cni" {
  role       = aws_iam_role.vpc_cni.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
}

# Trust policy for EBS CSI Pod Identity
data "aws_iam_policy_document" "ebs_csi_assume_role" {
  statement {
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["pods.eks.amazonaws.com"]
    }

    actions = [
      "sts:AssumeRole",
      "sts:TagSession"
    ]
  }
}

# IAM role for EBS CSI driver
resource "aws_iam_role" "ebs_csi" {
  name               = "${var.project_name}-${var.environment}-ebs-csi-role"
  assume_role_policy = data.aws_iam_policy_document.ebs_csi_assume_role.json
}

# Attach AWS managed EBS CSI permissions
resource "aws_iam_role_policy_attachment" "ebs_csi" {
  role       = aws_iam_role.ebs_csi.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy"
}

resource "aws_iam_role_policy_attachment" "jenkins_ssm" {
  role       = aws_iam_role.jenkins.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_policy" "ansible_s3_access" {
  name        = "${var.project_name}-${var.environment}-ansible-s3-access"
  description = "S3 access for Ansible SSM file transfers"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:ListBucket",
          "s3:GetBucketLocation"
        ]
        Resource = var.ansible_transfer_bucket_arn
      },
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject"
        ]
        Resource = "${var.ansible_transfer_bucket_arn}/*"
      }
    ]
  })
}

# Look up the existing Ansible controller IAM user
data "aws_iam_user" "ansible_controller" {
  user_name = var.ansible_controller_user_name
}

# Trust policy: allow Rohit to assume this role
data "aws_iam_policy_document" "ansible_assume_role" {
  statement {
    effect = "Allow"

    principals {
      type        = "AWS"
      identifiers = [data.aws_iam_user.ansible_controller.arn]
    }

    actions = ["sts:AssumeRole"]
  }
}

resource "aws_iam_role" "ansible_controller" {
  name               = "${var.project_name}-${var.environment}-ansible-controller-role"
  assume_role_policy = data.aws_iam_policy_document.ansible_assume_role.json
}

resource "aws_iam_role_policy_attachment" "ansible_s3_access" {
  role       = aws_iam_role.ansible_controller.name
  policy_arn = aws_iam_policy.ansible_s3_access.arn
}

data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

resource "aws_iam_policy" "ansible_ssm_access" {
  name        = "${var.project_name}-${var.environment}-ansible-ssm-access"
  description = "Allow Ansible to manage Jenkins EC2 through SSM"

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "StartSessionOnJenkins"
        Effect = "Allow"

        Action = [
          "ssm:StartSession"
        ]

        Resource = "arn:aws:ec2:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:instance/*"

        Condition = {
          StringEquals = {
            "ssm:resourceTag/Project"     = var.project_name
            "ssm:resourceTag/Environment" = var.environment
            "ssm:resourceTag/Role"        = "CI-Server"
          }
        }
      },
      {
        Sid    = "AllowSessionDocument"
        Effect = "Allow"

        Action = [
          "ssm:StartSession"
        ]

          Resource = [
    "arn:aws:ssm:*:*:document/SSM-SessionManagerRunShell",
    "arn:aws:ssm:${data.aws_region.current.region}::document/AWS-StartPortForwardingSession"
  ]
      },
      {
        Sid    = "ManageOwnSessions"
        Effect = "Allow"

        Action = [
          "ssm:TerminateSession",
          "ssm:ResumeSession",
          "ssmmessages:OpenDataChannel"
        ]

        Resource = "arn:aws:ssm:*:*:session/*"

        Condition = {
          StringEquals = {
            "ssm:resourceTag/aws:ssmmessages:session-id" = "$${aws:userid}"
          }
        }
      },
      {
        Sid    = "DescribeSSMResources"
        Effect = "Allow"

        Action = [
          "ssm:DescribeInstanceInformation",
          "ssm:DescribeSessions",
          "ssm:GetConnectionStatus",
          "ec2:DescribeInstances",
          "ec2:DescribeAvailabilityZones"
        ]

        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "ansible_ssm_access" {
  role       = aws_iam_role.ansible_controller.name
  policy_arn = aws_iam_policy.ansible_ssm_access.arn
}

resource "aws_iam_policy" "ansible_assume_role" {
  name        = "${var.project_name}-${var.environment}-ansible-assume-role"
  description = "Allow the Ansible controller IAM user to assume its role"

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"
        Action = [
          "sts:AssumeRole"
        ]
        Resource = aws_iam_role.ansible_controller.arn
      }
    ]
  })
}

resource "aws_iam_user_policy_attachment" "ansible_assume_role" {
  user       = var.ansible_controller_user_name
  policy_arn = aws_iam_policy.ansible_assume_role.arn
}