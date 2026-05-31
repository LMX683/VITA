#!/usr/bin/env bash
# =============================================================================
# Smoke Test for Author-Style Single-Task Comparison
# =============================================================================
# Quick sanity check for a lightweight task (e.g., hook_package or pusht).
# Runs a single forward pass for each policy variant.
#
# Usage:
#   bash smoke_test_author_style.sh
# =============================================================================

set -euo pipefail

PROJECT_DIR="/opt/data/lmx/VLA/VITA"
TASK="hook_package"
TASK_ID=2
DEVICE="cuda:0"

echo "========================================"
echo "Smoke Test: Author-Style Single-Task"
echo "========================================"
echo "Task: $TASK (task_id=$TASK_ID)"
echo ""

cd "$PROJECT_DIR"

# Smoke test for each policy
for POLICY in baseline condinst vlsource; do
    echo "--- Smoke testing $POLICY ---"

    case $POLICY in
        baseline)
            BRANCH="vita-baseline"
            CONFIG="baseline"
            ;;
        condinst)
            BRANCH="vita-condinst"
            CONFIG="condinst"
            ;;
        vlsource)
            BRANCH="vita-vlsource"
            CONFIG="vlsource"
            ;;
    esac

    echo "Switching to branch: $BRANCH"
    git checkout "$BRANCH"

    # Build smoke test command
    # Run for just 1 step to verify dataloader + compute_loss works
    CMD="python -m flare.train \
        policy=$CONFIG \
        task=$TASK \
        session=smoke_${POLICY} \
        seed=0 \
        device=$DEVICE \
        train.steps=1 \
        train.batch_size=4 \
        train.num_workers=0 \
        val.val_offline_freq=1 \
        val.val_online_freq=1 \
        train.save_freq=1 \
        wandb.enable=false"

    # Add task_id for condinst/vlsource
    if [[ "$POLICY" != "baseline" ]]; then
        CMD="$CMD policy.task_id=$TASK_ID"
    fi

    echo "Running: $CMD"
    eval "$CMD" || {
        echo "ERROR: Smoke test failed for $POLICY"
        exit 1
    }
    echo "Smoke test PASSED for $POLICY"
    echo ""
done

echo "========================================"
echo "All smoke tests PASSED!"
echo "========================================"
