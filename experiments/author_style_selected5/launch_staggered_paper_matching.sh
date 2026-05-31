#!/usr/bin/env bash
# =============================================================================
# Launch 2 tasks in parallel with staggered start
# =============================================================================
# Launches 2 tasks simultaneously, each with one seed.
# After both complete, launches the next 2.
#
# Usage:
#   bash launch_staggered_paper_matching.sh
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

# Batch size for parallel runs
BATCH_SIZE=64
TRAIN_STEPS=25000

echo "========================================"
echo "Launching Staggered Paper-Matching Runs"
echo "========================================"
echo "Batch size: $BATCH_SIZE"
echo "Train steps: $TRAIN_STEPS"
echo "Tasks: ${#TASKS[@]}"
echo "Policies: ${#POLICIES[@]}"
echo "Seeds: ${#SEEDS[@]}"
echo "Total runs: $((${#TASKS[@]} * ${#POLICIES[@]} * ${#SEEDS[@]}))"
echo "========================================"

mkdir -p "${EXPERIMENT_DIR}/logs_paper_matching"

# Build list of all runs
RUNS=()
for task_spec in "${TASKS[@]}"; do
    IFS=':' read -r TASK_NAME TASK_ID <<< "$task_spec"
    for POLICY in "${POLICIES[@]}"; do
        for SEED in "${SEEDS[@]}"; do
            RUNS+=("$TASK_NAME:$TASK_ID:$POLICY:$SEED")
        done
    done
done

TOTAL_RUNS=${#RUNS[@]}
CURRENT=0

# Launch 2 at a time
for ((i=0; i<TOTAL_RUNS; i+=2)); do
    # Parse first run
    IFS=':' read -r TASK_NAME1 TASK_ID1 POLICY1 SEED1 <<< "${RUNS[$i]}"
    SESSION_NAME1="${TASK_NAME1}_${POLICY1}_seed${SEED1}"
    LOG_FILE1="${EXPERIMENT_DIR}/logs_paper_matching/${SESSION_NAME1}.log"

    # Check if first run is already completed
    if [[ -f "$LOG_FILE1" ]] && grep -q "Training completed" "$LOG_FILE1" 2>/dev/null; then
        echo "[SKIP] $SESSION_NAME1 already completed"
    else
        echo ""
        echo "========================================"
        echo "Launching: $SESSION_NAME1"
        echo "========================================"
        nohup bash "${SCRIPT_DIR}/run_paper_matching.sh" \
            --task "$TASK_NAME1" \
            --task_id "$TASK_ID1" \
            --policy "$POLICY1" \
            --seed "$SEED1" \
            --batch_size "$BATCH_SIZE" \
            > "$LOG_FILE1" 2>&1 &
        PID1=$!
        echo "  PID: $PID1"
    fi

    # Parse second run (if exists)
    if ((i+1 < TOTAL_RUNS)); then
        IFS=':' read -r TASK_NAME2 TASK_ID2 POLICY2 SEED2 <<< "${RUNS[$((i+1))]}"
        SESSION_NAME2="${TASK_NAME2}_${POLICY2}_seed${SEED2}"
        LOG_FILE2="${EXPERIMENT_DIR}/logs_paper_matching/${SESSION_NAME2}.log"

        # Check if second run is already completed
        if [[ -f "$LOG_FILE2" ]] && grep -q "Training completed" "$LOG_FILE2" 2>/dev/null; then
            echo "[SKIP] $SESSION_NAME2 already completed"
        else
            echo ""
            echo "========================================"
            echo "Launching: $SESSION_NAME2"
            echo "========================================"
            nohup bash "${SCRIPT_DIR}/run_paper_matching.sh" \
                --task "$TASK_NAME2" \
                --task_id "$TASK_ID2" \
                --policy "$POLICY2" \
                --seed "$SEED2" \
                --batch_size "$BATCH_SIZE" \
                > "$LOG_FILE2" 2>&1 &
            PID2=$!
            echo "  PID: $PID2"
        fi
    fi

    # Wait for both to complete
    echo ""
    echo "Waiting for tasks to complete..."
    if [[ -n "${PID1:-}" ]]; then
        wait "$PID1" 2>/dev/null || true
    fi
    if [[ -n "${PID2:-}" ]]; then
        wait "$PID2" 2>/dev/null || true
    fi
    echo "Tasks completed!"
done

echo ""
echo "========================================"
echo "All experiments completed!"
echo "========================================"
