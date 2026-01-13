[CmdletBinding()]
param (
  [Parameter(Mandatory = $false)]
  [bool]$DryRun = $false,

  [Parameter(Mandatory = $false)]
  [int]$StalenessDays = 180
)

# Calculate the threshold date
$ThresholdDate = (Get-Date).AddDays(-$StalenessDays)
Write-Output "Threshold date: $ThresholdDate (branches with commits older than this will be considered stale)"
Write-Output "Dry run mode: $DryRun"
Write-Output ""

# Well-known branch patterns to skip
$SkipPatterns = @(
  '^main$',
  '^master$',
  '^release/',
  '^hotfix/',
  '^datafix/',
  '^develop$'
)

# Initialize statistics
$Stats = @{
  TotalBranches       = 0
  StaleBranches       = 0
  DeletedBranches     = 0
  SkippedBranches     = 0
  UndeletableBranches = 0
}

# Initialize branch tracking lists
$SkippedBranchNames = @()
$DeletedBranchNames = @()
$UndeletableBranchNames = @()

# Function to check if a branch should be skipped
function Test-ShouldSkipBranch {
  param([string]$BranchName)
    
  foreach ($Pattern in $SkipPatterns) {
    if ($BranchName -match $Pattern) {
      return $true
    }
  }
  return $false
}

# Fetch all branches
Write-Output "Fetching all branches..."
$FetchOutput = git fetch --all --prune 2>&1
if ($LASTEXITCODE -ne 0) {
  Write-Warning "Git fetch encountered issues: $FetchOutput"
}

# Get all remote branches (excluding HEAD and origin itself)
$AllBranches = git branch -r --format='%(refname:short)|%(committerdate:iso8601)' | Where-Object { $_ -notmatch '/HEAD' -and $_ -notmatch '^origin\|' }

Write-Output "Processing branches..."
Write-Output ""

foreach ($BranchInfo in $AllBranches) {
  if ([string]::IsNullOrWhiteSpace($BranchInfo)) {
    continue
  }

  $Parts = $BranchInfo -split '\|'
  if ($Parts.Count -ne 2) {
    continue
  }

  $FullBranchName = $Parts[0].Trim()
  $CommitDateStr = $Parts[1].Trim()

  # Extract branch name without remote prefix (e.g., origin/feature/test -> feature/test)
  $BranchName = $FullBranchName -replace '^origin/', ''
    
  $Stats.TotalBranches++

  # Check if branch should be skipped based on well-known patterns
  if (Test-ShouldSkipBranch -BranchName $BranchName) {
    $Stats.SkippedBranches++
    $SkippedBranchNames += $BranchName
    Write-Output "Skipped (well-known): $BranchName"
    continue
  }

  # Parse commit date
  try {
    $CommitDate = [DateTime]::Parse($CommitDateStr)
  }
  catch {
    Write-Warning "Unable to parse date for branch '$BranchName': $CommitDateStr"
    continue
  }

  # Check if branch is stale
  if ($CommitDate -lt $ThresholdDate) {
    $Stats.StaleBranches++
        
    if ($DryRun) {
      Write-Output "Would delete (stale): $BranchName (last commit: $CommitDate)"
      $Stats.DeletedBranches++
      $DeletedBranchNames += $BranchName
    }
    else {
      Write-Output "Deleting (stale): $BranchName (last commit: $CommitDate)"
            
      # Attempt to delete the branch
      $DeleteResult = git push origin --delete $BranchName 2>&1
            
      if ($LASTEXITCODE -eq 0) {
        $Stats.DeletedBranches++
        $DeletedBranchNames += $BranchName
        Write-Output "Successfully deleted: $BranchName"
      }
      else {
        $Stats.UndeletableBranches++
        $UndeletableBranchNames += $BranchName
        Write-Warning "Failed to delete: $BranchName"
        Write-Warning "Git error: $DeleteResult"
      }
    }
  }
}

Write-Output ""
Write-Output "========================================="
Write-Output "Branch Deletion Summary"
Write-Output "========================================="
Write-Output ""

# Generate statistics report
Write-Output "Statistics:"
Write-Output "  Total branches: $($Stats.TotalBranches)"
Write-Output "  Stale branches (older than $StalenessDays days): $($Stats.StaleBranches)"
Write-Output "  Branches deleted: $($Stats.DeletedBranches)"
Write-Output "  Branches skipped (well-known): $($Stats.SkippedBranches)"
Write-Output "  Branches undeletable: $($Stats.UndeletableBranches)"
Write-Output ""

# Generate GitHub Actions summary - Statistics
if ($env:GITHUB_STEP_SUMMARY) {
  $SummaryContent = @"
# Branch Deletion Summary

## Inputs

**Dry Run Mode:** $DryRun  
**Staleness Threshold:** $StalenessDays days  
**Threshold Date:** $ThresholdDate

## Statistics

| Metric | Count |
|--------|-------|
| Total branches | $($Stats.TotalBranches) |
| Stale branches (older than $StalenessDays days) | $($Stats.StaleBranches) |
| $(if ($DryRun) { "Branches deleted (Dry Run)" } else { "Branches deleted" }) | $($Stats.DeletedBranches) |
| Branches skipped (well-known) | $($Stats.SkippedBranches) |
| Branches undeletable | $($Stats.UndeletableBranches) |

## Branch Lists

### Skipped Branches (Well-Known Patterns)
$( if ($SkippedBranchNames.Count -gt 0) { 
    ($SkippedBranchNames | ForEach-Object { "- ``$_``" }) -join "`n"
} else { 
    "_No branches skipped_" 
})

### $(if ($DryRun) { "Branches That Would Be Deleted (Dry Run)" } else { "Deleted Branches" })
$( if ($DeletedBranchNames.Count -gt 0) { 
    ($DeletedBranchNames | ForEach-Object { "- ``$_``" }) -join "`n"
} else { 
    $(if ($DryRun) { "_No branches would be deleted (dry run)_" } else { "_No branches deleted_" })
})

### Undeletable Branches
$( if ($UndeletableBranchNames.Count -gt 0) { 
    ($UndeletableBranchNames | ForEach-Object { "- ``$_``" }) -join "`n"
} else { 
    "_No undeletable branches_" 
})
"@

  $SummaryContent | Out-File -FilePath $env:GITHUB_STEP_SUMMARY -Encoding utf8
  Write-Output "GitHub Actions summary report generated"
}

Write-Output ""
Write-Output "Script completed successfully"
exit 0