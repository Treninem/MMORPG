param([Parameter(Mandatory=$true)][string]$Archive)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$root = [IO.Path]::GetFullPath($PSScriptRoot)
$prefix = 'Игра/Ресурсы игры/'
$z = [IO.Compression.ZipFile]::OpenRead((Resolve-Path -LiteralPath $Archive).Path)
$count = 0
try {
 if (-not $z.GetEntry('Игра/project.godot')) { throw 'Expected the complete Godot project ZIP.' }
 foreach ($e in $z.Entries) {
  $name = $e.FullName
  if (!$name.StartsWith($prefix, [StringComparison]::Ordinal) -or !$e.Name) { continue }
  $rel = $name.Substring(5)
  if ($rel.Contains('\') -or $rel.Contains(':') -or $rel.Split('/') -contains '..') { throw 'Unsafe ZIP path.' }
  $dest = [IO.Path]::GetFullPath((Join-Path $root $rel))
  if (!$dest.StartsWith($root + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) { throw 'Unsafe ZIP path.' }
  if (Test-Path -LiteralPath $dest) { continue }
  [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($dest)) | Out-Null
  [IO.Compression.ZipFileExtensions]::ExtractToFile($e, $dest, $false)
  $count++
 }
} finally { $z.Dispose() }
if (!(Test-Path -LiteralPath (Join-Path $root 'Ресурсы игры'))) { throw 'No runtime assets found.' }
Write-Host "Restored $count missing files. Open project.godot in Godot 4.8 and press F6 only for a scene, or F5 to run the game."
