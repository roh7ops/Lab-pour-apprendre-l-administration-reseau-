output "win11" {
  description = "Windows 11 Pro — connexion RDP"
  value = {
    ip_publique  = azurerm_public_ip.win11.ip_address
    ip_privee    = "10.3.1.10"
    rdp          = "mstsc /v:${azurerm_public_ip.win11.ip_address}"
    utilisateur  = var.admin_username
  }
}

output "debian11" {
  description = "Debian 11 — connexion SSH"
  value = {
    ip_publique  = azurerm_public_ip.deb11.ip_address
    ip_privee    = "10.3.1.20"
    ssh          = "ssh ${var.linux_username}@${azurerm_public_ip.deb11.ip_address}"
    sftp         = "sftp ${var.linux_username}@${azurerm_public_ip.deb11.ip_address}"
  }
}

output "commandes_transfert" {
  description = "Commandes prêtes à l'emploi pour le TP"
  value = {
    scp_win_vers_deb  = "scp C:\\fichier.txt ${var.linux_username}@${azurerm_public_ip.deb11.ip_address}:/home/${var.linux_username}/"
    scp_deb_vers_win  = "scp ${var.linux_username}@${azurerm_public_ip.deb11.ip_address}:/home/${var.linux_username}/fichier.txt C:\\"
    samba_depuis_win  = "net use Z: \\\\10.3.1.20\\partage /user:sambauser"
    nfs_depuis_win    = "mount -o anon \\\\10.3.1.20\\exports\\partage Z:"
  }
}
