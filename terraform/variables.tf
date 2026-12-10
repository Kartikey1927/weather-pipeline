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

variable "databricks_notebook_dir" {
  description = "Workspace folder holding 02_bronze, 03_silver, 04_gold"
  type        = string
}

variable "job_schedule_cron" {
  description = "Quartz cron for the medallion refresh (sec min hour day month weekday)"
  type        = string
  default     = "0 15 0/3 * * ?" # :15 past every 3rd hour, after Lambda has run
}
