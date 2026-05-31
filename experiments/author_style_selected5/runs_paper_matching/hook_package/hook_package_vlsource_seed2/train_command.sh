/opt/data/lmx/miniconda3/envs/vita/bin/python -m flare.train \
    policy=vlsource \
    task=hook_package \
    session=hook_package_vlsource_seed2 \
    seed=2 \
    device=cuda:0 \
    train.steps=25000 \
    train.batch_size=64 \
    train.num_workers=8 \
    val.val_offline_freq=200 \
    val.val_online_freq=0 \
    val.eval_n_episodes=50 \
    val.eval_n_envs=5 \
    train.save_freq=5000 \
    wandb.enable=false \
    policy.task_id=2
