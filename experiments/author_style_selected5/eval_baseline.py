#!/usr/bin/env python3
"""
Evaluate a trained baseline policy checkpoint.
"""

import os
import sys
import json
import time
import argparse
import logging
from pathlib import Path
from datetime import datetime

import torch
import numpy as np
from omegaconf import DictConfig, OmegaConf

sys.path.insert(0, "/opt/data/lmx/VLA/VITA")

from flare.policies.vita.vita_policy import VitaPolicy
from flare.utils.eval import create_eval_env, eval_policy
from flare.utils.checkpoints import load_model_weights
from flare.utils.dataset_utils import create_dataset_stats
from gym_av_aloha.datasets.av_aloha_dataset import AVAlohaDatasetMeta


logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)


# Task configurations
TASK_CONFIGS = {
    "hook_package": {
        "env_package": "gym_av_aloha",
        "env_name": "hook-package-v1",
        "flare_task": "avaloha_hook_package",
        "dataset_repo": "iantc104/av_aloha_sim/av_aloha_sim_hook_package",
        "state_dim": 21,
        "action_dim": 21,
        "image_keys": ["observation.images.zed_cam_left"],
        "fps": 8.33,
        "max_episode_steps": 125,
    },
    "slot_insertion": {
        "env_package": "gym_av_aloha",
        "env_name": "slot-insertion-v1",
        "flare_task": "avaloha_slot_insertion",
        "dataset_repo": "iantc104/av_aloha_sim/av_aloha_sim_slot_insertion",
        "state_dim": 21,
        "action_dim": 21,
        "image_keys": ["observation.images.zed_cam_left"],
        "fps": 8.33,
        "max_episode_steps": 125,
    },
    "thread_needle": {
        "env_package": "gym_av_aloha",
        "env_name": "thread-needle-v1",
        "flare_task": "avaloha_thread_needle",
        "dataset_repo": "iantc104/av_aloha_sim/av_aloha_sim_thread_needle",
        "state_dim": 21,
        "action_dim": 21,
        "image_keys": ["observation.images.zed_cam_left"],
        "fps": 8.33,
        "max_episode_steps": 125,
    },
    "robomimic_can": {
        "env_package": "gym_robomimic",
        "env_name": "can-v0",
        "flare_task": "robomimic_can",
        "dataset_repo": "iantc104/robomimic_sim_can",
        "state_dim": 43,
        "action_dim": 7,
        "image_keys": ["observation.images.agentview_image"],
        "fps": 20,
        "max_episode_steps": 200,
    },
    "robomimic_square": {
        "env_package": "gym_robomimic",
        "env_name": "square-v0",
        "flare_task": "robomimic_square",
        "dataset_repo": "iantc104/robomimic_sim_square",
        "state_dim": 43,
        "action_dim": 7,
        "image_keys": ["observation.images.agentview_image"],
        "fps": 20,
        "max_episode_steps": 400,
    },
}


def find_checkpoint(checkpoint_dir: str) -> str:
    """Find the best checkpoint."""
    checkpoint_dir = Path(checkpoint_dir)

    if (checkpoint_dir / "best_pc_success").exists():
        return str(checkpoint_dir / "best_pc_success")
    if (checkpoint_dir / "best_avg_max_reward").exists():
        return str(checkpoint_dir / "best_avg_max_reward")

    step_checkpoints = sorted(checkpoint_dir.glob("step_*"))
    if step_checkpoints:
        return str(step_checkpoints[-1])

    raise FileNotFoundError(f"No checkpoint in {checkpoint_dir}")


def evaluate_baseline(
    task: str,
    checkpoint_path: str = None,
    output_dir: str = None,
    eval_n_episodes: int = 50,
    eval_n_envs: int = 5,
    seed: int = 0,
    device: str = "cuda:0",
    dataset_root: str = None,
):
    """Evaluate baseline policy."""

    if task not in TASK_CONFIGS:
        raise ValueError(f"Unknown task: {task}")

    task_cfg = TASK_CONFIGS[task]

    # Set dataset root
    if dataset_root is None:
        dataset_root = os.environ.get("FLARE_DATASETS_DIR", "/opt/data/lmx/VLA/VITA/gym-av-aloha/outputs")

    # Find checkpoint
    if checkpoint_path is None:
        checkpoint_dir = f"flare_outputs/{task_cfg['flare_task']}/vita/baseline_seed0/checkpoints"
        checkpoint_path = find_checkpoint(checkpoint_dir)

    logger.info(f"Task: {task}")
    logger.info(f"Checkpoint: {checkpoint_path}")

    # Get dataset stats
    logger.info("Loading dataset stats...")
    # repo_id like "iantc104/av_aloha_sim/av_aloha_sim_hook_package" -> path "iantc104/av_aloha_sim_hook_package"
    # The middle part is redundant with the last part, so we just use first and last
    repo_parts = task_cfg["dataset_repo"].split("/")
    if len(repo_parts) == 3 and repo_parts[1] in repo_parts[2]:
        # e.g. "iantc104/av_aloha_sim/av_aloha_sim_hook_package" -> "iantc104/av_aloha_sim_hook_package"
        dataset_root_full = os.path.join(dataset_root, repo_parts[0], repo_parts[2])
    else:
        dataset_root_full = os.path.join(dataset_root, task_cfg["dataset_repo"].replace("/", "_"))
    dataset_meta = AVAlohaDatasetMeta(
        repo_id=task_cfg["dataset_repo"],
        root=dataset_root_full
    )
    stats = dataset_meta.stats

    # Override stats for robomimic tasks
    if "robomimic" in task:
        stats["observation.images.agentview_image"] = {
            "mean": [[[0.485]], [[0.456]], [[0.406]]],
            "std": [[[0.229]], [[0.224]], [[0.225]]],
        }

    # Create config
    config_dict = {
        "policy": {
            "name": "vita",
            "runner": "policy_trainer",
            "action_horizon": 8,
            "pred_horizon": 16,
            "obs_horizon": 1,
            "observer": {"name": "resnet18", "tokenize": False},
            "vita": {
                "decode_flow_latents": True,
                "consistency_weight": 1.0,
                "enc_contrastive_weight": 0.0,
                "flow_contrastive_weight": 0.0,
                "latent_dim": 512,
            },
            "flow_matcher": {"name": "exact", "sigma": 0.0, "num_sampling_steps": 6},
            "flow_net": {
                "name": "simple_flow_net", "hidden_dim": 512, "num_layers": 4,
                "mlp_ratio": 4, "dropout": 0.0,
            },
            "obs_ae": {"recon_weight": 0.0, "hidden_dim": 512, "num_layers": 1},
            "action_ae": {
                "kl_weight": 0.0, "use_variational": False,
                "enc_recon_weight": 0.5, "flow_recon_weight": 0.5,
                "recon_loss_type": "l1", "freeze_encoder": False,
                "freeze_decoder": False,
                "net": {
                    "encoder_type": "cnn", "decoder_type": "simple",
                    "enc_hidden_dim": 512, "dec_hidden_dim": 512,
                    "latent_dim": 512, "num_heads": 8,
                    "mlp_ratio": 4, "dropout": 0.0, "num_layers": 4,
                },
            },
            "use_instruction": False,
            "use_source_fusion": False,
            "task_id": None,
        },
        "task": {
            "name": task,
            "dataset_repo_id": task_cfg["dataset_repo"],
            "dataset_root": dataset_root,
            "state_key": "observation.state",
            "action_key": "action",
            "state_dim": task_cfg["state_dim"],
            "action_dim": task_cfg["action_dim"],
            "image_keys": task_cfg["image_keys"],
            "fps": task_cfg["fps"],
            "env_package": task_cfg["env_package"],
            "env_name": task_cfg["env_name"],
            "env_kwargs": {"max_episode_steps": task_cfg["max_episode_steps"]},
            "override_stats": {},
        },
        "resize_shape": [256, 256],
        "crop_shape": [224, 224],
        "seed": seed,
        "device": device,
        "optimizer_lr": 1e-4,
        "optimizer_betas": [0.95, 0.999],
        "optimizer_eps": 1e-8,
        "optimizer_weight_decay": 1e-6,
        "scheduler_name": "cosine",
        "scheduler_warmup_steps": 500,
        "use_ema": False,
        "ema_power": 0.75,
    }

    config = OmegaConf.create(config_dict)

    # Create policy
    logger.info("Creating policy...")
    policy = VitaPolicy(config, stats=stats)

    # Load checkpoint
    logger.info(f"Loading checkpoint from {checkpoint_path}...")
    load_model_weights(policy, checkpoint_path, device=device)
    policy.to(device)
    policy.eval()

    # Create eval environment
    logger.info(f"Creating {eval_n_envs} eval environments: {task_cfg['env_package']}/{task_cfg['env_name']}")
    eval_env = create_eval_env(
        eval_n_envs=eval_n_envs,
        env_package=task_cfg["env_package"],
        env_name=task_cfg["env_name"],
        env_kwargs={"max_episode_steps": task_cfg["max_episode_steps"]},
    )

    # Run evaluation
    logger.info(f"Running {eval_n_episodes} evaluation episodes...")
    start_time = time.time()

    eval_info = eval_policy(
        env=eval_env,
        policy=policy,
        n_episodes=eval_n_episodes,
        max_episodes_rendered=0,
        videos_dir=None,
        return_episode_data=False,
        start_seed=seed,
    )

    eval_time = time.time() - start_time
    eval_env.close()

    # Extract metrics
    aggregated = eval_info["aggregated"]

    logger.info("="*50)
    logger.info(f"EVALUATION RESULTS for {task}:")
    logger.info(f"  avg_sum_reward: {aggregated['avg_sum_reward']:.4f}")
    logger.info(f"  avg_max_reward: {aggregated['avg_max_reward']:.4f}")
    logger.info(f"  pc_success: {aggregated['pc_success']:.1f}%")
    logger.info(f"  eval_s: {aggregated['eval_s']:.2f}")
    logger.info(f"  eval_ep_s: {aggregated['eval_ep_s']:.4f}")
    logger.info("="*50)

    # Save summary
    if output_dir is None:
        output_dir = f"experiments/author_style_selected5/results/{task}"
    output_dir = Path(output_dir)
    output_dir.mkdir(parents=True, exist_ok=True)

    summary = {
        "task": task,
        "policy": "baseline",
        "training_status": "completed_eval_valid",
        "eval_backfilled": True,
        "eval_backfill_note": "training completed earlier; eval metrics were backfilled after cleanup",
        "eval_n_episodes": eval_n_episodes,
        "avg_sum_reward": aggregated["avg_sum_reward"],
        "avg_max_reward": aggregated["avg_max_reward"],
        "pc_success": aggregated["pc_success"],
        "eval_s": aggregated["eval_s"],
        "eval_ep_s": aggregated["eval_ep_s"],
        "checkpoint_path": checkpoint_path,
        "eval_timestamp": datetime.now().isoformat(),
    }

    summary_json_path = output_dir / "baseline_seed0_summary.json"
    with open(summary_json_path, "w") as f:
        json.dump(summary, f, indent=2)

    summary_md_path = output_dir / "baseline_seed0_summary.md"
    md_content = f"""# {task} / baseline Summary

**Status:** completed_eval_valid

**Note:** training completed earlier; eval metrics were backfilled after cleanup

## Evaluation Metrics

| Metric | Value |
|--------|-------|
| avg_sum_reward | {aggregated['avg_sum_reward']:.4f} |
| avg_max_reward | {aggregated['avg_max_reward']:.4f} |
| pc_success | {aggregated['pc_success']:.1f}% |
| eval_s | {aggregated['eval_s']:.2f} |
| eval_ep_s | {aggregated['eval_ep_s']:.4f} |
| eval_n_episodes | {eval_n_episodes} |

## Checkpoint

Path: `{checkpoint_path}`

## Timestamp

{datetime.now().isoformat()}
"""
    with open(summary_md_path, "w") as f:
        f.write(md_content)

    logger.info(f"Saved summary to {summary_json_path}")

    return summary


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--task", type=str, required=True)
    parser.add_argument("--checkpoint_path", type=str, default=None)
    parser.add_argument("--output_dir", type=str, default=None)
    parser.add_argument("--eval_n_episodes", type=int, default=50)
    parser.add_argument("--eval_n_envs", type=int, default=5)
    parser.add_argument("--seed", type=int, default=0)
    parser.add_argument("--device", type=str, default="cuda:0")
    parser.add_argument("--dataset_root", type=str, default=None)

    args = parser.parse_args()

    evaluate_baseline(
        task=args.task,
        checkpoint_path=args.checkpoint_path,
        output_dir=args.output_dir,
        eval_n_episodes=args.eval_n_episodes,
        eval_n_envs=args.eval_n_envs,
        seed=args.seed,
        device=args.device,
        dataset_root=args.dataset_root,
    )