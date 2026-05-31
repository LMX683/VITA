/opt/data/lmx/miniconda3/envs/vita/bin/python -m flare.train \
    policy=condinst \
    task=robomimic_square \
    session=condinst_seed0 \
    seed=0 \
    device=cuda:0 \
    train.steps=10000 \
    train.batch_size=128 \
    train.num_workers=8 \
    val.val_offline_freq=500 \
    val.val_online_freq=0 \
    train.save_freq=2000 \
    wandb.enable=false \
    policy.task_id=7
