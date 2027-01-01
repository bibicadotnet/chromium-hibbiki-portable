@echo off
setlocal
echo Chromium Hibbiki Portable Updater v1.1
echo =======================================
echo.
(
echo # Chromium Updater
echo $ErrorActionPreference = "Stop"
echo $chromePath = Join-Path "%~dp0" "chrome.exe"
echo $apiUrl = "https://api.github.com/repos/bibicadotnet/chromium-hibbiki-portable/releases"
echo $tempDir = Join-Path $env:TEMP "ChromiumUpdate"
echo.
echo try {
echo   $currentVersion = if ^(Test-Path $chromePath^) { ^(Get-Item $chromePath^).VersionInfo.ProductVersion } else { "Not installed" }
echo   $allReleases = Invoke-RestMethod -Uri $apiUrl
echo   $channelReleases = $allReleases ^| Where-Object { $_.tag_name -like "chromium-portable-x64_*" }
echo   $latestRelease = $channelReleases ^| Sort-Object { if ^($_.tag_name -match "_([0-9.]+)_"^) { [version]$matches[1] } else { [version]"0.0.0.0" } }, { $_.published_at } -Descending ^| Select-Object -First 1
echo   $latestVersion = ^($latestRelease.tag_name -split "_"^)^[1^]
echo   $chromePlusVersion = ^($latestRelease.tag_name -split "_"^)^[2^]
echo   $downloadUrl = ^($latestRelease.assets ^| Where-Object { $_.name -like "*.zip" } ^| Select-Object -First 1^).browser_download_url
echo.
echo   Write-Host "Current version: $currentVersion" -ForegroundColor Yellow
echo   Write-Host "Latest version: $latestVersion " -ForegroundColor Yellow -NoNewline
echo   Write-Host " (Chrome++ Next Mini: $chromePlusVersion)" -ForegroundColor Gray
echo   Write-Host
echo.
echo   $confirm = Read-Host "Do you want to update? (y/N)"
echo   if ^($confirm -ne 'y' -and $confirm -ne 'Y'^) { exit }
echo.
echo   if ^(Test-Path $chromePath^) {
echo     Write-Host "Stopping processes..."
echo     Get-Process -Name chrome -ErrorAction SilentlyContinue ^| Where-Object { $_.Path -like "%~dp0*" } ^| Stop-Process -Force
echo     Start-Sleep 2
echo   }
echo.
echo   if ^(Test-Path $tempDir^) { Remove-Item $tempDir -Recurse -Force }
echo   New-Item -ItemType Directory -Path $tempDir -Force ^| Out-Null
echo   $zipFile = Join-Path $tempDir "update.zip"
echo.
echo   Write-Host "Downloading from: $downloadUrl"
echo   ^(New-Object System.Net.WebClient^).DownloadFile^($downloadUrl, $zipFile^)
echo.
echo   Write-Host "Extracting..."
echo   Expand-Archive -Path $zipFile -DestinationPath $tempDir -Force
echo.
echo   $chromeExe = Get-ChildItem $tempDir -Recurse -File -Filter "chrome.exe" ^| Select-Object -First 1
echo   if ^(-not $chromeExe^) { throw "chrome.exe not found in the downloaded package" }
echo   $extractedDir = $chromeExe.Directory
echo   $currentDir = "%~dp0"
echo.
echo   Write-Host "Updating files..."
echo   foreach ^($f in @^("chrome.exe","chrome_proxy.exe","version.dll"^)^) { $fp = Join-Path $currentDir $f; if ^(Test-Path $fp^) { Remove-Item $fp -Force } }
echo   if ^($currentVersion -match "^\d+(\.\d+){3}$" -and ^(Test-Path ^(Join-Path $currentDir $currentVersion^)^)^) { Remove-Item ^(Join-Path $currentDir $currentVersion^) -Recurse -Force }
echo.
echo   Get-ChildItem $extractedDir.FullName -Recurse ^| ForEach-Object {
echo     $relativePath = $_.FullName.Substring^($extractedDir.FullName.Length + 1^)
echo     $destPath = Join-Path $currentDir $relativePath
echo     if ^($_.PSIsContainer^) {
echo       New-Item -ItemType Directory -Path $destPath -Force ^| Out-Null
echo     } else {
echo       $protectedFiles = @^("chrome++.ini","debloater.reg","default-apps-multi-profile.bat"^)
echo       if ^($_.Name -in $protectedFiles -and ^(Test-Path $destPath^)^) {
echo         Write-Host "Skipping: " $_.Name
echo       } else {
echo         $destFolder = Split-Path $destPath -Parent
echo         if ^(-not ^(Test-Path $destFolder^)^) { New-Item -ItemType Directory -Path $destFolder -Force ^| Out-Null }
echo         Copy-Item $_.FullName -Destination $destPath -Force
echo       }
echo     }
echo   }
echo.
echo   Remove-Item $tempDir -Recurse -Force
echo   $newCurrentVersion = if ^(Test-Path $chromePath^) { ^(Get-Item $chromePath^).VersionInfo.ProductVersion } else { "Not installed" }
echo   if ^($newCurrentVersion -eq $latestVersion^) {
echo     Write-Host "Update completed successfully! Version: $newCurrentVersion" -ForegroundColor Green
echo   } else {
echo     Write-Host "Update may not be successful. Expected: $latestVersion, Actual: $newCurrentVersion" -ForegroundColor Yellow
echo   }
echo.
echo } catch {
echo   Write-Host "Error: $_" -ForegroundColor Red
echo }
echo.
echo Read-Host "Press Enter to exit"
) > "%TEMP%\chromium_update.ps1"
powershell -NoProfile -ExecutionPolicy Bypass -File "%TEMP%\chromium_update.ps1"
del "%TEMP%\chromium_update.ps1" 2>nul
