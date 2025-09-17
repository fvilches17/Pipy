param (
    [string]$name
)

Write-Host "Hello $name"

# Print GitHub event name
$eventName = $env:GITHUB_EVENT_NAME
Write-Host "Triggered by GitHub event: $eventName"
