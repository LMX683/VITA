#!/usr/bin/env python3
"""
Author-Style Single-Task Comparison Results Summarizer

Reads evaluation results from all task+policy combinations and generates
summary tables.

Usage:
    python summarize_author_style_results.py

Output:
    summary.csv  - Machine-readable CSV
    summary.md   - Human-readable markdown table
"""

import csv
import json
import os
from datetime import datetime
from pathlib import Path

# Configuration
PROJECT_DIR = Path("/opt/data/lmx/VLA/VITA")
EXPERIMENT_DIR = PROJECT_DIR / "experiments" / "author_style_comparison"
RUNS_DIR = EXPERIMENT_DIR / "runs"
RESULTS_DIR = EXPERIMENT_DIR / "results"

# Task mapping (task_id -> task_name)
TASK_MAP = {
    0: "pusht",
    1: "cube_transfer",
    2: "hook_package",
    3: "pour_test_tube",
    4: "slot_insertion",
    5: "thread_needle",
    6: "robomimic_can",
    7: "robomimic_square",
}

# Model variants
MODELS = [
    {"name": "baseline", "branch": "vita-baseline", "config": "baseline"},
    {"name": "condinst", "branch": "vita-condinst", "config": "condinst"},
    {"name": "vlsource", "branch": "vita-vlsource", "config": "vlsource"},
]


def load_eval_results(model_name: str, task_name: str) -> dict:
    """Load evaluation results for a model on a specific task."""
    result_file = RESULTS_DIR / task_name / f"{model_name}_seed0_eval.log"
    if not result_file.exists():
        return {}
    # Parse eval log (placeholder - actual parsing depends on eval output format)
    return {}


def get_git_info(model_name: str) -> dict:
    """Get git branch and commit for a model."""
    import subprocess
    branch = next(m["branch"] for m in MODELS if m["name"] == model_name)
    try:
        result = subprocess.run(
            ["git", "-C", str(PROJECT_DIR), "rev-parse", "HEAD"],
            capture_output=True, text=True, check=True
        )
        commit = result.stdout.strip()
    except subprocess.CalledProcessError:
        commit = "unknown"
    return {"branch": branch, "commit": commit}


def get_checkpoint_path(model_name: str, task_name: str) -> str:
    """Find the best checkpoint for a model on a task."""
    run_dir = RUNS_DIR / task_name / f"{model_name}_seed0"
    ckpt_dir = run_dir / "checkpoints"
    if not ckpt_dir.exists():
        return "N/A"
    ckpts = sorted(ckpt_dir.glob("*.pt"))
    return str(ckpts[-1]) if ckpts else "N/A"


def generate_summary():
    """Generate summary CSV and markdown tables."""
    rows = []

    for model in MODELS:
        model_name = model["name"]
        git_info = get_git_info(model_name)

        for task_id, task_name in TASK_MAP.items():
            results = load_eval_results(model_name, task_name)
            ckpt_path = get_checkpoint_path(model_name, task_name)

            row = {
                "task": task_name,
                "policy": model_name,
                "branch": git_info["branch"],
                "commit": git_info["commit"],
                "seed": 0,
                "train_steps": 50000,
                "success_rate": results.get("success_rate", "N/A"),
                "avg_max_reward": results.get("avg_max_reward", "N/A"),
                "inference_ms_per_action": results.get("inference_ms_per_action", "N/A"),
                "gpu_mem_gb": results.get("gpu_mem_gb", "N/A"),
                "num_params_m": results.get("num_params_m", "N/A"),
                "checkpoint_path": ckpt_path,
                "rollout_video_path": results.get("rollout_video_path", "N/A"),
            }
            rows.append(row)

    # Write CSV
    csv_path = EXPERIMENT_DIR / "summary.csv"
    with open(csv_path, "w", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=rows[0].keys() if rows else [])
        writer.writeheader()
        writer.writerows(rows)
    print(f"CSV summary written to: {csv_path}")

    # Write Markdown
    md_path = EXPERIMENT_DIR / "summary.md"
    with open(md_path, "w") as f:
        f.write("# Author-Style Single-Task Comparison Summary\n\n")
        f.write(f"Generated: {datetime.now().isoformat()}\n\n")

        for model in MODELS:
            model_name = model["name"]
            f.write(f"## Policy: {model_name}\n\n")
            f.write(f"- Branch: {model['branch']}\n")
            f.write(f"- Config: {model['config']}\n\n")

            f.write("| Task | Success Rate | Avg Max Reward | Inference (ms/action) | GPU Mem (GB) |\n")
            f.write("|------|-------------|----------------|----------------------|-------------|\n")

            for task_id, task_name in TASK_MAP.items():
                results = load_eval_results(model_name, task_name)
                f.write(f"| {task_name} | {results.get('success_rate', 'N/A')} | "
                       f"{results.get('avg_max_reward', 'N/A')} | "
                       f"{results.get('inference_ms_per_action', 'N/A')} | "
                       f"{results.get('gpu_mem_gb', 'N/A')} |\n")
            f.write("\n")

    print(f"Markdown summary written to: {md_path}")


if __name__ == "__main__":
    generate_summary()
