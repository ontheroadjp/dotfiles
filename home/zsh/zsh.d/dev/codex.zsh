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
                    goslack rm "$num" --notify "Mapping has been removed because codex has exited."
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
    local agent_tracked=0 agent_status=0 window_id running_agents
    # Keep the conventional SIGINT status while the always block cleans up.
    trap 'agent_status=130' INT
    {
        if [[ -n ${TMUX_PANE:-} ]] &&
            window_id=$(tmux display-message -p -t "$TMUX_PANE" '#{window_id}') &&
            tmux set-option -pF -t "$TMUX_PANE" @ai_codex '#{e|+|:#{?@ai_codex,#{@ai_codex},0},1}'; then
            agent_tracked=1
            # A window rename failure should not prevent the agent from starting.
            local window_name="${${PWD:t}:-/}"
            # An empty tmux format keeps a final semicolon from becoming a command separator.
            tmux rename-window -t "$TMUX_PANE" -- "${window_name//\#/##}#{?0,,}" || true
        fi
        if (( agent_status == 0 )); then
            # command codex --no-daemon --sandbox danger-full-access --ask-for-approval on-request "$@" || agent_status=$?
            command codex --no-daemon --sandbox workspace-write --ask-for-approval on-request -c 'approvals_reviewer="auto_review"' "$@" || agent_status=$?
        fi
    } always {
        if (( agent_tracked )) &&
            tmux set-option -pF -t "$TMUX_PANE" @ai_codex '#{e|-|:#{@ai_codex},1}' &&
            running_agents=$(ai_tmux_window_agents "$window_id") &&
            [[ -z $running_agents ]]; then
            # Recheck in tmux before renaming in case another agent just started.
            tmux if-shell -F -t "$window_id" "$_ai_tmux_window_agents_format" \
                '' "rename-window -t $window_id -- zsh" || true
        fi
    }
    return "$agent_status"
}

