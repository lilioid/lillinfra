terraform {
  required_providers {
    desec = {
      source  = "valodim/desec"
      version = "0.6.1"
    }
    zonefile = {
      source  = "ahamlinman/zonefile"
      version = "0.2.0"
    }
  }
}

provider "desec" {
  api_token = var.desec_token
}

