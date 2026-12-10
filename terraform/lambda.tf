data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

locals {
  function_name   = "weather-fetch"
  token_param_arn = "arn:aws:ssm:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:parameter${var.databricks_token_param}"
}

# ---------- Logs: keep 7 days only (cost) ----------
resource "aws_cloudwatch_log_group" "lambda" {
  name              = "/aws/lambda/${local.function_name}"
  retention_in_days = 7
}

# ---------- IAM: who can use this role ----------
data "aws_iam_policy_document" "lambda_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "lambda" {
  name               = "${local.function_name}-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume.json
}

# ---------- IAM: what the role can do (least privilege) ----------
data "aws_iam_policy_document" "lambda_permissions" {
  statement {
    sid       = "WriteOwnLogs"
    actions   = ["logs:CreateLogStream", "logs:PutLogEvents"]
    resources = ["${aws_cloudwatch_log_group.lambda.arn}:*"]
  }

  statement {
    sid       = "ReadDatabricksToken"
    actions   = ["ssm:GetParameter"]
    resources = [local.token_param_arn]
  }
}

resource "aws_iam_role_policy" "lambda" {
  name   = "${local.function_name}-least-privilege"
  role   = aws_iam_role.lambda.id
  policy = data.aws_iam_policy_document.lambda_permissions.json
}

# ---------- Package the code ----------
data "archive_file" "lambda" {
  type        = "zip"
  source_file = "${path.module}/../lambda/handler.py"
  output_path = "${path.module}/build/${local.function_name}.zip"
}

# ---------- The function ----------
resource "aws_lambda_function" "fetch" {
  function_name    = local.function_name
  role             = aws_iam_role.lambda.arn
  runtime          = "python3.13"
  architectures    = ["arm64"]
  handler          = "handler.lambda_handler"
  filename         = data.archive_file.lambda.output_path
  source_code_hash = data.archive_file.lambda.output_base64sha256
  memory_size      = 256
  timeout          = 30

  environment {
    variables = {
      CITY            = "Dublin"
      LATITUDE        = "53.35"
      LONGITUDE       = "-6.26"
      DATABRICKS_HOST = var.databricks_host
      TOKEN_PARAM     = var.databricks_token_param
      LOG_LEVEL       = "INFO"
    }
  }

  depends_on = [aws_cloudwatch_log_group.lambda, aws_iam_role_policy.lambda]
}