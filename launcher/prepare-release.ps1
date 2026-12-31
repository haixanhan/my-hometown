param(
    [Parameter(Mandatory=$true)][ValidatePattern('^[0-9a-fA-F]{40}$')][string]$Thumbprint,
    [Parameter(Mandatory=$true)][ValidatePattern('^https://')][string]$TimestampUrl
)
$ErrorActionPreference = "Stop"
$cert = Get-Item -LiteralPath "Cert:\CurrentUser\My\$Thumbprint"
if (!$cert.HasPrivateKey -or $cert.NotAfter -lt (Get-Date) -or $cert.NotBefore -gt (Get-Date)) {
    throw "No current signing key"
}
$tool = (Get-Command signtool.exe -ErrorAction Stop).Source
$folder = [IO.Path]::GetFullPath("$PSScriptRoot\..\build\GocChoi")
$out = New-Item -ItemType Directory -Path "$folder\signed-$([guid]::NewGuid().ToString('N'))"
$dest = Join-Path $out.FullName "GocPhoNho-Setup.exe"
Copy-Item -LiteralPath "$folder\GocPhoNho-Setup.exe" -Destination $dest
& $tool sign /sha1 $Thumbprint /fd SHA256 /tr $TimestampUrl /td SHA256 $dest
if ($LASTEXITCODE) {throw "Signing failed; do not distribute"}
& $tool verify /pa /v $dest
if ($LASTEXITCODE) {throw "Verification failed; do not distribute"}
$signature=Get-AuthenticodeSignature -FilePath $dest
if ($signature.Status -ne 'Valid' -or !$signature.TimeStamperCertificate -or $signature.SignerCertificate.Thumbprint -ne $Thumbprint) {
    throw "Missing timestamp or unexpected certificate; do not distribute"
}
Get-FileHash -Algorithm SHA256 -LiteralPath $dest
Write-Output $dest
