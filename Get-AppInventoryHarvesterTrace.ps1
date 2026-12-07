<#
.SYNOPSIS
    Repère dans un journal Harvester les jalons du déclencheur App Inventory d'Intune.

.DESCRIPTION
    Get-AppInventoryHarvesterTrace lit un journal Harvester en lecture seule et cherche,
    dans l'ordre publié par Patch My PC le 21 septembre 2026, les lignes qui marquent le
    passage d'un changement d'application jusqu'au téléversement du delta. Le script
    signale le premier jalon absent et relève les freins connus qui allongent parfois le
    délai sans indiquer une panne, soit la récupération, les événements en attente, le
    compteur quotidien et la minuterie conservée.

    Le journal n'est jamais modifié. Aucun service n'est interrogé. Aucune permission
    Intune ni Microsoft Graph n'est requise.

.PARAMETER LogPath
    Chemin complet du journal Harvester ou d'une copie de celui-ci. Le fichier doit
    exister et être lisible. Si le journal est verrouillé, travaillez sur une copie.

.PARAMETER CsvPath
    Facultatif. Chemin d'un fichier CSV où exporter le tableau des jalons et des freins.
    Le fichier est encodé en UTF-8.

.EXAMPLE
    .\Get-AppInventoryHarvesterTrace.ps1 -LogPath 'D:\Diag\copie-journal-harvester.log'

    Affiche le tableau des jalons et des freins puis la synthèse qui nomme le premier jalon absent.

.EXAMPLE
    .\Get-AppInventoryHarvesterTrace.ps1 -LogPath 'D:\Diag\copie-journal-harvester.log' -CsvPath 'D:\Diag\jalons.csv'

    Produit la même analyse et exporte le tableau vers un fichier CSV.

.OUTPUTS
    System.Management.Automation.PSCustomObject

.NOTES
    Les motifs recherchés proviennent de la version de l'agent testée en septembre 2026.
    Une autre version peut formuler ses messages différemment. Ce script n'a pas été
    exécuté sur un poste : validez-le sur un journal réel avant toute intégration.

.LINK
    https://trivium365.com/blog/intune-app-inventory-journal-harvester-declencheur-cinq-minutes/

.LINK
    https://patchmypc.com/blog/intune-app-inventory-from-four-hours-to-about-five-minutes/?utm_term=rss
#>
[CmdletBinding()]
[OutputType([pscustomobject])]
param(
    [Parameter(Mandatory = $true)]
    [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]
    [string]$LogPath,

    [string]$CsvPath
)

function Get-AppInventoryHarvesterJalon {
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path,

        [Parameter(Mandatory = $true)]
        [string]$Nom,

        [Parameter(Mandatory = $true)]
        [string]$Motif,

        [Parameter(Mandatory = $true)]
        [string]$Type
    )

    $trouves = @(Select-String -LiteralPath $Path -Pattern $Motif -SimpleMatch)

    if ($trouves.Count -gt 0) {
        $dernier = $trouves[-1]
        $ligne = $dernier.LineNumber
        $texte = $dernier.Line.Trim()
    }
    else {
        $ligne = $null
        $texte = ''
    }

    [pscustomobject]@{
        Type          = $Type
        Jalon         = $Nom
        Occurrences   = $trouves.Count
        DerniereLigne = $ligne
        Texte         = $texte
    }
}

# Jalons attendus dans l'ordre décrit par la source
$jalons = [ordered]@{
    '1 Détection'           = 'Application change detected via'
    '2 Mise en file'        = 'Enqueued collection event: ApplicationEvent'
    '3 Validation'          = 'Validated changes'
    '4 Collecte déclenchée' = 'Starting collection run due to trigger event(s): ApplicationEvent'
    '5 Cache invalidé'      = 'Invalidated app inventory cache'
    '6 Requêtes de delta'   = 'upload data requests'
    '7 Téléversement'       = 'Data successfully uploaded for App Inventory'
}

# Freins volontaires qui expliquent un délai sans indiquer une panne
$freins = [ordered]@{
    'Récupération active'   = 'Cooldown active'
    'Événements en attente' = 'Events remain pending for retry'
    'Compteur quotidien'    = 'Trigger collection recorded'
    'Minuterie conservée'   = 'Timer NOT reset'
}

# Contexte utile pour lire le cycle normal
$contexte = [ordered]@{
    'Cadence normale' = 'Next collection occurs at'
}

$resultats = [System.Collections.Generic.List[pscustomobject]]::new()

foreach ($cle in $jalons.Keys) {
    $resultats.Add((Get-AppInventoryHarvesterJalon -Path $LogPath -Nom $cle -Motif $jalons[$cle] -Type 'Jalon'))
}

foreach ($cle in $freins.Keys) {
    $resultats.Add((Get-AppInventoryHarvesterJalon -Path $LogPath -Nom $cle -Motif $freins[$cle] -Type 'Frein'))
}

foreach ($cle in $contexte.Keys) {
    $resultats.Add((Get-AppInventoryHarvesterJalon -Path $LogPath -Nom $cle -Motif $contexte[$cle] -Type 'Contexte'))
}

$premierAbsent = $resultats | Where-Object { $_.Type -eq 'Jalon' -and $_.Occurrences -eq 0 } | Select-Object -First 1

if ($null -eq $premierAbsent) {
    $message = 'Tous les jalons sont présents. Vérifiez que les numéros de ligne se suivent pour un même déclencheur.'
}
elseif ($premierAbsent.Jalon -like '1 *') {
    $message = 'Aucune détection de changement : aucune application n''a changé pendant la période couverte ou le déclencheur n''est pas actif sur ce poste.'
}
else {
    $message = "Premier jalon absent : $($premierAbsent.Jalon). Consultez les freins pour distinguer une attente d'une panne."
}

$cooldown = $resultats | Where-Object { $_.Jalon -eq 'Récupération active' } | Select-Object -First 1

if ($null -ne $premierAbsent -and $cooldown.Occurrences -gt 0) {
    $message = $message + ' Un délai de récupération apparaît dans le journal : l''événement peut être resté en attente pour une nouvelle tentative.'
}

$synthese = [pscustomobject]@{
    Type          = 'Synthèse'
    Jalon         = 'Conclusion'
    Occurrences   = $null
    DerniereLigne = $null
    Texte         = $message
}

foreach ($element in $resultats) {
    $element
}

$synthese

if ($CsvPath) {
    $resultats | Export-Csv -LiteralPath $CsvPath -NoTypeInformation -Encoding UTF8
    Write-Verbose "Résultats exportés vers $CsvPath"
}
