# Runs bronze -> silver -> gold in order on serverless compute.
# COST: batched every 3 hours (Lambda still collects hourly); 20-min timeout caps any runaway run.
resource "databricks_job" "medallion" {
  name                = "weather-medallion-refresh"
  description         = "Refresh bronze/silver/gold weather tables. Managed by Terraform."
  max_concurrent_runs = 1    # never two refreshes at once
  timeout_seconds     = 1200 # COST: kill the run after 20 minutes

  schedule {
    quartz_cron_expression = var.job_schedule_cron
    timezone_id            = "UTC"
    pause_status           = "UNPAUSED"
  }

  email_notifications {
    on_failure = [var.alert_email]
  }

  task {
    task_key = "bronze"
    notebook_task {
      notebook_path = "${var.databricks_notebook_dir}/02_bronze"
    }
  }

  task {
    task_key = "silver"
    depends_on {
      task_key = "bronze"
    }
    notebook_task {
      notebook_path = "${var.databricks_notebook_dir}/03_silver"
    }
  }

  task {
    task_key = "gold"
    depends_on {
      task_key = "silver"
    }
    notebook_task {
      notebook_path = "${var.databricks_notebook_dir}/04_gold"
    }
  }

  tags = {
    project    = "weather-pipeline"
    managed_by = "terraform"
  }
}

output "databricks_job_url" {
  description = "Open the job in Databricks"
  value       = databricks_job.medallion.url
}
