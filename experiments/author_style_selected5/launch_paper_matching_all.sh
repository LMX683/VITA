#!/usr/bin/env bash
# =============================================================================
# Launch all paper-matching experiments for VITA Selected-5
# =============================================================================
# Runs all 5 tasks x 3 policies x 3 seeds with paper-matching configuration.
# After baseline completes for a task, simultaneously launches condinst and vlsource.
#
# Usage:
#   bash launch_paper_matching_all.sh
# =============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="/opt/data/lmx/VLA/VITA"
EXPERIMENT_DIR="${PROJECT_DIR}/experiments/author_style_selected5"

# Task configurations
# Format: "task_name:task_id"
TASKS=(
    "hook_package:2"
    "slot_insertion:4"
    "thread_needle:5"
    "robomimic_can:6"
    "robomimic_square:7"
)

POLICIES=("baseline" "condinst" "vlsource")
SEEDS=(0 1 2)

echo "========================================"
echo "Launching Paper-Matching Experiments"
echo "========================================"
echo "Tasks:    ${#TASKS[@]}"
echo "Policies: ${#POLICIES[@]}"
echo "Seeds:    ${#SEEDS[@]}"
echo "Total:    $((${#TASKS[@]} * ${#POLICIES[@]} * ${#SEEDS[@]})) runs"
echo "========================================"

# Track launched processes
LAUNCHED=0

for task_spec in "${TASKS[@]}"; do
    IFS=':' read -r TASK_NAME TASK_ID <<< "$task_spec"

    echo ""
    echo "--- Task: $TASK_NAME (id=$TASK_ID) ---"

    for POLICY in "${POLICIES[@]}"; do
        for SEED in "${SEEDS[@]}"; do
            SESSION_NAME="${TASK_NAME}_${POLICY}_seed${SEED}"
            LOG_FILE="${EXPERIMENT_DIR}/logs_paper_matching/${SESSION_NAME}.log"

            # Check if already running
            if pgrep -f "session=${SESSION_NAME}" > /dev/null 2>&1; then
                echo "  [SKIP] $SESSION_NAME already running"
                continue
            fi

            # Check if already completed
            if [[ -f "$LOG_FILE" ]] && grep -q "Training completed" "$LOG_FILE" 2>/dev/null; then
                echo "  [SKIP] $SESSION_NAME already completed"
                continue
            fi

            echo "  [LAUNCH] $SESSION_NAME"

            mkdir -p "${EXPERIMENT_DIR}/logs_paper_matching"

            nohup bash "${SCRIPT_DIR}/run_paper_matching.sh" \
                --task "$TASK_NAME" \
                --task_id "$TASK_ID" \
                --policy "$POLICY" \
                --seed "$SEED" \
                > "$LOG_FILE" 2>&1 &

            LAUNCHED=$((LAUNCHED + 1))

            # Limit concurrent runs to avoid overwhelming the system
            # Wait a bit between launches
            sleep 2
        done
    done
done

echo ""
echo "========================================"
echo "Launched $LAUNCHED new experiments"
echo "========================================"
