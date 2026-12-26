# Inspect the MSI administrative image, ZIP and the shipped data, without installing.
[CmdletBinding()]
param([string]$Godot="",[string]$Folder="")
$ErrorActionPreference="Stop"
$root=(Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../..')).Path
$engine=& (Join-Path $root 'tools/find_godot.ps1') -Godot $Godot
if(!$Folder){$Folder=Join-Path $root "dist/Hollow-6.0.0-Windows-x64"}
$Folder=(Resolve-Path -LiteralPath $Folder).Path
$stage=Join-Path $root ('build/qa60/distribution-'+[guid]::NewGuid().ToString('N'))
$null=[IO.Directory]::CreateDirectory($stage)
Write-Host "Evidence $stage"
$expected=@('Hollow.exe','Hollow.pck','Godot-Notices.txt','LICENSE.txt','使用说明.txt','HuaishengSans-OFL.txt','HuaishengSerif-OFL.txt')
$files=Get-ChildItem -LiteralPath $Folder -File -Recurse
if(Compare-Object $expected $files.Name){throw 'Unrecognized distribution contents'}
$version=(Get-Item -LiteralPath "$Folder/Hollow.exe").VersionInfo.ProductVersion
if($version -ne '6.0.0.0'){throw "Wrong EXE version $version"}
$unzip=Join-Path $stage 'zip'
$admin=Join-Path $stage 'msi'
[IO.Compression.ZipFile]::ExtractToDirectory("$Folder.zip",$unzip)
$msi=Start-Process -WindowStyle Hidden -FilePath "$env:WINDIR\System32\msiexec.exe" -ArgumentList ('/a "'+$Folder+'.msi" /qn TARGETDIR="'+$admin+'" /L*v "'+$stage+'\admin.log"') -PassThru -Wait
if($msi.ExitCode){throw "Administrative extraction failed ($($msi.ExitCode)), see admin.log"}
$zipfiles=Get-ChildItem -LiteralPath $unzip -Recurse -File
$msifiles=Get-ChildItem -LiteralPath $admin -Recurse -File | Where-Object Extension -ne '.msi'
if((Compare-Object $expected $zipfiles.Name) -or (Compare-Object $expected $msifiles.Name)){throw 'MSI or ZIP file list mismatch'}
$table=foreach($file in $files) {
    $zipfile=$zipfiles|Where-Object Name -eq $file.Name
    $msifile=$msifiles|Where-Object Name -eq $file.Name
    $hash=(Get-FileHash -LiteralPath $file.FullName).Hash
    if($hash -ne (Get-FileHash -LiteralPath $zipfile.FullName).Hash -or $hash -ne (Get-FileHash -LiteralPath $msifile.FullName).Hash){throw "SHA-256 mismatch for $($file.Name)"}
    [pscustomobject]@{name=$file.Name;bytes=$file.Length;sha256=$hash}
}
$table|Export-Csv -LiteralPath "$stage/payload.csv" -Encoding utf8
Write-Host "Seven files match across ZIP, MSI and portable folder"
$old=$env:APPDATA
try {
    $env:APPDATA=Join-Path $stage 'qa-profile'
    $null=[IO.Directory]::CreateDirectory($env:APPDATA)
    $pkg=($zipfiles|Where-Object Name -eq 'Hollow.pck').FullName
    $app=($msifiles|Where-Object Name -eq 'Hollow.exe').FullName
    # The project's exported recovery test writes beside the extracted folder.
    $evidence=Join-Path (Split-Path (Split-Path $app -Parent) -Parent) 'windows-qa'
    $null=[IO.Directory]::CreateDirectory($evidence)
    $scan='--headless --main-pack "'+$pkg+'" --script "'+$root+'/tools/v51/packed_contract.gd"'
    $run='--windowed --resolution 1280x720 --audio-driver Dummy --log-file "'+$stage+'/persistence.log" -- --qa-persistence --expect-export --expect-version=6.0.0'
    foreach($spec in @(@($engine,$scan,"pack"),@($app,$run,"persistence"))){
        $name=$spec[2]
        $proc=Start-Process -FilePath $spec[0] -WorkingDirectory $stage -WindowStyle Hidden -PassThru -ArgumentList $spec[1] -RedirectStandardOutput "$stage/$name.out" -RedirectStandardError "$stage/$name.err"
        if(!$proc.WaitForExit(180000)){throw "$name timed out"}
        $proc.WaitForExit()
        $logs=Get-ChildItem -LiteralPath $stage -File|Where-Object BaseName -eq $name
        if($proc.ExitCode -or (Select-String -LiteralPath $logs.FullName -Pattern 'SCRIPT ERROR:|ERROR:|WARNING:|Parse Error:' -Quiet)){throw "Check $name logs in $stage"}
        $hits=Select-String -LiteralPath $logs.FullName -Pattern 'V51_CLEAN_PACK|PERSISTENCE_OK|EXPORTED_PACKAGE_OK'
        if($name -eq 'pack' -and !($hits.Line -match 'V51_CLEAN_PACK \d+ checks \| 0 errors')){throw 'No pack verdict'}
        if($name -eq 'persistence'){
            $picture=Get-Item -LiteralPath "$evidence/recovered-investigation.png"
            if($picture.Length -lt 1000 -or !($hits.Line -match 'EXPORTED_PACKAGE_OK: 6\.0\.0') -or !($hits.Line -match 'PERSISTENCE_OK: \d+ filesystem')){throw 'Missing recovery evidence'}
        }
        $hits|ForEach-Object Line|Select-Object -Unique
        Write-Host "$name passed, exit $($proc.ExitCode)"
    }
} finally {
    $env:APPDATA=$old
}
Get-FileHash -LiteralPath "$Folder.zip","$Folder.msi" | Format-List Path,Hash
