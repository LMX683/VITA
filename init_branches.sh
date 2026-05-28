#!/usr/bin/env bash
# =============================================================================
# Branch Initialization Script for VITA Instruction-Task Ablation Study
# =============================================================================
# Usage: bash init_branches.sh [--push]
#   --push   Also push all branches to origin
#
# This script assumes you are on the main branch with a clean working tree.
# =============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# Parse args
PUSH=false
if [[ "${1:-}" == "--push" ]]; then
    PUSH=true
fi

echo "========================================"
echo "VITA Branch Initialization Script"
echo "========================================"
echo ""

# ---------------------------------------------------------------------------
# 1. Verify we are on main and working tree is clean
# ---------------------------------------------------------------------------
CURRENT_BRANCH=$(git rev-parse --abbrev-ref HEAD)
if [[ "$CURRENT_BRANCH" != "main" ]]; then
    echo "ERROR: Please checkout the 'main' branch first. Current: $CURRENT_BRANCH"
    exit 1
fi

if ! git diff-index --quiet HEAD --; then
    echo "WARNING: Working tree is not clean. Stashing changes..."
    git stash push -m "auto-stash before branch init"
fi

# ---------------------------------------------------------------------------
# 2. Create branches (if they don't exist)
# ---------------------------------------------------------------------------
echo "--- Creating branches ---"
for branch in vita-baseline vita-condinst vita-vlsource; do
    if git rev-parse --verify "$branch" &>/dev/null; then
        echo "  Branch $branch already exists."
    else
        git branch "$branch"
        echo "  Created branch: $branch"
    fi
done

# ---------------------------------------------------------------------------
# 3. vita-baseline: add baseline.yaml
# ---------------------------------------------------------------------------
echo ""
echo "--- Setting up vita-baseline ---"
git checkout vita-baseline
# baseline.yaml should already be committed on this branch
if git rev-parse --verify HEAD:flare/configs/policy/baseline.yaml &>/dev/null; then
    echo "  baseline.yaml already committed."
else
    echo "  ERROR: baseline.yaml not found. Please ensure the branch was set up."
    exit 1
fi

# ---------------------------------------------------------------------------
# 4. vita-condinst: add condinst.yaml + code stubs
# ---------------------------------------------------------------------------
echo ""
echo "--- Setting up vita-condinst ---"
git checkout vita-condinst
if git rev-parse --verify HEAD:flare/configs/policy/condinst.yaml &>/dev/null; then
    echo "  condinst.yaml already committed."
else
    echo "  ERROR: condinst.yaml not found. Please ensure the branch was set up."
    exit 1
fi

# ---------------------------------------------------------------------------
# 5. vita-vlsource: add vlsource.yaml + code stubs
# ---------------------------------------------------------------------------
echo ""
echo "--- Setting up vita-vlsource ---"
git checkout vita-vlsource
if git rev-parse --verify HEAD:flare/configs/policy/vlsource.yaml &>/dev/null; then
    echo "  vlsource.yaml already committed."
else
    echo "  ERROR: vlsource.yaml not found. Please ensure the branch was set up."
    exit 1
fi

# ---------------------------------------------------------------------------
# 6. Optional: push to origin
# ---------------------------------------------------------------------------
if $PUSH; then
    echo ""
    echo "--- Pushing branches to origin ---"
    for branch in vita-baseline vita-condinst vita-vlsource; do
        echo "  Pushing $branch ..."
        git push -u origin "$branch" || echo "  WARNING: Failed to push $branch"
    done
else
    echo ""
    echo "--- Skipping push (use --push to push to origin) ---"
fi

# ---------------------------------------------------------------------------
# 7. Return to main
# ---------------------------------------------------------------------------
git checkout main
echo ""
echo "========================================"
echo "Branch initialization complete!"
echo ""
echo "Branches created:"
echo "  - vita-baseline  (control group, no instruction/task info)"
echo "  - vita-condinst  (instruction as external condition)"
echo "  - vita-vlsource  (instruction fused into source latent)"
echo ""
echo "To push to origin, run: bash $0 --push"
echo "========================================"
