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

variable "databricks_host" {
  description = "Databricks workspace URL, e.g. https://dbc-xxxx.cloud.databricks.com"
  type        = string
}

variable "databricks_token_param" {
  description = "SSM SecureString name holding the Databricks token (created by hand, not by Terraform)"
  type        = string
  default     = "/weather-pipeline/databricks-token"
}