#!/usr/bin/env bash
# =============================================================================
# Staged Training Plan for Author-Style Single-Task Comparison
# =============================================================================
# Usage: Uncomment the lines you want to run.
#
# Stage 1: Short training (1000 steps) on hook_package for all 3 policies
# Stage 2: Medium training (10000 steps) on 2 representative tasks
# Stage 3: Full training (50000 steps) on all 8 tasks x 3 policies
# =============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RUN_SCRIPT="${SCRIPT_DIR}/run_author_style_comparison.sh"

# Environment
export FLARE_DATASETS_DIR=/opt/data/lmx/VLA/VITA/gym-av-aloha/outputs
PYTHON="/opt/data/lmx/miniconda3/envs/vita/bin/python"
PROJECT_DIR="/opt/data/lmx/VLA/VITA"

# Common settings
SEED=0
VAL_OFFLINE_FREQ=1000
VAL_ONLINE_FREQ=0  # Disable online eval to avoid MuJoCo rendering issues
SAVE_FREQ=1000
BATCH_SIZE=128
NUM_WORKERS=16
DEVICE="cuda:0"

# ============================================================================
# STAGE 1: Short training (1000 steps) on hook_package
# Purpose: Verify training doesn't crash, logs/checkpoints/eval work
# ============================================================================
# echo "=== Stage 1: Short training on hook_package ==="
# bash "$RUN_SCRIPT" --task hook_package --task_id 2 --policy baseline --train_steps 1000
# bash "$RUN_SCRIPT" --task hook_package --task_id 2 --policy condinst --train_steps 1000
# bash "$RUN_SCRIPT" --task hook_package --task_id 2 --policy vlsource --train_steps 1000

# ============================================================================
# STAGE 2: Medium training (10000 steps) on 2 representative tasks
# Purpose: Verify training converges, metrics make sense
# ============================================================================
# echo "=== Stage 2: Medium training on hook_package and robomimic_can ==="
# # AV-ALOHA: hook_package
# bash "$RUN_SCRIPT" --task hook_package --task_id 2 --policy baseline --train_steps 10000
# bash "$RUN_SCRIPT" --task hook_package --task_id 2 --policy condinst --train_steps 10000
# bash "$RUN_SCRIPT" --task hook_package --task_id 2 --policy vlsource --train_steps 10000
# # Robomimic: robomimic_can
# bash "$RUN_SCRIPT" --task robomimic_can --task_id 6 --policy baseline --train_steps 10000
# bash "$RUN_SCRIPT" --task robomimic_can --task_id 6 --policy condinst --train_steps 10000
# bash "$RUN_SCRIPT" --task robomimic_can --task_id 6 --policy vlsource --train_steps 10000

# ============================================================================
# STAGE 3: Full training (50000 steps) on all 8 tasks x 3 policies
# Purpose: Final comparison
# ============================================================================
# echo "=== Stage 3: Full training on all 8 tasks ==="
# # Task 0: pusht
# bash "$RUN_SCRIPT" --task pusht --task_id 0 --policy baseline --train_steps 50000
# bash "$RUN_SCRIPT" --task pusht --task_id 0 --policy condinst --train_steps 50000
# bash "$RUN_SCRIPT" --task pusht --task_id 0 --policy vlsource --train_steps 50000
# # Task 1: cube_transfer
# bash "$RUN_SCRIPT" --task cube_transfer --task_id 1 --policy baseline --train_steps 50000
# bash "$RUN_SCRIPT" --task cube_transfer --task_id 1 --policy condinst --train_steps 50000
# bash "$RUN_SCRIPT" --task cube_transfer --task_id 1 --policy vlsource --train_steps 50000
# # Task 2: hook_package
# bash "$RUN_SCRIPT" --task hook_package --task_id 2 --policy baseline --train_steps 50000
# bash "$RUN_SCRIPT" --task hook_package --task_id 2 --policy condinst --train_steps 50000
# bash "$RUN_SCRIPT" --task hook_package --task_id 2 --policy vlsource --train_steps 50000
# # Task 3: pour_test_tube
# bash "$RUN_SCRIPT" --task pour_test_tube --task_id 3 --policy baseline --train_steps 50000
# bash "$RUN_SCRIPT" --task pour_test_tube --task_id 3 --policy condinst --train_steps 50000
# bash "$RUN_SCRIPT" --task pour_test_tube --task_id 3 --policy vlsource --train_steps 50000
# # Task 4: slot_insertion
# bash "$RUN_SCRIPT" --task slot_insertion --task_id 4 --policy baseline --train_steps 50000
# bash "$RUN_SCRIPT" --task slot_insertion --task_id 4 --policy condinst --train_steps 50000
# bash "$RUN_SCRIPT" --task slot_insertion --task_id 4 --policy vlsource --train_steps 50000
# # Task 5: thread_needle
# bash "$RUN_SCRIPT" --task thread_needle --task_id 5 --policy baseline --train_steps 50000
# bash "$RUN_SCRIPT" --task thread_needle --task_id 5 --policy condinst --train_steps 50000
# bash "$RUN_SCRIPT" --task thread_needle --task_id 5 --policy vlsource --train_steps 50000
# # Task 6: robomimic_can
# bash "$RUN_SCRIPT" --task robomimic_can --task_id 6 --policy baseline --train_steps 50000
# bash "$RUN_SCRIPT" --task robomimic_can --task_id 6 --policy condinst --train_steps 50000
# bash "$RUN_SCRIPT" --task robomimic_can --task_id 6 --policy vlsource --train_steps 50000
# # Task 7: robomimic_square
# bash "$RUN_SCRIPT" --task robomimic_square --task_id 7 --policy baseline --train_steps 50000
# bash "$RUN_SCRIPT" --task robomimic_square --task_id 7 --policy condinst --train_steps 50000
# bash "$RUN_SCRIPT" --task robomimic_square --task_id 7 --policy vlsource --train_steps 50000

echo "All runs are commented out. Uncomment the lines you want to execute."
