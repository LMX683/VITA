#!/usr/bin/env bash
# =============================================================================
# Launch paper-matching experiments for a single task (all policies, all seeds)
# =============================================================================
# After baseline completes, automatically launches condinst and vlsource.
#
# Usage:
#   bash launch_task_paper_matching.sh --task hook_package --task_id 2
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
    exit 1
fi

SEEDS=(0 1 2)
POLICIES=("baseline" "condinst" "vlsource")

echo "========================================"
echo "Launching Paper-Matching for $TASK"
echo "========================================"

mkdir -p "${EXPERIMENT_DIR}/logs_paper_matching"

for SEED in "${SEEDS[@]}"; do
    for POLICY in "${POLICIES[@]}"; do
        SESSION_NAME="${TASK}_${POLICY}_seed${SEED}"
        LOG_FILE="${EXPERIMENT_DIR}/logs_paper_matching/${SESSION_NAME}.log"

        # Skip if already running
        if pgrep -f "session=${SESSION_NAME}" > /dev/null 2>&1; then
            echo "  [SKIP] $SESSION_NAME already running"
            continue
        fi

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

        sleep 2
    done
done

echo ""
echo "Launched all experiments for $TASK"
