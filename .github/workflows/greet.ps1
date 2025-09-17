param (
    [string]$name
)

Write-Output "Hello $name"

# Print debug info
Write-Output "::debug::Triggered by GitHub event: $env:GITHUB_EVENT_NAME"
Write-Output "::debug::Commit SHA: $env:GITHUB_SHA"
Write-Output "::debug::Actor: $env:GITHUB_ACTOR"
Write-Output "::debug::Branch/Ref: $env:GITHUB_REF"
Write-Output "::debug::GitHub Output: $env:GITHUB_OUTPUT"
