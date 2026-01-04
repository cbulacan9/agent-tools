# Claude Agents - Installation Guide

Quick setup for running `run_agents.sh` across operating systems.

## Prerequisites (All Platforms)

- **tmux** - terminal multiplexer
- **claude** - Claude Code CLI, authenticated
- **bash** - the scripts are bash-based

---

## Windows (WSL)

### 1. Install dependencies

```bash
# In WSL terminal
sudo apt update
sudo apt install -y tmux dos2unix
```

### 2. Install Claude CLI

```bash
# Follow Anthropic's installation instructions
# https://docs.anthropic.com/en/docs/claude-code
npm install -g @anthropic-ai/claude-code
claude auth login
```

### 3. Set up the scripts

```bash
# Create tools directory
mkdir -p /mnt/c/Users/YOUR_USERNAME/business/tools/agents

# Copy scripts there (or git clone your tools repo)
# Then fix line endings (important if created on Windows)
dos2unix /mnt/c/Users/YOUR_USERNAME/business/tools/agents/*.sh

# Make executable
chmod +x /mnt/c/Users/YOUR_USERNAME/business/tools/agents/*.sh
```

### 4. Add to PATH

```bash
# Add to ~/.bashrc
echo 'export PATH="/mnt/c/Users/YOUR_USERNAME/business/tools/agents:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

### 5. Verify

```bash
run_agents.sh --help
```

---

## macOS

### 1. Install dependencies

```bash
brew install tmux
```

### 2. Install Claude CLI

```bash
npm install -g @anthropic-ai/claude-code
claude auth login
```

### 3. Set up the scripts

```bash
# Create tools directory
mkdir -p ~/business/tools/agents

# Copy scripts there (or git clone your tools repo)
chmod +x ~/business/tools/agents/*.sh
```

### 4. Add to PATH

```bash
# Add to ~/.zshrc (macOS default shell)
echo 'export PATH="$HOME/business/tools/agents:$PATH"' >> ~/.zshrc
source ~/.zshrc
```

### 5. Verify

```bash
run_agents.sh --help
```

---

## Linux (Ubuntu/Debian)

### 1. Install dependencies

```bash
sudo apt update
sudo apt install -y tmux
```

### 2. Install Claude CLI

```bash
npm install -g @anthropic-ai/claude-code
claude auth login
```

### 3. Set up the scripts

```bash
# Create tools directory
mkdir -p ~/business/tools/agents

# Copy scripts there (or git clone your tools repo)
chmod +x ~/business/tools/agents/*.sh
```

### 4. Add to PATH

```bash
# Add to ~/.bashrc
echo 'export PATH="$HOME/business/tools/agents:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

### 5. Verify

```bash
run_agents.sh --help
```

---

## Linux (RHEL/CentOS/Fedora)

### 1. Install dependencies

```bash
sudo dnf install -y tmux
```

### 2-5. Same as Ubuntu

Follow steps 2-5 from the Ubuntu section above.

---

## Quick Reference

| OS | Shell Config | Tools Path |
|----|--------------|------------|
| Windows (WSL) | `~/.bashrc` | `/mnt/c/Users/NAME/business/tools/agents` |
| macOS | `~/.zshrc` | `~/business/tools/agents` |
| Linux | `~/.bashrc` | `~/business/tools/agents` |

## Usage

```bash
# Navigate to any project with prompts/roles/*.md structure
cd ~/projects/my-project

# Launch all agents
run_agents.sh

# Launch specific agents
run_agents.sh arch impl

# Launch in tiled pane view
run_agents.sh --tiled

# Check status
agents.sh status

# Kill session
agents.sh kill
```

## Troubleshooting

### "command not found"
```bash
# Check PATH
echo $PATH | tr ':' '\n' | grep agents

# Re-source config
source ~/.bashrc  # or ~/.zshrc on mac
```

### "permission denied"
```bash
chmod +x ~/business/tools/agents/*.sh
```

### "bad interpreter" or weird errors (Windows/WSL)
```bash
# Fix Windows line endings
dos2unix ~/business/tools/agents/*.sh
```

### "tmux not found"
```bash
# Install it
brew install tmux      # mac
sudo apt install tmux  # debian/ubuntu
sudo dnf install tmux  # fedora/rhel
```

### Claude CLI not authenticated
```bash
claude auth login
```
