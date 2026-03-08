#!/bin/bash
#
# ACAS Wrapper Script for macOS
# This script sets up the required environment variables and runs ACAS
#

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Set ACAS environment variables
export ACAS_LEDGERS="$HOME/ACAS"
export ACAS_BIN="$HOME/bin"
export COB_LIBRARY_PATH="$SCRIPT_DIR/common:$SCRIPT_DIR/general:$SCRIPT_DIR/sales:$SCRIPT_DIR/purchase:$SCRIPT_DIR/stock:$SCRIPT_DIR/irs:$HOME/bin"
export COB_SCREEN_ESC=YES
export COB_SCREEN_EXCEPTIONS=YES

# Change to ACAS data directory
cd "$ACAS_LEDGERS" || {
    echo "Error: ACAS directory $ACAS_LEDGERS not found!"
    echo "Creating ACAS directory..."
    mkdir -p "$ACAS_LEDGERS"
    cd "$ACAS_LEDGERS"
}

# Run ACAS from ~/bin (installed location)
"$ACAS_BIN/ACAS"
