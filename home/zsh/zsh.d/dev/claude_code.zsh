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
    local agent_tracked=0 agent_status=0 window_id running_agents reset_window pane_exit_hook
    if [[ -n ${TMUX_PANE:-} ]] &&
        window_id=$(tmux display-message -p -t "$TMUX_PANE" '#{window_id}') &&
        tmux set-option -pF -t "$TMUX_PANE" @ai_claude '#{e|+|:#{?@ai_claude,#{@ai_claude},0},1}'; then
        agent_tracked=1
        reset_window="set-option -wu -t $window_id @ai_window_named ; rename-window -t $window_id -- zsh"
        pane_exit_hook="if-shell -F -t $window_id '$_ai_tmux_window_idle_format' '$reset_window'"
        # Use indexed hooks to preserve other window-local handlers.
        tmux set-option -w -t "$window_id" @ai_window_named 1 \; \
            set-hook -w -t "$window_id" 'after-kill-pane[76]' "$pane_exit_hook" \; \
            set-hook -w -t "$window_id" 'pane-exited[76]' "$pane_exit_hook" \; \
            set-hook -p -t "$TMUX_PANE" 'pane-died[76]' \
                "set-option -pqu @ai_claude ; set-option -pqu @ai_codex ; set-option -pqu @ai_agy ; $pane_exit_hook" \; \
            set-hook -w -t "$window_id" 'window-layout-changed[76]' "$pane_exit_hook" || true
        # A window rename failure should not prevent the agent from starting.
        local window_name="${${PWD:t}:-/}"
        # An empty tmux format keeps a final semicolon from becoming a command separator.
        tmux rename-window -t "$TMUX_PANE" -- "${window_name//\#/##}#{?0,,}" || true
    fi

    # Keep the conventional SIGINT status while the always block cleans up.
    trap 'agent_status=130' INT
    {
        command claude "$@" || agent_status=$?
    } always {
        if (( agent_tracked )) &&
            tmux set-option -pF -t "$TMUX_PANE" @ai_claude '#{e|-|:#{@ai_claude},1}' &&
            window_id=$(tmux display-message -p -t "$TMUX_PANE" '#{window_id}') &&
            running_agents=$(ai_tmux_window_agents "$window_id") &&
            [[ -z $running_agents ]]; then
            # Recheck in tmux before renaming in case another agent just started.
            reset_window="set-option -wu -t $window_id @ai_window_named ; rename-window -t $window_id -- zsh"
            tmux if-shell -F -t "$window_id" "$_ai_tmux_window_idle_format" "$reset_window" || true
        fi
    }
    return "$agent_status"
}

