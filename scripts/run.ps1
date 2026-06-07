# Run app locally with Supabase (free)
param(
    [Parameter(Mandatory=$true)][string]$SupabaseUrl,
    [Parameter(Mandatory=$true)][string]$SupabaseAnonKey,
    [string]$GeminiApiKey = ""
)

$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot\..

$args = @(
    "run", "-d", "chrome",
    "--dart-define=SUPABASE_URL=$SupabaseUrl",
    "--dart-define=SUPABASE_ANON_KEY=$SupabaseAnonKey"
)
if ($GeminiApiKey) {
    $args += "--dart-define=GEMINI_API_KEY=$GeminiApiKey"
}

& C:\flutter\bin\flutter.bat @args
