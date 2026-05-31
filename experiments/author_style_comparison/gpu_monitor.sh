#!/usr/bin/env bash
# =============================================================================
# GPU Memory Monitor - Aggressively occupy GPU when memory is free
# =============================================================================
# Usage: bash gpu_monitor.sh [threshold_gb] [check_interval_seconds]
#   threshold_gb: Minimum free GPU memory (in GB) to trigger training (default: 5)
#   check_interval_seconds: How often to check (default: 30)
#
# Example: bash gpu_monitor.sh 5 30
# =============================================================================

set -euo pipefail

# Configuration - LOW threshold to grab GPU aggressively
THRESHOLD_GB="${1:-5}"
INTERVAL="${2:-30}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RUN_SCRIPT="${SCRIPT_DIR}/run_author_style_comparison.sh"
LOG_DIR="${SCRIPT_DIR}/logs"
PID_FILE="${SCRIPT_DIR}/.gpu_monitor.pid"

# Create log directory
mkdir -p "$LOG_DIR"

# Function: Get free GPU memory in GB
get_free_gpu_memory_gb() {
    local free_mb
    free_mb=$(nvidia-smi --query-gpu=memory.free --format=csv,noheader,nounits | head -n1 | tr -d ' ')
    echo "scale=2; $free_mb / 1024" | bc
}

# Function: Log with timestamp
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "${LOG_DIR}/gpu_monitor.log"
}

# Function: Check if our training is already running
check_training_running() {
    if pgrep -f "run_author_style_comparison.sh" > /dev/null 2>&1; then
        return 0
    fi
    return 1
}

# Function: Run a single training run
run_single() {
    local task="$1"
    local task_id="$2"
    local policy="$3"
    local steps="$4"
    local logfile="$5"

    log "Starting ${policy} on ${task} (${steps} steps)..."
    if bash "$RUN_SCRIPT" --task "$task" --task_id "$task_id" --policy "$policy" --train_steps "$steps" >> "$logfile" 2>&1; then
        log "${policy} on ${task} completed successfully"
        return 0
    else
        log "ERROR: ${policy} on ${task} failed! Check $logfile"
        return 1
    fi
}

# =============================================================================
# Main monitoring loop
# =============================================================================

log "========================================"
log "GPU Memory Monitor Started (AGGRESSIVE MODE)"
log "Threshold: ${THRESHOLD_GB} GB free"
log "Check interval: ${INTERVAL} seconds"
log "========================================"

# Save PID for management
echo $$ > "$PID_FILE"

while true; do
    FREE_GB=$(get_free_gpu_memory_gb)
    log "Current free GPU memory: ${FREE_GB} GB"

    # Check if training is already running
    if check_training_running; then
        log "Training already in progress. Skipping..."
    else
        # Check if we have enough free memory
        if (( $(echo "$FREE_GB > $THRESHOLD_GB" | bc -l) )); then
            log "GPU memory is free (${FREE_GB} GB > ${THRESHOLD_GB} GB threshold)"
            log "Starting training..."

            # Stage 2: hook_package (task_id=2) - 3 policies x 10000 steps
            run_single hook_package 2 baseline 10000 "${LOG_DIR}/stage2_hook_baseline.log" || exit 1
            run_single hook_package 2 condinst 10000 "${LOG_DIR}/stage2_hook_condinst.log" || exit 1
            run_single hook_package 2 vlsource 10000 "${LOG_DIR}/stage2_hook_vlsource.log" || exit 1

            # Stage 2: robomimic_can (task_id=6) - 3 policies x 10000 steps
            run_single robomimic_can 6 baseline 10000 "${LOG_DIR}/stage2_robo_baseline.log" || exit 1
            run_single robomimic_can 6 condinst 10000 "${LOG_DIR}/stage2_robo_condinst.log" || exit 1
            run_single robomimic_can 6 vlsource 10000 "${LOG_DIR}/stage2_robo_vlsource.log" || exit 1

            log "Stage 2 training complete!"
        else
            log "GPU memory insufficient (${FREE_GB} GB < ${THRESHOLD_GB} GB threshold). Waiting..."
        fi
    fi

    log "Sleeping for ${INTERVAL} seconds..."
    sleep "$INTERVAL"
done
