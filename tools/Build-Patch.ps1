# Makes the package for publishing from work\patched: a Riivolution patch with only our own things, then checks it against the game.
# -Out folder. The program of the original game is only read here to see where ours differs; no byte of it goes into the package
param([string]$Out=(Join-Path (Split-Path -Parent $PSScriptRoot) 'out'),[string]$Version='1.0.1')
$ErrorActionPreference='Stop'; $w=(Split-Path -Parent $PSScriptRoot); $L1=[Text.Encoding]::GetEncoding(28591)
[byte[]]$o=[IO.File]::ReadAllBytes("$w\original\DATA\sys\main.dol"); [byte[]]$p=[IO.File]::ReadAllBytes("$w\patched\DATA\sys\main.dol")
function U($b,[long]$i){ [long]$b[$i]*16777216+[long]$b[$i+1]*65536+[long]$b[$i+2]*256+$b[$i+3] }
$sec=0..17 | % { [pscustomobject]@{ F=(U $p (4*$_)); A=(U $p (0x48+4*$_)); S=(U $p (0x90+4*$_)); New=((U $o (0x90+4*$_)) -eq 0) } } | ? { $_.S }
# names of the servers: Wiimmfi in place of the ones that were switched off, https as http
[byte[]]$q=$p.Clone(); $names=0; foreach($m in [regex]::Matches($L1.GetString($o),'[ -~]*nintendowifi\.net[ -~]*')){ $n=$m.Value.Replace('nintendowifi.net','wiimmfi.de').Replace('https://naswii.','http://nas.').Replace('https://','http://'); $b=New-Object byte[] $m.Length; $L1.GetBytes($n).CopyTo($b,0); $b.CopyTo($q,$m.Index); $names++ }
$mod="$Out\chargedup"; New-Item -ItemType Directory -Force $mod,"$Out\riivolution" | Out-Null
$x=New-Object Text.StringBuilder; $n=0; $k=0; $bytes=0
foreach($s in $sec){ $va='0x{0:X8}'
  if($s.New){ $f="code$n.bin"; $n++; $b=New-Object byte[] $s.S; [Array]::Copy($p,$s.F,$b,0,$s.S); [IO.File]::WriteAllBytes("$mod\$f",$b); [void]$x.Append("    <memory offset=`"$($va -f $s.A)`" valuefile=`"$f`" />`r`n"); continue }
  $i=0; while($i -lt $s.S){ $c=$s.F+$i; if($o[$c] -eq $q[$c] -and $o[$c+1] -eq $q[$c+1] -and $o[$c+2] -eq $q[$c+2] -and $o[$c+3] -eq $q[$c+3]){ $i+=4; continue }
    $j=$i; while($j -lt $s.S -and ($o[$s.F+$j] -ne $q[$s.F+$j] -or $o[$s.F+$j+1] -ne $q[$s.F+$j+1] -or $o[$s.F+$j+2] -ne $q[$s.F+$j+2] -or $o[$s.F+$j+3] -ne $q[$s.F+$j+3])){ $j+=4 }
    [void]$x.Append("    <memory offset=`"$($va -f ($s.A+$i))`" value=`"$([BitConverter]::ToString($q,$s.F+$i,$j-$i).Replace('-',''))`" />`r`n"); $k++; $bytes+=$j-$i; $i=$j } }
Copy-Item "$w\patched\DATA\files\Art\ctrlmod.rlt" "$mod\pictures.rlt"; Copy-Item "$w\patched\DATA\files\Art\fe\ctrlmod.res" "$mod\board.res"
$rev=2      # version of the disc this mod is made for (byte 7 of its header); another one stops in Build-Patched.ps1
$xml=@"
<!-- Strikers Chargedup $Version for the European version (R4QP01, disc version $rev). Needs your own copy of the game.
     Controller support is based on Strikers-Patch by quatric (MIT licence) with Classic Controller codes by Vague Rant. -->
<wiidisc version="1" root="/chargedup">
  <id game="R4QP" developer="01" disc="0" version="$rev" />
  <options>
    <section name="Strikers Chargedup">
      <option id="chargedup" name="Strikers Chargedup $Version" default="1">
        <choice name="On"><patch id="chargedup" /></choice>
      </option>
    </section>
  </options>
  <patch id="chargedup">
    <file disc="/Art/ctrlmod.rlt" external="pictures.rlt" create="true" />
    <file disc="/Art/fe/ctrlmod.res" external="board.res" create="true" />
$($x.ToString().TrimEnd())
  </patch>
</wiidisc>
"@
[IO.File]::WriteAllText("$Out\riivolution\Strikers-Chargedup_R4QP01.xml",$xml.Replace("`r`n","`n").Replace("`n","`r`n"),(New-Object Text.UTF8Encoding $false)); [void][xml]$xml
"$names names, $n code files, $k changes with $bytes bytes, disc version $rev"
