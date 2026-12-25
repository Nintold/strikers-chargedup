# Applies hook data (Strikers-Patch JSON format) to a copy of main.dol. Never touches the original.
param(
  [string]$Root = (Split-Path -Parent $PSScriptRoot),
  [string[]]$Json = @(),
  [string]$OutDir = 'patched'
)
$ErrorActionPreference = 'Stop'
$pre = "$Root\third_party\Strikers-Patch"
if (-not $Json.Count) { $Json = "$pre\cc_R4QP01_rev2.json", "$pre\gc_R4QP01_rev2.json" }
$src = "$Root\original\DATA"; $dst = "$Root\$OutDir\DATA"
New-Item -ItemType Directory -Force "$dst\sys", "$dst\files\Art\fe", "$Root\build" | Out-Null
$BASE = 2147489824L      # 0x80001820
$LIMIT = 2147495936L     # 0x80003000
[byte[]]$d = [IO.File]::ReadAllBytes("$src\sys\main.dol")
function Get-U32([byte[]]$b, [long]$o) { [long]$b[$o] * 16777216 + [long]$b[$o + 1] * 65536 + [long]$b[$o + 2] * 256 + $b[$o + 3] }
function Set-U32([byte[]]$b, [long]$o, [long]$v) { for ($k = 0; $k -lt 4; $k++) { $b[$o + $k] = [byte](($v -shr (24 - 8 * $k)) -band 255) } }
function Get-FileOffset([long]$va) {
  for ($i = 0; $i -lt 18; $i++) {
    $a = Get-U32 $d (0x48 + 4 * $i); $s = Get-U32 $d (0x90 + 4 * $i)
    if ($s -and $va -ge $a -and $va -lt $a + $s) { return (Get-U32 $d (4 * $i)) + $va - $a }
  }
  throw ('unmapped {0:X8}' -f $va)
}
function Get-Branch([long]$to, [long]$from) { 1207959552L -bor (($to - $from) -band 67108860L) }   # b = 0x48000000
# The hooks were made for 80001820, where the handlers of cheat codes live. They run at 80702900 instead ($DELTA) and lie in the file at
# 806E7000, the end of the stack, which is not used yet when h_arena (src\menu.s) copies them
$DELTA = 0x7010E0L; $FROM = 2154721280L
$cave = New-Object byte[] ($LIMIT - $BASE); $used = New-Object bool[] $cave.Length; $end = 0
foreach ($j in $Json) {
  foreach ($op in (Get-Content $j -Raw | ConvertFrom-Json).ops) {
    if ($op.t -ne 'hook') { throw "unsupported op $($op.t)" }
    $site = [long]$op.site; $tr = [long]$op.tramp; $f = Get-FileOffset $site
    if ((Get-U32 $d $f) -ne [long]$op.orig) { throw ('retail bytes differ at {0:X8}' -f $site) }
    $n = $op.payload.Count
    for ($k = 0; $k -lt $n; $k++) {
      $w = [long]$op.payload[$k]
      if ($k -eq $n - 1) { $w = Get-Branch ($site + 4) ($tr + 4 * $k) }
      $o = $tr - $BASE + 4 * $k
      if ($o -lt 0 -or $o + 4 -gt $cave.Length -or $used[$o]) { throw 'trampoline overlap or out of range' }
      $used[$o] = $true; Set-U32 $cave $o $w; $end = [Math]::Max($end, $o + 4)
    }
    Set-U32 $d $f (Get-Branch ($tr + $DELTA) $site)
  }
}
# Real hardware locks a port's SI input buffer from the read of INBUFH until INBUFL is read (Dolphin does not).
# The base patch gives up after INBUFH on an error, so the first error stays forever: always read INBUFL as well.
# "rlwinm. x,x,0,16,0 / ble" = error bit set, or both stick bytes 0 (no data). The 00800000 bit the base patch wanted
# is never set by a WaveBird (seen on a real Wii: INBUFH 00008A85, type EBB07200). address, old word, new word
$gcFix = @(
  @(0x80001C34L, 0x2C030000L, 0x81296408L), @(0x80001C38L, 0x41800328L, 0x54630401L), @(0x80001C3CL, 0x74630080L, 0x40810324L), @(0x80001C40L, 0x41820324L, 0x60000000L),
  @(0x80002474L, 0x2C040000L, 0x80A86408L), @(0x80002478L, 0x41A0FFE0L, 0x54800401L), @(0x8000247CL, 0x74830080L, 0x4081FFDCL), @(0x80002480L, 0x4D820020L, 0x7D264B78L), @(0x800024D8L, 0x4BFFFDDDL, 0x48003329L), @(0x800024A0L, 0x80A90000L, 0x60000000L),
  @(0x800025D4L, 0x2C030000L, 0x814A6408L), @(0x800025D8L, 0x41A0FFE8L, 0x54630401L), @(0x800025DCL, 0x74630080L, 0x4081FFE4L), @(0x800025E0L, 0x4D820020L, 0x60000000L),
  @(0x80002724L, 0x2C030000L, 0x814A6408L), @(0x80002728L, 0x41A0FFE8L, 0x54630401L), @(0x8000272CL, 0x74630080L, 0x4081FFE4L), @(0x80002730L, 0x4D820020L, 0x60000000L),
  @(0x80002B0CL, 0x2F8A0000L, 0x809E0004L), @(0x80002B14L, 0x754A0080L, 0x554A0401L), @(0x80002B18L, 0x41BCFF98L, 0x4081FF98L), @(0x80002B1CL, 0x41A2FF94L, 0x60000000L))
foreach ($x in $gcFix) {
  $o = ($x[0] -band 4294967295L) - $BASE
  if ((Get-U32 $cave $o) -ne ($x[1] -band 4294967295L)) { throw ('gc fix: unexpected word at {0:X8}' -f $x[0]) }
  Set-U32 $cave $o ($x[2] -band 4294967295L)
}
$moved = 0; for ($o = 0; $o -lt $end; $o += 4) {          # branches into the game from the new place
  $v = Get-U32 $cave $o; if (($v -shr 26) -ne 18) { continue }; if ($v -band 2) { throw "absolute branch" }
  $x = $v -band 0x3FFFFFCL; if ($x -ge 0x2000000L) { $x -= 0x4000000L }; $t = $BASE + $o + $x; if ($t -ge $BASE -and $t -lt $LIMIT) { continue }
  Set-U32 $cave $o (($v -band 4227858435L) -bor (($x - $DELTA) -band 0x3FFFFFCL)); $moved++ }
# stick centring (src\pad.s) in the zero padding of the first section, called from the WPADRead hook
$bu = "$Root\binutils\powerpc-eabi-"; $po = "$Root\build\pad"
& ($bu + 'as.exe') -mregnames "$Root\src\pad.s" -o "$po.o"; if ($LASTEXITCODE) { throw 'as pad.s' }
& ($bu + 'ld.exe') -Ttext '0x80005800' -e '0x80005800' --defsym 'FILL_RECORD=0x80703394' --defsym 'GCF=0x806F8DC8' "$po.o" -o "$po.elf"; if ($LASTEXITCODE) { throw 'ld pad.s' }
& ($bu + 'objcopy.exe') -O binary "$po.elf" "$po-code.bin"; if ($LASTEXITCODE) { throw 'objcopy pad.s' }
[byte[]]$pc = [IO.File]::ReadAllBytes("$po-code.bin"); $pf = Get-FileOffset 2147506176L   # 0x80005800
for ($k = 0; $k -lt $pc.Length; $k++) { if ($d[$pf + $k] -ne 0) { throw 'padding not empty' }; $d[$pf + $k] = $pc[$k] }
$slot = 0..6 | Where-Object { (Get-U32 $d (0x90 + 4 * $_)) -eq 0 } | Select-Object -First 1
$size = [int](($end + 31) -band (-bnot 31)); $off = ($d.Length + 31) -band (-bnot 31)
Set-U32 $d (4 * $slot) $off; Set-U32 $d (0x48 + 4 * $slot) $FROM; Set-U32 $d (0x90 + 4 * $slot) $size
$out = New-Object byte[] ($off + $size)
[Array]::Copy($d, $out, $d.Length); [Array]::Copy($cave, 0, $out, $off, $size)
[IO.File]::WriteAllBytes("$dst\sys\main.dol", $out)
"slot $slot, $moved branches moved, section size $size, dol $($out.Length) bytes -> $dst\sys\main.dol"
