#!/usr/bin/env bash
# =============================================================================
# Monitor training progress and auto-launch condinst/vlsource after baseline
# =============================================================================
# Checks if baseline training is complete for each task, then automatically
# launches condinst and vlsource.
#
# Usage:
#   bash monitor_and_auto_launch.sh
# =============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="/opt/data/lmx/VLA/VITA"
EXPERIMENT_DIR="${PROJECT_DIR}/experiments/author_style_selected5"

TASKS=(
    "hook_package:2"
    "slot_insertion:4"
    "thread_needle:5"
    "robomimic_can:6"
    "robomimic_square:7"
)

SEEDS=(0 1 2)

echo "========================================"
echo "Monitoring Training Progress"
echo "========================================"

for task_spec in "${TASKS[@]}"; do
    IFS=':' read -r TASK_NAME TASK_ID <<< "$task_spec"

    echo ""
    echo "--- Checking $TASK_NAME ---"

    # Check if baseline is complete for all seeds
    BASELINE_COMPLETE=true
    for SEED in "${SEEDS[@]}"; do
        SESSION_NAME="${TASK_NAME}_baseline_seed${SEED}"
        LOG_FILE="${EXPERIMENT_DIR}/logs_paper_matching/${SESSION_NAME}.log"
        if ! [[ -f "$LOG_FILE" ]] || ! grep -q "Training completed" "$LOG_FILE" 2>/dev/null; then
            BASELINE_COMPLETE=false
            echo "  [WAIT] baseline seed $SEED not complete"
            break
        fi
    done

    if $BASELINE_COMPLETE; then
        echo "  [READY] Baseline complete, launching condinst + vlsource"

        for SEED in "${SEEDS[@]}"; do
            for POLICY in condinst vlsource; do
                SESSION_NAME="${TASK_NAME}_${POLICY}_seed${SEED}"
                LOG_FILE="${EXPERIMENT_DIR}/logs_paper_matching/${SESSION_NAME}.log"

                # Skip if already running or completed
                if pgrep -f "session=${SESSION_NAME}" > /dev/null 2>&1; then
                    echo "    [SKIP] $SESSION_NAME already running"
                    continue
                fi
                if [[ -f "$LOG_FILE" ]] && grep -q "Training completed" "$LOG_FILE" 2>/dev/null; then
                    echo "    [SKIP] $SESSION_NAME already completed"
                    continue
                fi

                echo "    [LAUNCH] $SESSION_NAME"
                nohup bash "${SCRIPT_DIR}/run_paper_matching.sh" \
                    --task "$TASK_NAME" \
                    --task_id "$TASK_ID" \
                    --policy "$POLICY" \
                    --seed "$SEED" \
                    > "$LOG_FILE" 2>&1 &

                sleep 2
            done
        done
    else
        echo "  [WAIT] Baseline not yet complete"
    fi
done

echo ""
echo "========================================"
echo "Monitoring complete"
echo "========================================"
