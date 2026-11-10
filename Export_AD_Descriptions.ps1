# Export des descriptions des objets Active Directory

$Domain = "DC=spiservices,DC=fr"
$user = $env:USERNAME
$pathCSV = "C:\Users\$user\Documents\"



$ADObjectFilled = Get-ADObject -LDAPFilter "(|(ObjectClass=user)(ObjectClass=computer)(ObjectClass=group)(ObjectClass=sharedFolder))" -SearchBase "$Domain" -Property * |  Where-Object {$_.Description -ne $null }| Select-Object Name, Description, ObjectClass
$ADObjectFilled


$CSVADObjectFilled = "ADObjectsFilled.CSV"
$ADObjectFilled | Export-Csv -Path "${pathCSV}${CSVADObjectFilled}" -NoTypeInformation -Delimiter ";" -Encoding UTF8
