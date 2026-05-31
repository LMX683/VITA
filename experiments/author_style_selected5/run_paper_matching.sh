#!/usr/bin/env bash
# =============================================================================
# Paper-Matching Training Script for VITA Selected-5 Experiments
# =============================================================================
# Reproduces VITA paper results with paper-matching configuration:
#   - 25K-50K training steps (paper uses 25K for most tasks)
#   - 3 seeds (0, 1, 2)
#   - Eval every 200 steps (paper: eval every 200 steps)
#   - 50 evaluation episodes (paper: 50 episodes)
#   - After baseline completes for a task, simultaneously run condinst and vlsource
#
# Usage:
#   bash run_paper_matching.sh --task hook_package --task_id 2 --policy baseline --seed 0
#   bash run_paper_matching.sh --task hook_package --task_id 2 --policy condinst --seed 0
#   bash run_paper_matching.sh --task hook_package --task_id 2 --policy vlsource --seed 0
#
# Task ID mapping:
#   hook_package:      2
#   slot_insertion:    4
#   thread_needle:     5
#   robomimic_can:     6
#   robomimic_square:  7
# =============================================================================

set -euo pipefail

# ---------------------------------------------------------------------------
# Paper-matching defaults
# ---------------------------------------------------------------------------
TASK=""
TASK_ID=""
POLICY=""
SEED=0
TRAIN_STEPS=25000
EVAL_FREQ=200
CHECKPOINT_FREQ=5000
BATCH_SIZE=64
NUM_WORKERS=8
DEVICE="cuda:0"
EVAL_N_EPISODES=50
EVAL_N_ENVS=5

# ---------------------------------------------------------------------------
# Parse arguments
# ---------------------------------------------------------------------------
while [[ $# -gt 0 ]]; do
    case $1 in
        --task)       TASK="$2"; shift 2 ;;
        --task_id)    TASK_ID="$2"; shift 2 ;;
        --policy)     POLICY="$2"; shift 2 ;;
        --seed)       SEED="$2"; shift 2 ;;
        --train_steps) TRAIN_STEPS="$2"; shift 2 ;;
        --batch_size) BATCH_SIZE="$2"; shift 2 ;;
        --device)     DEVICE="$2"; shift 2 ;;
        *) echo "Unknown option: $1"; exit 1 ;;
    esac
done

if [[ -z "$TASK" || -z "$TASK_ID" || -z "$POLICY" ]]; then
    echo "Usage: $0 --task <task> --task_id <id> --policy <baseline|condinst|vlsource> [--seed <seed>] [--train_steps <steps>] [--batch_size <size>] [--device <device>]"
    echo ""
    echo "Task ID mapping:"
    echo "  hook_package:      2"
    echo "  slot_insertion:    4"
    echo "  thread_needle:     5"
    echo "  robomimic_can:     6"
    echo "  robomimic_square:  7"
    exit 1
fi

# ---------------------------------------------------------------------------
# Map policy to branch and config
# ---------------------------------------------------------------------------
POLICY_LOWER=$(echo "$POLICY" | tr '[:upper:]' '[:lower:]')
case $POLICY_LOWER in
    baseline)  BRANCH="vita-baseline"; CONFIG="baseline" ;;
    condinst)  BRANCH="vita-condinst"; CONFIG="condinst" ;;
    vlsource)  BRANCH="vita-vlsource"; CONFIG="vlsource" ;;
    *) echo "Unknown policy: $POLICY"; exit 1 ;;
esac

# ---------------------------------------------------------------------------
# Paths
# ---------------------------------------------------------------------------
PROJECT_DIR="/opt/data/lmx/VLA/VITA"
EXPERIMENT_DIR="${PROJECT_DIR}/experiments/author_style_selected5"
RUNS_DIR="${EXPERIMENT_DIR}/runs_paper_matching/${TASK}"
LOGS_DIR="${EXPERIMENT_DIR}/logs_paper_matching"
RESULTS_DIR="${EXPERIMENT_DIR}/results_paper_matching/${TASK}"
SESSION_NAME="${TASK}_${POLICY}_seed${SEED}"
RUN_DIR="${RUNS_DIR}/${SESSION_NAME}"
LOG_FILE="${LOGS_DIR}/${SESSION_NAME}.log"

mkdir -p "$RUNS_DIR" "$LOGS_DIR" "$RESULTS_DIR" "$RUN_DIR"

# ---------------------------------------------------------------------------
# Environment
# ---------------------------------------------------------------------------
export FLARE_DATASETS_DIR="${PROJECT_DIR}/gym-av-aloha/outputs"
PYTHON="/opt/data/lmx/miniconda3/envs/vita/bin/python"

echo "========================================"
echo "Paper-Matching VITA Training"
echo "========================================"
echo "Task:     $TASK (task_id=$TASK_ID)"
echo "Policy:   $POLICY (branch=$BRANCH, config=$CONFIG)"
echo "Seed:     $SEED"
echo "Steps:    $TRAIN_STEPS (paper: 25K-50K)"
echo "Batch:    $BATCH_SIZE (reduced for parallel runs)"
echo "Eval:     every $EVAL_FREQ steps, $EVAL_N_EPISODES episodes"
echo "Device:   $DEVICE"
echo "Run dir:  $RUN_DIR"
echo "Log file: $LOG_FILE"
echo "========================================"

# ---------------------------------------------------------------------------
# Git info
# ---------------------------------------------------------------------------
cd "$PROJECT_DIR"
GIT_COMMIT=$(git rev-parse HEAD 2>/dev/null || echo "unknown")
GIT_BRANCH=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "unknown")

# ---------------------------------------------------------------------------
# Record metadata
# ---------------------------------------------------------------------------
cat > "$RUN_DIR/experiment_metadata.json" <<EOF
{
    "task": "$TASK",
    "task_id": $TASK_ID,
    "policy": "$POLICY",
    "branch": "$BRANCH",
    "git_commit": "$GIT_COMMIT",
    "git_branch": "$GIT_BRANCH",
    "seed": $SEED,
    "train_steps": $TRAIN_STEPS,
    "eval_freq": $EVAL_FREQ,
    "checkpoint_freq": $CHECKPOINT_FREQ,
    "batch_size": $BATCH_SIZE,
    "batch_size": $BATCH_SIZE,
    "eval_n_episodes": $EVAL_N_EPISODES,
    "eval_n_envs": $EVAL_N_ENVS,
    "device": "$DEVICE",
    "run_dir": "$RUN_DIR",
    "log_file": "$LOG_FILE",
    "paper_matching": true
}
EOF

# ---------------------------------------------------------------------------
# Build and run command
# ---------------------------------------------------------------------------

CMD="$PYTHON -m flare.train \\
    policy=$CONFIG \\
    task=$TASK \\
    session=$SESSION_NAME \\
    seed=$SEED \\
    device=$DEVICE \\
    train.steps=$TRAIN_STEPS \\
    train.batch_size=$BATCH_SIZE \\
    train.num_workers=$NUM_WORKERS \\
    val.val_offline_freq=$EVAL_FREQ \\
    val.val_online_freq=0 \\
    val.eval_n_episodes=$EVAL_N_EPISODES \\
    val.eval_n_envs=$EVAL_N_ENVS \\
    train.save_freq=$CHECKPOINT_FREQ \\
    wandb.enable=false"

if [[ "$POLICY_LOWER" != "baseline" ]]; then
    CMD="$CMD \\
    policy.task_id=$TASK_ID"
fi

echo "Command:"
echo "$CMD"
echo ""

# Save command
echo "$CMD" > "$RUN_DIR/train_command.sh"
chmod +x "$RUN_DIR/train_command.sh"

# Run training
eval "$CMD" 2>&1 | tee "$LOG_FILE"

echo ""
echo "Training completed!"
echo "Log saved: $LOG_FILE"
