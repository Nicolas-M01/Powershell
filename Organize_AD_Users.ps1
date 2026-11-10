##################################################################
### Création et organisation des utilisateurs Active Directory ###
##################################################################

### Description : Crée automatiquement les OU et les groupes de sécurité à partir d’un fichier CSV, puis déplace les utilisateurs dans leur OU et les ajoute au groupe correspondant à leur département.


# ============================================================
# VARIABLES A MODIFIER
# ============================================================

# Chemin du fichier CSV contenant les utilisateurs
$CSVFile = "C:\Users\Administrateur\utilisateurs_AD.csv"

# Domaine Active Directory
$Domain = "DC=nab,DC=local"

# Conteneur dans lequel se trouvent les utilisateurs à déplacer
$UsersPath = "CN=Users,$Domain"

# Délimiteur utilisé dans le fichier CSV
$CSVDelimiter = ","

# ============================================================
# NE PAS MODIFIER - TRAITEMENT DU SCRIPT
# ============================================================


# Importation du CSV
$CSVData = Import-CSV -Path $CSVFile -Delimiter $CSVDelimiter -Encoding UTF8


# Récupération de tous les départements uniques
$Departements = $CSVData | Select-Object -ExpandProperty Departement -Unique


# ============================================================
# CREATION DES OU ET DES GROUPES
# ============================================================

foreach ($Departement in $Departements) {

    # Construction du chemin de l'OU
    $OUPath = "OU=$Departement,$Domain"

    # Vérification de l'existence de l'OU
    $OUExist = Get-ADOrganizationalUnit -Filter "Name -eq '$Departement'"

    if (-not $OUExist) {

        # Création de l'OU à la racine du domaine
        New-ADOrganizationalUnit `
            -Name $Departement `
            -Path $Domain `
            -ProtectedFromAccidentalDeletion $false

        Write-Host "OU créée : $OUPath" -ForegroundColor Green
    }
    else {
        Write-Host "L'OU $OUPath existe déjà." -ForegroundColor Yellow
    }


    # Le groupe de sécurité porte le nom du département
    $GroupName = $Departement

    # Vérification de l'existence du groupe
    $GroupExist = Get-ADGroup -Filter "Name -eq '$GroupName'"

    if (-not $GroupExist) {

        # Création du groupe dans l'OU correspondante
        New-ADGroup `
            -Name $GroupName `
            -GroupScope Global `
            -Path $OUPath `
            -GroupCategory Security

        Write-Host "Groupe créé : $GroupName dans $OUPath" -ForegroundColor Green
    }
    else {
        Write-Host "Le groupe $GroupName existe déjà." -ForegroundColor Yellow
    }
}


# ============================================================
# DEPLACEMENT DES UTILISATEURS ET AJOUT AUX GROUPES
# ============================================================

foreach ($Utilisateur in $CSVData) {

    # Génération du login : première lettre du prénom + "." + nom
    # Exemple : Nicolas Dupont -> N.Dupont
    $SamAccountName = ($Utilisateur.Prenom).Substring(0, 1) + "." + $Utilisateur.Nom

    # Récupération du département depuis le CSV
    $Departement = $Utilisateur.Departement

    # Construction du chemin de destination
    $OUPath = "OU=$Departement,$Domain"

    # Le groupe correspond au département
    $GroupName = $Departement


    # Recherche de l'utilisateur dans le conteneur Users
    $ADUser = Get-ADUser `
        -Filter "samaccountname -eq '$SamAccountName'" `
        -SearchBase $UsersPath


    if ($ADUser) {

        # Déplacement de l'utilisateur dans son OU
        Move-ADObject `
            -Identity $ADUser.DistinguishedName `
            -TargetPath $OUPath

        Write-Host "Utilisateur $SamAccountName déplacé vers $OUPath" -ForegroundColor Cyan


        # Ajout de l'utilisateur au groupe de son département
        Add-ADGroupMember `
            -Identity $GroupName `
            -Members $SamAccountName

        Write-Host "Utilisateur $SamAccountName ajouté au groupe $GroupName" -ForegroundColor Green
    }
    else {
        Write-Host "Utilisateur $SamAccountName non trouvé dans $UsersPath" -ForegroundColor Red
    }
}
