variable "resource_group_name" {
  description = "Nom du Resource Group"
  type        = string
  default     = "rg-tp-echange-fichiers"
}

variable "location" {
  description = "Région Azure — Norway East = B2als_v2 à ~$41/mois"
  type        = string
  default     = "norwayeast"
}

variable "storage_account_name" {
  description = "Nom unique du Storage Account (minuscules, 3-24 chars)"
  type        = string
}

variable "vm_size" {
  description = "Taille des VMs — Standard_B2als_v2 = ~$41/mois en Norway East"
  type        = string
  default     = "Standard_B2als_v2"
}

variable "admin_cidr" {
  description = "Ton IP publique pour RDP/SSH (ex: 1.2.3.4/32)"
  type        = string
  default     = "0.0.0.0/0"
}

# --- Windows 11 ---
variable "admin_username" {
  description = "Nom d'utilisateur admin Windows 11"
  type        = string
  default     = "AdminLab"
}

variable "admin_password" {
  description = "Mot de passe admin Windows 11 (min 12 chars, complexe)"
  type        = string
  sensitive   = true
}

# --- Debian 11 ---
variable "linux_username" {
  description = "Nom d'utilisateur admin Debian 11"
  type        = string
  default     = "debianuser"
}

variable "ssh_public_key_path" {
  description = "Chemin vers ta clé SSH publique"
  type        = string
  default     = "~/.ssh/terraform-azure-rsa.pub"
}
