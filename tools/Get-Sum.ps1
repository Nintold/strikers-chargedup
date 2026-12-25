# adds up the program of the patched game like the mod does it in memory (sum_tick in src\srv.s). The server has this number in src\NetSum.cs.
# Only the game's own part, 80007400 to 80382000: behind it are the libraries, where disc loaders put their patches
param([string]$Dol=(Join-Path (Split-Path -Parent $PSScriptRoot) 'patched\DATA\sys\main.dol'))
Add-Type -TypeDefinition 'public static class ModSum { public static uint Do(byte[] b, int at, int n) { uint h = 0; for (int i = at; i < at + n; i += 4) h = (h << 5 | h >> 27) + (uint)(b[i] << 24 | b[i + 1] << 16 | b[i + 2] << 8 | b[i + 3]); return h; } }'
$s=[ModSum]::Do([IO.File]::ReadAllBytes($Dol),0x25E0,0x80382000-0x80007400); $x='0x{0:X8}' -f $s
$x
