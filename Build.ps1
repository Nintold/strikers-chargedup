# Builds the package of the mod in "out" from your own copy of the game (Mario Strikers Charged Football, Europe, R4QP01, disc version 2).
#   .\Build.ps1 -Game game.wbfs -Wit C:\wit\bin\wit.exe -Binutils C:\binutils
#   .\Build.ps1 -Dol main.dol -Binutils C:\binutils
# Of the game only the program "main.dol" is read, to check the places the mod changes. It stays in "original", which is not uploaded.
# -Binutils: folder with powerpc-eabi-as.exe and the others, from https://github.com/encounter/gc-wii-binutils/releases
param([string]$Game, [string]$Wit = 'wit.exe', [string]$Dol, [Parameter(Mandatory = $true)][string]$Binutils, [string]$Version = '1.0.0')
$ErrorActionPreference = 'Stop'; $r = $PSScriptRoot; $o = "$r\original\DATA\sys"
if (-not (Test-Path "$Binutils\powerpc-eabi-as.exe")) { throw "powerpc-eabi-as.exe is not in $Binutils" }
if ((Resolve-Path $Binutils).Path -ne "$r\binutils") { New-Item -ItemType Directory -Force "$r\binutils" | Out-Null; Copy-Item "$Binutils\powerpc-eabi-*" "$r\binutils\" }
if ($Dol) { New-Item -ItemType Directory -Force $o | Out-Null; Copy-Item -LiteralPath $Dol "$o\main.dol" -Force }
elseif ($Game) {
  $x = "$r\original\game"; if (Test-Path $x) { Remove-Item $x -Recurse -Force }; New-Item -ItemType Directory -Force "$r\original", $o | Out-Null
  $env:CYGWIN = 'noglob'; Push-Location "$r\original"; try { & $Wit extract (Resolve-Path -LiteralPath $Game).ProviderPath game --psel data --files '+/sys/main.dol;-*'; if ($LASTEXITCODE) { throw "wit: $LASTEXITCODE" } } finally { Pop-Location }
  Copy-Item (Get-ChildItem $x -Recurse -Filter main.dol)[0].FullName "$o\main.dol" -Force
}
elseif (-not (Test-Path "$o\main.dol")) { throw 'give -Game or -Dol' }
if (Test-Path "$r\patched") { Remove-Item "$r\patched" -Recurse -Force }
& "$r\tools\Build-Patched.ps1"; & "$r\tools\Build-Qte.ps1"; & "$r\tools\Build-Menu.ps1"; "check sum for the server: $(& "$r\tools\Get-Sum.ps1")"
$name = "Strikers-Chargedup-Mod-$Version"; $out = "$r\out\$name"; if (Test-Path $out) { Remove-Item $out -Recurse -Force }; if (Test-Path "$out.zip") { Remove-Item "$out.zip" }
New-Item -ItemType Directory -Force $out | Out-Null; & "$r\tools\Build-Patch.ps1" -Out $out -Version $Version
Copy-Item "$r\package\*" $out; Copy-Item "$r\third_party\Strikers-Patch\LICENSE" "$out\LICENSE-Strikers-Patch.txt"
Add-Type -AssemblyName System.IO.Compression.FileSystem; [IO.Compression.ZipFile]::CreateFromDirectory($out, "$out.zip", 'Optimal', $true); "done: $out.zip"
