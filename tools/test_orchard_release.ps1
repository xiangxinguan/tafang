param(
    [Parameter(Mandatory)] [string] $Godot,
    [string] $ProjectPath = (Join-Path $PSScriptRoot '../game')
)

$project = (Resolve-Path -LiteralPath $ProjectPath).Path
$legacyTests = Join-Path $PSScriptRoot '../tests'

function Run-GameCheck([string[]] $Arguments) {
    $engineError = $false
    & $Godot --path $project @Arguments 2>&1 | ForEach-Object {
        if ("$_" -match '^(SCRIPT )?ERROR:') { $engineError = $true }
        $_
    }
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    if ($engineError) { exit 1 }
}

Run-GameCheck @('--headless', '--import')
$headless = @('--display-driver', 'headless', '--audio-driver', 'WASAPI')
foreach ($test in @('free_build', 'ravine_campaign', 'boss_finale', 'projectile_motion',
                    'battle_audio', 'orchard_prep', 'orchard_cosmetics', 'daily_garden', 'rule_challenges',
                    'tower_tactics', 'monkey_variants', 'monkey_gallery')) {
    $file = (Resolve-Path -LiteralPath (Join-Path $legacyTests "$test.gd")).Path
    Run-GameCheck ($headless + @('--script', $file))
}
Run-GameCheck ($headless + @('--script', 'res://tests/release_conservation.gd'))
Run-GameCheck ($headless + @('--script', 'res://tests/release_save.gd', '--', 'write'))
Run-GameCheck ($headless + @('--script', 'res://tests/release_save.gd', '--', 'restart'))
Run-GameCheck @('--audio-driver', 'WASAPI', '--script', 'res://tests/release_stress.gd')
