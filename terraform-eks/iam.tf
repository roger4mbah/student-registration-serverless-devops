# The EKS module creates the cluster and managed-node-group IAM roles.
#
# Cluster administrator access is granted to the IAM user or role
# supplied through cluster_admin_principal_arn.
#
# AWS Load Balancer Controller receives AWS permissions through
# EKS Pod Identity, not through the worker-node IAM role.

data "aws_iam_policy_document" "lbc_assume_role" {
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

resource "aws_iam_policy" "aws_load_balancer_controller" {
  name        = "AWSLoadBalancerControllerIAMPolicy"
  description = "IAM permissions for AWS Load Balancer Controller v3.7.1"

  policy = file(
    "${path.module}/policies/aws-load-balancer-controller-iam-policy.json"
  )

  tags = local.common_tags
}

resource "aws_iam_role" "aws_load_balancer_controller" {
  name        = "AmazonEKSLoadBalancerControllerRole"
  description = "EKS Pod Identity role for AWS Load Balancer Controller"

  assume_role_policy = data.aws_iam_policy_document.lbc_assume_role.json

  tags = local.common_tags
}

resource "aws_iam_role_policy_attachment" "aws_load_balancer_controller" {
  role       = aws_iam_role.aws_load_balancer_controller.name
  policy_arn = aws_iam_policy.aws_load_balancer_controller.arn
}

resource "aws_eks_pod_identity_association" "aws_load_balancer_controller" {
  cluster_name    = module.eks.cluster_name
  namespace       = "kube-system"
  service_account = "aws-load-balancer-controller"
  role_arn        = aws_iam_role.aws_load_balancer_controller.arn

  tags = local.common_tags
}
