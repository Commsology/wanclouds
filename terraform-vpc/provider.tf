# =============================================================================
# Terraform Configuration
# =============================================================================

terraform {
  required_version = ">= 1.5"

  required_providers {
    ibm = {
      source  = "IBM-Cloud/ibm"
      version = "~> 1.71"
    }
  }
}

# =============================================================================
# IBM Cloud Provider
# =============================================================================

provider "ibm" {
  # API key can be set via IBMCLOUD_API_KEY env var or terraform.tfvars
  ibmcloud_api_key = var.ibmcloud_api_key != "" ? var.ibmcloud_api_key : null
  region           = var.region
}
