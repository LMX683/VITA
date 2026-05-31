# Training Summary: robomimic_can / vita (Baseline Seed 0)

## Overview

| Field | Value |
|-------|-------|
| **Task** | robomimic_can |
| **Policy** | vita |
| **Branch** | *Not found in log* |
| **Commit** | *Not found in log* |
| **Training Status** | **Completed** |
| **Start Time** | 2026-05-30 19:10:39 |
| **End Time** | 2026-05-30 20:26:26 |
| **Run Dir** | `/opt/data/lmx/VLA/VITA/flare_outputs/robomimic_can/vita/vita-20260530_191039` |

## Final Training State

| Metric | Value |
|--------|-------|
| **Final Step** | 10,000 |
| **Final Loss** | 0.095 |
| **Final Grad Norm** | 0.532 |
| **Final LR** | 9.0e-09 |

## Evaluation Metrics (Final)

| Metric | Value |
|--------|-------|
| **avg_sum_reward** | 1.0 |
| **avg_max_reward** | 1.0 |
| **pc_success** | **100.0%** |
| **eval_s** | 73.51 |
| **eval_ep_s** | 3.68 |

## Checkpoint Paths

| Checkpoint | Path | Exists |
|------------|------|--------|
| **best_pc_success** | `/opt/data/lmx/VLA/VITA/flare_outputs/robomimic_can/vita/vita-20260530_191039/checkpoints/best_pc_success` | Yes |
| **best_avg_max_reward** | `/opt/data/lmx/VLA/VITA/flare_outputs/robomimic_can/vita/vita-20260530_191039/checkpoints/best_avg_max_reward` | Yes |
| **final_step** | `/opt/data/lmx/VLA/VITA/flare_outputs/robomimic_can/vita/vita-20260530_191039/checkpoints/step_0000010000` | Yes |

## Eval History

| Step | avg_sum_reward | avg_max_reward | pc_success | eval_s | eval_ep_s |
|------|----------------|----------------|------------|--------|-----------|
| ~1000 | 0.65 | 0.65 | 65.0% | 127.00 | 6.35 |
| ~2000 | 0.90 | 0.90 | 90.0% | 98.26 | 4.91 |
| ~2500 | 0.85 | 0.85 | 85.0% | 96.08 | 4.80 |
| ~3000 | 0.95 | 0.95 | 95.0% | 83.78 | 4.19 |
| ~3500 | 0.90 | 0.90 | 90.0% | 91.56 | 4.58 |
| ~4000 | 0.85 | 0.85 | 85.0% | 103.33 | 5.17 |
| ~4500 | 0.95 | 0.95 | 95.0% | 84.26 | 4.21 |
| ~5000 | 0.90 | 0.90 | 90.0% | 93.69 | 4.68 |
| ~5500 | 0.95 | 0.95 | 95.0% | 86.71 | 4.34 |
| **10000** | **1.00** | **1.00** | **100.0%** | **73.51** | **3.68** |

## Notes

- **Step Display Inconsistency**: Log displays steps as "10K" but checkpoint filenames use `step_0000010000`. This is expected (10K = 10000).
- **Training Duration**: ~1 hour 16 minutes.
- **Best Performance**: Achieved 100% success rate at final evaluation.
- All checkpoint directories verified to exist on disk.
