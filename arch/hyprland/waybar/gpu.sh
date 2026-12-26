#!/usr/bin/env bash
# Waybar: NVIDIA GPU usage and temperature, with memory in the tooltip.
# The color follows the temperature: a busy GPU is fine, a hot one isn't.
nvidia-smi --query-gpu=name,utilization.gpu,temperature.gpu,memory.used,memory.total \
  --format=csv,noheader,nounits | awk -F', ' -v label="<span color='#928374'>GPU</span>" 'NR == 1 {
  class = $3 >= 88 ? "critical" : $3 >= 80 ? "warning" : ""
  printf "{\"text\":\"%s %2d%% %2.0f°\",\"class\":\"%s\",", label, $2, $3, class
  printf "\"tooltip\":\"%s\\nUsage %d%% · %.0f°C\\nMemory %.1f / %.1f GB\"}\n", $1, $2, $3, $4/1024, $5/1024
}'
