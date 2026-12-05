<#
.SYNOPSIS
    Génère des numéros de série GreenBoard.

.DESCRIPTION
    Fabrique -Count numéros aléatoires : 20 caractères Crockford base 32 (100 bits), affichés
    GB-XXXXX-XXXXX-XXXXX-XXXXX.

    - Les numéros en clair vont dans un CSV privé de ..\GreenBoard-licensing\ (à côté du dépôt, PAS un dépôt :
      ne jamais le commiter ni le publier ; serials*.csv est aussi ignoré par git). C'est le seul endroit où ils
      existent : le conserver. Un numéro par enseignant ou par poste, noter le destinataire dans la colonne Recipient.
    - Leurs empreintes SHA-256 sont ajoutées à src\InfiniteCanvas.App\Licensing\serials.sha256, incorporé dans
      l'application et dans l'installateur. Reconstruire et publier une version pour que les nouveaux numéros soient
      acceptés. Les numéros précédents restent valides.

    Empreinte = SHA-256 de "GreenBoard.serial.v1:" + les 20 caractères sans tirets, en hexadécimal minuscule. Doit
    correspondre à LicenseManager.Hash (un test vérifie une valeur connue) et à GreenBoard.iss.

.EXAMPLE
    pwsh -File tools\generate-serials.ps1 -Count 500 -Note "Lancement 1.2.0"
#>
[CmdletBinding()]
param(
    [ValidateRange(1, 10000)]
    [int]$Count = 100,
    [string]$Note = "lot",
    [string]$OutDir
)

$ErrorActionPreference = 'Stop'

$alphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ'
$prefix = 'GreenBoard.serial.v1:'
$repository = Split-Path $PSScriptRoot -Parent
$hashFile = Join-Path $repository 'src\InfiniteCanvas.App\Licensing\serials.sha256'
$outDir = if ($OutDir) { $OutDir } else { Join-Path (Split-Path $repository -Parent) 'GreenBoard-licensing' }

function Get-SerialHash([string]$serial) {
    $bytes = [System.Security.Cryptography.SHA256]::HashData([System.Text.Encoding]::UTF8.GetBytes($prefix + $serial))
    return [Convert]::ToHexStringLower($bytes)
}

$known = @{}
if (Test-Path $hashFile) {
    Get-Content $hashFile | Where-Object { $_ -match '^[0-9a-f]{64}$' } | ForEach-Object { $known[$_] = $true }
}

$rows = New-Object System.Collections.Generic.List[object]
while ($rows.Count -lt $Count) {
    $bytes = [System.Security.Cryptography.RandomNumberGenerator]::GetBytes(20)
    $serial = -join ($bytes | ForEach-Object { $alphabet[$_ -band 31] }) # 256 = 8 × 32 : uniforme
    $hash = Get-SerialHash $serial
    if ($known.ContainsKey($hash)) { continue }
    $known[$hash] = $true
    $display = 'GB-' + (($serial -split '(.{5})' | Where-Object { $_ }) -join '-')
    $rows.Add([pscustomobject]@{ Serial = $display; Sha256 = $hash; Note = $Note; Recipient = '' })
}

New-Item -ItemType Directory -Force $outDir | Out-Null
New-Item -ItemType Directory -Force (Split-Path $hashFile) | Out-Null
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$csv = Join-Path $outDir "serials-$stamp.csv"
$rows | Export-Csv -Path $csv -NoTypeInformation -Encoding UTF8

$lines = @("# $stamp $Note ($Count)") + ($rows | ForEach-Object { $_.Sha256 })
Add-Content -Path $hashFile -Value $lines -Encoding ascii

Write-Host "$Count numéros écrits dans $csv (privé : ne pas commiter ni partager)."
Write-Host "Empreintes ajoutées à $hashFile. Reconstruire l'application pour qu'ils soient acceptés."
