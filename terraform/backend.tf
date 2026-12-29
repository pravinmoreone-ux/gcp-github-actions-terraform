terraform {
  backend "gcs" {
    bucket = "qwiklabs-gcp-02-76e5bc1f36d5-terraform-state"
    prefix = "terraform/network"
  }
}
