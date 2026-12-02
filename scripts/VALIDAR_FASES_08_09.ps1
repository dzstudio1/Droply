param(
    [string]$ProjectRoot = "E:\DROPLY\Droply",
    [string]$FlutterRoot = "E:\DEV_TOOLS\FLUTTER",
    [string]$VisualStudioPath = "E:\Visual",
    [string]$MsvcVersion = "14.44.35207"
)

$ErrorActionPreference = "Continue"
$PSNativeCommandUseErrorActionPreference = $false
$ProjectRoot = (Resolve-Path $ProjectRoot).Path
$Client = Join-Path $ProjectRoot "apps\client"
$LogDir = Join-Path $ProjectRoot "diagnosticos"
New-Item -ItemType Directory -Force $LogDir | Out-Null
$Log = Join-Path $LogDir ("VALIDACAO_COMPLETA_FASES_08_09_" + (Get-Date -Format "yyyyMMdd_HHmmss") + ".txt")
$Failures = [System.Collections.Generic.List[string]]::new()

$env:FLUTTER_ROOT = $FlutterRoot
$EngineVersionFile = Join-Path $FlutterRoot "bin\internal\engine.version"
if (Test-Path $EngineVersionFile) {
    $env:FLUTTER_PREBUILT_ENGINE_VERSION = (Get-Content $EngineVersionFile -Raw).Trim()
}

# Remove the broken WindowsApps pwsh alias from this process environment.
# Flutter's flutter.bat prefers pwsh.exe when it exists; on this machine that
# alias cannot execute, while Windows PowerShell 5 is valid.
$WindowsApps = Join-Path $env:LOCALAPPDATA "Microsoft\WindowsApps"
$env:Path = (($env:Path -split ';') | Where-Object {
    $_ -and $_.TrimEnd('\') -ne $WindowsApps.TrimEnd('\')
}) -join ';'

$Dart = Join-Path $FlutterRoot "bin\cache\dart-sdk\bin\dart.exe"
$FlutterSnapshot = Join-Path $FlutterRoot "bin\cache\flutter_tools.snapshot"
$CMake = Join-Path $VisualStudioPath "Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe"
$MsvcLib = Join-Path $VisualStudioPath "VC\Tools\MSVC\$MsvcVersion\lib\x64\msvcrtd.lib"
$BuildDir = Join-Path $Client "build\windows\x64"
$PropsFile = Join-Path $BuildDir "Directory.Build.props"

function Write-Log {
    param([string]$Message)
    $Message | Tee-Object -FilePath $Log -Append
}

function Invoke-Logged {
    param(
        [string]$Name,
        [string]$Exe,
        [string[]]$Arguments,
        [string]$WorkingDirectory
    )

    Write-Log "=== $Name ==="
    $Code = 999
    Push-Location $WorkingDirectory
    try {
        & $Exe @Arguments 2>&1 | Tee-Object -FilePath $Log -Append
        $Code = $LASTEXITCODE
    } catch {
        $_ | Out-String | Tee-Object -FilePath $Log -Append
        $Code = 999
    } finally {
        Pop-Location
    }

    Write-Log "EXIT_$Name=$Code"
    if ($Code -ne 0) {
        $Failures.Add("$Name (exit $Code)")
    }
    return $Code
}

Write-Log "DROPly - validacao completa das Fases 08 e 09"
Write-Log ("Data: " + (Get-Date -Format "yyyy-MM-dd HH:mm:ss"))
Write-Log "Projeto: $ProjectRoot"
Write-Log "Flutter: $FlutterRoot"
Write-Log "MSVC: $MsvcVersion"

if (!(Test-Path $Dart) -or !(Test-Path $FlutterSnapshot)) {
    Write-Log "ERRO: Dart ou flutter_tools.snapshot nao encontrado."
    exit 2
}
if (!(Test-Path $CMake) -or !(Test-Path $MsvcLib)) {
    Write-Log "ERRO: CMake ou MSVCRTD.lib do toolset MSVC selecionado nao encontrado."
    exit 2
}

# Reconfigure CMake if its existing cache was created with a different toolset.
$CacheFile = Join-Path $BuildDir "CMakeCache.txt"
if (Test-Path $CacheFile) {
    $ToolsetLine = Select-String -Path $CacheFile -Pattern '^CMAKE_GENERATOR_TOOLSET:INTERNAL=' |
        Select-Object -First 1
    if ($ToolsetLine -and $ToolsetLine.Line -notmatch [regex]::Escape("v143,version=$MsvcVersion")) {
        $OldBuild = Join-Path $LogDir ("cmake_build_anterior_" + (Get-Date -Format "yyyyMMdd_HHmmss"))
        Move-Item $BuildDir $OldBuild
        Write-Log "CACHE_CMAKE_ANTIGO_PRESERVADO=$OldBuild"
    }
}

New-Item -ItemType Directory -Force $BuildDir | Out-Null
@"
<Project>
  <PropertyGroup>
    <VCToolsVersion>$MsvcVersion</VCToolsVersion>
  </PropertyGroup>
</Project>
"@ | Set-Content -Path $PropsFile -Encoding UTF8
Write-Log "MSBUILD_TOOLSET_OVERRIDE=$PropsFile"

$ConfigureArgs = @(
    "-S", (Join-Path $Client "windows"),
    "-B", $BuildDir,
    "-G", "Visual Studio 17 2022",
    "-A", "x64",
    "-T", "v143,version=$MsvcVersion",
    "-DCMAKE_GENERATOR_INSTANCE=$VisualStudioPath"
)
Invoke-Logged "CMAKE_CONFIGURE" $CMake $ConfigureArgs $Client | Out-Null

Invoke-Logged "CARGO_FMT" "cargo" @("fmt", "--all", "--", "--check") $ProjectRoot | Out-Null
Invoke-Logged "CARGO_CHECK" "cargo" @("check", "--workspace") $ProjectRoot | Out-Null
Invoke-Logged "CARGO_TEST" "cargo" @("test", "--workspace") $ProjectRoot | Out-Null
Invoke-Logged "BRIDGE_RELEASE" "cargo" @("build", "--release", "-p", "droply_bridge") $ProjectRoot | Out-Null

Invoke-Logged "FLUTTER_PUB_GET" $Dart @($FlutterSnapshot, "pub", "get") $Client | Out-Null
Invoke-Logged "FLUTTER_ANALYZE" $Dart @($FlutterSnapshot, "analyze") $Client | Out-Null
Invoke-Logged "FLUTTER_WIDGET_TESTS" $Dart @($FlutterSnapshot, "test") $Client | Out-Null
Invoke-Logged "FLUTTER_NATIVE_INTEGRATION_TEST" $Dart @($FlutterSnapshot, "test", "integration_test") $Client | Out-Null

Invoke-Logged "FLUTTER_WINDOWS_DEBUG" $Dart @($FlutterSnapshot, "build", "windows", "--debug") $Client | Out-Null
Invoke-Logged "FLUTTER_WINDOWS_RELEASE" $Dart @($FlutterSnapshot, "build", "windows", "--release") $Client | Out-Null

$ReleaseDir = Join-Path $BuildDir "runner\Release"
$ReleaseExe = Join-Path $ReleaseDir "droply_app.exe"
$ReleaseDll = Join-Path $ReleaseDir "droply_bridge.dll"

Write-Log "=== WINDOWS_RELEASE_SMOKE_TEST ==="
if (!(Test-Path $ReleaseExe) -or !(Test-Path $ReleaseDll)) {
    Write-Log "ERRO: executavel ou DLL nativa ausente no pacote Release."
    $Failures.Add("WINDOWS_RELEASE_ARTIFACTS")
} else {
    try {
        $App = Start-Process -FilePath $ReleaseExe -WorkingDirectory $ReleaseDir -PassThru
        Start-Sleep -Seconds 5
        $App.Refresh()
        if ($App.HasExited -or $App.MainWindowHandle -eq 0) {
            Write-Log "ERRO: aplicativo Release nao permaneceu aberto com janela principal."
            $Failures.Add("WINDOWS_RELEASE_RUNTIME")
        } else {
            Write-Log "APP_PID=$($App.Id)"
            Write-Log "APP_WINDOW_HANDLE=$($App.MainWindowHandle)"
            Write-Log "APP_WORKING_SET=$($App.WorkingSet64)"
            Write-Log "APP_RUNTIME=PASSOU"
            $null = $App.CloseMainWindow()
            $App.WaitForExit(5000) | Out-Null
            if (!$App.HasExited) {
                Stop-Process -Id $App.Id -Force -ErrorAction SilentlyContinue
                Write-Log "APP_CLOSE=FORCADO_APOS_TIMEOUT"
            } else {
                Write-Log "APP_CLOSE=GRACEFUL"
            }
        }
    } catch {
        Write-Log ("ERRO_SMOKE_TEST: " + $_.Exception.Message)
        $Failures.Add("WINDOWS_RELEASE_RUNTIME")
    }
}

Write-Log "=== RESULTADO FINAL ==="
Write-Log "LOG=$Log"
if ($Failures.Count -gt 0) {
    Write-Log ("FALHAS: " + ($Failures -join "; "))
    exit 1
}

Write-Log "VALIDACAO COMPLETA: TODAS AS ETAPAS PASSARAM."
exit 0
