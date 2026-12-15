param(
    [string]$GodotPath = "",
    [switch]$ShowCommandOnly,
    [switch]$RunSiege,
    [switch]$RunSmoke
)

$ErrorActionPreference = "Stop"

$ProjectRoot = Resolve-Path (Join-Path $PSScriptRoot "..")
$ProjectFile = Join-Path $ProjectRoot "project.godot"

if (-not (Test-Path -LiteralPath $ProjectFile)) {
    throw "project.godot was not found at $ProjectFile"
}

function Resolve-Godot {
    param([string]$ExplicitPath)

    if ($ExplicitPath) {
        if (-not (Test-Path -LiteralPath $ExplicitPath)) {
            throw "Godot executable was not found at $ExplicitPath"
        }

        return (Resolve-Path -LiteralPath $ExplicitPath).Path
    }

    $ConfiguredGodot = $env:GODOT_EXE
    if (-not $ConfiguredGodot) {
        $ConfiguredGodot = [Environment]::GetEnvironmentVariable("GODOT_EXE", "User")
    }

    if ($ConfiguredGodot) {
        if (-not (Test-Path -LiteralPath $ConfiguredGodot)) {
            throw "GODOT_EXE is set but Godot was not found at $ConfiguredGodot"
        }

        return (Resolve-Path -LiteralPath $ConfiguredGodot).Path
    }

    foreach ($CommandName in @("godot", "godot4", "Godot")) {
        $Command = Get-Command $CommandName -ErrorAction SilentlyContinue
        if ($Command) {
            return $Command.Source
        }
    }

    $LocalCandidates = @(
        (Join-Path $ProjectRoot "Godot.exe"),
        (Join-Path $ProjectRoot "tools\Godot.exe")
    )

    foreach ($Candidate in $LocalCandidates) {
        if (Test-Path -LiteralPath $Candidate) {
            return (Resolve-Path -LiteralPath $Candidate).Path
        }
    }

    throw "Godot was not found. Install Godot or rerun with -GodotPath."
}

function Read-Log-With-Retry {
    param(
        [string]$Path,
        [string]$ExpectedPattern = "",
        [int]$Attempts = 5
    )

    $LastContent = @()
    for ($Attempt = 0; $Attempt -lt $Attempts; $Attempt += 1) {
        if (Test-Path -LiteralPath $Path) {
            $Content = Get-Content -LiteralPath $Path -ErrorAction SilentlyContinue
            if ($Content) {
                $LastContent = $Content
                if ($ExpectedPattern -eq "" -or (($Content -join "`n") -match $ExpectedPattern)) {
                    return $Content
                }
            }
        }

        Start-Sleep -Milliseconds 250
    }

    return $LastContent
}

$Godot = Resolve-Godot -ExplicitPath $GodotPath
# The Windows GUI executable can detach before it writes its log.
$ConsoleGodot = [System.IO.Path]::ChangeExtension($Godot, $null) + "_console.exe"
if (Test-Path -LiteralPath $ConsoleGodot) {
    $Godot = $ConsoleGodot
}
$ValidationDir = Join-Path $ProjectRoot ".godot\codex_validation"
$ValidationLog = Join-Path $ValidationDir "godot-validation.log"
$SmokeLog = Join-Path $ValidationDir "stability-smoke.log"
New-Item -ItemType Directory -Path $ValidationDir -Force | Out-Null

$ResolvedValidationDir = (Resolve-Path -LiteralPath $ValidationDir).Path
$ResolvedProjectRoot = (Resolve-Path -LiteralPath $ProjectRoot).Path
if (-not $ResolvedValidationDir.StartsWith($ResolvedProjectRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
    throw "Validation log directory resolved outside the project: $ResolvedValidationDir"
}

$ValidationArgs = @(
    "--headless",
    "--disable-crash-handler",
    "--single-threaded-scene",
    "--log-file", $ValidationLog,
    "--path", $ProjectRoot,
    "--quit-after", "2"
)

if ($RunSiege) {
    $RunSmoke = $true
    $SmokeLog = Join-Path $ValidationDir "siege-smoke.log"
}
$SmokeName = if ($RunSiege) { "siege" } else { "stability" }
$SuccessMarker = $SmokeName.ToUpperInvariant() + "_SMOKE_OK"

$SmokeArgs = @(
    "--headless",
    "--disable-crash-handler",
    "--single-threaded-scene",
    "--log-file", $SmokeLog,
    "--path", $ProjectRoot,
    "--fixed-fps", "60",
    "--quit-after", "5000",
    "--script", "res://tests/${SmokeName}_smoke.gd"
)

Write-Host "Using Godot: $Godot"
Write-Host "Validating project: $ProjectRoot"
Write-Host "Godot log: $ValidationLog"
if ($RunSmoke) {
    Write-Host "Smoke log: $SmokeLog"
}

if ($ShowCommandOnly) {
    Write-Host "Validation command: `"$Godot`" $($ValidationArgs -join ' ')"
    if ($RunSmoke) {
        Write-Host "Smoke command: `"$Godot`" $($SmokeArgs -join ' ')"
    }
    return
}

# Keep Godot's validation log inside the ignored project-local .godot folder.
# The executable itself may still live outside the workspace, but the script does
# not intentionally write validation output to global Godot user-data folders.
Remove-Item -LiteralPath $ValidationLog -Force -ErrorAction SilentlyContinue
$Output = & $Godot @ValidationArgs 2>&1
$ExitCode = $LASTEXITCODE
$LogOutput = @()
$LogOutput = Read-Log-With-Retry -Path $ValidationLog

if (-not $LogOutput) {
    throw "Godot did not produce a validation log."
}
$CombinedOutput = @($Output) + @($LogOutput)
$CombinedOutput | ForEach-Object { Write-Host $_ }
$OutputText = $CombinedOutput -join "`n"

if ($null -ne $ExitCode -and $ExitCode -ne 0) {
    throw "Godot validation failed with exit code $ExitCode"
}

if ($OutputText -match "ERROR:|WARNING:|SCRIPT ERROR|GDScript Error|SHADOWED_|Parse Error|Compile Error") {
    throw "Godot validation reported GDScript errors or warnings."
}

Write-Host "Godot validation completed."

if (-not $RunSmoke) {
    return
}

Write-Host "Running $SmokeName smoke."
Remove-Item -LiteralPath $SmokeLog -Force -ErrorAction SilentlyContinue
$SmokeOutput = & $Godot @SmokeArgs 2>&1
$SmokeExitCode = $LASTEXITCODE
$SmokeLogOutput = @()
$SmokeLogOutput = Read-Log-With-Retry -Path $SmokeLog -ExpectedPattern $SuccessMarker -Attempts 24

$CombinedSmokeOutput = @($SmokeOutput) + @($SmokeLogOutput)
$CombinedSmokeOutput | ForEach-Object { Write-Host $_ }
$SmokeOutputText = $CombinedSmokeOutput -join "`n"

if ($null -ne $SmokeExitCode -and $SmokeExitCode -ne 0) {
    throw "Godot $SmokeName smoke failed with exit code $SmokeExitCode"
}

if ($SmokeOutputText -match "ERROR:|WARNING:|SCRIPT ERROR|GDScript Error|SHADOWED_|Parse Error|Compile Error") {
    throw "Godot $SmokeName smoke reported GDScript errors or warnings."
}

if ($SmokeOutputText -notmatch $SuccessMarker) {
    throw "Godot $SmokeName smoke did not report $SuccessMarker."
}

Write-Host "Godot $SmokeName smoke completed."
