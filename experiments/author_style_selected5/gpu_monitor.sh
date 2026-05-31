#!/usr/bin/env bash
# =============================================================================
# GPU Monitor Script - 动态查看显卡状态
# =============================================================================
# Usage:
#   bash gpu_monitor.sh          # 实时显示GPU状态
#   bash gpu_monitor.sh --log    # 记录到日志文件
# =============================================================================

LOG_FILE="/opt/data/lmx/VLA/VITA/experiments/author_style_selected5/logs_paper_matching/gpu_monitor.log"
INTERVAL=5  # 刷新间隔（秒）

# 解析参数
if [[ "$1" == "--log" ]]; then
    MODE="log"
else
    MODE="live"
fi

show_header() {
    echo "========================================"
    echo "GPU Monitor - $(date '+%Y-%m-%d %H:%M:%S')"
    echo "========================================"
}

show_gpu_info() {
    nvidia-smi --query-gpu=timestamp,name,temperature.gpu,utilization.gpu,utilization.memory,memory.used,memory.free,memory.total,power.draw,power.limit \
        --format=csv,noheader
}

show_processes() {
    echo ""
    echo "GPU Processes:"
    nvidia-smi | grep -E "python|flare" | grep -v grep | head -10
}

show_training_progress() {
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
}

if [[ "$MODE" == "log" ]]; then
    # 日志模式
    while true; do
        echo "$(date '+%Y-%m-%d %H:%M:%S')" >> "$LOG_FILE"
        show_gpu_info >> "$LOG_FILE"
        echo "" >> "$LOG_FILE"
        sleep "$INTERVAL"
    done
else
    # 实时监控模式
    while true; do
        clear
        show_header
        echo ""
        show_gpu_info
        show_processes
        show_training_progress
        echo ""
        echo "Refresh: ${INTERVAL}s | Press Ctrl+C to exit"
        sleep "$INTERVAL"
    done
fi
