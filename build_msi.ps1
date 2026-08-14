# Use uv if it's already installed, otherwise download it
if (-not (Get-Command uv -ErrorAction SilentlyContinue)) {
    Invoke-WebRequest -UseBasicParsing -Uri https://github.com/astral-sh/uv/releases/latest/download/uv-x86_64-pc-windows-msvc.zip -OutFile uv.zip
    Expand-Archive -Path uv.zip -DestinationPath .\uv-bin -Force
    $env:path += ";$PWD\uv-bin"
}

# Create venv and install dependencies (same lock as before)
uv venv --clear
uv pip install -r requirements.lock
uv run --no-sync git-versioner --python --short --save

# Install WIX Toolkit (skip if already present)
$wixDir = Join-Path $env:LOCALAPPDATA "wix311"
$wixBin = Join-Path $wixDir "bin"
if (-not (Test-Path "$wixBin\candle.exe")) {
    Invoke-WebRequest -UseBasicParsing -Uri https://github.com/wixtoolset/wix3/releases/download/wix311rtm/wix311-binaries.zip -OutFile "$env:TEMP\wix311-binaries.zip"
    New-Item -ItemType Directory -Path $wixDir -Force | Out-Null
    Expand-Archive -Path "$env:TEMP\wix311-binaries.zip" -DestinationPath $wixBin -Force
}
$env:WIX = "$wixDir\"
$env:PYTHONIOENCODING = "UTF-8"

# Build app
$env:PIP_INDEX_URL = "https://pypi.org/simple"
git status
$version = @(uv run --no-sync git-versioner --python --short)
echo "Version: $version"
.\pyoxidizer.exe build msi_installer --release --var version "$version"

copy-item build\x86_64-pc-windows-msvc\release\msi_installer\*.msi .\
