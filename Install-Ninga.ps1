# Install-Ninga.ps1 - clean one-paste Ninja Full Autonomy Pack (Stages 1-12) installer for PC1.
# Plain PowerShell with SHA-256 verified zip download (no Base64 blobs, no hidden windows).
#
# Standard install (paste in PowerShell on PC1):
#   iwr "https://raw.githubusercontent.com/kernelbanush/ninga-installer/main/Install-Ninga.ps1" -OutFile "$HOME\Desktop\Install-Ninga.ps1"; Set-ExecutionPolicy -Scope Process -ExecutionPolicy RemoteSigned -Force; Unblock-File "$HOME\Desktop\Install-Ninga.ps1"; & "$HOME\Desktop\Install-Ninga.ps1"
#
# Optional: move Ollama model cache to a fast plugged-in SSD (example D:\ollama-models):
#   $env:NINGA_MODELS_DIR = "D:\ollama-models"; & "$HOME\Desktop\Install-Ninga.ps1"
#
# Optional: revert everything back to original PC1 backup:
#   $env:NINGA_REVERT = "1"; & "$HOME\Desktop\Install-Ninga.ps1"
& {
  $ErrorActionPreference = "Stop"

  $primary = "C:\Users\PC1\AppData\Local\MAGGOT\CommandCenter\primary"
  if ($env:NINGA_PRIMARY_DIR -and (Test-Path -LiteralPath (Join-Path $env:NINGA_PRIMARY_DIR "server.mjs"))) {
    $primary = $env:NINGA_PRIMARY_DIR
  } elseif (-not (Test-Path -LiteralPath (Join-Path $primary "server.mjs"))) {
    $found = Get-ChildItem "$env:LOCALAPPDATA\MAGGOT" -Filter server.mjs -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($found) {
      $primary = $found.DirectoryName
    } else {
      Write-Host "Could not find MAGGOT Command Center (server.mjs) on this PC." -ForegroundColor Red
      return
    }
  }

  Write-Host ""
  Write-Host "================================================================" -ForegroundColor Cyan
  Write-Host "  Ninja Full Autonomy Pack (Stages 1-12) - PC1 Clean Setup" -ForegroundColor Cyan
  Write-Host "================================================================" -ForegroundColor Cyan
  Write-Host "Target: $primary"

  $work = Join-Path $primary ("backups\_ninga-stage-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
  New-Item -ItemType Directory -Force -Path $work | Out-Null
  try {
    $zip = Join-Path $work "ninga-autonomy.zip"
    $zipUrl = "https://raw.githubusercontent.com/kernelbanush/ninga-installer/main/ninga-autonomy.zip?sha=A15794538526"
    $expectedSha256 = "A15794538526DA5540E122E6B2A5A444D9442AEBAFDFF04BA6A7A85692B89C30"
    $releaseVersion = "12.a1579453"
    Write-Host "Downloading verified Ninja Autonomy bundle..." -ForegroundColor Cyan
    Invoke-WebRequest -Uri $zipUrl -OutFile $zip -UseBasicParsing
    $actualSha256 = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash.ToUpperInvariant()
    if ($actualSha256 -ne $expectedSha256) {
      Write-Host ("Checksum mismatch: expected " + $expectedSha256 + ", got " + $actualSha256) -ForegroundColor Red
      return
    }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [IO.Compression.ZipFile]::ExtractToDirectory($zip, $work)

    $applyScript = Join-Path $work "Apply-NingaAutonomyPack.ps1"
    $applyParams = @{ PrimaryDir = $primary }
    if ($env:NINGA_REVERT -eq "1" -or $env:NINGA_REVERT -eq "true") {
      $applyParams["Revert"] = $true
    }
    if ($env:NINGA_MODELS_DIR) {
      $modelsRoot = Split-Path -Path $env:NINGA_MODELS_DIR -Qualifier -ErrorAction SilentlyContinue
      if ($modelsRoot -and (Test-Path -LiteralPath ($modelsRoot + "\"))) {
        if (-not (Test-Path -LiteralPath $env:NINGA_MODELS_DIR)) {
          New-Item -ItemType Directory -Force -Path $env:NINGA_MODELS_DIR | Out-Null
        }
        $applyParams["ModelsDir"] = $env:NINGA_MODELS_DIR
      } else {
        Write-Warning ("Drive not found for NINGA_MODELS_DIR (" + $env:NINGA_MODELS_DIR + "); skipping OLLAMA_MODELS.")
      }
    }
    if ($env:NINGA_SLOTS -and ($env:NINGA_SLOTS -match "^[1-8]$")) {
      $applyParams["ParallelSlots"] = [int]$env:NINGA_SLOTS
    }
    if ($env:NINGA_SKIP_OLLAMA_ENV -eq "1") {
      $applyParams["SkipOllamaEnv"] = $true
    }

    if ((Get-ExecutionPolicy) -eq "Restricted") {
      Set-ExecutionPolicy -Scope Process -ExecutionPolicy RemoteSigned -Force -ErrorAction SilentlyContinue
    }
    try {
      & $applyScript @applyParams
    } catch {
      Write-Host ("Install step failed: " + $_.Exception.Message) -ForegroundColor Red
      Write-Host "Live PC1 files were restored." -ForegroundColor Yellow
      return
    }

    # Stamp installed bundle SHA-256 so Stage 11 Auto-Updater knows current baseline
    try {
      $stateDir = Join-Path $primary "state"
      New-Item -ItemType Directory -Force -Path $stateDir | Out-Null
      $bundleStamp = @{ version = $releaseVersion; sha256 = $expectedSha256; updatedAt = (Get-Date).ToUniversalTime().ToString("o") } | ConvertTo-Json
      Set-Content -LiteralPath (Join-Path $stateDir "installed-bundle.json") -Value $bundleStamp -Encoding UTF8
    } catch {}

    # Reload User environment variables into this session so restarted Ollama & Command Center inherit them now
    $managedKeys = @("OLLAMA_FLASH_ATTENTION","OLLAMA_KV_CACHE_TYPE","OLLAMA_NUM_PARALLEL","OLLAMA_MAX_LOADED_MODELS","OLLAMA_KEEP_ALIVE","OLLAMA_CONTEXT_LENGTH","OLLAMA_MODELS","CC_HOST_PROFILE","CC_INFERENCE_SLOTS","CC_MAX_WORKERS","CC_RTX_NUM_CTX","CC_RTX_KEEP_ALIVE","CC_RTX_THINK","CC_GOAL_MAX_RETRIES","CC_GOAL_MAX_MINUTES","CC_GOAL_MAX_TOKENS")
    foreach ($k in $managedKeys) {
      $val = [Environment]::GetEnvironmentVariable($k, "User")
      if ($null -eq $val -or $val -eq "") {
        Remove-Item -Path ("Env:" + $k) -ErrorAction SilentlyContinue
      } else {
        Set-Item -Path ("Env:" + $k) -Value $val -ErrorAction SilentlyContinue
      }
    }

    # Hardware & SSD drive inventory
    Write-Host ""
    Write-Host "Checking PC1 RAM and plugged-in SSD drives..." -ForegroundColor Cyan
    try {
      $cs = Get-CimInstance Win32_ComputerSystem -ErrorAction Stop
      $ramGB = [math]::Round($cs.TotalPhysicalMemory / 1GB, 1)
      Write-Host ("  System RAM: " + $ramGB + " GB")
      if ($ramGB -le 36) {
        Write-Host "  Tip: Upgrading to 64 GB RAM keeps Debian VM + multi-agent Ollama + browser fast without paging." -ForegroundColor Yellow
      }
    } catch {}
    try {
      $vols = Get-Volume | Where-Object { $_.DriveLetter -and ($_.DriveType -eq "Fixed" -or $_.DriveType -eq "Removable") }
      $suggestedDir = ""
      foreach ($v in $vols) {
        $media = "Disk"; $bus = "Local"
        try {
          $part = Get-Partition -DriveLetter $v.DriveLetter -ErrorAction Stop | Select-Object -First 1
          $disk = Get-PhysicalDisk | Where-Object { $_.DeviceId -eq [string]$part.DiskNumber } | Select-Object -First 1
          if ($disk) { $media = [string]$disk.MediaType; $bus = [string]$disk.BusType }
        } catch {}
        $freeGB = [math]::Round($v.SizeRemaining / 1GB, 1)
        $totGB = [math]::Round($v.Size / 1GB, 1)
        $lbl = $v.FileSystemLabel
        if (-not $lbl) { $lbl = "Drive" }
        Write-Host ("  Drive " + $v.DriveLetter + ":\ (" + $lbl + ") - " + $media + "/" + $bus + " - " + $freeGB + " GB free / " + $totGB + " GB")
        if (([string]$v.DriveLetter) -ne "C" -and $freeGB -ge 100 -and $suggestedDir -eq "") {
          $suggestedDir = ([string]$v.DriveLetter) + ":\ollama-models"
        }
      }
      $curModels = [Environment]::GetEnvironmentVariable("OLLAMA_MODELS", "User")
      if ($suggestedDir -ne "" -and (-not $curModels)) {
        Write-Host ("  Tip: Move Ollama models to fast SSD -> `$env:NINGA_MODELS_DIR=`"" + $suggestedDir + "`"; & `"$HOME\Desktop\Install-Ninga.ps1`"") -ForegroundColor Yellow
      }
    } catch {}

    # Restart Ollama so Flash Attention, q8_0 KV cache, and parallel slots activate immediately
    Write-Host ""
    Write-Host "Restarting Ollama with tuned RTX settings..." -ForegroundColor Cyan
    try {
      $ollamaAppExe = Join-Path $env:LOCALAPPDATA "Programs\Ollama\ollama app.exe"
      $runningOllama = Get-Process -Name "ollama app","ollama" -ErrorAction SilentlyContinue
      if ($runningOllama) {
        $runningOllama | Stop-Process -Force -ErrorAction SilentlyContinue
        Start-Sleep -Seconds 2
      }
      if (Test-Path -LiteralPath $ollamaAppExe) {
        Start-Process -FilePath $ollamaAppExe -WindowStyle Minimized
        Start-Sleep -Seconds 2
        Write-Host "  Ollama restarted cleanly." -ForegroundColor Green
      } else {
        $ollamaCli = Get-Command ollama.exe -ErrorAction SilentlyContinue
        if ($ollamaCli) {
          Start-Process -FilePath $ollamaCli.Source -ArgumentList "serve" -WindowStyle Minimized
          Start-Sleep -Seconds 2
          Write-Host "  Ollama serve restarted cleanly." -ForegroundColor Green
        } else {
          Write-Host "  Ollama executable not found in default path; reopen Ollama from Start Menu if needed." -ForegroundColor Yellow
        }
      }
    } catch {
      Write-Warning ("Could not auto-restart Ollama: " + $_.Exception.Message)
    }

    # Restart MAGGOT RTX Controller
    Write-Host "Restarting MAGGOT Command Center..." -ForegroundColor Cyan
    $stop  = Join-Path $primary "scripts\Stop-CommandCenter.ps1"
    $start = Join-Path $primary "scripts\Start-CommandCenter.ps1"
    if ((Test-Path -LiteralPath $stop) -and (Test-Path -LiteralPath $start)) {
      & $stop | Out-Host
      Start-Sleep -Seconds 2
      & $start | Out-Host
    } else {
      Stop-ScheduledTask -TaskName "MAGGOT RTX Controller" -ErrorAction SilentlyContinue
      Start-Sleep -Seconds 2
      Start-ScheduledTask -TaskName "MAGGOT RTX Controller" -ErrorAction SilentlyContinue
    }

    # Verify /health and /ninga live on localhost:18890
    $healthCode = 0
    $ningaCode = 0
    for ($i = 0; $i -lt 15 -and ($healthCode -ne 200 -or $ningaCode -ne 200); $i++) {
      Start-Sleep -Seconds 2
      try { $healthCode = (Invoke-WebRequest "http://127.0.0.1:18890/health" -UseBasicParsing -TimeoutSec 5).StatusCode } catch { $healthCode = 0 }
      try { $ningaCode  = (Invoke-WebRequest "http://127.0.0.1:18890/ninga"  -UseBasicParsing -TimeoutSec 5).StatusCode } catch { $ningaCode  = 0 }
    }

    Write-Host ""
    if ($healthCode -eq 200 -and $ningaCode -eq 200) {
      Write-Host "NINJA FULL AUTONOMY (STAGES 1-11) IS LIVE (/health 200, /ninga 200)!" -ForegroundColor Green
      Write-Host "Future updates will now auto-apply on PC1 with SHA-256 + 60s Canary auto-rollback." -ForegroundColor Green
      Write-Host "On your iPhone:" -ForegroundColor Cyan
      Write-Host "  1. Swipe Ninga closed, reopen it from your Home Screen icon, and sign in."
      Write-Host "  2. Open Controls -> verify Auto-Updater is ON and tap Enable Push + Test Alert."
      Write-Host "  3. Open Autonomy -> use Roblox Game Factory (Hermes + RTX SDXL + Rojo + Surface)."
      Write-Host "  4. Open Autonomy -> tap Enable Nightly Autopilot, submit goals, tap Steps & Files."
      Write-Host ""
      Write-Host "Optional - unblock Hyper-V Debian VM lab-release gate:" -ForegroundColor Yellow
      Write-Host ("  powershell -ExecutionPolicy RemoteSigned -File `"" + (Join-Path $primary "scripts\Unblock-LabRelease.ps1") + "`"")
    } else {
      Write-Host ("Files installed, but localhost:18890 returned /health=" + $healthCode + " /ninga=" + $ningaCode + ".") -ForegroundColor Yellow
      Write-Host "Wait 20 seconds and check MAGGOT RTX Controller task or open /ninga again." -ForegroundColor Yellow
    }
  } finally {
    if (Test-Path -LiteralPath $work) {
      Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
    }
  }
}
