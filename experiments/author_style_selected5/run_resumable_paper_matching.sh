#!/usr/bin/env bash
# =============================================================================
# Resumable VITA Paper-Matching Runner
# =============================================================================
# Starts one VITA run with a stable session name and automatically resumes from
# the latest valid checkpoint for that same session. In --watch mode, a crashed
# or preempted run is restarted until it reaches the requested train.steps.
#
# Usage:
#   bash run_resumable_paper_matching.sh --task thread_needle --task_id 5 --policy baseline --seed 0 --watch
#   bash run_resumable_paper_matching.sh --task robomimic_square --task_id 7 --policy condinst --seed 1 --device cuda:0
# =============================================================================

set -euo pipefail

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
SESSION_NAME=""
WATCH=false
DRY_RUN=false
MAX_RESTARTS=0
RESTART_SLEEP=120

VLA_DIR="/opt/data/lmx/VLA"
PROJECT_DIR="${VLA_DIR}/VITA"
EXPERIMENT_DIR="${PROJECT_DIR}/experiments/author_style_selected5"
PYTHON="/opt/data/lmx/miniconda3/envs/vita/bin/python"

usage() {
    cat <<EOF
Usage: $0 --task <task> --task_id <id> --policy <baseline|condinst|vlsource> [options]

Options:
  --seed <n>              Default: 0
  --train_steps <n>       Default: 25000
  --batch_size <n>        Default: 64
  --num_workers <n>       Default: 8
  --device <cuda:n>       Default: cuda:0
  --session <name>        Default: <task>_<policy>_seed<seed>
  --dry_run               Print the resolved command and exit
  --watch                 Restart forever until target step is reached
  --max_restarts <n>      Restart limit in watch mode; 0 means unlimited
  --restart_sleep <sec>   Default: 120
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --task) TASK="$2"; shift 2 ;;
        --task_id) TASK_ID="$2"; shift 2 ;;
        --policy) POLICY="$2"; shift 2 ;;
        --seed) SEED="$2"; shift 2 ;;
        --train_steps) TRAIN_STEPS="$2"; shift 2 ;;
        --batch_size) BATCH_SIZE="$2"; shift 2 ;;
        --num_workers) NUM_WORKERS="$2"; shift 2 ;;
        --device) DEVICE="$2"; shift 2 ;;
        --session) SESSION_NAME="$2"; shift 2 ;;
        --dry_run) DRY_RUN=true; shift ;;
        --watch) WATCH=true; shift ;;
        --max_restarts) MAX_RESTARTS="$2"; shift 2 ;;
        --restart_sleep) RESTART_SLEEP="$2"; shift 2 ;;
        -h|--help) usage; exit 0 ;;
        *) echo "Unknown option: $1"; usage; exit 1 ;;
    esac
done

if [[ -z "$TASK" || -z "$TASK_ID" || -z "$POLICY" ]]; then
    usage
    exit 1
fi

POLICY_LOWER=$(echo "$POLICY" | tr '[:upper:]' '[:lower:]')
case "$POLICY_LOWER" in
    baseline) CONFIG="baseline" ;;
    condinst) CONFIG="condinst" ;;
    vlsource) CONFIG="vlsource" ;;
    *) echo "Unknown policy: $POLICY"; exit 1 ;;
esac

if [[ -z "$SESSION_NAME" ]]; then
    SESSION_NAME="${TASK}_${POLICY_LOWER}_seed${SEED}"
fi

TASK_CONFIG="${PROJECT_DIR}/flare/configs/task/${TASK}.yaml"
if [[ ! -f "$TASK_CONFIG" ]]; then
    echo "Task config not found: $TASK_CONFIG"
    exit 1
fi

TASK_OUTPUT_NAME=$(
    awk '
        /^task:/ { in_task=1; next }
        in_task && /^[^[:space:]]/ { in_task=0 }
        in_task && /^[[:space:]]+name:/ { print $2; exit }
    ' "$TASK_CONFIG"
)

if [[ -z "$TASK_OUTPUT_NAME" ]]; then
    echo "Could not read task.name from $TASK_CONFIG"
    exit 1
fi

RUNS_DIR="${EXPERIMENT_DIR}/runs_resumable/${TASK}"
LOGS_DIR="${EXPERIMENT_DIR}/logs_resumable"
RUN_DIR="${RUNS_DIR}/${SESSION_NAME}"
WRAPPER_LOG="${LOGS_DIR}/${SESSION_NAME}.wrapper.log"
TRAIN_LOG="${LOGS_DIR}/${SESSION_NAME}.train.log"
OUTPUT_DIR="${VLA_DIR}/flare_outputs/${TASK_OUTPUT_NAME}/vita/${SESSION_NAME}"
CHECKPOINT_DIR="${OUTPUT_DIR}/checkpoints"

if [[ "$DRY_RUN" != true ]]; then
    mkdir -p "$RUN_DIR" "$LOGS_DIR" "$CHECKPOINT_DIR"
fi

export FLARE_DATASETS_DIR="${PROJECT_DIR}/gym-av-aloha/outputs"

latest_checkpoint() {
    find "$CHECKPOINT_DIR" -maxdepth 1 -type d -name 'step_*' 2>/dev/null \
        | while read -r ckpt; do
            if [[ -f "$ckpt/training_state.pt" ]] && { [[ -f "$ckpt/model.safetensors" ]] || [[ -f "$ckpt/pytorch_model.bin" ]]; }; then
                printf '%s\n' "$ckpt"
            fi
        done \
        | sort -V \
        | tail -n 1
}

checkpoint_step() {
    local ckpt="$1"
    basename "$ckpt" | sed -E 's/^step_0*([0-9]+)$/\1/'
}

target_reached() {
    local ckpt
    ckpt=$(latest_checkpoint || true)
    [[ -n "$ckpt" ]] || return 1
    local step
    step=$(checkpoint_step "$ckpt")
    [[ "$step" =~ ^[0-9]+$ ]] && (( step >= TRAIN_STEPS ))
}

write_metadata() {
    local ckpt="${1:-}"
    {
        echo "{"
        echo "  \"task\": \"$TASK\","
        echo "  \"task_output_name\": \"$TASK_OUTPUT_NAME\","
        echo "  \"task_id\": $TASK_ID,"
        echo "  \"policy\": \"$POLICY_LOWER\","
        echo "  \"seed\": $SEED,"
        echo "  \"session\": \"$SESSION_NAME\","
        echo "  \"train_steps\": $TRAIN_STEPS,"
        echo "  \"eval_freq\": $EVAL_FREQ,"
        echo "  \"checkpoint_freq\": $CHECKPOINT_FREQ,"
        echo "  \"batch_size\": $BATCH_SIZE,"
        echo "  \"num_workers\": $NUM_WORKERS,"
        echo "  \"device\": \"$DEVICE\","
        echo "  \"output_dir\": \"$OUTPUT_DIR\","
        echo "  \"checkpoint_dir\": \"$CHECKPOINT_DIR\","
        echo "  \"latest_checkpoint_at_launch\": \"${ckpt}\""
        echo "}"
    } > "${RUN_DIR}/experiment_metadata.json"
}

run_once() {
    local ckpt
    ckpt=$(latest_checkpoint || true)

    local cmd=(
        "$PYTHON" -m flare.train
        "policy=$CONFIG"
        "task=$TASK"
        "session=$SESSION_NAME"
        "seed=$SEED"
        "device=$DEVICE"
        "train.steps=$TRAIN_STEPS"
        "train.batch_size=$BATCH_SIZE"
        "train.num_workers=$NUM_WORKERS"
        "val.val_offline_freq=$EVAL_FREQ"
        "val.val_online_freq=0"
        "val.eval_n_episodes=$EVAL_N_EPISODES"
        "val.eval_n_envs=$EVAL_N_ENVS"
        "train.save_freq=$CHECKPOINT_FREQ"
        "wandb.enable=false"
    )

    if [[ "$POLICY_LOWER" != "baseline" ]]; then
        cmd+=("policy.task_id=$TASK_ID")
    fi

    if [[ -n "$ckpt" ]]; then
        cmd+=("resume=true" "checkpoint_path=$ckpt")
    fi

    if [[ "$DRY_RUN" == true ]]; then
        {
            echo "========================================"
            echo "Resumable VITA Training"
            echo "Time:       $(date '+%Y-%m-%d %H:%M:%S')"
            echo "Task:       $TASK -> $TASK_OUTPUT_NAME"
            echo "Policy:     $POLICY_LOWER"
            echo "Seed:       $SEED"
            echo "Session:    $SESSION_NAME"
            echo "Output:     $OUTPUT_DIR"
            echo "Checkpoint: ${ckpt:-<none; starting from scratch>}"
            echo "Command:    ${cmd[*]}"
            echo "========================================"
        }
        return 0
    fi

    write_metadata "$ckpt"

    {
        echo "========================================"
        echo "Resumable VITA Training"
        echo "Time:       $(date '+%Y-%m-%d %H:%M:%S')"
        echo "Task:       $TASK -> $TASK_OUTPUT_NAME"
        echo "Policy:     $POLICY_LOWER"
        echo "Seed:       $SEED"
        echo "Session:    $SESSION_NAME"
        echo "Output:     $OUTPUT_DIR"
        echo "Checkpoint: ${ckpt:-<none; starting from scratch>}"
        echo "Command:    ${cmd[*]}"
        echo "========================================"
    } | tee -a "$WRAPPER_LOG"

    printf '%q ' "${cmd[@]}" > "${RUN_DIR}/last_train_command.sh"
    printf '\n' >> "${RUN_DIR}/last_train_command.sh"
    chmod +x "${RUN_DIR}/last_train_command.sh"

    cd "$VLA_DIR"
    "${cmd[@]}" 2>&1 | tee -a "$TRAIN_LOG"
}

restart_count=0
while true; do
    if target_reached; then
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] Target step already reached for $SESSION_NAME." | tee -a "$WRAPPER_LOG"
        exit 0
    fi

    set +e
    run_once
    rc=$?
    set -e

    if target_reached; then
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] Target step reached for $SESSION_NAME." | tee -a "$WRAPPER_LOG"
        exit 0
    fi

    if [[ "$WATCH" != true ]]; then
        exit "$rc"
    fi

    restart_count=$((restart_count + 1))
    if (( MAX_RESTARTS > 0 && restart_count > MAX_RESTARTS )); then
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] Restart limit reached ($MAX_RESTARTS)." | tee -a "$WRAPPER_LOG"
        exit "$rc"
    fi

    echo "[$(date '+%Y-%m-%d %H:%M:%S')] Run exited with code $rc; restarting in ${RESTART_SLEEP}s (restart #$restart_count)." | tee -a "$WRAPPER_LOG"
    sleep "$RESTART_SLEEP"
done
