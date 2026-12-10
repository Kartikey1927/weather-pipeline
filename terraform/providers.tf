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