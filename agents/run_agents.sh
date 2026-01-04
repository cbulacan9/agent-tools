#!/bin/bash
# ==============================================================================
# run_agents.sh - Launch Claude Code sessions for agent roles via tmux
# ==============================================================================
# A generic utility for launching multi-agent Claude Code sessions.
# Works with any project that has a prompts/roles/*.md structure.
#
# Usage:
#   run_agents.sh [options] [roles...]
#
# Options:
#   -p, --project PATH    Project directory (default: current directory)
#   -s, --session NAME    Tmux session name (default: derived from project)
#   -r, --roles-dir PATH  Roles directory relative to project (default: prompts/roles)
#   -l, --list            List available roles and exit
#   -k, --kill            Kill existing session and exit
#   -a, --attach          Attach to existing session (don't launch new)
#   -h, --help            Show this help
#
# Examples:
#   run_agents.sh                          # All roles in current project
#   run_agents.sh arch impl                # Specific roles only
#   run_agents.sh -p ~/projects/client-a   # Different project
#   run_agents.sh -l                       # List available roles
#
# Role shortcuts (built-in):
#   architect, arch    -> system_architect
#   impl, engineer     -> implementation_engineer
#   test, tester       -> test_engineer
#   review, reviewer   -> pr_reviewer
#   qa                 -> qa_engineer
#   docs               -> documentation
# ==============================================================================

set -e

# Defaults
PROJECT_DIR=""
SESSION_NAME=""
ROLES_SUBDIR="prompts/roles"
ACTION="launch"
SELECTED_ROLES=()
TILED=false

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

# Map common shortcuts to full role names
resolve_role() {
    case "$1" in
        architect|arch)     echo "system_architect" ;;
        impl|engineer)      echo "implementation_engineer" ;;
        test|tester)        echo "test_engineer" ;;
        review|reviewer)    echo "pr_reviewer" ;;
        qa)                 echo "qa_engineer" ;;
        docs)               echo "documentation" ;;
        *)                  echo "$1" ;;
    esac
}

# Shorten role name for tmux window title
get_window_name() {
    local role="$1"
    # Remove common suffixes, truncate
    echo "$role" | sed -E 's/_engineer$//; s/_architect$//' | cut -c1-12
}

# Derive session name from project directory
derive_session_name() {
    local project="$1"
    local basename
    basename=$(basename "$project")
    echo "claude-${basename}" | tr '[:upper:]' '[:lower:]' | tr ' ' '-'
}

# Get all available roles in project
get_available_roles() {
    local roles_dir="$1"
    if [ -d "$roles_dir" ]; then
        find "$roles_dir" -maxdepth 1 -name "*.md" -type f 2>/dev/null | while read -r file; do
            basename "$file" .md
        done | sort
    fi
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
            -r|--roles-dir)
                ROLES_SUBDIR="$2"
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
    local roles_dir="$PROJECT_DIR/$ROLES_SUBDIR"
    
    echo "Project: $PROJECT_DIR"
    echo "Roles directory: $roles_dir"
    echo ""
    
    if [ ! -d "$roles_dir" ]; then
        log_error "Roles directory not found"
        echo ""
        echo "Expected structure:"
        echo "  $PROJECT_DIR/"
        echo "    prompts/"
        echo "      roles/"
        echo "        system_architect.md"
        echo "        implementation_engineer.md"
        echo "        ..."
        exit 1
    fi
    
    echo "Available roles:"
    get_available_roles "$roles_dir" | while read -r role; do
        echo "  - $role"
    done
    
    echo ""
    echo "Built-in shortcuts:"
    echo "  arch, architect  -> system_architect"
    echo "  impl, engineer   -> implementation_engineer"
    echo "  test, tester     -> test_engineer"
    echo "  review, reviewer -> pr_reviewer"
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
    local roles_dir="$PROJECT_DIR/$ROLES_SUBDIR"
    
    # Validate roles directory
    if [ ! -d "$roles_dir" ]; then
        log_error "Roles directory not found: $roles_dir"
        exit 1
    fi

    # Determine which roles to launch
    local roles_to_launch=()
    
    if [ ${#SELECTED_ROLES[@]} -eq 0 ]; then
        # No specific roles: launch all
        while IFS= read -r role; do
            [ -n "$role" ] && roles_to_launch+=("$role")
        done < <(get_available_roles "$roles_dir")
    else
        # Resolve selected roles
        for arg in "${SELECTED_ROLES[@]}"; do
            local resolved
            resolved=$(resolve_role "$arg")
            if [ -f "$roles_dir/${resolved}.md" ]; then
                roles_to_launch+=("$resolved")
            else
                log_warn "Role not found: $arg -> $resolved"
            fi
        done
    fi

    if [ ${#roles_to_launch[@]} -eq 0 ]; then
        log_error "No valid roles to launch"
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
    local first_file="$roles_dir/${first_role}.md"

    tmux new-session -d -s "$SESSION_NAME" -n "$first_window" -c "$PROJECT_DIR"
    tmux send-keys -t "$SESSION_NAME:$first_window" \
        "claude --system-prompt \"$first_file\"" Enter
    log_success "$first_role -> $first_window"

    # Launch remaining roles
    for role in "${roles_to_launch[@]:1}"; do
        local window_name
        window_name=$(get_window_name "$role")
        local role_file="$roles_dir/${role}.md"

        if [ "$TILED" = true ]; then
            # Split current pane and launch there
            tmux split-window -t "$SESSION_NAME" -c "$PROJECT_DIR"
            tmux send-keys -t "$SESSION_NAME" \
                "claude --system-prompt \"$role_file\"" Enter
        else
            # Create new window
            tmux new-window -t "$SESSION_NAME" -n "$window_name" -c "$PROJECT_DIR"
            tmux send-keys -t "$SESSION_NAME:$window_name" \
                "claude --system-prompt \"$role_file\"" Enter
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
