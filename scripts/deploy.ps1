# Build Flutter web for Netlify deployment (free)
param(
    [Parameter(Mandatory=$true)][string]$SupabaseUrl,
    [Parameter(Mandatory=$true)][string]$SupabaseAnonKey,
    [string]$GeminiApiKey = ""
)

$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot\..

Write-Host "Installing Flutter dependencies..."
& C:\flutter\bin\flutter.bat pub get

$buildArgs = @(
    "build", "web", "--release",
    "--dart-define=SUPABASE_URL=$SupabaseUrl",
    "--dart-define=SUPABASE_ANON_KEY=$SupabaseAnonKey"
)
if ($GeminiApiKey) {
    $buildArgs += "--dart-define=GEMINI_API_KEY=$GeminiApiKey"
}

Write-Host "Building web release..."
& C:\flutter\bin\flutter.bat @buildArgs

Write-Host ""
Write-Host "Build complete! Output: build\web"
Write-Host ""
Write-Host "Deploy options:"
Write-Host "  1. Drag build\web folder to https://app.netlify.com/drop"
Write-Host "  2. Or connect GitHub repo to Netlify with env vars:"
Write-Host "     SUPABASE_URL, SUPABASE_ANON_KEY, GEMINI_API_KEY (optional)"
