#!/bin/bash

# Configuration des services
SERVICES_DIR=$(pwd)
LOGS_DIR="$SERVICES_DIR/logs"

# Configuration du watchdog
SERVER_PORT="5000"
SERVER_APP="app.py"
CHECK_INTERVAL="10"

# Configuration des monitors
SYSTEM_MONITOR_INTERVAL="600"  # 10 minutes
USER_MONITOR_CHECK_INTERVAL="5"  # 5 secondes