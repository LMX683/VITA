# Selected-5 Experiment Progress (Post-Cleanup)

## Paper-Matching Configuration (2026-05-31)

Created new scripts for paper-matching reproduction:

- **run_paper_matching.sh**: Single task training with paper config (25K steps, 3 seeds, eval every 200 steps)
- **launch_task_paper_matching.sh**: Launch all policies/seeds for one task
- **run_task_sequential.sh**: Run baseline first, then condinst + vlsource simultaneously
- **monitor_and_auto_launch.sh**: Monitor and auto-launch subsequent experiments

Paper-matching configuration:
- **Train Steps**: 25,000 (paper uses 25K-50K)
- **Seeds**: 0, 1, 2 (paper uses multiple seeds)
- **Eval Frequency**: Every 200 steps (paper: 200)
- **Eval Episodes**: 50 (paper: 50)
- **Batch Size**: 128

## Baseline Results Summary (10K steps, seed 0)

| Task | Status | Final Loss | pc_success | avg_max_reward |
|------|--------|------------|------------|----------------|
| hook_package | completed | N/A | 52.0% | 3.32 |
| slot_insertion | completed | N/A | 20.0% | 2.74 |
| thread_needle | completed | 0.083 | 26.0% | 3.40 |
| robomimic_can | completed | 0.095 | 100.0% | 1.0 |
| robomimic_square | training (step 6000) | 0.149 | N/A | N/A |

## IMPORTANT: Policy Wiring Fix Applied (2025-05-31)

**CondInst/VLSource results before this fix are INVALID for method comparison.**

- CondInst was declared with `modulation_type: film` but `instruction_dim` was not passed to `SimpleFlowNet`, so inst_embed was computed but never affected flow_net.
- VLSource had a config but no real Python implementation (SourceFusion class did not exist).
- Baseline results remain valid (unaffected by the fix).

**Training is paused until policy variant smoke tests pass.**

Smoke test status: **PASSED** (see POLICY_VARIANT_SMOKE_TEST.md)

Valid commits:
- CondInst: `f1cc008`
- VLSource: `4d4f5aa`

## Bug Fixes Applied (2026-05-31)

### 1. AVAlohaDataset.__len__ Bug Fix
- **Problem**: `__len__` returned `self.num_frames` (total dataset frames) instead of `self.length` (subset length for selected episodes)
- **Impact**: robomimic_square baseline training failed with `IndexError: index 2 is out of bounds for dimension 0 with size 2`
- **Fix**: Changed `__len__` to return `self.length`
- **File**: `gym-av-aloha/gym_av_aloha/datasets/av_aloha_dataset.py:347`

### 2. MuJoCo Version Compatibility
- **Problem**: dm_control 1.0.28 bindings incompatible with mujoco 3.8.1/3.9.0 (`cam_orthographic`, `flex_interp` fields missing)
- **Fix**: Upgraded dm-control to 1.0.41, pinned mujoco to 3.8.1
- **Additional fix**: `light_directional` removed in newer MuJoCo - wrapped in try/except in sim_env.py

### 3. Eval Script Dataset Path
- **Problem**: Dataset repo_id path construction incorrect for AVAlohaDatasetMeta
- **Fix**: Updated path construction in `eval_baseline.py`

## Experiment Overview

- **Tasks**: 5 (hook_package, slot_insertion, thread_needle, robomimic_can, robomimic_square)
- **Policies**: 3 (baseline, condinst, vlsource)
- **Total Runs**: 15
- **Seed**: 0 (uniform across all runs)
- **Train Steps**: 10,000 (uniform across all runs)

## Policy Variant Definitions (Post-Fix)

| Policy | source | flow_net receives inst_embed | Implementation |
|--------|--------|------------------------------|----------------|
| Baseline | z_img | No | Original VITA, no instruction |
| CondInst | z_img | Yes (FiLM modulation of hidden features) | task_id -> InstructionEmbedder -> inst_embed -> flow_net FiLM |
| VLSource | z_src = z_img + alpha * gate * delta | No | task_id -> InstructionEmbedder -> inst_embed -> SourceFusion -> z_src |

## Current Progress Table

| task | policy | status | log_path | final_loss | pc_success | avg_max_reward | checkpoint_exists | next_action |
|------|--------|--------|----------|------------|------------|----------------|-------------------|-------------|
| hook_package | baseline | **evaluating** | logs/eval_hook_package_baseline.log | N/A | evaluating | evaluating | Yes | Eval in progress |
| hook_package | condinst | pending_rerun | N/A | - | - | - | No | Re-run after fix |
| hook_package | vlsource | pending_rerun | N/A | - | - | - | No | Re-run after fix |
| slot_insertion | baseline | **evaluating** | logs/eval_slot_insertion_baseline.log | N/A | evaluating | evaluating | Yes | Eval in progress |
| slot_insertion | condinst | pending_rerun | N/A | - | - | - | No | Re-run after fix |
| slot_insertion | vlsource | pending_rerun | N/A | - | - | - | No | Re-run after fix |
| thread_needle | baseline | **training** | logs/thread_needle_baseline_seed0_rerun.log | 0.092 | N/A | N/A | Yes | Training at step 7K+ |
| thread_needle | condinst | pending_rerun | N/A | - | - | - | No | Re-run after fix |
| thread_needle | vlsource | pending_rerun | N/A | - | - | - | No | Re-run after fix |
| robomimic_can | baseline | completed_valid | logs/robomimic_can_baseline_seed0.log | 0.095 | 100.0 | 1.0 | Yes | **DONE** - Valid |
| robomimic_can | condinst | pending_rerun | N/A | - | - | - | No | Re-run after fix |
| robomimic_can | vlsource | pending_rerun | N/A | - | - | - | No | Re-run after fix |
| robomimic_square | baseline | **training** | logs/robomimic_square_baseline_seed0_rerun3.log | N/A | N/A | N/A | No | Just restarted |
| robomimic_square | condinst | pending_rerun | N/A | - | - | - | No | Re-run after fix |
| robomimic_square | vlsource | pending_rerun | N/A | - | - | - | No | Re-run after fix |

## Completed Baseline Runs

| # | Task | Policy | Final Loss | pc_success | avg_max_reward | Checkpoint | Valid? |
|---|------|--------|------------|------------|----------------|------------|--------|
| 1 | hook_package | baseline | N/A | evaluating | evaluating | Yes | Yes (eval in progress) |
| 2 | slot_insertion | baseline | N/A | evaluating | evaluating | Yes | Yes (eval in progress) |
| 3 | robomimic_can | baseline | 0.095 | 100.0% | 1.0 | Yes | **Yes** |

## Failed Baseline Runs (Fixed)

| # | Task | Policy | Error | Fix Applied |
|---|------|--------|-------|--------------|
| 1 | thread_needle | baseline | CUDA OOM | Reduced batch_size to 64, disabled online eval |
| 2 | robomimic_square | baseline | IndexError | Fixed `__len__` bug in AVAlohaDataset |

## Invalid Runs (Pre-Fix)

All CondInst and VLSource runs before the policy wiring fix are marked as `invalid_before_fix`.
They have been moved to:
- `experiments/author_style_selected5/invalid_before_fix/condinst/`
- `experiments/author_style_selected5/invalid_before_fix/vlsource/`

## Next Recommended Run

**robomimic_can / condinst** (task_id=6, policy=condinst)

This is the natural next step because:
1. robomimic_can baseline is already done and valid
2. We need to verify CondInst works correctly after the fix
3. This maintains the "complete one task at a time" workflow

Command:
```bash
bash experiments/author_style_selected5/run_selected5_single.sh --task robomimic_can --task_id 6 --policy condinst
```

## Run Order Recommendation (Post-Fix)

1. Wait for hook_package / slot_insertion baseline eval to complete
2. Wait for thread_needle / robomimic_square baseline training to complete
3. Run robomimic_can (condinst, vlsource) - to validate the fix
4. Run hook_package (condinst, vlsource)
5. Run slot_insertion (condinst, vlsource)
6. Run thread_needle (condinst, vlsource)
7. Run robomimic_square (condinst, vlsource)
