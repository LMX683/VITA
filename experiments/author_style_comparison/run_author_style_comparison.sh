#!/usr/bin/env bash
# =============================================================================
# Author-Style Single-Task Comparison Experiment Runner
# =============================================================================
# Run three VITA variants (baseline, condinst, vlsource) per task.
# Each task is trained independently, following the original VITA authors.
#
# Usage:
#   bash run_author_style_comparison.sh --task hook_package --task_id 2 --policy baseline
#   bash run_author_style_comparison.sh --task hook_package --task_id 2 --policy condinst
#   bash run_author_style_comparison.sh --task hook_package --task_id 2 --policy vlsource
# =============================================================================

set -euo pipefail

# Defaults
TASK=""
TASK_ID=""
POLICY=""
SEED=0
TRAIN_STEPS=50000
EVAL_FREQ=5000
CHECKPOINT_FREQ=5000
BATCH_SIZE=128
NUM_WORKERS=16
DEVICE="cuda:0"

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --task)       TASK="$2"; shift 2 ;;
        --task_id)    TASK_ID="$2"; shift 2 ;;
        --policy)     POLICY="$2"; shift 2 ;;
        --seed)       SEED="$2"; shift 2 ;;
        --train_steps) TRAIN_STEPS="$2"; shift 2 ;;
        --device)     DEVICE="$2"; shift 2 ;;
        *) echo "Unknown option: $1"; exit 1 ;;
    esac
done

if [[ -z "$TASK" || -z "$TASK_ID" || -z "$POLICY" ]]; then
    echo "Usage: $0 --task <task> --task_id <id> --policy <baseline|condinst|vlsource>"
    echo "Task IDs: 0=pusht 1=cube_transfer 2=hook_package 3=pour_test_tube 4=slot_insertion 5=thread_needle 6=robomimic_can 7=robomimic_square"
    exit 1
fi

# Map policy to branch and config
POLICY_LOWER=$(echo "$POLICY" | tr '[:upper:]' '[:lower:]')
case $POLICY_LOWER in
    baseline)  BRANCH="vita-baseline"; CONFIG="baseline" ;;
    condinst)  BRANCH="vita-condinst"; CONFIG="condinst" ;;
    vlsource)  BRANCH="vita-vlsource"; CONFIG="vlsource" ;;
    *) echo "Unknown policy: $POLICY"; exit 1 ;;
esac

# Paths
PROJECT_DIR="/opt/data/lmx/VLA/VITA"
EXPERIMENT_DIR="${PROJECT_DIR}/experiments/author_style_comparison"
RUNS_DIR="${EXPERIMENT_DIR}/runs/${TASK}"
LOGS_DIR="${EXPERIMENT_DIR}/logs/${TASK}"
RUN_DIR="${RUNS_DIR}/${POLICY}_seed${SEED}"
LOG_FILE="${LOGS_DIR}/${POLICY}_seed${SEED}.log"

# Auto-append timestamp if directory already exists with content
if [[ -d "$RUN_DIR" && -n "$(ls -A "$RUN_DIR" 2>/dev/null)" ]]; then
    TIMESTAMP=$(date +%Y%m%d_%H%M%S)
    RUN_DIR="${RUN_DIR}_${TIMESTAMP}"
    LOG_FILE="${LOG_FILE}_${TIMESTAMP}"
    echo "Existing run directory found. Using: $RUN_DIR"
fi

# Environment
export FLARE_DATASETS_DIR="${PROJECT_DIR}/gym-av-aloha/outputs"
PYTHON="/opt/data/lmx/miniconda3/envs/vita/bin/python"

echo "========================================"
echo "Author-Style Single-Task Training"
echo "========================================"
echo "Task: $TASK (task_id=$TASK_ID)"
echo "Policy: $POLICY (branch=$BRANCH, config=$CONFIG)"
echo "Seed: $SEED"
echo "Train Steps: $TRAIN_STEPS"
echo "Device: $DEVICE"
echo "Python: $PYTHON"
echo "FLARE_DATASETS_DIR: $FLARE_DATASETS_DIR"
echo "Run dir: $RUN_DIR"
echo ""

# Create directories
mkdir -p "$RUNS_DIR" "$LOGS_DIR" "$RUN_DIR"

# Switch to branch
cd "$PROJECT_DIR"
echo "Switching to branch: $BRANCH"
git checkout "$BRANCH"

# Record git info
GIT_COMMIT=$(git rev-parse HEAD)
GIT_BRANCH=$(git rev-parse --abbrev-ref HEAD)

# Record experiment metadata
cat > "$RUN_DIR/experiment_metadata.json" <<EOF
{
    "task": "$TASK",
    "task_id": $TASK_ID,
    "policy": "$POLICY",
    "branch": "$BRANCH",
    "commit": "$GIT_COMMIT",
    "seed": $SEED,
    "train_steps": $TRAIN_STEPS,
    "eval_freq": $EVAL_FREQ,
    "checkpoint_freq": $CHECKPOINT_FREQ,
    "batch_size": $BATCH_SIZE,
    "device": "$DEVICE",
    "python": "$PYTHON",
    "run_dir": "$RUN_DIR",
    "log_file": "$LOG_FILE"
}
EOF

# Record environment info
$PYTHON --version > "$RUN_DIR/environment.txt" 2>&1
nvidia-smi >> "$RUN_DIR/environment.txt" 2>&1 || true
echo "Git branch: $GIT_BRANCH" >> "$RUN_DIR/environment.txt"
echo "Git commit: $GIT_COMMIT" >> "$RUN_DIR/environment.txt"
echo "FLARE_DATASETS_DIR: $FLARE_DATASETS_DIR" >> "$RUN_DIR/environment.txt"
echo "Python: $PYTHON" >> "$RUN_DIR/environment.txt"

# Build training command
# Following original VITA author style: python flare/train.py policy=<config> task=<task>
SESSION_NAME="${POLICY}_seed${SEED}"

CMD="$PYTHON -m flare.train \
    policy=$CONFIG \
    task=$TASK \
    session=$SESSION_NAME \
    seed=$SEED \
    device=$DEVICE \
    train.steps=$TRAIN_STEPS \
    train.batch_size=$BATCH_SIZE \
    train.num_workers=$NUM_WORKERS \
    val.val_offline_freq=$EVAL_FREQ \
    val.val_online_freq=0 \
    train.save_freq=$CHECKPOINT_FREQ \
    wandb.enable=false"

# Add task_id override for condinst/vlsource
if [[ "$POLICY_LOWER" != "baseline" ]]; then
    CMD="$CMD policy.task_id=$TASK_ID"
fi

echo "Command: $CMD"
echo "Log: $LOG_FILE"
echo ""

# Save command for reference
echo "$CMD" > "$RUN_DIR/train_command.sh"
chmod +x "$RUN_DIR/train_command.sh"

# Start training (foreground - wait for completion)
echo "Starting training..."
$PYTHON -m flare.train \
    policy=$CONFIG \
    task=$TASK \
    session=$SESSION_NAME \
    seed=$SEED \
    device=$DEVICE \
    train.steps=$TRAIN_STEPS \
    train.batch_size=$BATCH_SIZE \
    train.num_workers=$NUM_WORKERS \
    val.val_offline_freq=$EVAL_FREQ \
    val.val_online_freq=0 \
    train.save_freq=$CHECKPOINT_FREQ \
    wandb.enable=false \
    $(if [[ "$POLICY_LOWER" != "baseline" ]]; then echo "policy.task_id=$TASK_ID"; fi) \
    2>&1 | tee "$LOG_FILE"

echo "Training completed!"
echo "Log saved: $LOG_FILE"
echo "Checkpoints in: flare_outputs/*"