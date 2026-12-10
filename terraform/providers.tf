provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "weather-pipeline"
      Environment = "dev"
      ManagedBy   = "terraform"
      Owner       = "kartik"
    }
  }
}

# Token comes from the DATABRICKS_TOKEN environment variable, never from a file
provider "databricks" {
  host = var.databricks_host
}
