# ============================================================
# VM WINDOWS 11 PRO
# ============================================================
# IP privée  : 10.3.1.10
# Région     : Norway East
# VM         : Standard_B2als_v2 (~$41/mois)
# OS         : Windows 11 Pro 24H2
#
# LOGICIELS À INSTALLER SUR WIN11 POUR LE TP :
#   - WinSCP          → GUI pour SFTP/SCP (https://winscp.net)
#   - FileZilla       → GUI pour FTP  (https://filezilla-project.org)
#   - PowerShell 7    → déjà disponible en tant que client SSH/SCP natif
#
# COMMANDES WINDOWS 11 À PRATIQUER :
#
# --- Samba (SMB) ---
#   # Monter le partage Samba depuis Debian (\\10.3.1.20\partage)
#   net use Z: \\10.3.1.20\partage /user:sambauser MotDePasse
#   # Ou via l'explorateur : Ctrl+L → \\10.3.1.20\partage
#   # Copier un fichier vers le partage :
#   Copy-Item fichier.txt Z:\
#
# --- SFTP / SCP (PowerShell natif) ---
#   # Copier un fichier vers Debian :
#   scp C:\Users\AdminLab\fichier.txt debianuser@10.3.1.20:/home/debianuser/
#   # Récupérer un fichier depuis Debian :
#   scp debianuser@10.3.1.20:/home/debianuser/rapport.txt C:\Users\AdminLab\
#   # Session SFTP interactive :
#   sftp debianuser@10.3.1.20
#     > put fichier.txt
#     > get rapport.txt
#     > ls
#     > exit
#
# --- rsync via SSH ---
#   # Installer cwRsync (Windows) ou utiliser WSL
#   # Synchroniser un dossier local vers Debian :
#   rsync -avz C:/projets/ debianuser@10.3.1.20:/home/debianuser/projets/
#
# --- NFS (Services for NFS Windows) ---
#   # Activer le client NFS dans Windows :
#   Enable-WindowsOptionalFeature -Online -FeatureName ServicesForNFS-ClientOnly
#   # Monter le partage NFS depuis Debian :
#   mount -o anon \\10.3.1.20\exports\partage Z:
#   # Vérifier :
#   showmount -e 10.3.1.20
# ============================================================

resource "azurerm_public_ip" "win11" {
  name                = "pip-win11"
  location            = azurerm_resource_group.tp_fichiers.location
  resource_group_name = azurerm_resource_group.tp_fichiers.name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = { role = "Windows11-Client", tp = "echange-fichiers" }
}

resource "azurerm_network_interface" "win11" {
  name                = "nic-win11"
  location            = azurerm_resource_group.tp_fichiers.location
  resource_group_name = azurerm_resource_group.tp_fichiers.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.subnet.id
    private_ip_address_allocation = "Static"
    private_ip_address            = "10.3.1.10"
    public_ip_address_id          = azurerm_public_ip.win11.id
  }
}

resource "azurerm_windows_virtual_machine" "win11" {
  name                = "WIN11"
  computer_name       = "WIN11"
  location            = azurerm_resource_group.tp_fichiers.location
  resource_group_name = azurerm_resource_group.tp_fichiers.name
  size                = var.vm_size
  admin_username      = var.admin_username
  admin_password      = var.admin_password

  network_interface_ids = [azurerm_network_interface.win11.id]

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
    disk_size_gb         = 128
  }

  source_image_reference {
    publisher = "MicrosoftWindowsDesktop"
    offer     = "Windows-11"
    sku       = "win11-24h2-pro"
    version   = "latest"
  }

  # Windows 11 exige Trusted Launch (TPM 2.0 + Secure Boot)
  vtpm_enabled        = true
  secure_boot_enabled = true

  enable_automatic_updates = true
  patch_mode               = "AutomaticByOS"
  timezone                 = "W. Europe Standard Time"

  boot_diagnostics {
    storage_account_uri = azurerm_storage_account.storage.primary_blob_endpoint
  }

  tags = {
    role      = "Poste client Windows 11 Pro"
    ip_prive  = "10.3.1.10"
    os        = "Windows 11 Pro 24H2"
    partenaire = "DEB11 (10.3.1.20)"
  }
}
