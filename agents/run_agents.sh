#!/bin/bash
# ==============================================================================
# run_agents.sh - Launch Claude Code sessions with role-based skills via tmux
# ==============================================================================
# A utility for launching multi-agent Claude Code sessions.
# Each agent uses a global skill from ~/.claude/skills/ to define its role.
#
# Usage:
#   run_agents.sh [options] [roles...]
#
# Options:
#   -p, --project PATH    Project directory (default: current directory)
#   -s, --session NAME    Tmux session name (default: derived from project)
#   -l, --list            List available roles and exit
#   -k, --kill            Kill existing session and exit
#   -a, --attach          Attach to existing session (don't launch new)
#   -t, --tiled           Use tiled pane layout instead of windows
#   -h, --help            Show this help
#
# Examples:
#   run_agents.sh                          # All roles in current project
#   run_agents.sh arch impl                # Specific roles only
#   run_agents.sh -p ~/projects/client-a   # Different project
#   run_agents.sh -l                       # List available roles
#
# Role shortcuts (built-in):
#   architect, arch    -> system-architect
#   impl, engineer     -> implementation-engineer
#   test, tester       -> test-engineer
#   review, reviewer   -> pr-reviewer
#
# Skills are loaded from ~/.claude/skills/ (global) or .claude/skills/ (project)
# Install skills: cp -r /path/to/tools/skills/* ~/.claude/skills/
# ==============================================================================

set -e

# Defaults
PROJECT_DIR=""
SESSION_NAME=""
ACTION="launch"
SELECTED_ROLES=()
TILED=false

# Available roles (matching skill names in ~/.claude/skills/)
AVAILABLE_ROLES=(
    "system-architect"
    "implementation-engineer"
    "test-engineer"
    "pr-reviewer"
)

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

log_info()    { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[OK]${NC} $1"; }
log_warn()    { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error()   { echo -e "${RED}[ERROR]${NC} $1" >&2; }

usage() {
    sed -n '2,/^# ====/p' "$0" | head -n -1 | cut -c3-
    exit 0
}

# Map common shortcuts to role names
resolve_role() {
    case "$1" in
        architect|arch)     echo "system-architect" ;;
        impl|engineer)      echo "implementation-engineer" ;;
        test|tester)        echo "test-engineer" ;;
        review|reviewer)    echo "pr-reviewer" ;;
        *)                  echo "$1" ;;
    esac
}

# Shorten role name for tmux window title
get_window_name() {
    local role="$1"
    echo "$role" | sed -E 's/-engineer$//; s/-architect$//; s/^system-//' | cut -c1-12
}

# Derive session name from project directory
derive_session_name() {
    local project="$1"
    local basename
    basename=$(basename "$project")
    echo "claude-${basename}" | tr '[:upper:]' '[:lower:]' | tr ' ' '-'
}

# Check if a skill exists globally or in project
skill_exists() {
    local skill="$1"
    [ -f "$HOME/.claude/skills/$skill/SKILL.md" ] || \
    [ -f "$PROJECT_DIR/.claude/skills/$skill/SKILL.md" ]
}

# Check prerequisites
check_prerequisites() {
    local missing=()

    command -v tmux &>/dev/null || missing+=("tmux")
    command -v claude &>/dev/null || missing+=("claude")

    if [ ${#missing[@]} -gt 0 ]; then
        log_error "Missing required tools: ${missing[*]}"
        exit 1
    fi
}

# Parse arguments
parse_args() {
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
            -l|--list)
                ACTION="list"
                shift
                ;;
            -t|--tiled)
                TILED=true
                shift
                ;;
            -k|--kill)
                ACTION="kill"
                shift
                ;;
            -a|--attach)
                ACTION="attach"
                shift
                ;;
            -h|--help)
                usage
                ;;
            -*)
                log_error "Unknown option: $1"
                exit 1
                ;;
            *)
                SELECTED_ROLES+=("$1")
                shift
                ;;
        esac
    done

    # Default project to current directory
    if [ -z "$PROJECT_DIR" ]; then
        PROJECT_DIR="$(pwd)"
    fi

    # Resolve to absolute path
    PROJECT_DIR="$(cd "$PROJECT_DIR" 2>/dev/null && pwd)" || {
        log_error "Project directory not found: $PROJECT_DIR"
        exit 1
    }

    # Derive session name if not provided
    if [ -z "$SESSION_NAME" ]; then
        SESSION_NAME=$(derive_session_name "$PROJECT_DIR")
    fi
}

# List available roles
do_list() {
    echo "Project: $PROJECT_DIR"
    echo ""
    echo "Available roles:"
    for role in "${AVAILABLE_ROLES[@]}"; do
        local status="?"
        if skill_exists "$role"; then
            status="installed"
        else
            status="not found"
        fi
        echo "  - $role ($status)"
    done

    echo ""
    echo "Built-in shortcuts:"
    echo "  arch, architect  -> system-architect"
    echo "  impl, engineer   -> implementation-engineer"
    echo "  test, tester     -> test-engineer"
    echo "  review, reviewer -> pr-reviewer"

    echo ""
    echo "Core skills (auto-invoked by Claude based on context):"
    echo "  - production-safety"
    echo "  - git-discipline"
    echo "  - test-first-workflow"
    echo "  - document-changes"

    echo ""
    echo "Skills location: ~/.claude/skills/"
    if [ -d "$HOME/.claude/skills" ]; then
        echo "Installed skills:"
        ls -1 "$HOME/.claude/skills" 2>/dev/null | while read -r skill; do
            echo "  - $skill"
        done
    else
        log_warn "No global skills installed"
        echo "Install with: cp -r /path/to/tools/skills/* ~/.claude/skills/"
    fi
}

# Kill session
do_kill() {
    if tmux has-session -t "$SESSION_NAME" 2>/dev/null; then
        tmux kill-session -t "$SESSION_NAME"
        log_success "Killed session '$SESSION_NAME'"
    else
        log_info "Session '$SESSION_NAME' is not running"
    fi
}

# Attach to session
do_attach() {
    if tmux has-session -t "$SESSION_NAME" 2>/dev/null; then
        tmux attach -t "$SESSION_NAME"
    else
        log_error "Session '$SESSION_NAME' is not running"
        echo "Start with: run_agents.sh -p $PROJECT_DIR"
        exit 1
    fi
}

# Launch agents
do_launch() {
    # Determine which roles to launch
    local roles_to_launch=()

    if [ ${#SELECTED_ROLES[@]} -eq 0 ]; then
        # No specific roles: launch all available
        for role in "${AVAILABLE_ROLES[@]}"; do
            if skill_exists "$role"; then
                roles_to_launch+=("$role")
            fi
        done
    else
        # Resolve and validate selected roles
        for arg in "${SELECTED_ROLES[@]}"; do
            local resolved
            resolved=$(resolve_role "$arg")
            if skill_exists "$resolved"; then
                roles_to_launch+=("$resolved")
            else
                log_warn "Skill not found: $arg -> $resolved (skipping)"
            fi
        done
    fi

    if [ ${#roles_to_launch[@]} -eq 0 ]; then
        log_error "No valid roles to launch"
        echo ""
        echo "Install skills first:"
        echo "  cp -r /path/to/tools/skills/* ~/.claude/skills/"
        exit 1
    fi

    # Session info
    echo -e "${CYAN}Project:${NC}  $PROJECT_DIR"
    echo -e "${CYAN}Session:${NC}  $SESSION_NAME"
    echo -e "${CYAN}Agents:${NC}   ${#roles_to_launch[@]}"
    echo ""

    # Kill existing session
    if tmux has-session -t "$SESSION_NAME" 2>/dev/null; then
        log_warn "Killing existing session '$SESSION_NAME'"
        tmux kill-session -t "$SESSION_NAME"
    fi

    # Create session with first role
    local first_role="${roles_to_launch[0]}"
    local first_window
    first_window=$(get_window_name "$first_role")

    tmux new-session -d -s "$SESSION_NAME" -n "$first_window" -c "$PROJECT_DIR"
    tmux send-keys -t "$SESSION_NAME:$first_window" "claude" Enter
    sleep 2
    # Invoke the skill and initialize
    tmux send-keys -t "$SESSION_NAME:$first_window" \
        "Use the /$first_role skill. Then summarize your role and find the project plan." Enter
    log_success "$first_role -> $first_window"

    # Launch remaining roles
    for role in "${roles_to_launch[@]:1}"; do
        local window_name
        window_name=$(get_window_name "$role")

        if [ "$TILED" = true ]; then
            tmux split-window -t "$SESSION_NAME" -c "$PROJECT_DIR"
            tmux send-keys -t "$SESSION_NAME" "claude" Enter
            sleep 2
            tmux send-keys -t "$SESSION_NAME" \
                "Use the /$role skill. Then summarize your role and find the project plan." Enter
        else
            tmux new-window -t "$SESSION_NAME" -n "$window_name" -c "$PROJECT_DIR"
            tmux send-keys -t "$SESSION_NAME:$window_name" "claude" Enter
            sleep 2
            tmux send-keys -t "$SESSION_NAME:$window_name" \
                "Use the /$role skill. Then summarize your role and find the project plan." Enter
        fi
        log_success "$role -> $window_name"
        sleep 0.3
    done

    # Apply tiled layout if requested
    if [ "$TILED" = true ]; then
        tmux select-layout -t "$SESSION_NAME" tiled
    fi

    echo ""
    log_success "All agents launched!"
    echo ""
    echo "Commands:"
    echo "  Attach:   tmux attach -t $SESSION_NAME"
    echo "  Windows:  Ctrl-b w  |  Ctrl-b [0-9]"
    echo "  Detach:   Ctrl-b d"
    echo "  Kill:     run_agents.sh -s $SESSION_NAME -k"
    echo ""

    # Prompt to attach if interactive
    if [ -t 0 ] && [ -t 1 ]; then
        read -p "Attach now? [Y/n] " -n 1 -r
        echo
        [[ ! $REPLY =~ ^[Nn]$ ]] && tmux attach -t "$SESSION_NAME"
    fi
}

# Main
main() {
    parse_args "$@"
    check_prerequisites

    case "$ACTION" in
        list)   do_list ;;
        kill)   do_kill ;;
        attach) do_attach ;;
        launch) do_launch ;;
    esac
}

main "$@"
