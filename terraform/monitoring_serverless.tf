
# terraform/monitoring_serverless.tf — S3 Archive + SNS + Python Lambda + CloudWatch Alarm

locals {
  incidents_bucket_name = "${var.project_name}-incidents-${data.aws_caller_identity.current.account_id}"
}

# Managed via AWS CLI provisioner to avoid VocLabPolicy1 explicit deny on s3:GetBucketObjectLockConfiguration

resource "null_resource" "incidents_bucket" {
  triggers = {
    bucket_name    = local.incidents_bucket_name
    region         = var.aws_region
    script_version = "windows-powershell-v1"
  }

  provisioner "local-exec" {
    interpreter = ["PowerShell", "-NoProfile", "-Command"]

    command = <<-EOT
      $bucket = "${self.triggers.bucket_name}"
      aws s3api head-bucket --bucket $bucket 2>$null

      if ($LASTEXITCODE -ne 0) {
        aws s3api create-bucket --bucket $bucket --region ${self.triggers.region}
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
      }

      aws s3api put-public-access-block --bucket $bucket --public-access-block-configuration "BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true"
      if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    EOT
  }

  provisioner "local-exec" {
    when        = destroy
    interpreter = ["PowerShell", "-NoProfile", "-Command"]

    command = <<-EOT
      aws s3 rb "s3://${self.triggers.bucket_name}" --force
      if ($LASTEXITCODE -ne 0) { Write-Warning "Bucket cleanup encountered an error." }
    EOT
  }
}

resource "aws_sns_topic" "alerts" {
  name = "${var.project_name}-alerts"
}

resource "aws_sns_topic_policy" "alerts" {
  arn = aws_sns_topic.alerts.arn

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowAccountPublish"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
        }
        Action   = "SNS:Publish"
        Resource = aws_sns_topic.alerts.arn
      },
      {
        Sid    = "AllowCloudWatchPublish"
        Effect = "Allow"
        Principal = {
          Service = "cloudwatch.amazonaws.com"
        }
        Action   = "SNS:Publish"
        Resource = aws_sns_topic.alerts.arn
      },
      {
        Sid    = "AllowBudgetsPublish"
        Effect = "Allow"
        Principal = {
          Service = "budgets.amazonaws.com"
        }
        Action   = "SNS:Publish"
        Resource = aws_sns_topic.alerts.arn
      }
    ]
  })
}

data "archive_file" "incident_lambda_zip" {
  type        = "zip"
  source_file = "${path.module}/../lambda/incident_handler.py"
  output_path = "${path.module}/.build/incident_handler.zip"
}

resource "aws_lambda_function" "incident_handler" {
  function_name    = "${var.project_name}-incident-handler"
  role             = data.aws_iam_role.lab_role.arn
  handler          = "incident_handler.lambda_handler"
  runtime          = "python3.12"
  timeout          = 30
  filename         = data.archive_file.incident_lambda_zip.output_path
  source_code_hash = data.archive_file.incident_lambda_zip.output_base64sha256

  environment {
    variables = {
      INCIDENTS_TABLE = "shopops-incidents"
      ARCHIVE_BUCKET  = local.incidents_bucket_name
    }
  }

  depends_on = [null_resource.incidents_bucket]
}

resource "aws_lambda_permission" "allow_sns" {
  statement_id  = "AllowExecutionFromSNS"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.incident_handler.function_name
  principal     = "sns.amazonaws.com"
  source_arn    = aws_sns_topic.alerts.arn
}

resource "aws_sns_topic_subscription" "incident_lambda" {
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "lambda"
  endpoint  = aws_lambda_function.incident_handler.arn
}

# Étape 1 FinOps — budget d'alerte 10 $ (Learner Lab).
# Learner Lab may deny budgets:ModifyBudget.

resource "null_resource" "cost_budget" {
  count = var.deployment_mode == "eks" ? 1 : 0

  triggers = {
    account_id     = data.aws_caller_identity.current.account_id
    region         = var.aws_region
    script_version = "windows-powershell-v1"
  }

  provisioner "local-exec" {
    interpreter = ["PowerShell", "-NoProfile", "-Command"]

    command = <<-EOT
      $account = "${data.aws_caller_identity.current.account_id}"

      aws budgets describe-budget --account-id $account --budget-name shopops-monthly-10usd 2>$null

      if ($LASTEXITCODE -eq 0) {
        Write-Output "Budget already exists."
        exit 0
      }

      $budget = '{"BudgetName":"shopops-monthly-10usd","BudgetLimit":{"Amount":"10","Unit":"USD"},"TimeUnit":"MONTHLY","BudgetType":"COST"}'

      $notifications = '[{"Notification":{"NotificationType":"ACTUAL","ComparisonOperator":"GREATER_THAN","Threshold":80,"ThresholdType":"PERCENTAGE"},"Subscribers":[{"SubscriptionType":"SNS","Address":"${aws_sns_topic.alerts.arn}"}]}]'

      aws budgets create-budget --account-id $account --budget $budget --notifications-with-subscribers $notifications

      if ($LASTEXITCODE -ne 0) {
        Write-Warning "AWS Budget not created. Learner Lab may deny this operation."
      }
    EOT
  }

  depends_on = [aws_sns_topic.alerts]
}

resource "aws_cloudwatch_metric_alarm" "high_cpu" {
  alarm_name          = "${var.project_name}-worker-high-cpu"
  alarm_description   = "Triggers when ShopOps Kubernetes worker node CPU exceeds 75%"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 60
  statistic           = "Average"
  threshold           = 75
  treat_missing_data  = "notBreaching"

  dimensions = var.deployment_mode == "sandbox" ? {
    InstanceId = aws_instance.k3s_worker[0].id
    } : {
    AutoScalingGroupName = aws_eks_node_group.workers[0].resources[0].autoscaling_groups[0].name
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
  ok_actions    = [aws_sns_topic.alerts.arn]
}
