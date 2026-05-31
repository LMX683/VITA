#!/usr/bin/env bash
# =============================================================================
# Quick Progress Checker
# =============================================================================

echo "========================================"
echo "Training Progress - $(date '+%Y-%m-%d %H:%M:%S')"
echo "========================================"
echo ""

# GPU Status
echo "GPU Status:"
nvidia-smi --query-gpu=name,temperature.gpu,utilization.gpu,memory.used,memory.free --format=csv

echo ""
echo "Training Progress:"
for log in /opt/data/lmx/VLA/VITA/experiments/author_style_selected5/logs_paper_matching/*.log; do
    name=$(basename "$log")
    if [[ "$name" == "launch_master.log" ]] || [[ "$name" == "gpu_monitor.log" ]]; then
        continue
    fi
    if grep -q "Training completed" "$log" 2>/dev/null; then
        echo "  $name: COMPLETED"
    elif grep -q "Starting training" "$log" 2>/dev/null; then
        step=$(grep "step:" "$log" 2>/dev/null | tail -1 | grep -oP 'step:\K[0-9K]+' || echo "starting")
        loss=$(grep "step:" "$log" 2>/dev/null | tail -1 | grep -oP 'loss:\K[0-9.]+' || echo "N/A")
        echo "  $name: step=$step, loss=$loss"
    fi
done

echo ""
echo "========================================"
