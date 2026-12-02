---
name: Random README Greeting
description: Updates the repository README.md with a random greeting and opens a pull request.
on:
  workflow_dispatch:
permissions:
  contents: read
  issues: read
  pull-requests: read
safe-outputs:
  # Optional: Uncomment the block below to bypass the repo-level
  # "Allow GitHub Actions to create and approve pull requests" setting.
  # github-app:
  #   app-id: ${{ secrets.APP_ID }}
  #   private-key: ${{ secrets.APP_PRIVATE_KEY }}
  create-pull-request:
    title-prefix: "[greeting] "
    draft: true
    max: 1
---

# Random README Greeting Agent

Update the repository's `README.md` file with a fresh, random greeting.

## Instructions

1. Read the current `README.md` file at the root of the repository.
2. Generate a short, friendly, and unique greeting (for example, in a different language, themed around the current season, or a fun developer quote).
3. Replace the existing greeting at the very top of `README.md` (or add one to the top if none exists yet) without altering the rest of the document's content.
4. Create a pull request with your updated `README.md` using a clear title and a brief summary of the greeting you added.
