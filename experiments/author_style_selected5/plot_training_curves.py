#!/usr/bin/env python3
"""
Plot training curves from VITA paper-matching experiments.
Generates loss curves similar to the paper.
Usage: python plot_training_curves.py
"""

import re
import json
from pathlib import Path
from datetime import datetime

import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt


def parse_log_file(log_path):
    """Parse training log file and extract step/loss data."""
    data = {
        'train_steps': [],
        'train_loss': [],
        'val_steps': [],
        'val_loss': [],
        'val_action_mse': []
    }

    if not Path(log_path).exists():
        return data

    # Check for resume offset
    resume_offset = 0
    with open(log_path, 'r') as f:
        for line in f:
            # Check for resume message: "Starting training from step 10000 to 25000"
            resume_match = re.search(r'Starting training from step (\d+) to', line)
            if resume_match:
                resume_offset = int(resume_match.group(1))
                break

    with open(log_path, 'r') as f:
        for line in f:
            # Training step: "step:100 smpl:13K ... loss:1.914"
            train_match = re.search(r'step:(\d+)\s+smpl:\S+\s+ep:\S+\s+epch:\S+\s+loss:([\d.]+)', line)
            if train_match:
                step = int(train_match.group(1)) + resume_offset
                loss = float(train_match.group(2))
                data['train_steps'].append(step)
                data['train_loss'].append(loss)

            # Validation: "Validation metrics: {'loss': 0.407, ...}"
            val_match = re.search(r"Validation metrics: \{.*?'loss':\s+([\d.]+).*?'action_mse':\s+([\d.]+)", line)
            if val_match:
                val_loss = float(val_match.group(1))
                action_mse = float(val_match.group(2))
                if data['train_steps']:
                    data['val_steps'].append(data['train_steps'][-1])
                data['val_loss'].append(val_loss)
                data['val_action_mse'].append(action_mse)

    return data


def plot_training_curves(data_dict, output_path):
    """Plot training curves for all tasks."""
    fig, axes = plt.subplots(2, 2, figsize=(14, 10))
    fig.suptitle('VITA Paper-Matching Training Curves', fontsize=14, fontweight='bold')

    tasks = list(data_dict.keys())
    colors = ['#1f77b4', '#ff7f0e', '#2ca02c', '#d62728']

    for idx, (task, data) in enumerate(data_dict.items()):
        ax = axes[idx // 2, idx % 2]

        if data['train_steps']:
            ax.plot(data['train_steps'], data['train_loss'],
                   color=colors[idx], alpha=0.7, linewidth=1, label='Train Loss')

        if data['val_steps']:
            ax.scatter(data['val_steps'], data['val_loss'],
                      color=colors[idx], s=20, marker='o', label='Val Loss', zorder=5)

        ax.set_xlabel('Training Steps', fontsize=10)
        ax.set_ylabel('Loss', fontsize=10)
        ax.set_title(task.replace('_', ' ').title(), fontsize=11, fontweight='bold')
        ax.legend(loc='upper right')
        ax.grid(True, alpha=0.3)
        ax.set_yscale('log')

    plt.tight_layout()
    plt.savefig(output_path, dpi=150, bbox_inches='tight')
    print(f"Saved plot to {output_path}")


def main():
    log_dir = Path('/opt/data/lmx/VLA/VITA/experiments/author_style_selected5/logs_paper_matching')
    output_dir = Path('/opt/data/lmx/VLA/VITA/experiments/author_style_selected5/site')
    output_dir.mkdir(exist_ok=True)

    tasks = {
        'hook_package': log_dir / 'hook_package_baseline_seed0.log',
        'slot_insertion': log_dir / 'slot_insertion_baseline_seed0.log',
        'thread_needle': log_dir / 'thread_needle_baseline_seed0.log',
        'robomimic_square': log_dir / 'robomimic_square_baseline_seed0.log',
    }

    data_dict = {}
    for task, log_path in tasks.items():
        data = parse_log_file(log_path)
        data_dict[task] = data
        print(f"{task}: {len(data['train_steps'])} train points, {len(data['val_steps'])} val points")

    # Save JSON
    json_path = output_dir / 'training_curves.json'
    with open(json_path, 'w') as f:
        json.dump(data_dict, f, indent=2)
    print(f"Saved JSON to {json_path}")

    # Plot
    plot_path = output_dir / 'training_curves.png'
    plot_training_curves(data_dict, plot_path)

    # Generate HTML
    html_content = generate_html_report(data_dict)
    html_path = output_dir / 'training_curves.html'
    with open(html_path, 'w') as f:
        f.write(html_content)
    print(f"Saved HTML to {html_path}")


def generate_html_report(data_dict):
    html = """<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <title>VITA Training Curves</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 20px; background: #f5f5f5; }
        .container { max-width: 1200px; margin: 0 auto; background: white; padding: 20px; border-radius: 8px; }
        h1 { color: #333; text-align: center; }
        .task-grid { display: grid; grid-template-columns: repeat(2, 1fr); gap: 20px; margin-top: 20px; }
        .task-card { background: #f8f9fa; padding: 15px; border-radius: 8px; border-left: 4px solid #4a90d9; }
        .task-card h3 { margin-top: 0; color: #4a90d9; }
        table { width: 100%; border-collapse: collapse; margin-top: 10px; }
        th, td { padding: 8px; text-align: left; border: 1px solid #ddd; }
        th { background: #4a90d9; color: white; }
        tr:nth-child(even) { background: #f9f9f9; }
    </style>
</head>
<body>
    <div class="container">
        <h1>VITA Paper-Matching Training Curves</h1>
        <p style="text-align: center; color: #666;">
            Generated: """ + datetime.now().strftime('%Y-%m-%d %H:%M:%S') + """
        </p>
        <div class="task-grid">
"""

    for task, data in data_dict.items():
        train_points = len(data['train_steps'])
        val_points = len(data['val_steps'])
        latest_loss = data['train_loss'][-1] if data['train_loss'] else 'N/A'
        latest_step = data['train_steps'][-1] if data['train_steps'] else 'N/A'

        html += f"""
        <div class="task-card">
            <h3>{task.replace('_', ' ').title()}</h3>
            <table>
                <tr><th>Metric</th><th>Value</th></tr>
                <tr><td>Latest Step</td><td>{latest_step}</td></tr>
                <tr><td>Latest Loss</td><td>{latest_loss}</td></tr>
                <tr><td>Train Points</td><td>{train_points}</td></tr>
                <tr><td>Val Points</td><td>{val_points}</td></tr>
            </table>
        </div>
"""

    html += """
        </div>
        <h2 style="margin-top: 30px;">Training Curves</h2>
        <img src="training_curves.png" style="width: 100%; max-width: 1000px; display: block; margin: 0 auto;">
        <hr style="margin: 30px 0;">
        <p style="text-align: center; color: #666;">
            VITA Paper-Matching Experiment | Training in Progress
        </p>
    </div>
</body>
</html>
"""
    return html


if __name__ == '__main__':
    main()
