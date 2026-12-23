# Godot 4.7 non-embedded, unencrypted PCK index at EOF. Verify the core shaders,
# not just the existence of a .pck or the boolean in export_presets.cfg.
param([Parameter(Mandatory)][string] $Path)
$ErrorActionPreference='Stop'
$pack=[IO.File]::OpenRead((Resolve-Path -LiteralPath $Path).Path)
try {
    $limit=[int][math]::Min($pack.Length,4MB)
    $tail=[byte[]]::new($limit)
    $null=$pack.Seek(-$limit,[IO.SeekOrigin]::End)
    $count=$pack.Read($tail,0,$limit)
    $text=[Text.Encoding]::ASCII.GetString($tail,0,$count)
    $matchesFound=[regex]::Matches($text,'\.godot/shader_cache/([A-Za-z0-9_]+ShaderRD)/[0-9a-f]+/[0-9a-f]+\.vulkan\.cache')
    $classes=@($matchesFound | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
    foreach ($key in 'SceneForwardClusteredShaderRD','CanvasShaderRD','TonemapShaderRD') {
        if($key -notin $classes){throw "Missing baked core shader $key. Run tools/export_windows.ps1 with an active Forward+ renderer."}
    }
    Write-Output "SHADER_BAKE_OK: $($matchesFound.Count) Vulkan files, $($classes.Count) shader classes."
} finally { $pack.Dispose() }
