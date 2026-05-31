# VITA Resumable Training Guide

This server already has the VITA code, datasets, conda environment, and output
layout needed for paper-matching training. Use the resumable launcher below for
new or migrated runs so the session name stays stable and the latest checkpoint
is reused automatically.

## Launcher

```bash
cd /opt/data/lmx/VLA
VITA/experiments/author_style_selected5/run_resumable_paper_matching.sh \
  --task thread_needle \
  --task_id 5 \
  --policy baseline \
  --seed 0 \
  --batch_size 64 \
  --train_steps 25000 \
  --device cuda:0 \
  --watch
```

`--watch` restarts the run after an abnormal exit and resumes from the latest
valid checkpoint under:

```text
/opt/data/lmx/VLA/flare_outputs/<task.name>/vita/<session>/checkpoints/step_*
```

For a no-GPU safety check, add `--dry_run`:

```bash
VITA/experiments/author_style_selected5/run_resumable_paper_matching.sh \
  --task robomimic_square \
  --task_id 7 \
  --policy baseline \
  --session robomimic_square_baseline_seed0_rerun5 \
  --dry_run
```

## Important Rules

1. Keep the same `--session` when continuing an existing run.
2. Increase `--train_steps` to the final target step, not the remaining steps.
3. Leave `train.save_freq=5000` for paper-matching runs unless disk pressure
   requires fewer checkpoints.
4. Use `--max_restarts N` if you want a finite watchdog instead of unlimited
   restart attempts.
5. Do not start more runs while the H200 is already saturated unless you have
   checked GPU memory first.

## Known Existing Resume Points

As of 2026-05-31, these checkpoints were detected:

```text
thread_needle_baseline_seed0:
  /opt/data/lmx/VLA/flare_outputs/avaloha_thread_needle/vita/thread_needle_baseline_seed0/checkpoints/step_0000010000

robomimic_square_baseline_seed0_rerun5:
  /opt/data/lmx/VLA/flare_outputs/robomimic_square/vita/robomimic_square_baseline_seed0_rerun5/checkpoints/step_0000006000
```

## Monitoring

Wrapper logs:

```text
/opt/data/lmx/VLA/VITA/experiments/author_style_selected5/logs_resumable/<session>.wrapper.log
```

Training stdout logs:

```text
/opt/data/lmx/VLA/VITA/experiments/author_style_selected5/logs_resumable/<session>.train.log
```

Hydra/Flare logs:

```text
/opt/data/lmx/VLA/flare_outputs/<task.name>/vita/<session>/logs/train.log
```

Current process check:

```bash
ps -eo pid,etime,cmd | rg 'flare.train|run_resumable_paper_matching'
```

GPU check:

```bash
nvidia-smi
```
