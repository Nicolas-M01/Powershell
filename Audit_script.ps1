
#=======================================
#
# Active Directory Security Assessment
#
#   /\_/\  
#  ( -.- )
#   > ^ <
#
#  Script : AD Security Audit
#  Author : Nicolas Maertens
#  Context: Formation AIS
#
#=======================================

# Variables générales  
$Domain = "DC=spiservices,DC=fr"
$user = $env:USERNAME
$serverName = $env:COMPUTERNAME
$pathCSV = "C:\Users\$user\Documents\"




#$OUcibleDesacComputers = "OU=SEC- Ordinateurs désactivés,OU=Ordinateurs,DC=spiservices,DC=fr" # OU de l'envoi des PC désactivés (Non actif pour le moment)


# Pour un affichage propre
Clear-Host

# Boucle de menu principal
while ($true) {



    # Affichage du logo en ascii
    Get-Content -Path "$PSScriptRoot\logo_spi.txt" 


    # Menu principal
    write-host "`n`n`n`nBIENVENUE DANS L'OUTIL D'AUDIT INTERNE SPI`n" -ForegroundColor Cyan
    Write-Host "[1] Nombre d'utilisateurs non connectés depuis X mois (comptes activés)" -ForegroundColor Green
    Write-Host "[2] Nombre de PC non connectés au domaine depuis X mois (PC activés)" -ForegroundColor Green
    Write-Host "[3] Récupération de tous les objets de l'AD (Champ description non vide)" -ForegroundColor Green
    Write-Host "[4] Mots de passe qui n'expirent jamais" -ForegroundColor Green
    Write-Host "[20] Audit NTLM" -ForegroundColor Green
    Write-Host "[x] Quitter" -ForegroundColor Green

    # Récupération du choix utilisateur
    $choice = Read-Host "`nVeuillez entrer votre choix" 

    # Exécution selon choix utilisateur
    switch ($choice) {
        "1" {         
            Write-Host "Choix [1] Nombre d'utilisateurs non connectés depuis X mois" -ForegroundColor green

            # On rentre la durée en mois
            Write-Host "`nA partir de combien de mois voulez-vous remonter ? (Rentrez un nombre entier)"
            $nbMonth = Read-Host

            # On rentre le nom du fichier qui sera dynamique
            $CSVName = "Unlogged_Users_${nbMonth}_months.csv"

            # On rentre dans une variable les utilisateurs du domaine non connectés depuis X mois avec le format indiqué ci dessous
            $UnloggedUsers = Get-ADUser -SearchBase $Domain -filter * -Properties lastlogondate | `
                Where-Object { $_.lastlogondate -lt (Get-date).AddMonths(-$nbMonth) -and $_.Enabled -eq $true } | `
                Select-Object name, samaccountname, lastlogondate, @{Name = "OU"; Expression = { ($_.DistinguishedName -split ",", 2)[1] } } 
          
       

            # On compte le nombre de comptes impactés
            $count = $UnloggedUsers | Measure-Object | Select-Object -ExpandProperty Count


            # On affiche le nombre de comptes impactés et le nombre de mois
            Write-Host "`n`nIl y a $count comptes utilisateurs actifs non connectés depuis $nbMonth mois.`n" -ForegroundColor Yellow

            # On propose à l'utilisateur d'afficher le détail en console
            Write-Host "Souhaitez-vous voir le détail ? [y] ou [n]"

            # Son choix est rentré dans une variable
            $choicedetail = Read-Host  

            # En fonction du choix on affiche ou pas !
            if ($choicedetail -eq "y") {  
                $UnloggedUsers | Format-Table
                Write-Host "`n`n`n`n`n`n"

                # Si on affiche, on propose également de l'envoyer en Fichier CSV
                Write-Host "Souhaitez vous exporter les informations dans un fichier CSV ? (Il sera créé dans $pathCSV)"
                Write-Host "[y] ou [n]"
                $CSVChoice = Read-Host

                # Si on choisit d'exporter les infos dans un fichier CSV
                if ($CSVChoice -eq "y") {

                    # Envoie des infos avec la séparation des colonnes dans excell/en UTF8/suppression de la ligne en haut du tableau
                    $UnloggedUsers | Export-Csv -Path "${pathCSV}${CSVName}" -NoTypeInformation -Encoding UTF8 -Delimiter ";"

                    # On teste si le chemin du fichier existe
                    if (Test-Path $pathCSV) {
                        Write-Host "`n`n✅ Le fichier $CSVName a bien été créé dans $pathCSV" -ForegroundColor Yellow
                        Write-Host "Retour au menu..." -ForegroundColor Green                       
                        # Pause de 3 secondes pour laisser l'utilisateur lire le résultat de sa dernière commande
                        Start-Sleep -Seconds 3
                        Write-Host "`n`n`n`n`n`n"

                    }

                    # Si le chemin n'existe pas et que le fichier n'est pas créé on avertit
                    else {
                        Write-Host "❌ Le fichier '$CSVName' n'a pas pu être créé dans '$pathCSV'" -ForegroundColor Red                        
                        Write-Host "Retour au menu..." -ForegroundColor Green                        
                        Start-Sleep -Seconds 3
                        Write-Host "`n`n`n`n`n`n"
                    }
                }

                # Si on choisit de ne pas enregistrer le fichier
                elseif ($CSVChoice -eq "n") {
                    Write-Host "Le fichier ne sera pas enregistré" -ForegroundColor Green
                    Write-Host "Retour au menu..." -ForegroundColor Green
                    Write-Host "`n`n`n`n`n`n"
                }

                # Si l'utilisateur tape un choix incorrect
                else {
                    Write-Host "Choix incorrect...`n`n`n`n`n`n" -ForegroundColor Red
                }
            }

            # Si on choisit de ne pas afficher la commande
            elseif ($choicedetail -eq "n") {
                Write-Host "Retour au menu..." -ForegroundColor Green
                Write-Host "`n`n`n`n`n`n"
            }

            # Si l'utilisateur se trompe de choix
            else {
                Write-Host "Choix incorrect...`n`n`n`n`n`n" -ForegroundColor Red
                Start-Sleep -Seconds 3

                # Pour un affichage propre
                Clear-Host
            }
        
        }

        # Choix "2"
        "2" {
            Write-Host "[2] Nombre de PC non connectés au domaine depuis X mois (PC activés)" -ForegroundColor Green
            # On rentre la durée en mois
            Write-Host "`nA partir de combien de mois voulez-vous remonter ? (Rentrez un nombre entier)"
            $nbMonth = Read-Host

            # On rentre le nombre de mois choisis par le user dans une variable.
            $time = (Get-Date).Addmonths(-$nbMonth)

            # OU cible
 
            # Récupérer uniquement les comptes ORDINATEURS actifs et non loggés depuis X mois.
            $ADcomp = Get-ADComputer -Filter { Enabled -eq $true -and LastLogonDate -lt $time } -Properties Name, OperatingSystem, LastLogonDate, DistinguishedName
            Write-Host "Il y a $($ADcomp.Count) ordinateurs non connectés depuis $nbMonth mois ou plus" -ForegroundColor Yellow

            # On propose à l'utilisateur d'afficher le détail en console
            Write-Host "Souhaitez-vous voir le détail ? [y] ou [n]"

            # Son choix est rentré dans une variable
            $choicedetail = Read-Host  

            # En fonction du choix on affiche ou pas !
            if ($choicedetail -eq "y") {  
                $ADcomp | Select-Object Name, OperatingSystem, lastlogondate, DistinguishedName | Format-Table -AutoSize
                Write-Host "`n`n`n`n`n`n"

                Write-Host "Voulez vous envoyer cette liste au format CSV ? (Il sera créé dans $pathCSV)"
                Write-Host "[y] ou [n]"
                $CSVChoice = Read-Host

                if ($CSVChoice -eq "y") {
                    $CSVName = "Unlogged_Computers_${nbMonth}_months.csv"
                    if ($CSVChoice -eq "y") {
                        # Envoie des infos avec la séparation des colonnes dans excell/en UTF8/suppression de la ligne en haut du tableau
                        $ADcomp | Select-Object Name, OperatingSystem, lastlogondate, DistinguishedName | Export-Csv -Path "${pathCSV}${CSVName}" -NoTypeInformation -Encoding UTF8 -Delimiter ";"

                        # On teste si le chemin du fichier existe
                        if (Test-Path $pathCSV) {
                            Write-Host "`n`n✅ Le fichier $CSVName a bien été créé dans $pathCSV" -ForegroundColor Yellow
                            Write-Host "Retour au menu..." -ForegroundColor Green                       
                            # Pause de 3 secondes pour laisser l'utilisateur lire le résultat de sa dernière commande
                            Start-Sleep -Seconds 3
                            Write-Host "`n`n`n`n`n`n"

                        }

                        # Si le chemin n'existe pas et que le fichier n'est pas créé on avertit
                        else {
                            Write-Host "❌ Le fichier '$CSVName' n'a pas pu être créé dans '$pathCSV'" -ForegroundColor Red                        
                            Write-Host "Retour au menu..." -ForegroundColor Green                        
                            Start-Sleep -Seconds 3
                            Write-Host "`n`n`n`n`n`n"
                        }
                    }
                }

                elseif ($CSVChoice -eq "n") {
                    Write-Host "Retour au menu..." -ForegroundColor Green
                    Start-Sleep -Seconds 3
                    Write-Host "`n`n`n`n`n`n"
                }

                # Si l'utilisateur se trompe de choix
                else {
                    Write-Host "Choix incorrect...`n`n`n`n`n`n" -ForegroundColor Red
                    Start-Sleep -Seconds 3

                    # Pour un affichage propre
                    Clear-Host
                }


            }

            elseif ($choicedetail -eq "n") {
                Write-Host "Retour au menu..." -ForegroundColor Green
                Start-Sleep -Seconds 3
                Write-Host "`n`n`n`n`n`n"
            }

            # Si l'utilisateur se trompe de choix
            else {
                Write-Host "Choix incorrect...`n`n`n`n`n`n" -ForegroundColor Red
                Start-Sleep -Seconds 3

                # Pour un affichage propre
                Clear-Host
            }



            <#           foreach ($PC in $ADcomp) {
    try {
        # Vérification supplémentaire : s'assurer que l'objet est bien un ordinateur
        if ($PC.objectClass -ne "computer") {
            Write-Host "⚠️ Ignoré (pas un compte ordinateur) : $($PC.Name)" -ForegroundColor Yellow
            continue
        }

        # Désactiver le compte ordinateur
        Disable-ADAccount -Identity $PC.DistinguishedName

        # Déplacer dans l'OU cible
        Move-ADObject -Identity $PC.DistinguishedName -TargetPath $OUcibleDesacComputers

        Write-Host "✅ $($PC.Name) désactivé et déplacé dans $OUcibleDesacComputers" -ForegroundColor Green
    }
    catch {
        Write-Host "❌ Erreur pour $($PC.Name) : $_" -ForegroundColor Red
    }
}
#>

        }





        # Choix "3"
        "3" {
            Write-Host "Choix [3] Récupération de tous les objets de l'AD (Champ description non vide)"
            Write-Host "La récupération des informations peut prendre un certain temps, récupération en cours..." -ForegroundColor Yellow

            # Sélection de tous les objets de l'AD contenant un champ de description non null.
            $ADObjectFilled = Get-ADObject -LDAPFilter "(|(ObjectClass=user)(ObjectClass=computer)(ObjectClass=group)(ObjectClass=sharedFolder))" -SearchBase "$Domain" -Property * |  Where-Object { $_.Description -ne $null } | Select-Object Name, Description, ObjectClass

            # Affichage du résultat
            $ADObjectFilled | Format-Table -AutoSize



            Write-Host "Souhaitez vous exporter les informations dans un fichier CSV ? [y] ou [n]"
            $CSVChoice = Read-Host

            # Si on choisit d'exporter les infos dans un fichier CSV
            if ($CSVChoice -eq "y") {

                # Variable du fichier CSV
                $CSVADObjectFilled = "ADObjectsFilled.CSV"

                # Envoie des infos avec la séparation des colonnes dans excell/en UTF8/suppression de la ligne en haut du tableau
                $ADObjectFilled | Export-Csv -Path "${pathCSV}${CSVADObjectFilled}" -NoTypeInformation -Delimiter ";" -Encoding UTF8

                # On teste si le chemin du fichier existe
                if (Test-Path ${pathCSV}${CSVADObjectFilled}) {
                    3
                    Write-Host "Le fichier $CSVADObjectFilled a bien été créé dans $pathCSV" -ForegroundColor Yellow
                    Write-Host "Retour au menu..." -ForegroundColor Green                       
                    # Pause de 3 secondes pour laisser l'utilisateur lire le résultat de sa dernière commande
                    Start-Sleep -Seconds 3
                    Write-Host "`n`n`n`n`n`n"

                }

                # Si le chemin n'existe pas et que le fichier n'est pas créé on avertit
                else {
                    Write-Host "Le fichier '$CSVADObjectFilled' n'a pas pu être créé dans '$pathCSV'" -ForegroundColor Red                        
                    Write-Host "Retour au menu..." -ForegroundColor Green                        
                    Start-Sleep -Seconds 3
                    Write-Host "`n`n`n`n`n`n"
                }
            }
            # Si on choisit de ne pas enregistrer le fichier
            elseif ($CSVChoice -eq "n") {
                Write-Host "Le fichier ne sera pas enregistré" -ForegroundColor Green
                Write-Host "Retour au menu..." -ForegroundColor Green
                Write-Host "`n`n`n`n`n`n"
            }

            # Si l'utilisateur se trompe de choix
            else {
                Write-Host "Choix incorrect...`n`n`n`n`n`n" -ForegroundColor Red
                Start-Sleep -Seconds 3

                # Pour un affichage propre
                Clear-Host
            }




            break
        }

        # Choix "4"
        "4" {
            Write-Host "[4] Mots de passe qui n'expirent jamais" -ForegroundColor Green
            Write-Host "La récupération des informations peut prendre un certain temps, récupération en cours..." -ForegroundColor Yellow
        
            # Récupération des comptes avec mots de passe qui n'expirent jamais, et tri par date d'ancienne modif de passwords.
            $PasswordsNeverExpire = Get-ADUser -Filter { PasswordNeverExpires -eq $true } -Properties PasswordNeverExpires, PasswordLastSet, LastLogonDate, Enabled, Description
        
            # Affichage à l'écran sous forme de tableau avec le détail    
            $PasswordsNeverExpire | Sort-Object passwordlastset | Format-Table Name, SamAccountName, Enabled, LastLogonDate, PasswordLastSet, Description -AutoSize

            # Affichage à l'écran du nombre de mots de passe sans expiration
            Write-Host "Il y a $($PasswordsNeverExpire.count) comptes qui n'expirent jamais" -ForegroundColor Yellow

            # Demande d'exportation des infos en .CSV
            Write-Host "Souhaitez vous exporter les informations dans un fichier CSV ? [y] ou [n]"
            $CSVChoice = Read-Host

            if ($CSVChoice -eq "y") {
                $CSVPasswordsNeverExpire = "PasswordNeverExpires.csv"

                # Exportation au format CSV
                $PasswordsNeverExpire | Sort-Object PasswordLastSet | Select-Object Name, SamAccountName, Enabled, LastLogonDate, PasswordLastSet, Description |
                Export-Csv -Path "${pathCSV}${CSVPasswordsNeverExpire}" -NoTypeInformation -Encoding UTF8 -Delimiter ";"

                # On teste si le chemin du fichier existe
                if (Test-Path "${pathCSV}${CSVPasswordsNeverExpire}") {
                    Write-Host "`n`n✅ Le fichier $CSVPasswordsNeverExpire a bien été créé dans ${pathCSV}${CSVPasswordsNeverExpire}" -ForegroundColor Yellow
                    Write-Host "Retour au menu..." -ForegroundColor Green       

                    # Pause de 3 secondes pour laisser l'utilisateur lire le résultat de sa dernière commande
                    Start-Sleep -Seconds 3
                    Write-Host "`n`n`n`n`n`n"
                }
                                                    
                # Si le chemin n'existe pas et que le fichier n'est pas créé on avertit
                else {
                    Write-Host "❌ Le fichier ${CSVPasswordsNeverExpire} n'a pas pu être créé dans ${pathCSV}" -ForegroundColor Red                        
                    Write-Host "Retour au menu..." -ForegroundColor Green                        
                    Start-Sleep -Seconds 3
                    Write-Host "`n`n`n`n`n`n"
                }
                                                
            }
            elseif ($CSVChoice -eq "n") {
                Write-Host "Retour au menu..." -ForegroundColor Green
                Start-Sleep -Seconds 3
                Write-Host "`n`n`n`n`n`n" 
            }

            else {
                Write-Host "Choix incorrect...`n`n`n`n`n`n" -ForegroundColor Red
                Start-Sleep -Seconds 3 
                            
                            
            }

        }




        # Choix "20"
        "20" {
            Write-Host "`nChoix [20] Audit NTLM`n" -ForegroundColor Cyan
            Write-Host "Attention, l'audit NTLM doit être lancé depuis un contrôleur de domaine afin de pouvoir extraire les logs" -ForegroundColor Yellow
            # Write-Host "Récupération des logs du DC $serverName en cours, cette opération peut prendre quelques secondes..." -ForegroundColor Green
            Write-Host "[1] NTLM : Récupération des Logs ID4776 (authentification au DC, peut être corrélé avec ID4624 et 4625), ID4624 (connexion réussie), ID4625 (échec de connexion)" -ForegroundColor Green
            Write-Host "[2] NTLM : Récupération des logs ID4004 (tentative d’authentification NTLM bloquée par la stratégie de sécurité. ID généré par GPO)" -ForegroundColor Green
            Write-Host "[3] NTLM : Récupération des logs ID8004 (authentification NTLM utilisée pour accéder à une ressource réseau. ID généré par GPO)" -ForegroundColor Green

            # Récupération du choix utilisateur
            $NTLMchoice = Read-Host "`nVeuillez entrer votre choix" 
    

            # Définition du chemin de log, du nom du serveur et du fichier de sortie
            $logPath = "C:\Logs"


            switch ($NTLMchoice) {
                "1" {
                    Write-Host "Récupération des logs du DC $serverName en cours, cette opération peut prendre quelques secondes..." -ForegroundColor Green

                    $NTLM1outputFile = "$logPath\NTLM_ID4624_4625_4776_with_versions_$serverName.csv"

                    # Création du dossier de logs s'il n'existe pas
                    if (-not (Test-Path $logPath)) {
                        New-Item -Path $logPath -ItemType Directory
                    }

                    # Fonction pour traduire le type de connexion (LogonType) en description lisible
                    function Get-LogonTypeDescription {
                        param ($logonType)
                        switch ($logonType) {
                            "2" { return "2 (Interactive)" }
                            "3" { return "3 (Network)" }
                            "4" { return "4 (Batch)" }
                            "5" { return "5 (Service)" }
                            "7" { return "7 (Unlock)" }
                            "8" { return "8 (NetworkCleartext)" }
                            "9" { return "9 (NewCredentials)" }
                            "10" { return "10 (RemoteInteractive)" }
                            "11" { return "11 (CachedInteractive)" }
                            default { return "$logonType (Inconnu)" }
                        }
                    }

                    # Fonction pour déterminer l'origine probable de la connexion
                    function GetConnectionOrigin {
                        param ($targetUser, $logonProcess, $workstation)

                        if ($targetUser -like "*$") {
                            return "Machine (compte ordinateur)"
                        }
                        elseif ($targetUser -like "svc_*" -or $targetUser -like "app_*") {
                            return "Application ou service"
                        }
                        elseif ($logonProcess -eq "NtLmSsp" -and $workstation) {
                            return "Connexion réseau (probablement SMB)"
                        }
                        elseif ($logonProcess -eq "User32") {
                            return "Connexion interactive (probablement utilisateur)"
                        }
                        else {
                            return "Origine inconnue ou mixte"
                        }
                    }

                    # Fonction pour interpréter le code de statut d'authentification
                    function GetStatusText {
                        param ($status)
                        switch ($status) {
                            "0x0" { return "Succès" }
                            "0xC000006A" { return "Mauvais mot de passe" }
                            "0xC0000064" { return "Utilisateur inconnu" }
                            "0xC0000234" { return "Compte verrouillé" }
                            "0xC0000072" { return "Compte désactivé" }
                            "0xC000006F" { return "Compte expiré" }
                            "0xC0000070" { return "Accès refusé" }
                            "0xC0000193" { return "Restriction de connexion" }
                            "0xC0000133" { return "Horloge désynchronisée" }
                            "0xC0000224" { return "Mot de passe doit être changé" }
                            "0xC000015B" { return "Pas de serveur de connexion" }
                            default { return "Échec ($status)" }
                        }
                    }

                    # Liste des ID d'événements à analyser
                    $eventIDs = @(4624, 4625, 4776)

                    # Récupération des événements de sécurité pertinents
                    $events = Get-WinEvent -FilterHashtable @{LogName = 'Security'; Id = $eventIDs } -MaxEvents 10000

                    # Initialisation de la liste des résultats
                    $results = @()

                    # Boucle sur chaque événement
                    foreach ($event in $events) {
                        $xml = [xml]$event.ToXml()
                        $data = $xml.Event.EventData.Data
                        $eventID = $event.Id

                        # Traitement des événements 4624 (succès) et 4625 (échec)
                        if ($eventID -eq 4624 -or $eventID -eq 4625) {
                            $authPackage = ($data | Where-Object { $_.Name -eq "AuthenticationPackageName" }).'#text'
                            if ($authPackage -ne "NTLM") { continue } # On ne garde que NTLM

                            # Extraction des champs utiles
                            $ntlmPackage = ($data | Where-Object { $_.Name -eq "PackageName" }).'#text'
                            $keyLength = ($data | Where-Object { $_.Name -eq "KeyLength" }).'#text'
                            $targetUser = ($data | Where-Object { $_.Name -eq "TargetUserName" }).'#text'
                            $workstation = ($data | Where-Object { $_.Name -eq "WorkstationName" }).'#text'
                            $logonType = ($data | Where-Object { $_.Name -eq "LogonType" }).'#text'
                            $logonProcess = ($data | Where-Object { $_.Name -eq "LogonProcessName" }).'#text'
                            $ipAddress = ($data | Where-Object { $_.Name -eq "IpAddress" }).'#text'
                            $status = ($data | Where-Object { $_.Name -eq "Status" }).'#text'
                            $statusText = GetStatusText $status

                            # Détermination de la version NTLM selon KeyLength
                            switch ($keyLength) {
                                "0" { $ntlmVersion = "NTLMv1"; $ntlmDetail = "NTLMv1 détecté (KeyLength = 0, pas de chiffrement)" }
                                "56" { $ntlmVersion = "NTLMv2"; $ntlmDetail = "NTLMv2 (KeyLength = 56, chiffrement moyen)" }
                                "128" { $ntlmVersion = "NTLMv2"; $ntlmDetail = "NTLMv2 (KeyLength = 128, chiffrement fort)" }
                                default { $ntlmVersion = "Inconnu"; $ntlmDetail = "KeyLength non renseigné ou non interprétable" }
                            }

                            $logonTypeDesc = Get-LogonTypeDescription $logonType
                            $origin = GetConnectionOrigin $targetUser $logonProcess $workstation

                            # Ajout des données à la liste des résultats
                            $results += [PSCustomObject]@{
                                EventType        = "$eventID ($(if ($eventID -eq 4624) { "Succès" } else { "Échec" }))"
                                TimeCreated      = $event.TimeCreated
                                EventID          = $eventID
                                TargetUser       = $targetUser
                                Workstation      = $workstation
                                LogonType        = $logonTypeDesc
                                LogonProcess     = $logonProcess
                                AuthPackage      = $authPackage
                                NTLM_Package     = $ntlmPackage
                                KeyLength        = $keyLength
                                NTLM_Version     = $ntlmVersion
                                NTLM_Detail      = $ntlmDetail
                                IpAddress        = $ipAddress
                                Status           = $statusText
                                ServerName       = $serverName
                                ConnectionOrigin = $origin
                            }
                        }

                        # Traitement des événements 4776 (validation NTLM)
                        elseif ($eventID -eq 4776) {
                            $ntlmPackage = ($data | Where-Object { $_.Name -eq "PackageName" }).'#text'
                            $targetUser = ($data | Where-Object { $_.Name -eq "TargetUserName" }).'#text'
                            $workstation = ($data | Where-Object { $_.Name -eq "Workstation" }).'#text'

                            # Filtrage pour ne garder que les validations NTLM pertinentes
                            if ($ntlmPackage -ne "MICROSOFT_AUTHENTICATION_PACKAGE_V1_0") { continue }
                            if (-not ($targetUser -like "*$" -or $workstation)) { continue }

                            $ipAddress = ($data | Where-Object { $_.Name -eq "IpAddress" }).'#text'
                            $status = ($data | Where-Object { $_.Name -eq "Status" }).'#text'
                            $keyLength = ($data | Where-Object { $_.Name -eq "KeyLength" }).'#text'
                            $statusText = GetStatusText $status

                            switch ($keyLength) {
                                "0" { $ntlmVersion = "NTLMv1"; $ntlmDetail = "NTLMv1 détecté (KeyLength = 0, pas de chiffrement)" }
                                "56" { $ntlmVersion = "NTLMv2"; $ntlmDetail = "NTLMv2 (KeyLength = 56, chiffrement moyen)" }
                                "128" { $ntlmVersion = "NTLMv2"; $ntlmDetail = "NTLMv2 (KeyLength = 128, chiffrement fort)" }
                                default { $ntlmVersion = "Inconnu"; $ntlmDetail = "KeyLength non renseigné ou non interprétable" }
                            }

                            $origin = GetConnectionOrigin $targetUser "" $workstation

                            $results += [PSCustomObject]@{
                                EventType        = "4776 (Validation NTLM)"
                                TimeCreated      = $event.TimeCreated
                                EventID          = $eventID
                                TargetUser       = $targetUser
                                Workstation      = $workstation
                                LogonType        = ""
                                LogonProcess     = ""
                                AuthPackage      = ""
                                NTLM_Package     = $ntlmPackage
                                KeyLength        = $keyLength
                                NTLM_Version     = $ntlmVersion
                                NTLM_Detail      = $ntlmDetail
                                IpAddress        = $ipAddress
                                Status           = $statusText
                                ServerName       = $serverName
                                ConnectionOrigin = $origin
                            }
                        }
                    }

                    # Affichage console simplifié
                    $results | Sort-Object TimeCreated -Descending | Select-Object TimeCreated, EventType, TargetUser, Workstation, LogonType, IpAddress, Status, ConnectionOrigin | Format-Table -AutoSize

                    # Export CSV complet
                    $results | Export-Csv -Path $NTLM1outputFile -NoTypeInformation -Encoding UTF8 -Delimiter ";"

                    if (Test-Path ($NTLM1outputFile)) {
                        Write-Host "`n✅ Export NTLM terminé : $NTLM1outputFile`n`n`n" -ForegroundColor Yellow
                    }
                    else {
                        Write-Host "`n❌ L'export du fichier $NTLM1outputFile a échoué`n`n`n" -ForegroundColor Red
                    }

                    break
                }
           

                "2" {
                    # Création du dossier de logs s'il n'existe pas
                    if (-not (Test-Path $logPath)) {
                        New-Item -Path $logPath -ItemType Directory
                    }

                    # Définir le chemin du fichier CSV de sortie
                    $NTLM2outputfile = "$logPath\NTLM_4004_$serverName.csv"

                    Write-Host "Récupération des logs du DC $serverName en cours, cette opération peut prendre quelques secondes..." -ForegroundColor Green

                    # Récupérer les événements 4004 du journal Microsoft-Windows-NTLM/Operational
                    $events = Get-WinEvent -LogName "Microsoft-Windows-NTLM/Operational" -FilterXPath "*[System[(EventID=4004)]]"

                    # Créer une liste d'objets personnalisés
                    $parsedEvents = foreach ($event in $events) {
                        $xml = [xml]$event.ToXml()
                        $properties = $xml.Event.EventData.Data

                        # Extraire les champs
                        [PSCustomObject]@{
                            TimeCreated  = $event.TimeCreated
                            Username     = $properties[0].'#text'
                            TargetServer = $properties[1].'#text'
                            Domain       = $properties[2].'#text'
                            Workstation  = $properties[3].'#text'
                            ChannelType  = $properties[4].'#text'
                            AuthPackage  = $properties[5].'#text'
                        }
                    }

                    $parsedEvents | Format-Table -AutoSize

                    # Exporter vers CSV avec point-virgule comme séparateur
                    $parsedEvents | Export-Csv -Path $NTLM2outputfile -Delimiter ";" -NoTypeInformation -Encoding UTF8

                    if (Test-Path ($NTLM2outputfile)) {
                        Write-Host "✅ Export terminé vers $NTLM2outputfile`n`n`n" -ForegroundColor Yellow
                    }
                    else {
                        Write-Host "`n❌ L'export du fichier $NTLM2outputFile a échoué`n`n`n" -ForegroundColor Red
                    }

            
                    break
                }


                "3" {
                    # Création du dossier de logs s'il n'existe pas
                    if (-not (Test-Path $logPath)) {
                        New-Item -Path $logPath -ItemType Directory
                    }

                    $NTLM3outputfile = "$logPath\NTLM_8004_$serverName.csv"


                    Write-Host "Récupération des logs du DC $serverName en cours, cette opération peut prendre quelques secondes..." -ForegroundColor Green
                    # Créer le dossier de sortie
               

                    # Extraire les événements 8004
                    $events = Get-WinEvent -LogName "Microsoft-Windows-NTLM/Operational" | Where-Object { $_.Id -eq 8004 }

                    # Parser les événements
                    $parsedEvents = $events | ForEach-Object {
                        $message = $_.Message

                        $account = if ($message -match "Nom d’utilisateur\s*:\s*(.+)") { $matches[1].Trim() } else { "" }
                        $target = if ($message -match "Nom de canal sécurisé\s*:\s*(.+)") { $matches[1].Trim() } else { "" }
                        $domain = if ($message -match "Nom de domaine\s*:\s*(.+)") { $matches[1].Trim() } else { "" }
                        $workstation = if ($message -match "Nom de la station de travail\s*:\s*(.+)") { $matches[1].Trim() } else { "" }
                        $channelType = if ($message -match "Type de canal sécurisé\s*:\s*(.+)") { $matches[1].Trim() } else { "" }
                        $authPackage = if ($message -match "Package d’authentification\s*:\s*(.+)") { $matches[1].Trim() } else { "" }

                        [PSCustomObject]@{
                            TimeCreated  = $_.TimeCreated
                            Username     = $account
                            TargetServer = $target
                            Domain       = $domain
                            Workstation  = $workstation
                            ChannelType  = $channelType
                            AuthPackage  = $authPackage
                        }
                    }


                    $parsedEvents | Format-Table -AutoSize

                    # Exporter vers CSV
                    $parsedEvents | Export-Csv -Path $NTLM3outputfile -NoTypeInformation -Encoding UTF8 -delimiter ";"

                    if (Test-Path ($NTLM3outputfile)) {
                        Write-Host "✅ Export terminé vers $NTLM3outputfile`n`n`n" -ForegroundColor Yellow
                    }
                    else {
                        Write-Host "`n❌ L'export du fichier $NTLM3outputFile a échoué`n`n`n" -ForegroundColor Red
                    }




                    break
                }

                # Si choix erroné, retour au menu principal
                default {
                    Write-Host "Choix incorrect...`n`n`n`n`n`n" -ForegroundColor Red
                    Start-Sleep -Seconds 3
                }

            }
        }

        # Choix "x"
        "x" {
            Write-Host "`nMerci d'avoir utilisé ce script, à bientôt !`n" -ForegroundColor Yellow
            # Sortie du script  
            exit
        }

        # Si choix erroné, retour au menu principal
        default {
            Write-Host "Choix incorrect..." -ForegroundColor Red
            Write-Host "Retour au menu..." -ForegroundColor Green
            Write-Host "`n`n`n`n`n`n"

            Start-Sleep -Seconds 3

            # Pour un affichage propre
            Clear-Host     
        }
    }

}
