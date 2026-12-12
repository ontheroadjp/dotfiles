codex() {
    emulate -L zsh
    setopt local_traps

    _codex_cleanup() {
        echo "TRAP"
        if [[ -n $TMUX ]]; then
            local pane_id num
            pane_id=$(tmux display-message -p "#{pane_id}" 2>/dev/null)
            if [[ -n $pane_id ]]; then
                num=$(goslack list | awk -v pid="$pane_id" 'NR>1 && $4==pid {print $1; exit}')
                if [[ -n $num ]]; then
                    goslack rm "$num" --notify "codex が終了したためマッピングを解除しました。"
                fi
            fi
        fi
        tmux select-pane -T "shell"
    }

    # trap _codex_cleanup EXIT

    echo -n "node: "
    node -v || return 1
    echo -n "python3: " && python3 --version
    # goslack
    tmux select-pane -T "codex"
    bash ~/.claude/hooks/tmux-agent-status.sh ✅ 2>/dev/null
    if [[ -n ${TMUX_PANE:-} ]]; then
        # A window rename failure should not prevent the agent from starting.
        tmux rename-window -t "$TMUX_PANE" -- "${${PWD:t}:-/}" || true
    fi
    local agent_status=0
    command codex --sandbox danger-full-access --ask-for-approval on-request "$@" || agent_status=$?
    if [[ -n ${TMUX_PANE:-} ]]; then
        # Preserve the agent's exit status if the window can no longer be renamed.
        tmux rename-window -t "$TMUX_PANE" -- zsh || true
    fi
    return "$agent_status"
}

