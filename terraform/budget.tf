# GUARDRAIL: cost alarm for the whole AWS account, managed as code
# COST: budgets without actions are free
resource "aws_budgets_budget" "monthly" {
  name         = "weather-pipeline-monthly"
  budget_type  = "COST"
  limit_amount = var.monthly_budget_usd # $1/month: this project is designed to cost $0
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  # GUARDRAIL: email as soon as real spend passes 1% of the limit (~1 cent)
  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 1
    threshold_type             = "PERCENTAGE"
    notification_type          = "ACTUAL"
    subscriber_email_addresses = [var.alert_email]
  }

  # GUARDRAIL: email if AWS predicts the month will go over the limit
  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    notification_type          = "FORECASTED"
    subscriber_email_addresses = [var.alert_email]
  }
}
