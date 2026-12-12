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

variable "frontend_origins" {
  description = "Allowed browser origins for API requests"
  type        = list(string)

  default = [
    "http://localhost:8084",
    "http://k8s-studentr-studentr-f2b05ae924-1182261484.us-east-1.elb.amazonaws.com",
    "http://k8s-default-studentr-12309a818b-1863554007.us-east-1.elb.amazonaws.com"
  ]
}
