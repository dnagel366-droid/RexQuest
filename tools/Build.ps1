#requires -Version 7.0
param([string]$OutDir=(Join-Path $PSScriptRoot '../../dist'))
$ErrorActionPreference='Stop'
$root=(Resolve-Path "$PSScriptRoot/..").Path
$dest=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutDir)
if(($dest+'/').Replace('\','/').StartsWith(($root+'/').Replace('\','/'),[StringComparison]::OrdinalIgnoreCase)){throw 'Choose an output outside the source tree'}
New-Item -ItemType Directory -Force $dest |Out-Null
& node "$PSScriptRoot/verify.cjs"
if($LASTEXITCODE){throw 'Verification failed'}
$m=Get-Content "$root/SOURCE-MANIFEST.json" -Raw |ConvertFrom-Json
function Write-RexArchive($base,$files,$name){
 $file=Join-Path $dest $name
 $zip=[IO.Compression.ZipFile]::Open($file,[IO.Compression.ZipArchiveMode]::Create)
 try{
 foreach($rel in $files){
 $mode=if($rel.EndsWith('.zip')){[IO.Compression.CompressionLevel]::NoCompression}else{[IO.Compression.CompressionLevel]::Optimal}
 $entry=$zip.CreateEntry($rel,$mode)
 $entry.LastWriteTime=[DateTimeOffset]::new(2026,12,21,0,0,0,[TimeSpan]::Zero)
 $src=[IO.File]::OpenRead((Join-Path $base $rel)); $writer=$entry.Open();try{$src.CopyTo($writer)}finally{$writer.Dispose();$src.Dispose()}
 }
 }finally{$zip.Dispose()}
 Get-FileHash $file
}
Write-RexArchive "$root/addon" ($m.files.path |ForEach-Object {$_.Substring(6)}) "RexQuest-$($m.version).zip"
$source=Get-Content "$root/SOURCE-FILES.txt"
Write-RexArchive $root $source "RexQuest-$($m.version)-Source.zip"


