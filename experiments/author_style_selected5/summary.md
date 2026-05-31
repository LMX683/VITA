# Selected-5 Experiment Summary (Post-Cleanup)

**Pre-fix CondInst/VLSource results have been excluded.** Only results after MODEL IMPLEMENTATION LOCKED are valid.

- CondInst valid commit: `f1cc008`
- VLSource valid commit: `4d4f5aa`

## Bug Fixes Applied (2026-05-31)

1. **AVAlohaDataset.__len__**: Fixed to return `self.length` instead of `self.num_frames` - resolved robomimic_square IndexError
2. **MuJoCo Compatibility**: Upgraded dm-control to 1.0.41, pinned mujoco to 3.8.1 - resolved `cam_orthographic`/`flex_interp` errors
3. **gym_av_aloha sim_env**: Wrapped `light_directional` in try/except for MuJoCo 3.8+ compatibility

## Baseline Results

| Task | Status | Final Loss | pc_success | avg_max_reward | Notes |
|------|--------|------------|------------|----------------|-------|
| hook_package | evaluating | N/A | evaluating | evaluating | Training completed, eval in progress |
| slot_insertion | evaluating | N/A | evaluating | evaluating | Training completed, eval in progress |
| thread_needle | training | 0.092 | N/A | N/A | Training at step 7K+, loss 0.092 |
| robomimic_can | completed_valid | 0.095 | 100.0% | 1.0 | Training completed with eval metrics |
| robomimic_square | training | N/A | N/A | N/A | Just restarted after __len__ fix |

## CondInst Results

| Task | Status | Notes |
|------|--------|-------|
| hook_package | pending_rerun | Pre-fix results moved to invalid_before_fix/condinst |
| slot_insertion | pending_rerun | Pre-fix results moved to invalid_before_fix/condinst |
| thread_needle | pending_rerun | Pre-fix results moved to invalid_before_fix/condinst |
| robomimic_can | pending_rerun | Pre-fix results moved to invalid_before_fix/condinst |
| robomimic_square | pending_rerun | Pre-fix results moved to invalid_before_fix/condinst |

## VLSource Results

| Task | Status | Notes |
|------|--------|-------|
| hook_package | pending_rerun | Pre-fix results moved to invalid_before_fix/vlsource |
| slot_insertion | pending_rerun | Pre-fix results moved to invalid_before_fix/vlsource |
| thread_needle | pending_rerun | Pre-fix results moved to invalid_before_fix/vlsource |
| robomimic_can | pending_rerun | Pre-fix results moved to invalid_before_fix/vlsource |
| robomimic_square | pending_rerun | Pre-fix results moved to invalid_before_fix/vlsource |

## Excluded Results

All pre-fix CondInst/VLSource results have been moved to:
- `experiments/author_style_selected5/invalid_before_fix/condinst/`
- `experiments/author_style_selected5/invalid_before_fix/vlsource/`

## Next Steps

1. Wait for hook_package / slot_insertion baseline eval to complete
2. Wait for thread_needle / robomimic_square baseline training to complete
3. Re-run CondInst for all 5 tasks
4. Re-run VLSource for all 5 tasks
