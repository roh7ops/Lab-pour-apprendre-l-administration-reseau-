# ============================================================
# VM DEBIAN 11 (Bullseye)
# ============================================================
# IP privée  : 10.3.1.20
# Région     : Norway East
# VM         : Standard_B2als_v2 (~$41/mois)
# OS         : Debian 11 (Bullseye)
# Auth       : Clé SSH (~/.ssh/terraform-azure-rsa)
#
# SERVICES À CONFIGURER SUR DEBIAN 11 :
#
# --- 1. SAMBA (SMB) ---
#   apt install samba -y
#   # Créer un utilisateur Samba :
#   useradd -M sambauser
#   smbpasswd -a sambauser
#   # Configurer /etc/samba/smb.conf :
#   [partage]
#     path = /srv/samba/partage
#     browseable = yes
#     read only = no
#     valid users = sambauser
#   systemctl restart smbd nmbd
#   # Tester depuis Debian :
#   smbclient //10.3.1.20/partage -U sambauser
#
# --- 2. SFTP / SCP (OpenSSH — déjà installé) ---
#   # OpenSSH Server est actif par défaut sur Debian Azure
#   # Depuis Windows : scp fichier.txt debianuser@10.3.1.20:/home/debianuser/
#   # Restreindre SFTP à un dossier (chroot) dans /etc/ssh/sshd_config :
#   Match User sftpuser
#     ChrootDirectory /srv/sftp/%u
#     ForceCommand internal-sftp
#     AllowTcpForwarding no
#
# --- 3. FTP (vsftpd) ---
#   apt install vsftpd -y
#   # Configurer /etc/vsftpd.conf :
#   anonymous_enable=NO
#   local_enable=YES
#   write_enable=YES
#   chroot_local_user=YES
#   pasv_enable=YES
#   pasv_min_port=30000
#   pasv_max_port=31000
#   pasv_address=10.3.1.20
#   systemctl restart vsftpd
#
# --- 4. rsync ---
#   apt install rsync -y
#   # rsync fonctionne via SSH — pas de config supplémentaire
#   # Depuis Windows : rsync -avz /local/ user@10.3.1.20:/distant/
#
# --- 5. NFS ---
#   apt install nfs-kernel-server -y
#   mkdir -p /exports/partage
#   chown nobody:nogroup /exports/partage
#   chmod 777 /exports/partage
#   # Configurer /etc/exports :
#   /exports/partage 10.3.1.0/24(rw,sync,no_subtree_check)
#   exportfs -ra
#   systemctl restart nfs-kernel-server
#   # Depuis Windows (après Enable Services for NFS) :
#   mount -o anon \\10.3.1.20\exports\partage Z:
# ============================================================

resource "azurerm_public_ip" "deb11" {
  name                = "pip-deb11"
  location            = azurerm_resource_group.tp_fichiers.location
  resource_group_name = azurerm_resource_group.tp_fichiers.name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = { role = "Debian11-Server", tp = "echange-fichiers" }
}

resource "azurerm_network_interface" "deb11" {
  name                = "nic-deb11"
  location            = azurerm_resource_group.tp_fichiers.location
  resource_group_name = azurerm_resource_group.tp_fichiers.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.subnet.id
    private_ip_address_allocation = "Static"
    private_ip_address            = "10.3.1.20"
    public_ip_address_id          = azurerm_public_ip.deb11.id
  }
}

resource "azurerm_linux_virtual_machine" "deb11" {
  name                = "DEB11"
  computer_name       = "DEB11"
  location            = azurerm_resource_group.tp_fichiers.location
  resource_group_name = azurerm_resource_group.tp_fichiers.name
  size                = var.vm_size
  admin_username      = var.linux_username

  # Pas de Trusted Launch pour Debian (pas nécessaire comme Windows 11)
  vtpm_enabled        = false
  secure_boot_enabled = false

  network_interface_ids = [azurerm_network_interface.deb11.id]

  admin_ssh_key {
    username   = var.linux_username
    public_key = file(var.ssh_public_key_path)
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
    disk_size_gb         = 64
  }

  source_image_reference {
    publisher = "Debian"
    offer     = "debian-11"
    sku       = "11-gen2"
    version   = "latest"
  }

  boot_diagnostics {
    storage_account_uri = azurerm_storage_account.storage.primary_blob_endpoint
  }

  # Script de démarrage : installe les outils de base automatiquement
  custom_data = base64encode(<<-EOF
    #!/bin/bash
    apt-get update -y
    apt-get install -y samba vsftpd nfs-kernel-server rsync curl wget net-tools

    # Créer les dossiers partagés
    mkdir -p /srv/samba/partage
    mkdir -p /srv/sftp/sftpuser
    mkdir -p /exports/partage

    chmod 777 /srv/samba/partage
    chmod 777 /exports/partage

    # Activer et démarrer les services
    systemctl enable smbd nmbd vsftpd nfs-kernel-server
    echo "Installation terminée" > /tmp/tp-install.log
  EOF
  )

  tags = {
    role       = "Serveur Debian 11 — échange de fichiers"
    ip_prive   = "10.3.1.20"
    os         = "Debian 11 Bullseye"
    services   = "Samba, SFTP, vsftpd, NFS, rsync"
    partenaire = "WIN11 (10.3.1.10)"
    connexion  = "ssh ${var.linux_username}@<IP-PUBLIQUE>"
  }
}
