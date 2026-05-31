#!/usr/bin/env bash
# =============================================================================
# Author-Style Single-Task Comparison: Evaluation Script
# =============================================================================
# Evaluate the best checkpoint of a specific task + policy combination.
#
# Usage:
#   bash eval_author_style_comparison.sh --task hook_package --policy condinst
# =============================================================================

set -euo pipefail

# Defaults
TASK=""
POLICY=""

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --task)
            TASK="$2"
            shift 2
            ;;
        --policy)
            POLICY="$2"
            shift 2
            ;;
        *)
            echo "Unknown option: $1"
            echo "Usage: $0 --task <task_name> --policy <baseline|condinst|vlsource>"
            exit 1
            ;;
    esac
done

# Validate arguments
if [[ -z "$TASK" || -z "$POLICY" ]]; then
    echo "Usage: $0 --task <task_name> --policy <baseline|condinst|vlsource>"
    exit 1
fi

# Map policy to branch and config
POLICY_LOWER=$(echo "$POLICY" | tr '[:upper:]' '[:lower:]')
case $POLICY_LOWER in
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
    *)
        echo "Unknown policy: $POLICY"
        exit 1
        ;;
esac

# Paths
PROJECT_DIR="/opt/data/lmx/VLA/VITA"
EXPERIMENT_DIR="${PROJECT_DIR}/experiments/author_style_comparison"
RUNS_DIR="${EXPERIMENT_DIR}/runs/${TASK}"
RESULTS_DIR="${EXPERIMENT_DIR}/results/${TASK}"
RUN_DIR="${RUNS_DIR}/${POLICY}_seed0"

# Find best checkpoint
BEST_CKPT=$(find "${RUN_DIR}/checkpoints" -name "*.pt" -type f 2>/dev/null | sort | tail -1 || true)
if [[ -z "${BEST_CKPT}" ]]; then
    echo "ERROR: No checkpoint found in ${RUN_DIR}/checkpoints"
    exit 1
fi
echo "Best checkpoint: ${BEST_CKPT}"

# Switch to branch
cd "$PROJECT_DIR"
git checkout "$BRANCH"

# Build eval command
# Following original VITA eval style: python flare/eval.py policy=<config> task=<task> checkpoint_path=<path>
SESSION_NAME="${POLICY}_seed0"

CMD="python -m flare.eval \
    policy=$CONFIG \
    task=$TASK \
    session=$SESSION_NAME \
    checkpoint_path=$BEST_CKPT \
    device=cuda:0"

echo "Command: $CMD"

# Run eval
mkdir -p "$RESULTS_DIR"
eval "$CMD" > "${RESULTS_DIR}/${POLICY}_seed0_eval.log" 2>&1

# Extract results (placeholder - actual parsing depends on eval output format)
echo "Evaluation complete. Results saved to: ${RESULTS_DIR}/${POLICY}_seed0_eval.log"
