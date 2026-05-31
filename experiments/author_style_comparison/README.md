# Author-Style Single-Task Comparison Experiment

## Why Author-Style Single-Task Training

Instead of MultiTask-8 unified training, we follow the original VITA authors' approach:
**each task is trained independently, one at a time.**

This design choice is based on:
1. **VITA's original paper**: All experiments are single-task (one policy per task).
2. **Fair comparison**: Each task gets its own baseline, condinst, and vlsource run.
3. **No multitask dataloader needed**: Avoids complex multi-zarr merging.
4. **Simpler debugging**: If a task fails, it doesn't affect others.

## Why Not MultiTask-8

MultiTask-8 unified training would require:
- Merging 8 zarr datasets into a single zarr
- Modifying the dataloader to sample from multiple zarrs
- Ensuring task_id is correctly propagated through the pipeline
- Debugging multi-task issues that are orthogonal to our research question

These are all solvable, but they add complexity that doesn't contribute to
understanding whether instruction/task information helps.

## Three Policy Variants

| Model | Branch | Key Difference |
|-------|--------|---------------|
| M0: vita-baseline | `vita-baseline` | No instruction/task info. Standard VITA. |
| M1: vita-condinst | `vita-condinst` | Instruction as external condition (FiLM/additive in flow_net). |
| M2: vita-vlsource | `vita-vlsource` | Instruction fused into source latent (gated_residual/FiLM). |

### Task ID Mapping (Fixed)

| task_id | Task |
|---------|------|
| 0 | pusht |
| 1 | cube_transfer |
| 2 | hook_package |
| 3 | pour_test_tube |
| 4 | slot_insertion |
| 5 | thread_needle |
| 6 | robomimic_can |
| 7 | robomimic_square |

## Fair Comparison Principles

1. **Same task, same data**: All three policies train on the same task's zarr.
2. **Same hyperparameters**: seed, learning rate, batch size, training steps.
3. **Same evaluation**: Same checkpoint selection, same eval episodes.
4. **Only difference**: How instruction/task information is incorporated (or not).

## Training Configuration

| Parameter | Value |
|-----------|-------|
| seed | 0 |
| train_steps | 50000 |
| eval_freq | 5000 |
| checkpoint_freq | 5000 |
| batch_size | 128 |
| device | cuda:0 |
| wandb | disabled |

## How to Run

### Single Task + Policy

```bash
cd /opt/data/lmx/VLA/VITA
bash experiments/author_style_comparison/run_author_style_comparison.sh \
    --task hook_package --task_id 2 --policy baseline

bash experiments/author_style_comparison/run_author_style_comparison.sh \
    --task hook_package --task_id 2 --policy condinst

bash experiments/author_style_comparison/run_author_style_comparison.sh \
    --task hook_package --task_id 2 --policy vlsource
```

### Full 24-Run Plan

```bash
cd /opt/data/lmx/VLA/VITA
# Edit train_plan_24runs.sh to uncomment the runs you want
bash experiments/author_style_comparison/train_plan_24runs.sh
```

### Smoke Test

```bash
cd /opt/data/lmx/VLA/VITA
bash experiments/author_style_comparison/smoke_test_author_style.sh
```

## How to Evaluate

```bash
cd /opt/data/lmx/VLA/VITA
bash experiments/author_style_comparison/eval_author_style_comparison.sh \
    --task hook_package --policy condinst
```

## How to Summarize Results

```bash
cd /opt/data/lmx/VLA/VITA
python experiments/author_style_comparison/summarize_author_style_results.py
```

## Output Locations

```
experiments/author_style_comparison/
├── runs/
│   ├── hook_package/
│   │   ├── baseline_seed0/      # Training outputs
│   │   ├── condinst_seed0/
│   │   └── vlsource_seed0/
│   └── ...
├── logs/
│   ├── hook_package/
│   │   ├── baseline_seed0.log
│   │   ├── condinst_seed0.log
│   │   └── vlsource_seed0.log
│   └── ...
├── results/
│   ├── hook_package/
│   │   ├── baseline_seed0_eval.log
│   │   ├── condinst_seed0_eval.log
│   │   └── vlsource_seed0_eval.log
│   └── ...
├── run_author_style_comparison.sh
├── eval_author_style_comparison.sh
├── train_plan_24runs.sh
├── smoke_test_author_style.sh
├── summarize_author_style_results.py
├── summary.csv
├── summary.md
└── README.md                    # This file
```

## Important Notes

- **Do NOT start training without running smoke test first.**
- **Do NOT resume PushT step 800.**
- **Do NOT merge zarr datasets.**
- **Do NOT modify pyav patch.**
- **task_id is fixed per task** (see table above).
- **Random task_id generation is disabled.** If task_id cannot be resolved, an error is raised.
