#!/usr/bin/env bash
# =============================================================================
# Author-Style Single-Task Comparison: 24-Run Training Plan
# =============================================================================
# This script contains the full training plan for 8 tasks x 3 policies.
# All commands are commented out by default.
# Uncomment the lines you want to run.
#
# Task ID mapping:
#   0: pusht
#   1: cube_transfer
#   2: hook_package
#   3: pour_test_tube
#   4: slot_insertion
#   5: thread_needle
#   6: robomimic_can
#   7: robomimic_sim_square
# =============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RUN_SCRIPT="${SCRIPT_DIR}/run_author_style_comparison.sh"

echo "Author-Style 24-Run Training Plan"
echo "=================================="
echo ""
echo "Uncomment the runs you want to execute."
echo "Each task runs baseline -> condinst -> vlsource in sequence."
echo ""

# ============================================================================
# Task 0: pusht (task_id=0)
# ============================================================================
# echo "--- Task: pusht (task_id=0) ---"
# bash "$RUN_SCRIPT" --task pusht --task_id 0 --policy baseline
# bash "$RUN_SCRIPT" --task pusht --task_id 0 --policy condinst
# bash "$RUN_SCRIPT" --task pusht --task_id 0 --policy vlsource

# ============================================================================
# Task 1: cube_transfer (task_id=1)
# ============================================================================
# echo "--- Task: cube_transfer (task_id=1) ---"
# bash "$RUN_SCRIPT" --task cube_transfer --task_id 1 --policy baseline
# bash "$RUN_SCRIPT" --task cube_transfer --task_id 1 --policy condinst
# bash "$RUN_SCRIPT" --task cube_transfer --task_id 1 --policy vlsource

# ============================================================================
# Task 2: hook_package (task_id=2)
# ============================================================================
# echo "--- Task: hook_package (task_id=2) ---"
# bash "$RUN_SCRIPT" --task hook_package --task_id 2 --policy baseline
# bash "$RUN_SCRIPT" --task hook_package --task_id 2 --policy condinst
# bash "$RUN_SCRIPT" --task hook_package --task_id 2 --policy vlsource

# ============================================================================
# Task 3: pour_test_tube (task_id=3)
# ============================================================================
# echo "--- Task: pour_test_tube (task_id=3) ---"
# bash "$RUN_SCRIPT" --task pour_test_tube --task_id 3 --policy baseline
# bash "$RUN_SCRIPT" --task pour_test_tube --task_id 3 --policy condinst
# bash "$RUN_SCRIPT" --task pour_test_tube --task_id 3 --policy vlsource

# ============================================================================
# Task 4: slot_insertion (task_id=4)
# ============================================================================
# echo "--- Task: slot_insertion (task_id=4) ---"
# bash "$RUN_SCRIPT" --task slot_insertion --task_id 4 --policy baseline
# bash "$RUN_SCRIPT" --task slot_insertion --task_id 4 --policy condinst
# bash "$RUN_SCRIPT" --task slot_insertion --task_id 4 --policy vlsource

# ============================================================================
# Task 5: thread_needle (task_id=5)
# ============================================================================
# echo "--- Task: thread_needle (task_id=5) ---"
# bash "$RUN_SCRIPT" --task thread_needle --task_id 5 --policy baseline
# bash "$RUN_SCRIPT" --task thread_needle --task_id 5 --policy condinst
# bash "$RUN_SCRIPT" --task thread_needle --task_id 5 --policy vlsource

# ============================================================================
# Task 6: robomimic_can (task_id=6)
# ============================================================================
# echo "--- Task: robomimic_can (task_id=6) ---"
# bash "$RUN_SCRIPT" --task robomimic_can --task_id 6 --policy baseline
# bash "$RUN_SCRIPT" --task robomimic_can --task_id 6 --policy condinst
# bash "$RUN_SCRIPT" --task robomimic_can --task_id 6 --policy vlsource

# ============================================================================
# Task 7: robomimic_square (task_id=7)
# ============================================================================
# echo "--- Task: robomimic_square (task_id=7) ---"
# bash "$RUN_SCRIPT" --task robomimic_square --task_id 7 --policy baseline
# bash "$RUN_SCRIPT" --task robomimic_square --task_id 7 --policy condinst
# bash "$RUN_SCRIPT" --task robomimic_square --task_id 7 --policy vlsource

echo ""
echo "All runs are commented out."
echo "Uncomment the runs you want to execute in this file."
echo ""
echo "To run a single task manually:"
echo "  bash $RUN_SCRIPT --task <task> --task_id <id> --policy <policy>"
echo ""
echo "Example (hook_package, condinst):"
echo "  bash $RUN_SCRIPT --task hook_package --task_id 2 --policy condinst"
