# Adds the mod menu (src\menu.s) to work\patched. Run after Build-Qte.ps1. Generates letters, strings and value tables.
param([string]$Root = (Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference = 'Stop'
function Get-U32([byte[]]$b, [long]$o) { [long]$b[$o] * 16777216 + [long]$b[$o + 1] * 65536 + [long]$b[$o + 2] * 256 + $b[$o + 3] }
function Set-U32([byte[]]$b, [long]$o, [long]$v) { for ($k = 0; $k -lt 4; $k++) { $b[$o + $k] = [byte](($v -shr (24 - 8 * $k)) -band 255) } }
$ORG = 0x806F8D40L -band 4294967295L; $obj = "$Root\build"; $bin = "$Root\binutils"
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System; using System.Drawing; using System.Text;
public static class MenuFont {
  // red = brightness, green = opacity -> 0 background .. 5 black outline .. 15 white
  static int N(Color c) { int l = (c.R * 10 + 127) / 255; return l > 0 ? 5 + l : (c.G * 5 + 127) / 255; }
  // 4 bits per pixel, two pixels a byte
  public static string Pack(Bitmap b) { var s = new StringBuilder(); for (int y = 0; y < b.Height; y++) { s.Append("        .byte   "); for (int x = 0; x < b.Width; x += 2) { int v = N(b.GetPixel(x, y)) << 4 | N(b.GetPixel(x + 1, y)); if (x > 0) s.Append(','); s.Append(v); } s.Append('\n'); } return s.ToString(); }
}
"@
Add-Type -ReferencedAssemblies System.Drawing -Path "$Root\src\ModFont.cs", "$Root\src\PadPics.cs"      # letters and pictures, all drawn by us
function New-Canvas([int]$w, [int]$h) { $b = New-Object Drawing.Bitmap $w, $h; $g = [Drawing.Graphics]::FromImage($b); $g.Clear([Drawing.Color]::Black); $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'; $g.SmoothingMode = 'AntiAlias'; , @($b, $g) }
$sb = New-Object Text.StringBuilder; function Out-S([string]$s) { [void]$sb.Append($s + "`n") }
$glyph = New-Object Collections.ArrayList; $data = New-Object Text.StringBuilder; $index = New-Object Collections.Hashtable ([StringComparer]::Ordinal)
function Add-Glyph([string]$key, $bmp) { $n = $glyph.Count; [void]$glyph.Add(@(($bmp.Width / 2), $bmp.Height)); [void]$data.Append("g${n}:`n" + [MenuFont]::Pack($bmp)); $index[$key] = $n; $n }
$fRow = 20          # height of a row of letters
function Get-GlyphIndex([char]$c) {
  $k = [string]$c; if ($index.ContainsKey($k)) { return $index[$k] }
  if ($k -eq ' ') { [void]$glyph.Add(@(3, 0)); $index[$k] = $glyph.Count - 1; return $index[$k] }
  if ($k -eq '<' -or $k -eq '>') {
    $q = New-Canvas 14 $fRow; $p = if ($k -eq '<') { @(12, 2, 12, 18, 2, 10) } else { @(2, 2, 2, 18, 12, 10) }
    $q[1].FillPolygon([Drawing.Brushes]::White, [Drawing.PointF[]]@((New-Object Drawing.PointF $p[0], $p[1]), (New-Object Drawing.PointF $p[2], $p[3]), (New-Object Drawing.PointF $p[4], $p[5]))); return (Add-Glyph $k $q[0])
  }
  if ($k -eq '+') {   # the D-pad
    $q = New-Canvas 18 $fRow; $q[1].FillRectangle([Drawing.Brushes]::Lime, 5, 1, 8, 18); $q[1].FillRectangle([Drawing.Brushes]::Lime, 0, 6, 18, 8); $q[1].FillRectangle([Drawing.Brushes]::Yellow, 7, 3, 4, 14); $q[1].FillRectangle([Drawing.Brushes]::Yellow, 2, 8, 14, 4); $q[1].FillRectangle([Drawing.Brushes]::Lime, 8, 9, 2, 2); return (Add-Glyph $k $q[0])
  }
  if ($c -eq [char]0x232B) {   # delete a letter: arrow to the left with a cross in it
    $q = New-Canvas 30 $fRow; $a = [Drawing.PointF[]]@((New-Object Drawing.PointF 3, 10), (New-Object Drawing.PointF 10, 3.5), (New-Object Drawing.PointF 26, 3.5), (New-Object Drawing.PointF 26, 16.5), (New-Object Drawing.PointF 10, 16.5))
    foreach ($s in @([Drawing.Color]::Lime, 5.4), @([Drawing.Color]::Yellow, 2.2)) { $pn = New-Object Drawing.Pen $s[0], ([single]$s[1]); $pn.LineJoin = 'Round'; $pn.StartCap = 'Round'; $pn.EndCap = 'Round'; $q[1].DrawPolygon($pn, $a); $q[1].DrawLine($pn, 14, 7, 20, 13); $q[1].DrawLine($pn, 20, 7, 14, 13) }; return (Add-Glyph $k $q[0])
  }
  Add-Glyph $k ([ModFont]::Small($c, $fRow, 0.98, 5.5, 2.05))
}
$strings = New-Object Text.StringBuilder; $strId = @{}; $strW = @{}
function Get-Str([string]$s, [int]$max = 516) {   # label of a string in our letters
  if ($strId.ContainsKey($s)) { if ($strW[$s] -gt $max) { throw "too wide ($($strW[$s]) > $max): $s" }; return $strId[$s] }
  $n = 't' + $strId.Count; $ids = @(); $w = 0; foreach ($c in $s.ToCharArray()) { $i = Get-GlyphIndex $c; $ids += $i; $w += 2 * $glyph[$i][0] }
  $strW[$s] = $w; if ($w -gt $max) { throw "too wide ($w > $max): $s" }
  [void]$strings.Append("        .balign 2`n${n}: .short $w`n        .byte   " + (($ids + 255) -join ',') + "`n"); $strId[$s] = $n; $n
}
function Set-Alias2([string]$name, [string]$label) { Out-S "        .set    $name, $label" }
function Out-List([string]$name, [string[]]$labels) { Out-S "$name`: .long   $($labels -join ', ')" }
# ---- texts: src\texts.txt, a block of labels per language (all alike), chosen by langoff in menu.s -----------------
$tx = @{}; foreach ($line in [IO.File]::ReadAllLines("$Root\src\texts.txt", [Text.Encoding]::UTF8)) { if (-not $line -or $line[0] -eq '#') { continue }; $c = @($line.Split('|') | ForEach-Object { $_.Trim() }); if ($c.Count -ne 6) { throw "texts.txt: $line" }; if (-not $tx[$c[0]]) { $tx[$c[0]] = New-Object Collections.ArrayList }; [void]$tx[$c[0]].Add($c) }
$bad = @(); function Get-Text([string]$key, [int]$lang, [int]$max) { foreach ($c in $tx[$key]) { try { Get-Str ($c[$lang + 1]) $max } catch { $script:bad += "$_"; '0' } } }
$at = New-Object Collections.ArrayList
foreach ($g in 0..4) {
  if ($g -eq 0) { Out-S 'texts:' }
  $n0 = @(Get-Text 'row' $g 210); $lv = @(Get-Text 'level' $g 136); $fo = @(Get-Text 'foul' $g 136); $sh = @(Get-Text 'shot' $g 136); $oo = @(Get-Text 'onoff' $g 136) + '0', '0', '0'
  $balls = @('2', '3', '4', '5', '6' | ForEach-Object { Get-Str $_ }); $pct = @('50%', '75%', '100%', '150%', '200%' | ForEach-Object { Get-Str $_ })
  $all = $n0 + $balls + $lv + $lv + $fo + $sh + $pct + $pct + $pct + @('0', '0', '0', '0', '0') + $oo + $oo + $oo + @(Get-Text 'preset' $g 90) + @(Get-Text 'act' $g 146) + @(Get-Text 'key' $g 89) + @(Get-Text 'face' $g 94) + @(Get-Text 'title' $g 516)
  if ($all.Count -ne 101) { throw "texts: $($all.Count) labels" }
  Out-S ('        .long   ' + ($all -join ', ')) }
if ($bad) { throw ($bad -join "`n") }
Set-Alias2 'title_names' 'texts+400'; Set-Alias2 'TEXTS' '404'; Set-Alias2 'row_names' 'texts'; Set-Alias2 'row_values' 'texts+48'; Set-Alias2 'preset_names' 'texts+288'; Set-Alias2 'act_names' 'texts+308'; Set-Alias2 'rem_keys' 'texts+352'; Set-Alias2 'pointer_key' 'texts+384'; Set-Alias2 'face_names' 'texts+388'
# UTF-16 texts for the game's own text fields (src\net.s)
$wide = New-Object Text.StringBuilder; $wideN = 0; function Get-Wide([string]$s) { [void]$wide.Append("w$($wideN): .short " + ((@($s.ToCharArray() | ForEach-Object { [int]$_ }) + 0) -join ', ') + "`n"); $script:wideN++; "w$($script:wideN - 1)" }
Out-List 'net_names' (0..4 | ForEach-Object { Get-Wide ($tx['net'][0][$_ + 1] + ' '); Get-Wide $tx['net'][1][$_ + 1] })
Out-List 'net_all' (Get-Wide 'WII'); Out-S ($wide.ToString() + '        .balign 4')
Out-List 'digits' (1..4 | ForEach-Object { Get-Str "$_" })
# buttons for these actions; l, z = the two that have other names on a Classic Controller (ZL, L)
$sets = @(@('A', 'B', 'B / R', 'Y', 'Y / R', 'l', 'X', 'z'), @('A', 'B', 'R', 'Y', 'R', 'l', 'X', 'z'), @('A', 'X', 'B / l', 'R', 'R / l', 'B', 'Y', 'z'), @('A', 'B', 'B / Y', 'R', 'R / Y', 'X', 'l', 'z'))
Out-S 'act_keys:'
foreach ($nm in @('ZL', 'L'), @('L', 'Z')) { foreach ($p in $sets) { Out-S ('        .long   ' + (($p | ForEach-Object { Get-Str ($_.Replace('l', '#').Replace('z', '%').Replace('#', $nm[0]).Replace('%', $nm[1])) }) -join ', ')) } }
# page for the server (src\srv.s): six strings per language, and the picture of each letter from - to Z that can be typed
$st = @(foreach ($g in 0..4) { $c = @(Get-Text 'srv' $g 516); if ($c.Count -ne 10) { throw 'texts: srv' }; foreach ($k in @(6, 500), @(7, 500), @(8, 500), @(9, 500), @(1, 250), @(2, 140), @(3, 140), @(4, 100), @(5, 196)) { [void](Get-Str ($tx['srv'][$k[0]][$g + 1]) $k[1]) }; $c }); if ($bad) { throw ($bad -join "`n") }
$sh2 = @(foreach ($g in 0..4) { $k = $tx['hint'][1][$g + 1]; Get-Str $k 368; Get-Str ($k + '    X: ' + $tx['hint'][0][$g + 1]) 368 }); Out-List 'srv_hint' $sh2
Out-List 'srv_tx' $st; Set-Alias2 's_tw' (Get-Str 'WIIMMFI')
$ct = @(foreach ($g in 0..4) { $c = @(Get-Text 'cup' $g 500); if ($c.Count -ne 12) { throw 'texts: cup' }; foreach ($k in 9, 10) { [void](Get-Str ($tx['cup'][$k][$g + 1]) 160) }; $c }); if ($bad) { throw ($bad -join "`n") }   # tournament (src\cup.s)
Out-List 'cup_tx' $ct; Out-S '        .set    CUPS, 12'
Out-S ('abc_gl: .byte   ' + ((32..90 | ForEach-Object { if ([string][char]$_ -cmatch '[- .0-9A-Z]') { Get-GlyphIndex ([char]$_) } else { 0 } }) -join ', '))
Set-Alias2 's_ver' (Get-Str 'V1.0.1')   # on the title; the version is also set in Build.ps1
Set-Alias2 's_left' (Get-Str '<'); Set-Alias2 's_right' (Get-Str '>')

# ---- values: pointer to the ini object (0 = fixed address), offset or address, row, five values --------------
$tw = New-Object Collections.ArrayList
function Add-Tweak([string]$obj, [string]$at, [int]$row, [double[]]$v) { $a = if ($obj -eq '0') { "0x$at" } else { $at }; [void]$tw.Add("        .long   $obj, $a, $row`n        .float  " + (($v | ForEach-Object { $_.ToString('R', [Globalization.CultureInfo]::InvariantCulture) }) -join ', ')) }
function Add-Scaled([string]$obj, [string]$at, [int]$row, [double]$base, [double[]]$f) { Add-Tweak $obj $at $row ($f | ForEach-Object { [Math]::Round($base * $_, 5) }) }
$G = '0x8056C398'; $CH = '0x8056C39C'
foreach ($a in '806DAAC8', '806DAACC') { Add-Tweak '0' $a 0 (0, 0, 1, 2, 3) }        # fewest balls: always four steps up to the most, as in the original (3 to 6)
foreach ($a in '806DAAD0', '806DAAD4') { Add-Tweak '0' $a 0 (2, 3, 4, 5, 6) }        # most balls
$zone = 1.5, 1.25, 1, 0.75, 0.5; $slow = 1.4, 1.2, 1, 0.85, 0.7
$src = [IO.File]::ReadAllBytes("$Root\original\DATA\sys\main.dol")
function Get-Orig([string]$a) { $o = [Convert]::ToInt64($a, 16) - (0x806DA540L -band 4294967295L) + 0x563960; [BitConverter]::ToSingle([byte[]]($src[$o + 3], $src[$o + 2], $src[$o + 1], $src[$o]), 0) }
# the three zones of the first bar must end where the original ends (start 0.3 + 0.68 = 0.98), otherwise they are drawn
# past the end of the arc and the best zone can not be reached: scale the upper two, start earlier, the first takes the rest
$from = 0.2, 0.25, 0.3, 0.3, 0.3; Add-Tweak '0' '806DAAF0' 1 $from
foreach ($z in @('806DAAD8', '806DAAE4', '806DAAEC'), @('806DAADC', '806DAAE0', '806DAAE8')) {
    $z2 = $zone | ForEach-Object { [Math]::Round((Get-Orig $z[1]) * $_, 5) }; $z3 = $zone | ForEach-Object { [Math]::Round((Get-Orig $z[2]) * $_, 5) }
    Add-Tweak '0' $z[1] 1 $z2; Add-Tweak '0' $z[2] 1 $z3
    Add-Tweak '0' $z[0] 1 (0..4 | ForEach-Object { [Math]::Round(0.98 - $from[$_] - $z2[$_] - $z3[$_], 5) })
}
foreach ($a in '806DAAB4', '806DAAB8', '806DAAC0', '806DAAC4') { Add-Tweak '0' $a 1 ($zone | ForEach-Object { [Math]::Round([Math]::Min(0.28, (Get-Orig $a) * $_), 5) }) }   # second bar, centre 0.15
foreach ($a in '806DAAA4', '806DAAA8', '806DAAAC', '806DAAB0') { Add-Scaled '0' $a 1 (Get-Orig $a) $slow }
foreach ($a in '806DADA8', '806DADAC', '806DADB0', '806DADB4', '806DADB8', '806DADBC') { Add-Scaled '0' $a 2 (Get-Orig $a) $slow }
foreach ($o in 1088, 1104, 1152, 1168) { Add-Tweak $G $o 3 (0.25, 0.5, 1, 1, 1) }    # item meter: foul on a player without the ball
[void]$tw.Add("        .long   0, shotitem, 4`n        .float  0, 0.5, 1, 1.5, 2")   # fully charged shot
foreach ($o in 1056, 1072, 1120, 1136) { Add-Tweak $G $o 3 (0, 0, 0, 0.5, 1) }       # hit on the player with the ball
$pc = 0.5, 0.75, 1, 1.5, 2; $sp = 0.7, 0.85, 1, 1.15, 1.3
foreach ($p in @(384, 3.0), @(400, 20.0), @(416, 3.0), @(432, 5.5)) { Add-Scaled $G $p[0] 5 $p[1] $pc }     # freeze, banana, bob-omb, chain chomp
foreach ($p in @(960, 2.5), @(992, 4.0), @(1040, 7.5)) { Add-Scaled $CH $p[0] 5 $p[1] $pc }                 # mushroom, star, shell
foreach ($p in @(960, 3.0), @(976, 6.0)) { Add-Scaled $G $p[0] 6 $p[1] $pc }                                # explosion radius
Add-Scaled $G 464 6 12.0 $sp; Add-Scaled $CH 1024 6 14.0 $sp                                                # chomp and shell speed
# abilities: Mario and Luigi, Wario's gas, Yoshi, Petey's mud, Diddy, shrunk by Bowser Jr., Waluigi's wall
foreach ($a in '806DB3D8', '806DB3CC', '806DB4AC', '806DB450', '806DB48C', '806DB2E8', '806DBC9C') { Add-Scaled '0' $a 7 (Get-Orig $a) $pc }
Out-S 'tweaks:'; foreach ($x in $tw) { Out-S $x }; Out-S '        .long   0, 0'

# ---- all server names in the program (src\srv.s): address + kind, 0 name, 1 http://x/ac, 2 http://x/, 3 http://x/games/
$sn = @(); foreach ($m in [regex]::Matches([Text.Encoding]::GetEncoding(28591).GetString($src), '[ -~]*(nintendowifi\.net|sdkdev\.gamespy\.com|servebeer\.com)[ -~]*')) {
  $sec = 0..17 | Where-Object { $o = Get-U32 $src (4 * $_); $o -and $m.Index -ge $o -and $m.Index -lt $o + (Get-U32 $src (0x90 + 4 * $_)) } | Select-Object -First 1; $va = (Get-U32 $src (0x48 + 4 * $sec)) + $m.Index - (Get-U32 $src (4 * $sec))
  $kd = if ($m.Value -notmatch '^https?://') { 0 } elseif ($m.Value -match '^https?://[^/]+/ac$') { 1 } elseif ($m.Value -match '^https?://[^/]+/$') { 2 } elseif ($m.Value -match '^https?://[^/]+/games/$') { 3 } else { throw "server name $($m.Value)" }
  if ($va % 4 -or $m.Length -gt 39 -or $m.Length -lt (15, 25, 23, 29)[$kd]) { throw "server name $($m.Value) at $('{0:X}' -f $va)" }; $sn += '0x{0:X8}' -f ($va + $kd) }
if ($sn.Count -ne 28) { throw "$($sn.Count) server names" }; Out-S "        .set    SRV_N, $($sn.Count)"; Out-S '        .balign 4'; Out-List 'srv_tab' $sn
# ---- labels of the online part on an own server (src\loc.txt): numbers in order, then for each language the texts one after the other
$lt = @([IO.File]::ReadAllLines("$Root\src\loc.txt", [Text.Encoding]::UTF8) | Where-Object { $_ -and $_[0] -ne '#' } | ForEach-Object { , @($_.Split('|') | ForEach-Object { $_.Trim() }) } | Sort-Object { $_[0] })
if ($lt | Where-Object { $_.Count -ne 6 }) { throw 'loc.txt' }; Out-S "        .set    LOC_N, $($lt.Count)"; Out-List 'loc_tab' (@($lt | ForEach-Object { '0x' + $_[0] }) + '0'); $ll = 0
Out-List 'loc_txt' (0..4 | ForEach-Object { "lt$_" }); foreach ($g in 0..4) { $s = ($lt | ForEach-Object { $_[$g + 1] + [char]0 }) -join ''; $ll = [Math]::Max($ll, 2 * $s.Length); Out-S ("lt${g}: .byte   " + (($s.ToCharArray() | ForEach-Object { [int]$_ }) -join ', ')) }
Out-S "        .balign 4`n        .set    LOC_LEN, $(($ll + 31) -band -32)"
# ---- error windows on an own server (src\errors.txt): numbers, then for each language the texts one after the other
$et = @([IO.File]::ReadAllLines("$Root\src\errors.txt", [Text.Encoding]::UTF8) | Where-Object { $_ -and $_[0] -ne '#' } | ForEach-Object { , @($_.Split('|') | ForEach-Object { $_.Trim() }) }); $el = 0
if ($et | Where-Object { $_.Count -ne 6 -or $_[1..5] -match '[^\u0020-\u00FF]' }) { throw 'errors.txt' }; Out-List 'err_tab' (@($et | ForEach-Object { $_[0] }) + '0'); Out-List 'err_txt' (0..4 | ForEach-Object { "et$_" })
foreach ($g in 0..4) { foreach ($e in $et) { $el = [Math]::Max($el, 2 * $e[$g + 1].Length + 2) }; $s = ($et | ForEach-Object { $_[$g + 1] + [char]0 }) -join ''; Out-S ("et${g}: .byte   " + (($s.ToCharArray() | ForEach-Object { [int]$_ }) -join ', ')) }
Out-S "        .balign 4`n        .set    ERR_LEN, $(($el + 31) -band -32)"
# ---- colours: Y U V -----------------------------------------------------------------------------------------
function Get-Yuv([double[]]$c) { $r, $g, $b = $c; @([int](16 + 0.257 * $r + 0.504 * $g + 0.098 * $b), [int](128 - 0.148 * $r - 0.291 * $g + 0.439 * $b), [int](128 + 0.439 * $r - 0.368 * $g - 0.071 * $b)) }
function Get-Mix([double[]]$a, [double[]]$b, [double]$m) { 0..2 | ForEach-Object { $a[$_] + ($b[$_] - $a[$_]) * $m } }
function Get-Word([double[]]$c) { $y = Get-Yuv $c; '0x{0:X2}{1:X2}{0:X2}{2:X2}' -f $y[0], $y[1], $y[2] }
function Out-Colour([string]$name, [double[]]$c) { $y = Get-Yuv $c; Out-S ("        .set    $name, 0x{0:X2}{1:X2}{0:X2}{2:X2}" -f $y[0], $y[1], $y[2]) }
$strip = 58, 61, 66; $chosen = 62, 64, 68; $white = 255, 255, 255; $orange = 255, 170, 20; $hands = @(34, 112, 150), @(156, 52, 62), @(44, 122, 60), @(168, 124, 24); $black = 0, 0, 0
# styles of "rect": strips, the chosen one, board, its title, its edge, the hall behind it
$st6 = @(@(34, 36, 40), @(92, 96, 102)), @(@(40, 42, 46), @(104, 108, 114)), @(@(58, 122, 142), @(132, 196, 210)), @(@(176, 62, 34), @(250, 190, 74)), @(@(128, 132, 138), @(48, 50, 54)), @(@(20, 34, 42), @(4, 8, 10))
$k = 0; foreach ($n in 'BACK', 'BAR', 'BODY', 'HEAD', 'EDGE', 'HALL') { Out-S "        .set    $n, $k"; $k++ }; Out-S '        .balign 4'; Out-List 'grads' ($st6 | ForEach-Object { Get-Word $_[0]; Get-Word $_[1] })
Out-Colour 'LINE' (24, 44, 52); Out-Colour 'NIGHT' (10, 16, 18); Out-Colour 'MARK' (190, 196, 198); Out-Colour 'RED' (214, 24, 24); Out-Colour 'GREEN' (60, 200, 70); Out-Colour 'ORANGE' (255, 170, 20)
Out-S '        .balign 4'; Out-List 'hand_cols' ($hands | ForEach-Object { Get-Word $_ }); Out-S 'pals:'
foreach ($p in @($strip, $white), @($strip, $orange), @($chosen, $white), @($chosen, $orange), @($hands[0], $white), @($hands[1], $white), @($hands[2], $white), @($hands[3], $white), @(@(214, 126, 54), $black, $white)) {
  $l = 0..15 | ForEach-Object { $rim = if ($p.Count -gt 2) { $p[2] } else { $black }; $y = Get-Yuv $(if ($_ -le 5) { Get-Mix $p[0] $rim ($_ / 5) } else { Get-Mix $rim $p[1] (($_ - 5) / 10) }); '0x{0:X2}{1:X2}{2:X2}00' -f $y[0], $y[1], $y[2] }; Out-S ('        .long   ' + ($l -join ',')) }
# the hand: dark outline, white edge, blue inside
$hw = 28; $hh = 42; $hb = New-Object Drawing.Bitmap $hw, $hh; $hg = [Drawing.Graphics]::FromImage($hb); $hg.SmoothingMode = 'None'; $hg.Clear([Drawing.Color]::Black)
$path = New-Object Drawing.Drawing2D.GraphicsPath; $path.FillMode = 'Winding'
$path.AddEllipse(7, 3, 7, 8); $path.AddRectangle((New-Object Drawing.Rectangle 7, 7, 7, 18)); $path.AddEllipse(5, 18, 19, 14); $path.AddRectangle((New-Object Drawing.Rectangle 7, 24, 15, 13)); $path.AddEllipse(3, 20, 9, 10)
foreach ($s in @(6, 1), @(3, 2), @(0, 3)) { $c = [Drawing.Color]::FromArgb($s[1], 0, 0); $br = New-Object Drawing.SolidBrush $c; if ($s[0]) { $pn = New-Object Drawing.Pen $c, $s[0]; $pn.LineJoin = 'Round'; $hg.DrawPath($pn, $path) }; $hg.FillPath($br, $path) }
Out-S "        .set    HAND_W, $hw`n        .set    HAND_H, $hh"
Out-S 'hand_pal:'; foreach ($h in $hands) { Out-S ('        .long   0,' + ((@(14, 26, 34), @(235, 240, 242), $h | ForEach-Object { $y = Get-Yuv $_; '0x{0:X2}{1:X2}{2:X2}00' -f $y[0], $y[1], $y[2] }) -join ',')) }
Out-S 'hand_pic:'; for ($y = 0; $y -lt $hh; $y++) { Out-S ('        .byte   ' + ((0..($hw / 2 - 1) | ForEach-Object { $hb.GetPixel(2 * $_, $y).R * 16 + $hb.GetPixel(2 * $_ + 1, $y).R }) -join ',')) }
Out-S ("        .balign 4`n        .set    PAD_W, 48`n        .set    PAD_H, 36`npad_pics: .long pad0p, pad0, pad1p, pad1, pad2p, pad2"); foreach ($k in 0..2) { Out-S ([PadPics]::Sprite($k, "pad$k", 48, 36)); Out-S '        .balign 4' }
[void]$sb.Append($strings.ToString())
Out-S '        .balign 4'; Out-S 'glyphs:'; for ($i = 0; $i -lt $glyph.Count; $i++) { Out-S "        .short  $($glyph[$i][0]), $($glyph[$i][1])`n        .long   $(if ($glyph[$i][1]) { "g$i" } else { 0 })" }
[void]$sb.Append($data.ToString()); Out-S '        .balign 32'
function Get-NameHash([string]$t) { [long]$h = 4294967295L; foreach ($c in $t.ToCharArray()) { $h = ($h * 33 + [int]$c) % 4294967296L }; '0x{0:X8}' -f $h }
foreach ($k in @('T_IC', 'global/pad_c'), @('T_IG', 'global/pad_g'), @('AWAYG', 'away_group')) { Out-S "        .set    $($k[0]), $(Get-NameHash $k[1])" }
foreach ($n in 0..3) { Out-S "        .set    T_HC$n, $(Get-NameHash "global/pad_c$n")`n        .set    T_HG$n, $(Get-NameHash "global/pad_g$n")`n        .set    CUR$n, $(Get-NameHash "cursor$($n)_holding")" }
Out-S "        .set    T_UP, $(Get-NameHash 'global/up_logo')"
[IO.File]::WriteAllText("$obj\menu_data.s", $sb.ToString())
# texts that came later: at the end of gx.s, so that nothing before moves (check sum). They may only use letters that are there already
$gn = $glyph.Count; [void]$strings.Clear(); $bad = @(); $vn = @(0..4 | ForEach-Object { Get-Text 'rumble' $_ 146 }); $vv = @(0..4 | ForEach-Object { Get-Text 'onoff' $_ 89 }); if ($bad) { throw ($bad -join "`n") }
if ($glyph.Count -ne $gn) { throw 'rumble: new letters' }
[IO.File]::WriteAllText("$obj\menu_data2.s", "rum_names: .long   $($vn -join ', ')`nrum_vals: .long   $($vv -join ', ')`n" + $strings.ToString())

# ---- board of the controller map: a file of our own with one picture for each language, read instead of the game's when it is shown ----
$resOut = "$Root\patched\DATA\files\Art\fe\ctrlmod.res"; $newer = ('src\PadPics.cs', 'src\ModFont.cs', 'src\texts.txt' | ForEach-Object { (Get-Item "$Root\$_").LastWriteTime } | Measure-Object -Maximum).Maximum
$LEN = 174784; $ro = New-Object byte[] (96 + 5 * $LEN); $ro[3] = 32; $ro[7] = 5; $ro[11] = 1; $ro[15] = 3     # start of the table, how many, ?, start of the pictures / 32
foreach ($g in 0..4) {
  $bf = "$obj\board$g.tex"; $made = Get-Item $bf -ErrorAction SilentlyContinue
  if (-not $made -or $made.LastWriteTime -lt $newer) { $bd = [PadPics]::Board($tx['title'][0][$g + 1]); $bd.Save("$obj\board$g.png"); [IO.File]::WriteAllBytes($bf, [PadPics]::EncodeAll($bd)) }
  $o = 96 + $g * $LEN; [IO.File]::ReadAllBytes($bf).CopyTo($ro, $o)
  Set-U32 $ro (32 + 12 * $g) ([Convert]::ToInt64((Get-NameHash "ctrlmod/board$g").Substring(2), 16)); Set-U32 $ro (36 + 12 * $g) ($o / 32); Set-U32 $ro (40 + 12 * $g) $LEN }
[IO.File]::WriteAllBytes($resOut, $ro)
# ---- assemble, own section, hooks ----------------------------------------------------------------------------
$HIGH = 0x80704100L -band 4294967295L; if (-not (Test-Path "$obj\packed.bin")) { [IO.File]::WriteAllBytes("$obj\packed.bin", (New-Object byte[] 16)) }
if (-not ('Pack' -as [type])) { Add-Type -TypeDefinition ([IO.File]::ReadAllText("$Root\tools\Pack.cs")) }
foreach ($pass in 1, 2) {    # the second time with the packed part of the first
& "$bin\powerpc-eabi-as.exe" -mbroadway -mregnames $(if ($env:SHOTLOG) { "--defsym"; "SHOTLOG=1" }) -I $obj -I "$Root\src" -o "$obj\menu.o" "$Root\src\menu.s"; if ($LASTEXITCODE) { throw 'as' }
& "$bin\powerpc-eabi-ld.exe" -e 0 --defsym VI_BACK=0x803C5E94 -Ttext ('0x{0:X8}' -f $ORG) --section-start ('.high=0x{0:X8}' -f $HIGH) -o "$obj\menu.elf" "$obj\menu.o"; if ($LASTEXITCODE) { throw 'ld' }
& "$bin\powerpc-eabi-objcopy.exe" -O binary -j .text "$obj\menu.elf" "$obj\menu.bin"; if ($LASTEXITCODE) { throw 'objcopy' }
& "$bin\powerpc-eabi-objcopy.exe" -O binary -j .high "$obj\menu.elf" "$obj\high.bin"; if ($LASTEXITCODE) { throw 'objcopy' }
[byte[]]$hb = [IO.File]::ReadAllBytes("$obj\high.bin"); if ($pass -eq 1) { [IO.File]::WriteAllBytes("$obj\packed.bin", [Pack]::Do($hb)); $h1 = [Convert]::ToBase64String($hb) } elseif ($h1 -ne [Convert]::ToBase64String($hb)) { throw 'second pass differs' } }
$sym = @{}; & "$bin\powerpc-eabi-nm.exe" "$obj\menu.elf" | ForEach-Object { $p = $_ -split '\s+'; if ($p.Count -eq 3) { $sym[$p[2]] = [Convert]::ToInt64($p[0], 16) } }
[byte[]]$code = [IO.File]::ReadAllBytes("$obj\menu.bin"); $dol = "$Root\patched\DATA\sys\main.dol"; [byte[]]$d = [IO.File]::ReadAllBytes($dol)
if (0..6 | Where-Object { (Get-U32 $d (0x48 + 4 * $_)) -eq $ORG }) { throw 'menu is already in: rebuild with Build-Patched.ps1 and Build-Qte.ps1' }
$slot = 0..6 | Where-Object { (Get-U32 $d (0x90 + 4 * $_)) -eq 0 } | Select-Object -First 1
$off = ($d.Length + 31) -band (-bnot 31); $size = ($code.Length + 31) -band (-bnot 31)
$out = New-Object byte[] ($off + $size); [Array]::Copy($d, $out, $d.Length); [Array]::Copy($code, 0, $out, $off, $code.Length)
if ($ORG + $size -gt (0x80700000L -band 4294967295L)) { throw "too big: the disc loader accepts programs only below 80700000 ($size bytes)" }
Set-U32 $out (4 * $slot) $off; Set-U32 $out (0x48 + 4 * $slot) $ORG; Set-U32 $out (0x90 + 4 * $slot) $size
function Set-Word([string]$at, [string]$old, [long]$new) { $f = [Convert]::ToInt64($at, 16) - 2147513344L + 0x25E0; if ((Get-U32 $out $f) -ne [Convert]::ToInt64($old, 16)) { throw "unexpected code at $at" }; Set-U32 $out $f $new }
function Get-Rel([long]$to, [string]$from, [int]$link) { 1207959552L -bor (($to - [Convert]::ToInt64($from, 16)) -band 67108860L) -bor $link }
$rd = [Convert]::ToInt64('803CC3A4', 16); $cu = [Convert]::ToInt64('80373EB8', 16)
Set-Word '80374258' ('{0:X8}' -f (Get-Rel $rd '80374258' 1)) (Get-Rel $sym['h_read'] '80374258' 1)
Set-Word '80373E90' ('{0:X8}' -f (Get-Rel $cu '80373E90' 1)) (Get-Rel $sym['h_chan'] '80373E90' 1)
if ($sym['face'] -ne [Convert]::ToInt64('806F8DE0', 16)) { throw 'face moved: address is also used by qte.s' }
if ($sym['gcf'] -ne [Convert]::ToInt64('806F8DC8', 16)) { throw 'gcf moved: address is also used by pad.s (Build-Patched.ps1)' }
Set-Word '802349A8' '4E800421' (Get-Rel $sym['h_ctl'] '802349A8' 1)     # options: native page arrows (src\native.s)
Set-Word '80234A30' '38000004' (Get-Rel $sym['h_turn'] '80234A30' 1)
Set-Word '80234634' '48000529' (Get-Rel $sym['h_toggle'] '80234634' 1)
Set-Word '8021BB14' '480E90C9' (Get-Rel $sym['h_sides'] '8021BB14' 1)   # choose sides: pictures of the controllers
Set-Word '801F9898' '3884A160' (Get-Rel $sym['h_cfile'] '801F9898' 1)     # its file
Set-Word '8011C640' '481AA6A1' (Get-Rel $sym['h_tex'] '8011C640' 1)     # our pictures after global.rlt
Set-Word '801F9E60' '806DECA8' (Get-Rel $sym['h_map'] '801F9E60' 0)     # controller map: our board
Set-Word '801B6EAC' '4BE7FAE9' (Get-Rel $sym['h_shot'] '801B6EAC' 1)
if ($env:SHOTLOG) { Set-Word '801B6BC8' '9421FFA0' (Get-Rel $sym['h_log'] '801B6BC8' 0) }
Set-Word '800B919C' '901E00A4' (Get-Rel $sym['h_cpu'] '800B919C' 0)
Set-Word '8008EEE0' '38C00002' 0x38C00000L               # the defence raised 0 and 1 to 2 balls
Set-Word '8008EEEC' '2C000002' 0x2C000000L
Set-Word '801F600C' '7C84002E' (Get-Rel $sym['h_num'] '801F600C' 1)   # number while the marker runs
Set-Word '801F62D8' '7C84002E' (Get-Rel $sym['h_num'] '801F62D8' 1)   # number after the press
Set-Word '8008EF48' '38600000' (Get-Rel $sym['h_zcpu'] '8008EF48' 0)
Set-Word '80049298' '806DE480' (Get-Rel $sym['h_film'] '80049298' 0)   # no film with 0 balls
Set-Word '8008F520' '93FE0334' (Get-Rel $sym['h_zero'] '8008F520' 0)
Set-Word '803C5E90' '9421FFF0' (Get-Rel $sym['h_vi'] '803C5E90' 0)
Set-Word '80382344' '9421FFC0' (Get-Rel $sym['h_sort'] '80382344' 0)   # real points back after the order of the captains (src\gx.s)
Set-Word '803A3410' '2C040000' (Get-Rel $sym['h_copy'] '803A3410' 0)   # the same in an emulator (src\gx.s)
# ---- package 1 (src\pack1.s): address, old word, label, 1 = call
foreach ($h in @(
  @('80096FB8', '80630020', 'h_boo', 1), @('80036A38', '4BFD0C51', 'h_hit1', 1), @('8003DF70', '4BFC9719', 'h_hit2', 1), @('80007DE8', '3BBD0001', 'h_still', 1),
  @('801E8988', '40820044', 'h_item', 0), @('8005BFCC', '40820120', 'h_init', 0), @('8005C2C0', '806DDB74', 'h_play', 0), @('801E7ECC', '40820010', 'h_hud', 0),
  @('802628A8', '801F0028', 'h_boot', 1), @('801169F8', '880DDC8A', 'h_bank', 1), @('801D8CB8', '806DEC58', 'h_film0', 0), @('801D0894', 'EC21F02A', 'h_title', 1), @('801D0E4C', '48128B1D', 'h_press', 1),
  @('80114508', 'FC20F890', 'h_fe', 1), @('802B3BD4', 'EC210032', 'h_task', 1), @('800EECC0', '48000008', 'h_cam', 0), @('802FE7DC', 'C0030018', 'h_slide', 1), @('802FA72C', 'C0030008', 'h_pres', 0),
  @('801C6324', '881F0C44', 'h_pop', 1), @('801C64EC', '4813A951', 'h_box', 1), @('80239400', '48132549', 'h_quit', 1),
  @('802FAC6C', '4BFFFDFD', 'h_logo', 1))) { Set-Word $h[0] $h[1] (Get-Rel $sym[$h[2]] $h[0] $h[3]) }
Set-Word '8005BE6C' '40820010' 0x60000000L               # sudden death music ends with every match
Set-Word '8032B40C' '3C808053' (Get-Rel $sym['h_msg'] '8032B40C' 0)   # message of unknown type (src\net.s)
Set-Word '80265380' ('{0:X8}' -f (Get-Rel 2150634804L '80265380' 1)) (Get-Rel $sym['h_srv'] '80265380' 1)   # choose Mii: server line (src\srv.s)
Set-Word '8048B0CC' ('{0:X8}' -f (Get-Rel 2152326484L '8048B0CC' 1)) (Get-Rel $sym['h_auth'] '8048B0CC' 1)   # login: number of the Mii for an own server
Set-Word '8041B1EC' '7EE8BB78' (Get-Rel $sym['h_host'] '8041B1EC' 1)   # name of an own server in web requests (src\host.s)
Set-Word '8049F120' '38B69664' (Get-Rel $sym['h_host3'] '8049F120' 1)
Set-Word '804C1C98' '80BF0018' (Get-Rel $sym['h_host2'] '804C1C98' 1)
Set-Word '8048C750' ('{0:X8}' -f (Get-Rel 2152237572L '8048C750' 1)) (Get-Rel $sym['h_port'] '8048C750' 1)   # own UDP port (src\cup.s)
Set-Word '801C6ED0' ('{0:X8}' -f (Get-Rel ([Convert]::ToInt64('801C9E58', 16)) '801C6ED0' 1)) (Get-Rel $sym['h_err'] '801C6ED0' 1)   # window with an error number (src\srv.s)
Set-Word '801CE044' '38610008' (Get-Rel $sym['h_load'] '801CE044' 1)   # loading screen
Set-Word '80107BAC' '4BFF48F9' (Get-Rel $sym['h_keep'] '80107BAC' 1)   # saved game without the friends from the lobby (src\srv.s)
Set-Word '8011EAB0' '3B800000' (Get-Rel $sym['h_draft'] '8011EAB0' 1)   # who chooses the captain first (src\srv.s)
Set-Word '8023B8F4' '3C608052' (Get-Rel $sym['h_left'] '8023B8F4' 1)   # online menu: time until the ranking starts again
Set-Word '8023BB78' ('{0:X8}' -f (Get-Rel 2150634804L '8023BB78' 1)) (Get-Rel $sym['h_ltxt'] '8023BB78' 1)
# player list on an own server without "add a player" and without the code (src\srv.s)
foreach ($at in '8023DDFC', '8023E490', '8023E814', '8023EB6C', '8023ECC0', '8023ECE0', '8023F630', '8023F650', '8023FE48', '8023FE68', '80240198', '802401B8', '80240324', '80240344') { Set-Word $at ('{0:X8}' -f (Get-Rel ([Convert]::ToInt64('8025ABF4', 16)) $at 1)) (Get-Rel $sym['h_flat'] $at 1) }
Set-Word '8023F534' ('{0:X8}' -f (Get-Rel ([Convert]::ToInt64('8023EE38', 16)) '8023F534' 1)) (Get-Rel $sym['h_code'] '8023F534' 1)
# free memory starts behind the menu: lis r3 / addi r3 / b to OSSetArenaLo
$lo = $sym['FREE']
Set-Word '803B1F18' '8064310C' (Get-Rel $sym['h_arena'] '803B1F18' 0)
# the base patch drops the physical buttons of a Classic Controller after converting them; keep them, as with a GameCube pad
$cv = (Get-U32 $out 8) + 0x80001B18L - 0x80001820L       # section 2
if ((Get-U32 $out 0x50) -ne [Convert]::ToInt64('806E7000', 16) -or (Get-U32 $out $cv) -ne [Convert]::ToInt64('B07E0000', 16) -or (Get-U32 $out ($cv + 8)) -ne 0) { throw 'unexpected conversion code' }
Set-U32 $out ($cv + 4) ([Convert]::ToInt64('B01E002A', 16)); Set-U32 $out ($cv + 8) (Get-Rel ([Convert]::ToInt64('803D376C', 16)) '80702C00' 0)
[IO.File]::WriteAllBytes($dol, $out)
"high $($hb.Length) bytes packed $((Get-Item "$obj\packed.bin").Length); menu $($code.Length) bytes in section $slot, $($glyph.Count) pictures, $($tw.Count) values, free memory from $('{0:X8}' -f $lo); level at $('{0:X8}' -f $sym['level'])"
