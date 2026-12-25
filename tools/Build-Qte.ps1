# Adds the Mega Strike quick-time event (src\qte.s) and its button pictures to work\patched. Run after Build-Patched.ps1.
param([string]$Root = (Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference = 'Stop'
$enc = [Text.Encoding]::ASCII
function Get-Hash32([string]$s) { [long]$h = 4294967295L; foreach ($c in $s.ToCharArray()) { $h = ($h * 33 + [int]$c) % 4294967296L }; $h }
function Get-U32([byte[]]$b, [long]$o) { [long]$b[$o] * 16777216 + [long]$b[$o + 1] * 65536 + [long]$b[$o + 2] * 256 + $b[$o + 3] }
function Set-U32([byte[]]$b, [long]$o, [long]$v) { for ($k = 0; $k -lt 4; $k++) { $b[$o + $k] = [byte](($v -shr (24 - 8 * $k)) -band 255) } }

# --- code -----------------------------------------------------------------
$dol = "$Root\patched\DATA\sys\main.dol"; [byte[]]$d = [IO.File]::ReadAllBytes($dol)
$i = 0..6 | Where-Object { (Get-U32 $d (0x48 + 4 * $_)) -eq 2154721280L } | Select-Object -First 1
if ($null -eq $i) { throw 'run Build-Patched.ps1 first' }
$off = Get-U32 $d (4 * $i); $size = Get-U32 $d (0x90 + 4 * $i); $org = 2154834176L + $size      # runs at 80702900
if ($off + $size -ne $d.Length) { throw 'code section is not last in the file: rebuild with Build-Patched.ps1' }
$names = @{ TEX_A = 'global/qte_a'; TEX_B = 'global/qte_b'; TEX_X = 'global/qte_x'; TEX_Y = 'global/qte_y'
  CUBE_A = 'global/cube_a'; CUBE_B = 'global/cube_b'; CUBE_X = 'global/cube_x'; CUBE_Y = 'global/cube_y'; POS_U = 'global/pos_u'; POS_D = 'global/pos_d'; POS_L = 'global/pos_l'; POS_R = 'global/pos_r' }
$bin = "$Root\binutils"; $obj = "$Root\build"; New-Item -ItemType Directory -Force $obj | Out-Null
$defs = @(); foreach ($k in $names.Keys) { $defs += '--defsym'; $defs += ('{0}=0x{1:X8}' -f $k, (Get-Hash32 $names[$k])) }
& "$bin\powerpc-eabi-as.exe" -mbroadway @defs -o "$obj\qte.o" "$Root\src\qte.s"; if ($LASTEXITCODE) { throw 'assembler failed' }
& "$bin\powerpc-eabi-ld.exe" -e 0 --defsym GET_CONTROLLER=0x80335870 --defsym ADD_GRAB=0x801A6D9C --defsym DRAW_BAR=0x801A83F4 --defsym DRAW_SPRITE=0x801A7190 --defsym HAND_ON_BALL=0x801A700C --section-start=.text2=0x80005900 -Ttext ('0x{0:X8}' -f $org) -o "$obj\qte.elf" "$obj\qte.o"; if ($LASTEXITCODE) { throw 'linker failed' }
& "$bin\powerpc-eabi-objcopy.exe" -O binary -j .text "$obj\qte.elf" "$obj\qte.bin"; if ($LASTEXITCODE) { throw 'objcopy failed' }
& "$bin\powerpc-eabi-objcopy.exe" -O binary -j .text2 "$obj\qte.elf" "$obj\qte2.bin"; if ($LASTEXITCODE) { throw 'objcopy 2 failed' }
$sym = @{}; & "$bin\powerpc-eabi-nm.exe" "$obj\qte.elf" | ForEach-Object { $p = $_ -split '\s+'; $sym[$p[2]] = [Convert]::ToInt64($p[0], 16) }
[byte[]]$code = [IO.File]::ReadAllBytes("$obj\qte.bin")
$new = [int](($size + $code.Length + 31) -band (-bnot 31))
if ($new -gt 6112) { throw "code too large: $new" }
$out = New-Object byte[] ($off + $new); [Array]::Copy($d, $out, $d.Length); [Array]::Copy($code, 0, $out, $d.Length, $code.Length)
Set-U32 $out (0x90 + 4 * $i) $new
[byte[]]$code2 = [IO.File]::ReadAllBytes("$obj\qte2.bin"); $o2 = 0x1A00                # 0x80005900, zero padding up to 0x80005C54
if ($code2.Length -gt 0x354) { throw "second part too large: $($code2.Length)" }
for ($k = 0; $k -lt $code2.Length; $k++) { if ($out[$o2 + $k]) { throw 'padding not empty' }; $out[$o2 + $k] = $code2[$k] }
function Set-Call([long]$site, [long]$old, [string]$target) {
  $f = $site - 2147513344L + 0x25E0                       # text section 1: 0x80007400 at file 0x25E0
  if ((Get-U32 $out $f) -ne $old) { throw ('unexpected code at {0:X8}' -f $site) }
  Set-U32 $out $f (1207959552L -bor (($sym[$target] - $site) -band 67108860L) -bor 1)
}
function Get-Bl([long]$to, [long]$from) { 1207959552L -bor (($to - $from) -band 67108860L) -bor 1 }
Set-Call 2148027972L (Get-Bl 2150848624L 2148027972L) 'h_ctrl'      # 80084E44 bl 80335870
Set-Call 2149218768L (Get-Bl 2149216656L 2149218768L) 'h_hands'     # 801A79D0 bl 801A7190
Set-Call 2149219336L (Get-Bl 2149216656L 2149219336L) 'h_hands'     # 801A7C08 bl 801A7190: hands of the opponent online
Set-Call 2148032264L 1317012513L 'h_press'                          # 80085F08 bctrl
Set-Call 2148029000L (Get-Bl 2149216268L 2148029000L) 'h_test'      # 80085248 bl 801A700C
Set-Call 2148032292L (Get-Bl 2149215644L 2148032292L) 'h_place'     # 80085F24 bl 801A6D9C
Set-Call 2149221968L (Get-Bl 2149221364L 2149221968L) 'h_draw'      # 801A8650 bl 801A83F4
[IO.File]::WriteAllBytes($dol, $out)

# --- pictures: all drawn by us (src\ModFont.cs, src\PadPics.cs), in a file of our own that the game loads after its global.rlt --------
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -Path "$Root\src\ModFont.cs", "$Root\src\PadPics.cs"
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System.Drawing;
public static class QteTex {   // 16 bits a pixel (RGB5A3), sharper than CMPR
  public static byte[] Encode(Bitmap b) { int n = b.Width; var t = new byte[32 + n * n * 2]; t[3] = 1; t[7] = 1; t[8] = t[9] = t[10] = 5; t[11] = 3; t[14] = (byte)(n >> 8); t[15] = (byte)n; t[16] = (byte)(n >> 8); t[17] = (byte)n; int o = 32;
    for (int y = 0; y < n; y += 4) for (int x = 0; x < n; x += 4) for (int j = 0; j < 4; j++) for (int i = 0; i < 4; i++) { Color c = b.GetPixel(x + i, y + j); int v = c.A >= 224 ? 0x8000 | (c.R >> 3) << 10 | (c.G >> 3) << 5 | c.B >> 3 : (c.A >> 5) << 12 | (c.R >> 4) << 8 | (c.G >> 4) << 4 | c.B >> 4; t[o++] = (byte)(v >> 8); t[o++] = (byte)v; }
    return t; }
}
"@
$rows = @(); $ms = New-Object IO.MemoryStream; $ms.Write((New-Object byte[] 32), 0, 32)      # pictures on multiples of 32 in the file
function Add-Row([string]$name, [byte[]]$t) { $h = Get-Hash32 $name; if ($script:rows.H -contains $h) { throw 'texture name collision' }; $script:rows += [pscustomobject]@{ H = $h; O = $ms.Length; S = $t.Length }; $ms.Write($t, 0, $t.Length) }
function New-Glyph([string]$letter) {
  $b = New-Object Drawing.Bitmap 128, 128; $g = [Drawing.Graphics]::FromImage($b); $g.SmoothingMode = 'AntiAlias'
  $g.FillEllipse([Drawing.Brushes]::Black, 1, 1, 126, 126); $g.FillEllipse([Drawing.Brushes]::White, 9, 9, 110, 110); [ModFont]::Big($g, $letter, 64, 64, 80, 0, [int][char]$letter, $true); $g.Dispose()
  $b.Save("$obj\qte_$letter.png"); $t = [QteTex]::Encode($b); $b.Dispose(); , $t }
foreach ($p in 'A', 'B', 'X', 'Y') { Add-Row $names["TEX_$p"] (New-Glyph $p) }
# pictures of the real controllers for "choose sides" (used by src\native.s): icons, and in each player's hand
foreach ($cube in $false, $true) { $k = if ($cube) { 'g' } else { 'c' }; Add-Row "global/pad_$k" ([PadPics]::Encode([PadPics]::Icon($cube))); foreach ($n in 0..3) { Add-Row "global/pad_$k$n" ([PadPics]::Encode([PadPics]::Hand($n, $cube))) } }
# other pictures for the defence, 128 x 128 like the letters but in the smaller format: the buttons of a GameCube pad, and the place
# of the button among the four
function New-Pic { $b = New-Object Drawing.Bitmap 512, 512; $g = [Drawing.Graphics]::FromImage($b); $g.SmoothingMode = 'AntiAlias'; $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'; $g.ScaleTransform(4, 4); , @($b, $g) }
function Add-Pic([string]$key, $q) {
  $q[1].Dispose(); $b = New-Object Drawing.Bitmap 128, 128; $g = [Drawing.Graphics]::FromImage($b); $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'; $g.DrawImage($q[0], 0, 0, 128, 128); $g.Dispose()
  $b.Save("$obj\$key.png"); Add-Row $names[$key] ([PadPics]::Encode($b))
}
function Add-Letter($g, [string]$c, [single]$cx, [single]$cy, [single]$h) { [ModFont]::Big($g, $c, $cx, $cy, $h * 0.82, 0, [int][char]$c, $true) }
function Get-Brush([int]$r, [int]$g, [int]$b) { New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb($r, $g, $b)) }
$black = [Drawing.Brushes]::Black; $white = [Drawing.Brushes]::White
foreach ($p in @(('CUBE_A', 62, (Get-Brush 0 190 140), 'A', 84), ('CUBE_B', 50, (Get-Brush 236 40 52), 'B', 66))) {
  $q = New-Pic; $r = $p[1]; foreach ($e in @(@(0, $black), @(6, $white), @(11, $p[2]))) { $n = $r - $e[0]; $q[1].FillEllipse($e[1], [single](64 - $n), [single](64 - $n), [single](2 * $n), [single](2 * $n)) }
  Add-Letter $q[1] $p[3] 64 64 $p[4]; Add-Pic $p[0] $q }
foreach ($p in @(('CUBE_Y', 'Y', 64, 57), ('CUBE_X', 'X', 66, 64))) {      # beans: Y lies above A, X stands right of it
  $q = New-Pic; foreach ($e in @(@(58, 0, 0, 0), @(47, 255, 255, 255), @(38, 186, 190, 202))) {
    $pen = New-Object Drawing.Pen ([Drawing.Color]::FromArgb($e[1], $e[2], $e[3])), $e[0]; $pen.StartCap = 'Round'; $pen.EndCap = 'Round'
    if ($p[0] -eq 'CUBE_Y') { $q[1].DrawArc($pen, 16, 55, 96, 96, 222, 96) } else { $q[1].DrawArc($pen, -29, 16, 96, 96, -48, 96) } }
  Add-Letter $q[1] $p[1] $p[2] $p[3] 46; Add-Pic $p[0] $q }
foreach ($p in @(('POS_U', 0), ('POS_R', 1), ('POS_D', 2), ('POS_L', 3))) {
  $q = New-Pic; $q[1].FillEllipse($black, 1, 1, 126, 126); $q[1].FillEllipse($white, 7, 7, 114, 114)
  $at = @(@(64, 33), @(95, 64), @(64, 95), @(33, 64)); $pen = New-Object Drawing.Pen ([Drawing.Color]::FromArgb(120, 120, 120)), 4
  foreach ($i in 0..3) { if ($i -ne $p[1]) { $q[1].DrawEllipse($pen, $at[$i][0] - 13, $at[$i][1] - 13, 26, 26) } }
  $c = $at[$p[1]]; $q[1].FillEllipse($black, $c[0] - 21, $c[1] - 21, 42, 42); Add-Pic $p[0] $q }
# "UP" for the logo (src\pack1.s, h_logo): our own picture art\UP-v3.png, with smaller copies for a quiet picture at any size
$up = [Drawing.Image]::FromFile("$Root\art\UP-v3.png"); $um = New-Object IO.MemoryStream; $levels = 0
foreach ($n in 128, 64, 32, 16, 8) {
  $b = New-Object Drawing.Bitmap $n, $n, ([Drawing.Imaging.PixelFormat]::Format32bppPArgb); $g = [Drawing.Graphics]::FromImage($b); $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'
  $k = $n / 64; $g.DrawImage($up, [single]$k, [single]$k, [single]($n - 2 * $k), [single]($n - 2 * $k)); $g.Dispose(); $q = New-Object Drawing.Bitmap $b; if ($n -eq 128) { $q.Save("$obj\up.png") }
  [byte[]]$t = [QteTex]::Encode($q); $um.Write($t, $(if ($levels) { 32 } else { 0 }), $t.Length - $(if ($levels) { 32 } else { 0 })); $levels++ }
$up.Dispose(); [byte[]]$t = $um.ToArray(); $t[3] = $levels; Add-Row 'global/up_logo' $t
if ($rows.Count % 2 -eq 0) { throw 'even number of pictures: alignment' }
$rows = $rows | Sort-Object H; $hd = New-Object byte[] (16 + 16 * $rows.Count); [Text.Encoding]::ASCII.GetBytes('PTLG').CopyTo($hd, 0); Set-U32 $hd 4 $rows.Count; Set-U32 $hd 8 (Get-Hash32 'strikers controller mod')
for ($k = 0; $k -lt $rows.Count; $k++) { Set-U32 $hd (16 + 16 * $k) $rows[$k].H; Set-U32 $hd (20 + 16 * $k) $rows[$k].O; Set-U32 $hd (24 + 16 * $k) $rows[$k].S }
$fs = [IO.File]::Create("$Root\patched\DATA\files\Art\ctrlmod.rlt"); $fs.Write($hd, 0, $hd.Length); $ms.WriteTo($fs); $fs.Close()
"code $($code.Length) bytes at $('{0:X8}' -f $org), section now $new of 6112; $($rows.Count) pictures; state at $('{0:X8}' -f $sym['state'])"
