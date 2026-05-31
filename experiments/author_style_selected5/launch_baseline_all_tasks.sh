#!/usr/bin/env bash
# =============================================================================
# Launch paper-matching baseline for all 5 tasks (3 seeds each)
# =============================================================================
# Starts baseline training for all tasks in parallel with reduced batch size.
#
# Usage:
#   bash launch_baseline_all_tasks.sh
# =============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="/opt/data/lmx/VLA/VITA"
EXPERIMENT_DIR="${PROJECT_DIR}/experiments/author_style_selected5"

# Task configurations: task_name:task_id
TASKS=(
    "hook_package:2"
    "slot_insertion:4"
    "thread_needle:5"
    "robomimic_can:6"
    "robomimic_square:7"
)

SEEDS=(0 1 2)

# Reduced batch size for parallel runs
BATCH_SIZE=64
TRAIN_STEPS=25000

echo "========================================"
echo "Launching Baseline for All 5 Tasks"
echo "========================================"
echo "Batch size: $BATCH_SIZE (reduced for parallel)"
echo "Train steps: $TRAIN_STEPS"
echo "Tasks: ${#TASKS[@]}"
echo "Seeds: ${#SEEDS[@]}"
echo "Total baseline runs: $((${#TASKS[@]} * ${#SEEDS[@]}))"
echo "========================================"

mkdir -p "${EXPERIMENT_DIR}/logs_paper_matching"

LAUNCHED=0

for task_spec in "${TASKS[@]}"; do
    IFS=':' read -r TASK_NAME TASK_ID <<< "$task_spec"

    for SEED in "${SEEDS[@]}"; do
        SESSION_NAME="${TASK_NAME}_baseline_seed${SEED}"
        LOG_FILE="${EXPERIMENT_DIR}/logs_paper_matching/${SESSION_NAME}.log"

        # Skip if already running
        if pgrep -f "session=${SESSION_NAME}" > /dev/null 2>&1; then
            echo "[SKIP] $SESSION_NAME already running"
            continue
        fi

        # Skip if already completed
        if [[ -f "$LOG_FILE" ]] && grep -q "Training completed" "$LOG_FILE" 2>/dev/null; then
            echo "[SKIP] $SESSION_NAME already completed"
            continue
        fi

        echo "[LAUNCH] $SESSION_NAME (batch=$BATCH_SIZE)"

        nohup bash "${SCRIPT_DIR}/run_paper_matching.sh" \
            --task "$TASK_NAME" \
            --task_id "$TASK_ID" \
            --policy baseline \
            --seed "$SEED" \
            --batch_size "$BATCH_SIZE" \
            > "$LOG_FILE" 2>&1 &

        LAUNCHED=$((LAUNCHED + 1))
        sleep 3
    done
done

echo ""
echo "========================================"
echo "Launched $LAUNCHED baseline experiments"
echo "========================================"
