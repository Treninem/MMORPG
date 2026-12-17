param([Parameter(Mandatory=$true)][string]$Godot,[int]$Runs=1)
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '.godot'
foreach($run in 1..$Runs){
 $target=Join-Path $root ('cold-'+[guid]::NewGuid().ToString('N'))
 New-Item -ItemType Directory -Path "$target/.godot","$target/fixtures" | Out-Null
 Copy-Item "$PSScriptRoot/assets" -Destination $target -Recurse
 Copy-Item "$root/imported","$root/uid_cache.bin" -Destination "$target/.godot" -Recurse
 Copy-Item "$PSScriptRoot/*.gd","$PSScriptRoot/*.gdshader","$PSScriptRoot/Main.tscn","$PSScriptRoot/project.godot" -Destination $target
 Copy-Item "$PSScriptRoot/fixtures/*.json","$PSScriptRoot/fixtures/display.bin" -Destination "$target/fixtures"
 $name=Split-Path $target -Leaf
 (Get-Content "$target/project.godot" -Encoding UTF8) -replace '^config/name=.*$',('config/name="GripBench-'+$name+'"') | Set-Content "$target/project.godot" -Encoding utf8
 Write-Output "COLD $run $target"
 & $Godot --path $target --resolution 960x640 --rendering-method gl_compatibility --quit-after 600 -s res://SwitchBench.gd -- --rapid
 if($LASTEXITCODE){throw "Godot exit $LASTEXITCODE"}
}
