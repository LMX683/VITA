#!/usr/bin/env bash
# =============================================================================
# Sequential launcher: run baseline first, then condinst + vlsource simultaneously
# =============================================================================
# For a given task, runs baseline first. When baseline completes,
# automatically launches condinst and vlsource in parallel.
#
# Usage:
#   bash run_task_sequential.sh --task hook_package --task_id 2 [--device cuda:0]
# =============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="/opt/data/lmx/VLA/VITA"
EXPERIMENT_DIR="${PROJECT_DIR}/experiments/author_style_selected5"

# ---------------------------------------------------------------------------
# Parse arguments
# ---------------------------------------------------------------------------
TASK=""
TASK_ID=""
DEVICE="cuda:0"

while [[ $# -gt 0 ]]; do
    case $1 in
        --task)       TASK="$2"; shift 2 ;;
        --task_id)    TASK_ID="$2"; shift 2 ;;
        --device)     DEVICE="$2"; shift 2 ;;
        *) echo "Unknown option: $1"; exit 1 ;;
    esac
done

if [[ -z "$TASK" || -z "$TASK_ID" ]]; then
    echo "Usage: $0 --task <task_name> --task_id <id> [--device <device>]"
    echo ""
    echo "Task ID mapping:"
    echo "  hook_package:      2"
    echo "  slot_insertion:    4"
    echo "  thread_needle:     5"
    echo "  robomimic_can:     6"
    echo "  robomimic_square:  7"
    exit 1
fi

echo "========================================"
echo "Sequential Launch for $TASK"
echo "========================================"
echo "Phase 1: Run baseline (all 3 seeds)"
echo "Phase 2: Run condinst + vlsource simultaneously (all 3 seeds)"
echo "========================================"

SEEDS=(0 1 2)

# ---------------------------------------------------------------------------
# Phase 1: Run baseline for all seeds
# ---------------------------------------------------------------------------
echo ""
echo "--- Phase 1: Baseline ---"
for SEED in "${SEEDS[@]}"; do
    SESSION_NAME="${TASK}_baseline_seed${SEED}"
    LOG_FILE="${EXPERIMENT_DIR}/logs_paper_matching/${SESSION_NAME}.log"

    # Skip if already completed
    if [[ -f "$LOG_FILE" ]] && grep -q "Training completed" "$LOG_FILE" 2>/dev/null; then
        echo "  [SKIP] $SESSION_NAME already completed"
        continue
    fi

    echo "  [LAUNCH] $SESSION_NAME"
    mkdir -p "${EXPERIMENT_DIR}/logs_paper_matching"
    nohup bash "${SCRIPT_DIR}/run_paper_matching.sh" \
        --task "$TASK" \
        --task_id "$TASK_ID" \
        --policy baseline \
        --seed "$SEED" \
        --device "$DEVICE" \
        > "$LOG_FILE" 2>&1 &
done

# Wait for all baseline seeds to complete
echo ""
echo "Waiting for baseline to complete..."
for SEED in "${SEEDS[@]}"; do
    SESSION_NAME="${TASK}_baseline_seed${SEED}"
    LOG_FILE="${EXPERIMENT_DIR}/logs_paper_matching/${SESSION_NAME}.log"
    while ! [[ -f "$LOG_FILE" ]] || ! grep -q "Training completed" "$LOG_FILE" 2>/dev/null; do
        sleep 30
    done
    echo "  [DONE] $SESSION_NAME"
done

echo ""
echo "Baseline completed for $TASK!"

# ---------------------------------------------------------------------------
# Phase 2: Launch condinst and vlsource simultaneously
# ---------------------------------------------------------------------------
echo ""
echo "--- Phase 2: CondInst + VLSource (simultaneous) ---"

for SEED in "${SEEDS[@]}"; do
    for POLICY in condinst vlsource; do
        SESSION_NAME="${TASK}_${POLICY}_seed${SEED}"
        LOG_FILE="${EXPERIMENT_DIR}/logs_paper_matching/${SESSION_NAME}.log"

        # Skip if already completed
        if [[ -f "$LOG_FILE" ]] && grep -q "Training completed" "$LOG_FILE" 2>/dev/null; then
            echo "  [SKIP] $SESSION_NAME already completed"
            continue
        fi

        echo "  [LAUNCH] $SESSION_NAME"
        nohup bash "${SCRIPT_DIR}/run_paper_matching.sh" \
            --task "$TASK" \
            --task_id "$TASK_ID" \
            --policy "$POLICY" \
            --seed "$SEED" \
            --device "$DEVICE" \
            > "$LOG_FILE" 2>&1 &
    done
    sleep 2
done

echo ""
echo "Launched condinst + vlsource for $TASK"
