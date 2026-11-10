
<#
.SYNOPSIS
    Création automatique d'un dossier partagé SMB pour chaque OU Active Directory.

.DESCRIPTION
    Ce script :
    - Récupère les unités d'organisation (OU) de l'Active Directory.
    - Exclut l'OU "Domain Controllers".
    - Crée un dossier "Commun_<NomOU>" pour chaque OU.
    - Crée un partage SMB portant le même nom.
    - Affiche le chemin réseau créé.

    Exemple pour une OU nommée "Comptabilite" :

        Dossier local :
        C:\Partages\Commun_Comptabilite

        Partage réseau :
        \\SERVEUR\Commun_Comptabilite

.NOTES
    Nom du script : Create_AD_OU_SMB_Shares.ps1

    À exécuter sur le serveur de fichiers.

    Prérequis :
    - Module PowerShell ActiveDirectory
    - Droits permettant de créer des dossiers et des partages SMB
    - Accès à l'Active Directory
#>


# ============================================================
#                 VARIABLES À MODIFIER
# ============================================================

# Dossier racine dans lequel les dossiers communs seront créés
$racine = "C:\Partages"

# OU à exclure de la création des dossiers
$OUExclue = "Domain Controllers"


# ============================================================
#                 CRÉATION DU DOSSIER RACINE
# ============================================================

if (-not (Test-Path $racine)) {

    New-Item -Path $racine -ItemType Directory | Out-Null

    Write-Host "Dossier racine créé : $racine"
}
else {

    Write-Host "Dossier racine déjà existant : $racine"
}


# ============================================================
#               RÉCUPÉRATION DES OU ACTIVE DIRECTORY
# ============================================================

# Récupère toutes les OU du domaine
# sauf l'OU "Domain Controllers"

$OUs = Get-ADOrganizationalUnit -Filter * |
    Where-Object { $_.Name -ne $OUExclue }

Write-Host "$($OUs.Count) OU trouvées"


# ============================================================
#           CRÉATION DES DOSSIERS ET PARTAGES SMB
# ============================================================

foreach ($ou in $OUs) {

    # Exemple :
    # OU = Comptabilite
    # Dossier = Commun_Comptabilite

    $nomDossier = "Commun_$($ou.Name)"

    # Chemin local sur le serveur de fichiers
    $cheminLocal = Join-Path $racine $nomDossier


    # --------------------------------------------------------
    # Création du dossier
    # --------------------------------------------------------

    if (-not (Test-Path $cheminLocal)) {

        New-Item `
            -ItemType Directory `
            -Path $cheminLocal |
            Out-Null

        Write-Host "Dossier créé : $cheminLocal"
    }
    else {

        Write-Host "Dossier déjà existant : $cheminLocal"
    }


    # --------------------------------------------------------
    # Création du partage SMB
    # --------------------------------------------------------

    # Vérifie que le partage n'existe pas déjà avant de le créer.

    if (-not (Get-SmbShare -Name $nomDossier -ErrorAction SilentlyContinue)) {

        New-SmbShare `
            -Name $nomDossier `
            -Path $cheminLocal

        Write-Host "Partage créé : \\$env:COMPUTERNAME\$nomDossier"
    }
    else {

        Write-Host "Partage déjà existant : \\$env:COMPUTERNAME\$nomDossier"
    }
}


# ============================================================
#                       FIN DU SCRIPT
# ============================================================

Write-Host ""
Write-Host "============================================="
Write-Host " Création des partages SMB terminée"
Write-Host "============================================="
Write-Host "Dossier racine : $racine"
Write-Host "OU traitées     : $($OUs.Count)"
