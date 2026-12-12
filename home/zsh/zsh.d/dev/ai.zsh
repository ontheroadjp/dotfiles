
# send key enter
alias ske="sk e"

# send key clear
alias skc="sk c"

# Reuse the same predicate for the final server-side check before renaming.
typeset -g _ai_tmux_window_agents_format='#{P:#{?pane_dead,,#{?@ai_claude,Claude ,}#{?@ai_codex,Codex ,}#{?@ai_agy,AGY ,}}}'

typeset -g _ai_tmux_window_idle_format="#{&&:#{@ai_window_named},#{!:${_ai_tmux_window_agents_format}}}"

ai_tmux_window_agents() {
    tmux display-message -p -t "$1" "$_ai_tmux_window_agents_format"
}
