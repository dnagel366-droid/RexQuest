#requires -Version 7.0
$ErrorActionPreference='Stop'
& node "$PSScriptRoot/verify.cjs" --import
if($LASTEXITCODE){throw 'Import failed'}
