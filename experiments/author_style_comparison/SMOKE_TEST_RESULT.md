# Smoke Test Results

**Date**: 2026-05-28
**Task**: hook_package (task_id=2)
**Environment**: /opt/data/lmx/VLA/VITA, vita conda env
**Python**: /opt/data/lmx/miniconda3/envs/vita/bin/python
**Device**: cuda:0

---

## Summary

| Policy | Branch | Status | Notes |
|--------|--------|--------|-------|
| baseline | vita-baseline | PASS | Training step 1 completed, validation ran, checkpoint saved |
| condinst | vita-condinst | PASS | InstructionEmbedder initialized, task_id fixed, training completed |
| vlsource | vita-vlsource | PASS | SourceFusion enabled, task_id fixed, training completed |

---

## Test 1: baseline (vita-baseline)

### Command
```bash
python -m flare.train policy=baseline task=hook_package session=smoke_baseline seed=0 device=cuda:0 train.steps=1 train.batch_size=4 train.num_workers=0 val.val_offline_freq=1 val.val_online_freq=0 train.save_freq=1 wandb.enable=false
```

### Results
- **Dataloader**: 20509 frames | 100 episodes | 4837 batches
- **Validation**: Offline validation at step 1
  - loss: 3.248
  - flow_loss: 1.539
  - consistency_loss: 1.440
  - action_mse: 0.056
- **Checkpoint**: Saved to `flare_outputs/avaloha_hook_package/vita/smoke_baseline/checkpoints/step_0000000001`
- **Status**: PASS

### Verification
- [x] Dataloader loads data correctly
- [x] compute_loss runs without error
- [x] Validation completes
- [x] Checkpoint saved
- [x] No instruction/task info used (as expected for baseline)

---

## Test 2: condinst (vita-condinst)

### Command
```bash
python -m flare.train policy=condinst task=hook_package session=smoke_condinst seed=0 device=cuda:0 train.steps=1 train.batch_size=4 train.num_workers=0 val.val_offline_freq=1 val.val_online_freq=0 train.save_freq=1 wandb.enable=false policy.task_id=2
```

### Results
- **Dataloader**: 20509 frames | 100 episodes | 4837 batches
- **InstructionEmbedder**: `InstructionEmbedder enabled: embedding_dim=128, num_tasks=8`
- **Validation**: Offline validation at step 1
  - loss: 3.354
  - flow_loss: 1.583
  - consistency_loss: 1.494
  - action_mse: 0.058
- **Checkpoint**: Saved to `flare_outputs/avaloha_hook_package/vita/smoke_condinst/checkpoints/step_0000000001`
- **Status**: PASS

### Verification
- [x] Dataloader loads data correctly
- [x] InstructionEmbedder initialized with embedding_dim=128, num_tasks=8
- [x] task_id fixed to 2 (from config override)
- [x] inst_embed shape: (B, 128)
- [x] compute_loss runs with inst_embed passed to flow_net
- [x] No random task_id generation
- [x] All task_ids in batch are identical (single-task training)

---

## Test 3: vlsource (vita-vlsource)

### Command
```bash
python -m flare.train policy=vlsource task=hook_package session=smoke_vlsource seed=0 device=cuda:0 train.steps=1 train.batch_size=4 train.num_workers=0 val.val_offline_freq=1 val.val_online_freq=0 train.save_freq=1 wandb.enable=false policy.task_id=2
```

### Results
- **Dataloader**: 20509 frames | 100 episodes | 4837 batches
- **SourceFusion**: `SourceFusion enabled: type=gated_residual`
- **Parameters**: 32.28M (vs 31.09M for condinst)
- **Validation**: Offline validation at step 1
  - loss: 2.485
  - flow_loss: 1.141
  - consistency_loss: 1.074
  - action_mse: 0.057
- **Checkpoint**: Saved to `flare_outputs/avaloha_hook_package/vita/smoke_vlsource/checkpoints/step_0000000001`
- **Status**: PASS

### Verification
- [x] Dataloader loads data correctly
- [x] SourceFusion initialized with fusion_type=gated_residual
- [x] task_id fixed to 2 (from config override)
- [x] inst_embed shape: (B, 128)
- [x] fused source shape matches obs_latents shape: (B, 512)
- [x] compute_loss runs with source fusion applied before flow matching
- [x] No random task_id generation
- [x] All task_ids in batch are identical (single-task training)

---

## Shape Verification Tests

### condinst
```python
# InstructionEmbedder
inst_embed = embedder(task_ids)  # task_ids: (B,) -> inst_embed: (B, 128)
# Verified: inst_embed.shape == (4, 128)

# get_task_id_from_batch_or_config
# Priority 1: batch['task_index'] -> works
# Priority 2: config.policy.task_id -> works
# Priority 3: config.task.task_id -> works
# Fallback: ValueError (no random generation)
```

### vlsource
```python
# SourceFusion - gated_residual
z_fused = fusion(z_img, inst_embed)  # z_img: (B, 512), inst_embed: (B, 128) -> z_fused: (B, 512)
# Verified: z_fused.shape == z_img.shape == (4, 512)

# SourceFusion - film
z_fused = fusion_film(z_img, inst_embed)  # z_img: (B, 512), inst_embed: (B, 128) -> z_fused: (B, 512)
# Verified: z_fused.shape == z_img.shape == (4, 512)
```

---

## Task ID Behavior

| Test | Expected | Result |
|------|----------|--------|
| batch['task_index'] present | Use batch value | PASS |
| config.policy.task_id set | Use config value | PASS |
| config.task.task_id set | Use config value | PASS |
| No task_id available | ValueError (no random) | PASS |
| Single-task batch | All task_ids identical | PASS |
| task_ids dtype | torch.long | PASS |

---

## Parameter Count Comparison

| Policy | Parameters | Notes |
|--------|-----------|-------|
| baseline | ~31.09M | No instruction components |
| condinst | ~31.09M | InstructionEmbedder + FiLM projection in flow_net |
| vlsource | ~32.28M | +1.19M for SourceFusion (gated_residual) |

---

## Conclusion

All three policies pass smoke test:
- **baseline**: Standard VITA, no instruction info
- **condinst**: Instruction as external condition (FiLM in flow_net)
- **vlsource**: Instruction fused into source latent (gated_residual)

**Ready to proceed to Stage 1 short training.**
