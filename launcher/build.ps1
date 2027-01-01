param([switch]$Test, [switch]$Init, [switch]$Online, [switch]$BuildOnly, [switch]$CatalogOnly, [string]$Zip, [string]$Tag="d10-beta", [int]$Sequence=10, [string]$Version="D10", [string]$UpgradeFolder)
$ErrorActionPreference='Stop'
if ($BuildOnly -and ($CatalogOnly -or $Init)) {throw "Conflicting build modes"}
if ($Zip) {$Zip=(Resolve-Path -LiteralPath $Zip).Path}
Set-Location $PSScriptRoot
$fx="$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319"
$out=[IO.Path]::GetFullPath("$PSScriptRoot\..\build\GocChoi")
[IO.Directory]::CreateDirectory($out) | Out-Null
$refs=@("System.IO.Compression","System.Web.Extensions","System.Windows.Forms","System.Xaml") | ForEach-Object {"/r:$_"+".dll"}
$refs+=@("PresentationCore","WindowsBase","PresentationFramework") | ForEach-Object {"/r:$fx\WPF\$_"+".dll"}
$flags=@('/nologo','/platform:x64','/optimize+','/codepage:65001')+$refs
function Invoke-Compiler($optionsList) {
    & "$fx\csc.exe" @flags @optionsList
    if ($LASTEXITCODE) {throw "Compilation failed"}
}
Invoke-Compiler @('/target:exe',"/out:$out\Catalog.exe",'Core.cs','Catalog.cs')
if ($Init) {
    if (Test-Path "$PSScriptRoot\publisher.xml") {throw "Public key already exists"}
    & "$out\Catalog.exe" init "$PSScriptRoot\publisher.xml"
    if ($LASTEXITCODE) {throw "Key setup failed"}
}
if (!$Zip) {$Zip="$PSScriptRoot\..\build\playtest\PhoNhaMinh-D10-Windows.zip"}
if (!$BuildOnly) {
    & "$out\Catalog.exe" sign "$PSScriptRoot\publisher.xml" $Zip $Tag $Sequence $Version "$out\channel.json"
    if ($LASTEXITCODE) {throw "Signing failed"}
    if ($CatalogOnly) {return}
}
Invoke-Compiler @('/target:exe',"/out:$out\IconArt.exe",'/r:System.Drawing.dll','IconArt.cs')
& "$out\IconArt.exe"
if ($LASTEXITCODE) {throw "Icon generation failed"}
$assets=@('/resource:GocPhoNho.png,logo','/win32icon:GocPhoNho.ico','/resource:publisher.xml,key','/resource:d10.json,d10','/resource:..\assets\ui\menu_neighborhood.png,town','/resource:Main.xaml,ui')
if (!$UpgradeFolder) {
    Invoke-Compiler (@('/target:winexe',"/out:$out\GocPhoNho-Setup.exe",'/win32manifest:app.manifest','Core.cs','Main.cs')+$assets)
}
if ($Test -or $UpgradeFolder) {
    Invoke-Compiler (@('/target:exe',"/out:$out\Tests.exe",'/main:Tests','Core.cs','Main.cs','Tests.cs')+$assets)
    $fixture="$PSScriptRoot\..\build\playtest\PhoNhaMinh-D10-Windows.zip"
    if ($UpgradeFolder) {
        $update=(Get-Item "$UpgradeFolder\PhoNhaMinh-*-Windows.zip").FullName
        if ($Online) {$update="live"}
        & "$out\Tests.exe" $fixture "$UpgradeFolder\channel.json" $update
    }
    elseif ($Online) { & "$out\Tests.exe" $fixture download }
    else { & "$out\Tests.exe" $fixture }
    if ($LASTEXITCODE) {throw "Test failed"}
}
Write-Output $out
