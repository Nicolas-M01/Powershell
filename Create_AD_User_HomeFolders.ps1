
<#
.SYNOPSIS
    Création automatique des dossiers personnels des utilisateurs Active Directory sur un SRV-FILE.

.DESCRIPTION
    Ce script :
    - Crée un dossier racine destiné aux dossiers personnels.
    - Crée un partage SMB caché "personnels$".
    - Active l'Access-Based Enumeration (ABE).
    - Récupère tous les utilisateurs actifs de l'Active Directory.
    - Crée un dossier personnel pour chaque utilisateur à partir de son SamAccountName.
    - Désactive l'héritage NTFS sur chaque dossier personnel.
    - Donne le contrôle total à l'utilisateur sur son propre dossier.
    - Donne le contrôle total aux administrateurs.

    Exemple :
        C:\Personnels\nmaertens

    Accessible sur le réseau via :
        \\SERVEUR\personnels$\nmaertens

.NOTES
    Nom du script : Create_AD_User_HomeFolders.ps1
    Prérequis :
    - Module PowerShell ActiveDirectory
    - Exécution avec des droits suffisants sur le serveur de fichiers et l'AD
#>


# ============================================================
#                 VARIABLES À MODIFIER
# ============================================================

# Dossier racine contenant tous les dossiers personnels
$racine = "C:\Personnels"

# Nom NetBIOS du domaine utilisé pour les permissions NTFS
$domaine = "NAB"

# Distinguished Name du domaine dans lequel rechercher les utilisateurs
$searchBase = "DC=nab,DC=local"

# Nom du partage SMB caché
$nomPartage = "personnels$"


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
#                    CRÉATION DU PARTAGE SMB
# ============================================================

# Vérifie si le partage existe déjà
if (-not (Get-SmbShare -Name $nomPartage -ErrorAction SilentlyContinue)) {

    # Administrateurs = contrôle total
    # Utilisateurs du domaine = droit de modification au niveau du partage
    New-SmbShare `
        -Name $nomPartage `
        -Path $racine `
        -FullAccess "Administrateurs" `
        -ChangeAccess "Utilisateurs du domaine"

    Write-Host "Partage caché '$nomPartage' créé"
}
else {

    Write-Host "Partage '$nomPartage' déjà existant"
}


# ============================================================
#             ACCESS-BASED ENUMERATION (ABE)
# ============================================================

# L'ABE permet de masquer aux utilisateurs les dossiers
# pour lesquels ils ne disposent pas des permissions nécessaires.

Set-SmbShare `
    -Name $nomPartage `
    -FolderEnumerationMode AccessBased `
    -Force

Write-Host "Access-Based Enumeration activé sur '$nomPartage'"


# ============================================================
#          RÉCUPÉRATION DES UTILISATEURS AD ACTIFS
# ============================================================

$users = Get-ADUser `
    -Filter { Enabled -eq $true } `
    -SearchBase $searchBase `
    -SearchScope Subtree

Write-Host "$($users.Count) utilisateurs actifs trouvés"


# Compteur de dossiers traités
$compteur = 0


# ============================================================
#          CRÉATION DES DOSSIERS PERSONNELS
# ============================================================

foreach ($user in $users) {

    # Exemple :
    # C:\Personnels\nmaertens
    $chemin = "$racine\$($user.SamAccountName)"


    # --------------------------------------------------------
    # Création du dossier utilisateur
    # --------------------------------------------------------

    if (-not (Test-Path $chemin)) {

        New-Item `
            -Path $chemin `
            -ItemType Directory |
            Out-Null
    }


    # --------------------------------------------------------
    # Configuration des permissions NTFS
    # --------------------------------------------------------

    $acl = Get-Acl $chemin


    # Désactive l'héritage des permissions du dossier parent.
    #
    # $true  = protège le dossier contre l'héritage.
    # $false = supprime les permissions précédemment héritées.
    $acl.SetAccessRuleProtection($true, $false)


    # --------------------------------------------------------
    # Permission de l'utilisateur
    # --------------------------------------------------------

    # L'utilisateur possède le contrôle total sur :
    # - son dossier
    # - ses sous-dossiers
    # - ses fichiers

    $regleUtilisateur = New-Object `
        System.Security.AccessControl.FileSystemAccessRule(
            "$domaine\$($user.SamAccountName)",
            "FullControl",
            "ContainerInherit,ObjectInherit",
            "None",
            "Allow"
        )


    # --------------------------------------------------------
    # Permission des administrateurs
    # --------------------------------------------------------

    $regleAdmin = New-Object `
        System.Security.AccessControl.FileSystemAccessRule(
            "Administrateurs",
            "FullControl",
            "ContainerInherit,ObjectInherit",
            "None",
            "Allow"
        )


    # --------------------------------------------------------
    # Application des permissions
    # --------------------------------------------------------

    $acl.AddAccessRule($regleUtilisateur)
    $acl.AddAccessRule($regleAdmin)

    Set-Acl `
        -Path $chemin `
        -AclObject $acl


    # --------------------------------------------------------
    # Affichage du résultat
    # --------------------------------------------------------

    $compteur++

    Write-Host "$($user.SamAccountName) - dossier créé/configuré : $chemin"
}


# ============================================================
#                       FIN DU SCRIPT
# ============================================================

Write-Host ""
Write-Host "============================================="
Write-Host " Création des dossiers personnels terminée"
Write-Host "============================================="
Write-Host "Utilisateurs traités : $compteur"
Write-Host "Dossier racine       : $racine"
Write-Host "Partage SMB          : $nomPartage"
