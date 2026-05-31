# Selected-5 Experiment Cleanup Report

## Date: 2025-05-31

---

## 1. Cleanup Reason

CondInst/VLSource results before MODEL IMPLEMENTATION LOCKED are not valid for method comparison:

- **CondInst**: Config declared `modulation_type: film` but `instruction_dim` was not passed to `SimpleFlowNet`, so `inst_embed` was computed but never affected `flow_net`.
- **VLSource**: Had a config but no real Python implementation (`SourceFusion` class did not exist).
- **Baseline**: Unaffected by the fix, results remain valid.

---

## 2. Valid Commits

| Policy | Valid Commit | Notes |
|--------|--------------|-------|
| Baseline | N/A | Any commit is valid |
| CondInst | `f1cc008` | FiLM implementation fixed |
| VLSource | `4d4f5aa` | SourceFusion implementation added |

---

## 3. Isolated Results

### CondInst (10 artifacts moved)

| Task | Artifact Type | Old Path | New Path |
|------|--------------|----------|----------|
| hook_package | summary_json | results/hook_package/condinst_seed0_summary.json | invalid_before_fix/condinst/hook_package_condinst_seed0_summary.json |
| hook_package | log | logs/hook_package_condinst_seed0.log | invalid_before_fix/condinst/hook_package_condinst_seed0.log |
| hook_package | run_dir | runs/hook_package/condinst_seed0 | invalid_before_fix/condinst/hook_package_condinst_seed0 |
| robomimic_can | summary_json | results/robomimic_can/condinst_seed0_summary.json | invalid_before_fix/condinst/robomimic_can_condinst_seed0_summary.json |
| robomimic_can | log | logs/robomimic_can_condinst_seed0.log | invalid_before_fix/condinst/robomimic_can_condinst_seed0.log |
| robomimic_can | run_dir | runs/robomimic_can/condinst_seed0 | invalid_before_fix/condinst/robomimic_can_condinst_seed0 |
| robomimic_square | summary_json | results/robomimic_square/condinst_seed0_summary.json | invalid_before_fix/condinst/robomimic_square_condinst_seed0_summary.json |
| robomimic_square | log | logs/robomimic_square_condinst_seed0.log | invalid_before_fix/condinst/robomimic_square_condinst_seed0.log |
| robomimic_square | run_dir | runs/robomimic_square/condinst_seed0 | invalid_before_fix/condinst/robomimic_square_condinst_seed0 |
| slot_insertion | summary_json | results/slot_insertion/condinst_seed0_summary.json | invalid_before_fix/condinst/slot_insertion_condinst_seed0_summary.json |
| thread_needle | summary_json | results/thread_needle/condinst_seed0_summary.json | invalid_before_fix/condinst/thread_needle_condinst_seed0_summary.json |

### VLSource (10 artifacts moved)

| Task | Artifact Type | Old Path | New Path |
|------|--------------|----------|----------|
| hook_package | summary_json | results/hook_package/vlsource_seed0_summary.json | invalid_before_fix/vlsource/hook_package_vlsource_seed0_summary.json |
| hook_package | log | logs/hook_package_vlsource_seed0.log | invalid_before_fix/vlsource/hook_package_vlsource_seed0.log |
| hook_package | run_dir | runs/hook_package/vlsource_seed0 | invalid_before_fix/vlsource/hook_package_vlsource_seed0 |
| robomimic_can | summary_json | results/robomimic_can/vlsource_seed0_summary.json | invalid_before_fix/vlsource/robomimic_can_vlsource_seed0_summary.json |
| robomimic_can | log | logs/robomimic_can_vlsource_seed0.log | invalid_before_fix/vlsource/robomimic_can_vlsource_seed0.log |
| robomimic_can | run_dir | runs/robomimic_can/vlsource_seed0 | invalid_before_fix/vlsource/robomimic_can_vlsource_seed0 |
| robomimic_square | summary_json | results/robomimic_square/vlsource_seed0_summary.json | invalid_before_fix/vlsource/robomimic_square_vlsource_seed0_summary.json |
| slot_insertion | summary_json | results/slot_insertion/vlsource_seed0_summary.json | invalid_before_fix/vlsource/slot_insertion_vlsource_seed0_summary.json |
| thread_needle | summary_json | results/thread_needle/vlsource_seed0_summary.json | invalid_before_fix/vlsource/thread_needle_vlsource_seed0_summary.json |

---

## 4. Baseline Status Summary

| Task | Status | Training Completed | Eval Metrics | Checkpoint | Notes |
|------|--------|-------------------|--------------|------------|-------|
| hook_package | completed_valid | Yes | No | Yes | No eval metrics in log |
| slot_insertion | completed_valid | Yes | No | Yes | No eval metrics in log |
| thread_needle | failed | No | No | No | CUDA OOM at step ~235 |
| robomimic_can | completed_valid | Yes | Yes (100% success) | Yes | Full eval metrics available |
| robomimic_square | failed | No | No | No | IndexError in dataset at step ~231 |

**Baseline completed count: 3**
**Baseline failed count: 2**

---

## 5. Current Selected-5 Valid Progress

| Task | Baseline | CondInst | VLSource |
|------|----------|----------|----------|
| hook_package | completed_valid | pending_rerun | pending_rerun |
| slot_insertion | completed_valid | pending_rerun | pending_rerun |
| thread_needle | failed | pending_rerun | pending_rerun |
| robomimic_can | completed_valid | pending_rerun | pending_rerun |
| robomimic_square | failed | pending_rerun | pending_rerun |

---

## 6. Next Steps

1. **Fix failed baseline runs:**
   - thread_needle: CUDA OOM - reduce batch size or use smaller model
   - robomimic_square: IndexError - dataset issue needs investigation

2. **Re-run CondInst for all 5 tasks:**
   - Use commit `f1cc008` or later
   - Priority: robomimic_can (has valid baseline for comparison)

3. **Re-run VLSource for all 5 tasks:**
   - Use commit `4d4f5aa` or later
   - Priority: robomimic_can (has valid baseline for comparison)

4. **Do NOT re-run baseline:**
   - 3 baseline runs are valid
   - Only fix the 2 failed baseline runs

---

## 7. Files Modified

- `experiments/author_style_selected5/summary.csv` - Rebuilt with valid results only
- `experiments/author_style_selected5/summary.md` - Rebuilt with valid results only
- `experiments/author_style_selected5/PROGRESS.md` - Updated with cleanup status
- `experiments/author_style_selected5/site/index.html` - Added warning banner
- `experiments/author_style_selected5/CLEANUP_MANIFEST.csv` - Created
- `experiments/author_style_selected5/CLEANUP_REPORT.md` - Created (this file)

---

## 8. Checkpoints Not Deleted

The following checkpoints in `flare_outputs/` were NOT deleted (only excluded from summary):
- `flare_outputs/avaloha_hook_package/vita/condinst_seed0/checkpoints/`
- `flare_outputs/avaloha_hook_package/vita/vlsource_seed0/checkpoints/`
- `flare_outputs/robomimic_can/vita/condinst_seed0/checkpoints/`
- `flare_outputs/robomimic_can/vita/vlsource_seed0/checkpoints/`

These remain on disk for reference but are excluded from all summaries.

---

*Report generated automatically by cleanup process.*
