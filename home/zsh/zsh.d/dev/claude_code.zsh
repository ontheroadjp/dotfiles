export CLAUDE_CODE_DISABLE_TERMINAL_TITLE=1

claude() {
    emulate -L zsh

    setopt local_traps
    _claude_cleanup() {
        echo "TRAP"
    #     if [[ -n $TMUX ]]; then
    #         local pane_id num
    #         pane_id=$(tmux display-message -p "#{pane_id}" 2>/dev/null)
    #         if [[ -n $pane_id ]]; then
    #             num=$(goslack list | awk -v pid="$pane_id" 'NR>1 && $4==pid {print $1; exit}')
    #             if [[ -n $num ]]; then
    #                 goslack rm "$num" --notify "claude が終了したためマッピングを解除しました。"
    #             fi
    #         fi
    #     fi
        tmux select-pane -T "shell"
        bash ~/.claude/hooks/tmux-agent-status.sh 2>/dev/null;
    }

    trap _claude_cleanup EXIT
    echo -n "node: " && node -v
    # goslack
    tmux select-pane -T "claude"
    bash ~/.claude/hooks/tmux-agent-status.sh ✅ 2>/dev/null;
    if [[ -n ${TMUX_PANE:-} ]]; then
        # A window rename failure should not prevent the agent from starting.
        tmux rename-window -t "$TMUX_PANE" -- "${${PWD:t}:-/}" || true
    fi
    local agent_status=0
    command claude "$@" || agent_status=$?
    if [[ -n ${TMUX_PANE:-} ]]; then
        # Preserve the agent's exit status if the window can no longer be renamed.
        tmux rename-window -t "$TMUX_PANE" -- zsh || true
    fi
    return "$agent_status"
}

