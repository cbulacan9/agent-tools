#!/bin/bash
# ==============================================================================
# agents.sh - Quick helper for managing Claude agent tmux sessions
# ==============================================================================
# Usage:
#   agents.sh [command] [options]
#
# Commands:
#   (none), attach   Attach to session for current/specified project
#   status, s        Show session status
#   kill, k          Kill session
#   list, l          List available roles
#   run [roles...]   Launch agents (passes through to run_agents.sh)
#
# Options:
#   -p, --project    Project directory (default: current directory)
#   -s, --session    Session name override
#
# Examples:
#   agents.sh                     # Attach to current project's session
#   agents.sh status              # Check if session is running
#   agents.sh -p ~/client-a kill  # Kill specific project's session
#   agents.sh run arch impl       # Launch specific roles
# ==============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR=""
SESSION_NAME=""
COMMAND="attach"
EXTRA_ARGS=()

# Parse arguments
while [[ $# -gt 0 ]]; do
    case "$1" in
        -p|--project)
            PROJECT_DIR="$2"
            shift 2
            ;;
        -s|--session)
            SESSION_NAME="$2"
            shift 2
            ;;
        status|s)
            COMMAND="status"
            shift
            ;;
        kill|k|stop)
            COMMAND="kill"
            shift
            ;;
        list|l|roles)
            COMMAND="list"
            shift
            ;;
        attach|a)
            COMMAND="attach"
            shift
            ;;
        run|start|launch)
            COMMAND="run"
            shift
            # Collect remaining args for run_agents.sh
            EXTRA_ARGS=("$@")
            break
            ;;
        help|h|--help|-h)
            sed -n '2,/^# ====/p' "$0" | head -n -1 | cut -c3-
            exit 0
            ;;
        *)
            EXTRA_ARGS+=("$1")
            shift
            ;;
    esac
done

# Default project
[ -z "$PROJECT_DIR" ] && PROJECT_DIR="$(pwd)"
PROJECT_DIR="$(cd "$PROJECT_DIR" 2>/dev/null && pwd)" || {
    echo "Error: Project directory not found" >&2
    exit 1
}

# Derive session name
if [ -z "$SESSION_NAME" ]; then
    SESSION_NAME="claude-$(basename "$PROJECT_DIR" | tr '[:upper:]' '[:lower:]' | tr ' ' '-')"
fi

case "$COMMAND" in
    status)
        echo "Project: $PROJECT_DIR"
        echo "Session: $SESSION_NAME"
        echo ""
        if tmux has-session -t "$SESSION_NAME" 2>/dev/null; then
            echo "Status: RUNNING"
            echo ""
            echo "Windows:"
            tmux list-windows -t "$SESSION_NAME" -F "  #I: #W"
        else
            echo "Status: NOT RUNNING"
            echo ""
            echo "Start with: agents.sh run"
        fi
        ;;

    kill)
        if tmux has-session -t "$SESSION_NAME" 2>/dev/null; then
            tmux kill-session -t "$SESSION_NAME"
            echo "Killed session '$SESSION_NAME'"
        else
            echo "Session '$SESSION_NAME' not running"
        fi
        ;;

    list)
        "$SCRIPT_DIR/run_agents.sh" -p "$PROJECT_DIR" --list
        ;;

    attach)
        if tmux has-session -t "$SESSION_NAME" 2>/dev/null; then
            tmux attach -t "$SESSION_NAME"
        else
            echo "Session '$SESSION_NAME' not running"
            echo ""
            echo "Start with: agents.sh run"
            exit 1
        fi
        ;;

    run)
        "$SCRIPT_DIR/run_agents.sh" -p "$PROJECT_DIR" -s "$SESSION_NAME" "${EXTRA_ARGS[@]}"
        ;;
esac
