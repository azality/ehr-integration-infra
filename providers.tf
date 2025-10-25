

variable "aws_region" {
  type    = string
  default = "us-east-1"
}

provider "aws" {
  region = var.aws_region
}

# Default configuration for the random provider.  No additional settings
# are required, but declaring it here ensures it is available for random
# resources.
provider "random" {}
