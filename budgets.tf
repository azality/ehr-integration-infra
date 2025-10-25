# Cost budget and alert configuration using AWS Budgets
#
# This example creates a monthly cost budget with an alert threshold set at
# 80% of the budget.  When the forecasted spend exceeds the threshold,
# an email notification will be sent to the specified subscriber.  You can
# adjust the limit amount, service filters and threshold to match your
# organization’s requirements.

variable "budget_limit" {
  description = "Monthly budget amount in USD"
  type        = string
  default     = "1000" # Set your own budget limit
}

variable "budget_email" {
  description = "Email address to receive budget alerts"
  type        = string
}

resource "aws_budgets_budget" "monthly_budget" {
  name         = "AzalityMonthlyBudget"
  budget_type  = "COST"
  limit_amount = var.budget_limit
  limit_unit   = "USD"
  time_unit    = "MONTHLY"
  cost_types {
    include_credit = false
  }

  notification {
    comparison_operator        = "GREATER_THAN"
    notification_type          = "FORECASTED"
    threshold                  = 80
    threshold_type             = "PERCENTAGE"
    subscriber_email_addresses = [var.budget_email]
  }
}