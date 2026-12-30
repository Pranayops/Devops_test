terraform {
  backend "s3" {
    bucket       = "orders-tfstate-342477303992"
    key          = "orders-service/terraform.tfstate"
    region       = "us-east-1"
    use_lockfile = true
  }
}