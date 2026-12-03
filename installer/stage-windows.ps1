$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root
$stage = Join-Path $root 'stage'
if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
New-Item -ItemType Directory -Path "$stage\app","$stage\ollama" | Out-Null
$release = 'v0.40.19'
$archive = Join-Path $env:RUNNER_TEMP 'ollama-windows-amd64.zip'
$uri = "https://github.com/ollama/ollama/releases/download/$release/ollama-windows-amd64.zip"
Invoke-WebRequest -Uri $uri -OutFile $archive
$expected = '0114b9f103d783b96f14390cf7f11d0fa360040b3ee9941f370fdee503cca308'
if ((Get-FileHash $archive -Algorithm SHA256).Hash.ToLowerInvariant() -ne $expected) { throw 'Ollama SHA256 mismatch' }
Expand-Archive -Path $archive -DestinationPath "$stage\ollama"
Remove-Item $archive -Force
if (!(Test-Path "$stage\ollama\ollama.exe")) { throw 'Ollama executable not found at expected path' }
$source = Join-Path $root 'build\windows\x64\runner\Release'
if (!(Test-Path "$source\maestro_ai.exe")) { throw 'Flutter release missing' }
Copy-Item "$source\*" "$stage\app" -Recurse -Force
# App-local VC++ runtime from installed Visual Studio redistributable files.
$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$vs = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (!$vs) { throw 'Visual Studio C++ toolchain missing' }
$crt = Get-ChildItem (Join-Path $vs 'VC\Redist\MSVC') -Directory | Sort-Object Name -Descending | ForEach-Object { Get-ChildItem (Join-Path $_.FullName 'x64') -Directory -Filter 'Microsoft.VC*.CRT' -ErrorAction SilentlyContinue } | Select-Object -First 1
if (!$crt) { throw 'App-local VC runtime not found' }
Copy-Item "$($crt.FullName)\*.dll" "$stage\app" -Force
Copy-Item "$($crt.FullName)\*.dll" "$stage\ollama" -Force
# Runtime smoke test: no model download or prompts in CI.
& "$stage\ollama\ollama.exe" --version
if ($LASTEXITCODE -ne 0) { throw 'Ollama runtime smoke test failed' }
