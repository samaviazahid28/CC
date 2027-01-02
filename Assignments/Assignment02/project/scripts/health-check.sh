#!/bin/bash

BACKENDS=(
    "web-1:10.0.10.62"
    "web-2:10.0.10.135"
    "web-3:10.0.10.136"
)

LOG_FILE="/var/log/backend-health.log"

while true; do
    for backend in "${BACKENDS[@]}"; do
        NAME="${backend%%:*}"
        IP="${backend##*:}"

        if curl -fsS --max-time 5 "http://$IP/" >/dev/null; then
            echo "$(date '+%Y-%m-%d %H:%M:%S') $NAME ($IP): HEALTHY" | tee -a "$LOG_FILE"
        else
            echo "$(date '+%Y-%m-%d %H:%M:%S') ALERT: $NAME ($IP): UNHEALTHY" | tee -a "$LOG_FILE"
        fi
    done

    sleep 30
done
