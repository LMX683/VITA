/opt/data/lmx/miniconda3/envs/vita/bin/python -m flare.train \
    policy=baseline \
    task=robomimic_square \
    session=robomimic_square_baseline_seed0 \
    seed=0 \
    device=cuda:0 \
    train.steps=25000 \
    train.batch_size=128 \
    train.num_workers=8 \
    val.val_offline_freq=200 \
    val.val_online_freq=0 \
    val.eval_n_episodes=50 \
    val.eval_n_envs=5 \
    train.save_freq=5000 \
    wandb.enable=false
