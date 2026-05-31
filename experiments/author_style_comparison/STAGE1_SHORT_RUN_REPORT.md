# Stage 1 Short Training Report

**Date**: 2026-05-29
**Task**: hook_package (task_id=2)
**Training Steps**: 1000
**Environment**: NVIDIA H200 NVL (144GB)

---

## Summary

All three policies completed Stage 1 short training (1000 steps) on hook_package successfully.

| Policy | Final Loss | Steps | Status | Time |
|--------|-----------|-------|--------|------|
| baseline | 0.234 | 1000 | COMPLETE | ~9 min |
| condinst | 0.240 | 1000 | COMPLETE | ~9 min |
| vlsource | 0.251 | 1000 | COMPLETE | ~9 min |

---

## Training Curves

### baseline
```
step:100  loss:1.914  lr:1.0e-05
step:200  loss:0.691  lr:3.0e-05
step:300  loss:0.484  lr:5.0e-05
step:400  loss:0.403  lr:7.0e-05
step:500  loss:0.354  lr:9.0e-05
step:600  loss:0.309  lr:9.7e-05
step:700  loss:0.280  lr:7.9e-05
step:800  loss:0.255  lr:5.0e-05
step:900  loss:0.240  lr:2.1e-05
step:1K   loss:0.234  lr:3.2e-06
```

### condinst
```
step:100  loss:1.933  lr:1.0e-05
step:200  loss:0.675  lr:3.0e-05
step:300  loss:0.488  lr:5.0e-05
step:400  loss:0.405  lr:7.0e-05
step:500  loss:0.367  lr:9.0e-05
step:600  loss:0.322  lr:9.7e-05
step:700  loss:0.285  lr:7.9e-05
step:800  loss:0.262  lr:5.0e-05
step:900  loss:0.247  lr:2.1e-05
step:1K   loss:0.240  lr:3.2e-06
```

### vlsource
```
step:100  loss:1.640  lr:1.0e-05
step:200  loss:0.696  lr:3.0e-05
step:300  loss:0.558  lr:5.0e-05
step:400  loss:0.446  lr:7.0e-05
step:500  loss:0.394  lr:9.0e-05
step:600  loss:0.352  lr:9.7e-05
step:700  loss:0.309  lr:7.9e-05
step:800  loss:0.278  lr:5.0e-05
step:900  loss:0.258  lr:2.1e-05
step:1K   loss:0.251  lr:3.2e-06
```

---

## Observations

1. **All policies converge**: Loss decreases monotonically from ~1.9 to ~0.24
2. **Initial loss**: vlsource starts lower (1.640) vs baseline (1.914) and condinst (1.933)
3. **Final loss**: baseline (0.234) < condinst (0.240) < vlsource (0.251)
4. **Convergence speed**: All policies show similar convergence patterns
5. **No crashes**: All three policies trained successfully without errors

---

## Next Steps

- **Stage 2**: Medium training (10000 steps) on hook_package and robomimic_can
- **Stage 3**: Full training (50000 steps) on all 8 tasks x 3 policies

---

## Log Files

- `logs/stage1_baseline.log`
- `logs/stage1_condinst.log`
- `logs/stage1_vlsource.log`
- `logs/gpu_monitor.log`
