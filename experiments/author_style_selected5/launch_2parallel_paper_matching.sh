#!/usr/bin/env bash
# =============================================================================
# Launch 2 parallel experiments for 4 tasks with paper-matching config
# =============================================================================
# Runs 2 experiments at a time to utilize 69GB GPU memory.
# Paper config: 25K steps, 3 seeds, eval every 200 steps, 50 episodes.
#
# Usage:
#   bash launch_2parallel_paper_matching.sh
# =============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="/opt/data/lmx/VLA/VITA"
EXPERIMENT_DIR="${PROJECT_DIR}/experiments/author_style_selected5"

# 4 tasks (robomimic_can excluded - already 100% success)
TASKS=(
    "hook_package:2"
    "slot_insertion:4"
    "thread_needle:5"
    "robomimic_square:7"
)

SEEDS=(0 1 2)
POLICIES=("baseline" "condinst" "vlsource")

# Batch size for 2 parallel runs
BATCH_SIZE=64
TRAIN_STEPS=25000

echo "========================================"
echo "Launching 2-Parallel Paper-Matching"
echo "========================================"
echo "Tasks: hook_package, slot_insertion, thread_needle, robomimic_square"
echo "Batch size: $BATCH_SIZE"
echo "Train steps: $TRAIN_STEPS"
echo "Seeds: ${SEEDS[@]}"
echo "Policies: ${POLICIES[@]}"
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
echo "Total runs: $TOTAL_RUNS"
echo ""

# Launch 2 at a time
for ((i=0; i<TOTAL_RUNS; i+=2)); do
    echo "========================================"
    echo "Batch $((i/2+1)) of $((TOTAL_RUNS/2))"
    echo "========================================"

    # Parse and launch first run
    IFS=':' read -r TASK_NAME1 TASK_ID1 POLICY1 SEED1 <<< "${RUNS[$i]}"
    SESSION_NAME1="${TASK_NAME1}_${POLICY1}_seed${SEED1}"
    LOG_FILE1="${EXPERIMENT_DIR}/logs_paper_matching/${SESSION_NAME1}.log"

    if [[ -f "$LOG_FILE1" ]] && grep -q "Training completed" "$LOG_FILE1" 2>/dev/null; then
        echo "[SKIP] $SESSION_NAME1 already completed"
        PID1=""
    else
        echo "[LAUNCH] $SESSION_NAME1"
        nohup bash "${SCRIPT_DIR}/run_paper_matching.sh" \
            --task "$TASK_NAME1" \
            --task_id "$TASK_ID1" \
            --policy "$POLICY1" \
            --seed "$SEED1" \
            --batch_size "$BATCH_SIZE" \
            > "$LOG_FILE1" 2>&1 &
        PID1=$!
        sleep 5
    fi

    # Parse and launch second run (if exists)
    PID2=""
    if ((i+1 < TOTAL_RUNS)); then
        IFS=':' read -r TASK_NAME2 TASK_ID2 POLICY2 SEED2 <<< "${RUNS[$((i+1))]}"
        SESSION_NAME2="${TASK_NAME2}_${POLICY2}_seed${SEED2}"
        LOG_FILE2="${EXPERIMENT_DIR}/logs_paper_matching/${SESSION_NAME2}.log"

        if [[ -f "$LOG_FILE2" ]] && grep -q "Training completed" "$LOG_FILE2" 2>/dev/null; then
            echo "[SKIP] $SESSION_NAME2 already completed"
        else
            echo "[LAUNCH] $SESSION_NAME2"
            nohup bash "${SCRIPT_DIR}/run_paper_matching.sh" \
                --task "$TASK_NAME2" \
                --task_id "$TASK_ID2" \
                --policy "$POLICY2" \
                --seed "$SEED2" \
                --batch_size "$BATCH_SIZE" \
                > "$LOG_FILE2" 2>&1 &
            PID2=$!
        fi
    fi

    # Wait for both to complete
    echo ""
    echo "Waiting for current batch to complete..."
    if [[ -n "${PID1:-}" ]]; then
        wait "$PID1" 2>/dev/null || echo "Process $PID1 ended"
    fi
    if [[ -n "${PID2:-}" ]]; then
        wait "$PID2" 2>/dev/null || echo "Process $PID2 ended"
    fi
    echo "Batch completed!"
    echo ""
done

echo "========================================"
echo "All experiments completed!"
echo "========================================"
