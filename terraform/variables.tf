variable "aws_region" {
  description = "AWS region for Student Registration infrastructure"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Name of the Student Registration project"
  type        = string
  default     = "student-registration"
}

variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "dev"
}

