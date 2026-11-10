###########################################################
### Export des descriptions des objets Active Directory ###
###########################################################


# Définit le domaine Active Directory dans lequel effectuer la recherche
$Domain = "DC=spiservices,DC=fr"

# Récupère le nom de l'utilisateur actuellement connecté à Windows
$user = $env:USERNAME

# Définit le chemin où sera enregistré le fichier CSV
# Le fichier sera placé dans le dossier Documents de l'utilisateur connecté
$pathCSV = "C:\Users\$user\Documents\"


# Récupère les objets Active Directory de type :
# utilisateur, ordinateur, groupe et dossier partagé
$ADObjectFilled = Get-ADObject -LDAPFilter "(|(ObjectClass=user)(ObjectClass=computer)(ObjectClass=group)(ObjectClass=sharedFolder))" `
    -SearchBase "$Domain" `
    -Property * |

    # Conserve uniquement les objets dont le champ Description est renseigné
    Where-Object {$_.Description -ne $null } |

    # Conserve uniquement le nom, la description et le type de l'objet
    Select-Object Name, Description, ObjectClass


# Affiche dans la console les objets AD récupérés
$ADObjectFilled


# Définit le nom du fichier CSV qui sera créé
$CSVADObjectFilled = "ADObjectsFilled.CSV"

# Exporte les objets AD récupérés dans le fichier CSV
# -NoTypeInformation : n'ajoute pas les informations de type PowerShell
# -Delimiter ";" : utilise le point-virgule comme séparateur
# -Encoding UTF8 : utilise l'encodage UTF-8
$ADObjectFilled | Export-Csv `
    -Path "${pathCSV}${CSVADObjectFilled}" `
    -NoTypeInformation `
    -Delimiter ";" `
    -Encoding UTF8
