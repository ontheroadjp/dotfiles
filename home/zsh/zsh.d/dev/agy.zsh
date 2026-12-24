
agy() {
    emulate -L zsh
    setopt local_traps
    local agent_tracked=0 agent_status=0 window_id running_agents
    # Keep the conventional SIGINT status while the always block cleans up.
    trap 'agent_status=130' INT
    {
        if [[ -n ${TMUX_PANE:-} ]]; then
            tmux select-pane -t "$TMUX_PANE" -T agy
            bash ~/.claude/hooks/tmux-agent-status.sh ✅ 2>/dev/null
        fi
        if [[ -n ${TMUX_PANE:-} ]] &&
            window_id=$(tmux display-message -p -t "$TMUX_PANE" '#{window_id}') &&
            tmux set-option -pF -t "$TMUX_PANE" @ai_agy '#{e|+|:#{?@ai_agy,#{@ai_agy},0},1}'; then
            agent_tracked=1
            # A window rename failure should not prevent the agent from starting.
            local window_name="${${PWD:t}:-/}"
            # An empty tmux format keeps a final semicolon from becoming a command separator.
            tmux rename-window -t "$TMUX_PANE" -- "${window_name//\#/##}#{?0,,}" || true
        fi
        if (( agent_status == 0 )); then
            command agy --mode=auto --dangerously-skip-permissions "$@" || agent_status=$?
        fi
    } always {
        if [[ -n ${TMUX_PANE:-} ]]; then
            tmux select-pane -t "$TMUX_PANE" -T shell
            bash ~/.claude/hooks/tmux-agent-status.sh 2>/dev/null
        fi
        if (( agent_tracked )) &&
            tmux set-option -pF -t "$TMUX_PANE" @ai_agy '#{e|-|:#{@ai_agy},1}' &&
            running_agents=$(ai_tmux_window_agents "$window_id") &&
            [[ -z $running_agents ]]; then
            # Recheck in tmux before renaming in case another agent just started.
            tmux if-shell -F -t "$window_id" "$_ai_tmux_window_agents_format" \
                '' "rename-window -t $window_id -- zsh" || true
        fi
    }
    return "$agent_status"
}
