variable "aws_region" {
  description = "AWS region for all resources"
  type        = string
  default     = "eu-west-1"
}

variable "alert_email" {
  description = "Email that receives budget alerts"
  type        = string

  validation {
    condition     = can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", var.alert_email))
    error_message = "alert_email must be a valid email address, e.g. name@example.com."
  }
}

variable "monthly_budget_usd" {
  description = "Monthly cost limit for this project in USD"
  type        = number
  default     = 1
}