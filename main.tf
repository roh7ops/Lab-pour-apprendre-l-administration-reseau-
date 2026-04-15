# ============================================================
# TP — ÉCHANGE DE FICHIERS : WINDOWS 11 ↔ DEBIAN 11
# ============================================================
# Ce projet est INDÉPENDANT du lab Windows Server.
# Il a son propre state, son propre Resource Group.
#
# MÉTHODES D'ÉCHANGE COUVERTES :
#   1. Samba (SMB)  — partage Linux monté depuis Windows
#   2. SFTP / SCP   — transfert sécurisé via SSH (natif Windows 11)
#   3. FTP (vsftpd) — serveur FTP sur Debian, client Windows natif
#   4. rsync / SSH  — synchronisation de dossiers
#   5. NFS          — serveur NFS Linux, client NFS Windows (Services for NFS)
#
# ARCHITECTURE :
#   VNet : 10.3.0.0/16  (différent du lab Windows : 10.0-10.2.x.x)
#   WIN11 : 10.3.1.10   — Windows 11 Pro
#   DEB11 : 10.3.1.20   — Debian 11 (Bullseye)
#
# RÉGION : Norway East  (B2als_v2 = ~$41/mois, quota séparé)
# ============================================================

terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }
}

provider "azurerm" {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
  }
  skip_provider_registration = true
}

# ============================================================
# RESOURCE GROUP
# ============================================================
resource "azurerm_resource_group" "tp_fichiers" {
  name     = var.resource_group_name
  location = var.location
  tags = {
    projet        = "tp-echange-fichiers"
    environnement = "apprentissage"
    createur      = "terraform"
  }
}

# ============================================================
# VIRTUAL NETWORK — 10.3.0.0/16
# ============================================================
resource "azurerm_virtual_network" "vnet" {
  name                = "vnet-tp-fichiers"
  address_space       = ["10.3.0.0/16"]
  location            = azurerm_resource_group.tp_fichiers.location
  resource_group_name = azurerm_resource_group.tp_fichiers.name
  tags                = { projet = "tp-echange-fichiers" }
}

resource "azurerm_subnet" "subnet" {
  name                 = "subnet-tp-fichiers"
  resource_group_name  = azurerm_resource_group.tp_fichiers.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.3.1.0/24"]
}

# ============================================================
# NETWORK SECURITY GROUP
# Ports ouverts pour tous les protocoles de transfert
# ============================================================
resource "azurerm_network_security_group" "nsg" {
  name                = "nsg-tp-fichiers"
  location            = azurerm_resource_group.tp_fichiers.location
  resource_group_name = azurerm_resource_group.tp_fichiers.name

  # RDP — se connecter à Windows 11
  security_rule {
    name                       = "Allow-RDP"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "3389"
    source_address_prefix      = var.admin_cidr
    destination_address_prefix = "*"
  }

  # SSH — se connecter à Debian + SFTP
  security_rule {
    name                       = "Allow-SSH-SFTP"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = var.admin_cidr
    destination_address_prefix = "*"
  }

  # SMB — Samba (Windows → Debian)
  security_rule {
    name                       = "Allow-SMB-Samba"
    priority                   = 120
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "445"
    source_address_prefix      = "10.3.0.0/16"
    destination_address_prefix = "*"
  }

  # NetBIOS — requis par Samba
  security_rule {
    name                       = "Allow-NetBIOS"
    priority                   = 130
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "139"
    source_address_prefix      = "10.3.0.0/16"
    destination_address_prefix = "*"
  }

  # FTP commandes — vsftpd
  security_rule {
    name                       = "Allow-FTP"
    priority                   = 140
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "21"
    source_address_prefix      = "10.3.0.0/16"
    destination_address_prefix = "*"
  }

  # FTP passif — ports de données vsftpd (plage configurée dans vsftpd.conf)
  security_rule {
    name                       = "Allow-FTP-Passif"
    priority                   = 150
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "30000-31000"
    source_address_prefix      = "10.3.0.0/16"
    destination_address_prefix = "*"
  }

  # NFS — serveur NFS sur Debian (monté depuis Windows via Services for NFS)
  security_rule {
    name                       = "Allow-NFS"
    priority                   = 160
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "2049"
    source_address_prefix      = "10.3.0.0/16"
    destination_address_prefix = "*"
  }

  # Tout le trafic interne entre les deux VMs (VNet)
  security_rule {
    name                       = "Allow-VNet-Internal"
    priority                   = 200
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "VirtualNetwork"
    destination_address_prefix = "VirtualNetwork"
  }

  tags = { projet = "tp-echange-fichiers" }
}

resource "azurerm_subnet_network_security_group_association" "nsg_assoc" {
  subnet_id                 = azurerm_subnet.subnet.id
  network_security_group_id = azurerm_network_security_group.nsg.id
}

# ============================================================
# STORAGE ACCOUNT — diagnostics de démarrage
# ============================================================
resource "azurerm_storage_account" "storage" {
  name                     = var.storage_account_name
  resource_group_name      = azurerm_resource_group.tp_fichiers.name
  location                 = azurerm_resource_group.tp_fichiers.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  tags                     = { projet = "tp-echange-fichiers" }
}
