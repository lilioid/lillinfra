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

  encryption {
    key_provider "pbkdf2" "passphrase" {
      passphrase = var.state_encryption_passphrase
    }
    method "aes_gcm" "aes_encryption" {
      keys = key_provider.pbkdf2.passphrase
    }
    state {
      enforced = true
      method = method.aes_gcm.aes_encryption
    }
    plan {
      enforced = true
      method = method.aes_gcm.aes_encryption
    }
  }
}

provider "desec" {
  api_token = var.desec_token
}

