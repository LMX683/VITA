#!/usr/bin/env bash
# =============================================================================
# Launch paper-matching experiments sequentially (one at a time)
# =============================================================================
# Runs one experiment at a time to avoid OOM.
#
# Usage:
#   bash launch_sequential_paper_matching.sh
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
POLICIES=("baseline" "condinst" "vlsource")

# Batch size for sequential runs (can be larger since only one runs at a time)
BATCH_SIZE=128
TRAIN_STEPS=25000

echo "========================================"
echo "Launching Sequential Paper-Matching Runs"
echo "========================================"
echo "Batch size: $BATCH_SIZE"
echo "Train steps: $TRAIN_STEPS"
echo "Tasks: ${#TASKS[@]}"
echo "Policies: ${#POLICIES[@]}"
echo "Seeds: ${#SEEDS[@]}"
echo "Total runs: $((${#TASKS[@]} * ${#POLICIES[@]} * ${#SEEDS[@]}))"
echo "========================================"

mkdir -p "${EXPERIMENT_DIR}/logs_paper_matching"

for task_spec in "${TASKS[@]}"; do
    IFS=':' read -r TASK_NAME TASK_ID <<< "$task_spec"

    for POLICY in "${POLICIES[@]}"; do
        for SEED in "${SEEDS[@]}"; do
            SESSION_NAME="${TASK_NAME}_${POLICY}_seed${SEED}"
            LOG_FILE="${EXPERIMENT_DIR}/logs_paper_matching/${SESSION_NAME}.log"

            # Skip if already completed
            if [[ -f "$LOG_FILE" ]] && grep -q "Training completed" "$LOG_FILE" 2>/dev/null; then
                echo "[SKIP] $SESSION_NAME already completed"
                continue
            fi

            echo ""
            echo "========================================"
            echo "Running: $SESSION_NAME"
            echo "========================================"

            bash "${SCRIPT_DIR}/run_paper_matching.sh" \
                --task "$TASK_NAME" \
                --task_id "$TASK_ID" \
                --policy "$POLICY" \
                --seed "$SEED" \
                --batch_size "$BATCH_SIZE" \
                2>&1 | tee "$LOG_FILE"

            echo ""
            echo "========================================"
            echo "Completed: $SESSION_NAME"
            echo "========================================"
        done
    done
done

echo ""
echo "========================================"
echo "All experiments completed!"
echo "========================================"
