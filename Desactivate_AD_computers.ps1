############################################################
# Disable-InactiveComputers.ps1
#
# Desactive les comptes ordinateurs presents dans un CSV
# prealablement genere et valide avec Audit_Script.ps1.
#
# Les ordinateurs desactives sont ensuite deplaces dans :
# OU=SEC- Ordinateurs desactives,OU=Ordinateurs,...
############################################################




####################################################
####################################################
### Zone critique Simulation/réelle ###
####################################################
# $true  = Simulation uniquement
# $false = Desactivation et deplacement reels
$Simulation = $true
###################################################
###################################################






# ==========================================================
# VARIABLES A MODIFIER
# ==========================================================

# Chemin du CSV genere par Audit_Script.ps1
$CSVFile = "C:\Users\nmaertens\Documents\Unlogged_Computers_6_months.csv"

# OU dans laquelle deplacer les ordinateurs desactives
$OUcibleDesacComputers = "OU=SEC- Ordinateurs désactivés,OU=Ordinateurs,DC=spiservices,DC=fr"




# ==========================================================
# VERIFICATIONS
# ==========================================================

Write-Host ""
Write-Host "=============================================" -ForegroundColor Cyan
Write-Host " Desactivation des ordinateurs inactifs" -ForegroundColor Cyan
Write-Host "=============================================" -ForegroundColor Cyan
Write-Host ""


# Verifier que le fichier CSV existe
if (-not (Test-Path $CSVFile)) {
    Write-Host "ERREUR : Le fichier CSV n'existe pas :" -ForegroundColor Red
    Write-Host $CSVFile -ForegroundColor Red
    exit
}


# Verifier que l'OU cible existe
try {
    $OU = Get-ADOrganizationalUnit `
        -Identity $OUcibleDesacComputers `
        -ErrorAction Stop

    Write-Host "OU cible trouvee :" -ForegroundColor Green
    Write-Host "   $OUcibleDesacComputers"
}
catch {
    Write-Host "ERREUR : L'OU cible n'existe pas." -ForegroundColor Red
    Write-Host "   $OUcibleDesacComputers" -ForegroundColor Red
    exit
}


# ==========================================================
# IMPORT DU CSV
# ==========================================================

$Computers = Import-Csv `
    -Path $CSVFile `
    -Delimiter ";" `
    -Encoding UTF8


if (-not $Computers) {
    Write-Host "ERREUR : Le CSV est vide." -ForegroundColor Red
    exit
}


# Verifier la presence de la colonne DistinguishedName
if (-not ($Computers[0].PSObject.Properties.Name -contains "DistinguishedName")) {
    Write-Host "ERREUR : La colonne DistinguishedName est absente du CSV." -ForegroundColor Red
    exit
}


Write-Host ""
Write-Host "CSV : $CSVFile"
Write-Host "Nombre d'ordinateurs dans le CSV : $($Computers.Count)"


# ==========================================================
# ANALYSE DU CSV
# ==========================================================

$ComputersOK = @()
$ComputersIgnored = @()
$ComputersErrors = @()


if ($Simulation) {
    Write-Host ""
    Write-Host "MODE SIMULATION - Analyse globale en cours..." -ForegroundColor Yellow
}
else {
    Write-Host ""
    Write-Host "MODE REEL - Controle des ordinateurs en cours..." -ForegroundColor Red
}


foreach ($PC in $Computers) {

    try {

        # Recherche avec le DistinguishedName exact du CSV.
        # Get-ADComputer garantit que l'objet recherche est
        # bien un ordinateur et non un utilisateur.
        $Computer = Get-ADComputer `
            -Identity $PC.DistinguishedName `
            -Properties Enabled, ObjectClass, lastlogondate `
            -ErrorAction Stop


        # Securite supplementaire
        if ($Computer.ObjectClass -ne "computer") {

            $ComputersIgnored += [PSCustomObject]@{
                Name   = $PC.Name
                Reason = "Objet different de Computer"
            }

            continue
        }


        # Ignorer les ordinateurs deja desactives
        if ($Computer.Enabled -eq $false) {

            $ComputersIgnored += [PSCustomObject]@{
                Name   = $Computer.Name
                Reason = "Deja desactive"
            }

            continue
        }


        # L'ordinateur est valide
        $ComputersOK += $Computer

    }
    catch {

        $ComputersErrors += [PSCustomObject]@{
            Name   = $PC.Name
            Reason = $_.Exception.Message
        }
    }
}


# ==========================================================
# SIMULATION : BILAN GLOBAL
# ==========================================================

if ($Simulation) {

    Write-Host ""
    Write-Host "=============================================" -ForegroundColor Cyan
    Write-Host "         RESULTAT DE LA SIMULATION" -ForegroundColor Cyan
    Write-Host "=============================================" -ForegroundColor Cyan

    Write-Host ""
    Write-Host "PC presents dans le CSV       : $($Computers.Count)"
    Write-Host "PC qui seraient desactives    : $($ComputersOK.Count)" -ForegroundColor Green
    Write-Host "PC ignores                    : $($ComputersIgnored.Count)" -ForegroundColor Yellow
    Write-Host "Erreurs                       : $($ComputersErrors.Count)" -ForegroundColor Red


    # Afficher les PC valides
    Write-Host ""
    Write-Host "PC QUI SERAIENT DESACTIVES ET DEPLACES :" -ForegroundColor Green

    $ComputersOK |
        Select-Object Name, Enabled, lastlogondate, DistinguishedName  |
        Format-Table -AutoSize


    # Afficher les PC ignores uniquement s'il y en a
    if ($ComputersIgnored.Count -gt 0) {

        Write-Host ""
        Write-Host "PC IGNORES :" -ForegroundColor Yellow

        $ComputersIgnored |
            Format-Table -AutoSize
    }


    # Afficher les erreurs uniquement s'il y en a
    if ($ComputersErrors.Count -gt 0) {

        Write-Host ""
        Write-Host "ERREURS :" -ForegroundColor Red

        $ComputersErrors |
            Format-Table -AutoSize
    }


    Write-Host ""
    Write-Host "=============================================" -ForegroundColor Cyan
    Write-Host " SIMULATION TERMINEE - AUCUNE MODIFICATION" -ForegroundColor Yellow
    Write-Host "=============================================" -ForegroundColor Cyan
    Write-Host ""

    exit
}


# ==========================================================
# EXECUTION REELLE
# ==========================================================

Write-Host ""
Write-Host "=============================================" -ForegroundColor Red
Write-Host "              EXECUTION REELLE" -ForegroundColor Red
Write-Host "=============================================" -ForegroundColor Red

Write-Host ""
Write-Host "$($ComputersOK.Count) ordinateurs vont etre desactives et deplaces." -ForegroundColor Yellow

$Confirmation = Read-Host "Confirmer l'operation ? [y/n]"

if ($Confirmation -ne "y") {
    Write-Host ""
    Write-Host "Operation annulee. Aucune modification effectuee." -ForegroundColor Yellow
    exit
}


# Compteurs
$Success = 0
$Failed = 0


foreach ($Computer in $ComputersOK) {

    try {

        # Desactivation du compte ordinateur
        Disable-ADAccount `
            -Identity $Computer.DistinguishedName `
            -ErrorAction Stop


        # Deplacement dans l'OU cible
        Move-ADObject `
            -Identity $Computer.DistinguishedName `
            -TargetPath $OUcibleDesacComputers `
            -ErrorAction Stop


        $Success++
    }
    catch {

        $Failed++

        Write-Host "ERREUR : $($Computer.Name)" -ForegroundColor Red
        Write-Host $_.Exception.Message -ForegroundColor Red
    }
}


# ==========================================================
# BILAN FINAL
# ==========================================================

Write-Host ""
Write-Host "=============================================" -ForegroundColor Cyan
Write-Host "               BILAN FINAL" -ForegroundColor Cyan
Write-Host "=============================================" -ForegroundColor Cyan

Write-Host ""
Write-Host "Ordinateurs traites avec succes : $Success" -ForegroundColor Green
Write-Host "Erreurs                         : $Failed" -ForegroundColor Red
Write-Host "Ignores                         : $($ComputersIgnored.Count)" -ForegroundColor Yellow

Write-Host ""
Write-Host "Traitement termine."
Write-Host ""
