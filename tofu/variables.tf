variable "desec_token" {
  description = "Auth-Token for desec.io"
  sensitive   = true
}

variable "state_encryption_passphrase" {
  description = "Secret for OpenTofu to encrypt and decrypt its state"
  sensitive   = true
}

