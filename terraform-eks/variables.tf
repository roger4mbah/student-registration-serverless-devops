variable "aws_region" {
  description = "AWS region for the EKS environment"
  type        = string
  default     = "us-east-1"
}

variable "cluster_name" {
  description = "EKS cluster name"
  type        = string
  default     = "student-registration-eks"
}

variable "kubernetes_version" {
  description = "EKS Kubernetes version"
  type        = string
  default     = "1.37"
}

variable "vpc_cidr" {
  description = "Dedicated EKS VPC CIDR"
  type        = string
  default     = "10.20.0.0/16"
}

variable "availability_zones" {
  description = "Availability Zones for the EKS network"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b", "us-east-1c"]
}

variable "public_subnets" {
  description = "Public worker and load-balancer subnets"
  type        = list(string)
  default     = ["10.20.1.0/24", "10.20.2.0/24", "10.20.3.0/24"]
}

variable "private_subnets" {
  description = "Private EKS control-plane subnets"
  type        = list(string)
  default     = ["10.20.11.0/24", "10.20.12.0/24", "10.20.13.0/24"]
}


variable "cluster_admin_principal_arn" {
  description = "IAM user or role ARN authorized as EKS cluster administrator"
  type        = string
}

variable "eks_api_admin_cidrs" {
  description = "Public IPv4 CIDRs allowed to access the EKS API"
  type        = list(string)
  default     = ["71.120.22.95/32"]
}

variable "node_instance_types" {
  description = "EC2 instance types for EKS managed workers"
  type        = list(string)
  default     = ["m7i.large"]
}

variable "node_min_size" {
  description = "Minimum managed worker count"
  type        = number
  default     = 3
}

variable "node_max_size" {
  description = "Maximum managed worker count"
  type        = number
  default     = 3
}

variable "node_desired_size" {
  description = "Desired managed worker count"
  type        = number
  default     = 3
}

variable "node_disk_size" {
  description = "Worker root volume size in GiB"
  type        = number
  default     = 50
}

variable "project_name" {
  description = "Project tag"
  type        = string
  default     = "student-registration"
}

variable "environment" {
  description = "Environment tag"
  type        = string
  default     = "aws-lab"
}
