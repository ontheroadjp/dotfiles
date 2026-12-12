# gemini
#
# Gemini CLI を起動するためのラッパー関数。
#
# 機能:
#   - Git リポジトリ配下で実行されているかを判定
#   - 現在のブランチが dev かどうかを確認
#   - 作業ツリーがクリーンかどうかを確認
#   - 条件を満たさない場合はユーザーに確認を求める
#   - Gemini CLI 起動前に仕様書を GEMINI.md に同期する
#
# 挙動:
#   - Git 管理外ディレクトリの場合:
#       警告を表示した上で Gemini CLI をそのまま起動する
#   - dev ブランチ以外、または未コミット変更がある場合:
#       続行するかどうかを対話的に確認する
#   - 問題がなければ Gemini CLI を起動する
#
# 副作用:
#   - 条件に応じて ./GEMINI.md を上書きする
#   - 標準出力に警告・案内・ログを出力する
#   - ユーザー入力を要求する場合がある
#
# 目的:
#   不適切な Git 状態で Gemini CLI を起動することを防ぎつつ、
#   常に最新の仕様書コンテキストを Gemini に渡すため。
#
# 注意:
#   - 対話入力を伴うため、非対話環境では停止する可能性がある
#   - 内部で git, cp, cmp コマンドに依存する
gemini() {
    # goslack
    # local PREFIX="[gemini-wrapper]"
    #
    # # copy_spec_if_exists
    # #
    # # Synchronize ./docs/specification.md to ./GEMINI.md.
    # # Copy only if there are content differences; if not copying, echo the reason.
    # copy_spec_if_exists() {
    #     local SRC="./docs/specification.md"
    #     local DST="./GEMINI.md"
    #
    #     if [ ! -f "$SRC" ]; then
    #         echo "$PREFIX $SRC not found, skip copy"
    #         return
    #     fi
    #
    #     if [ ! -f "$DST" ]; then
    #         cp "$SRC" "$DST"
    #         echo "$PREFIX copied $SRC -> $DST (destination did not exist)"
    #         return
    #     fi
    #
    #     if cmp -s "$SRC" "$DST"; then
    #         echo "$PREFIX $SRC and $DST are identical, skip copy"
    #     else
    #         cp "$SRC" "$DST"
    #         echo "$PREFIX copied $SRC -> $DST (content changed)"
    #     fi
    # }
    #
    # # Get current branch name
    # local branch
    # branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null)
    #
    # # If not under git control, continue as is
    # if [ $? -ne 0 ]; then
    #     echo "⚠️  Start the Gemini CLI, not the Git repository.
    #     "
    #     # copy_spec_if_exists
    #     command gemini "$@"
    #     return
    # fi
    #
    # # Check working tree status
    # local git_status
    # git_status=$(git status --porcelain)
    #
    # # Check Conditions
    # local clean=true
    # local on_dev=true
    #
    # if [ "$branch" != "dev" ]; then
    #     echo "⚠️  Current branch is '$branch' (not dev)
    #     "
    #     on_dev=false
    # fi
    #
    # if [ -n "$git_status" ]; then
    #     echo "⚠️  There are uncommitted changes to the king tree"
    #     clean=false
    # fi
    #
    # # Issue confirmation if either is unsuitable
    # if [ "$on_dev" = false ] || [ "$clean" = false ]; then
    #     echo
    #     echo "Choose one of the following:"
    #     echo " [c] continue to launch gemini"
    #     echo " [a] Suspend"
    #     echo -n "> "
    #     read -r ans
    #     case "$ans" in
    #         c|C)
    #             echo "👉 Start Gemini CLI..."
    #             ;;
    #         *)
    #             echo "⛔ Interrupted..."
    #             return 1
    #             ;;
    #     esac
    # fi

    # trap '
    # if [ -n "$TMUX" ]; then
    #     pane_id=$(tmux display-message -p "#{pane_id}" 2>/dev/null)
    #     if [ -n "$pane_id" ]; then
    #         num=$(python goslack.py list \
    #             | awk -v pid="$pane_id" "NR>1 && \\$4==pid {print \\$1; exit}")
    #         if [ -n "$num" ]; then
    #             python goslack.py rm "$num" --notify "gemini が終了したためマッピン
    #             グを解除しました。"
    #         fi
    #     fi
    # fi
    # ' EXIT

    # Normal gemini CLI execution
    agy --mode=accept-edits "$@"
}

agy() {
    emulate -L zsh
    setopt local_traps
    local agent_tracked=0 agent_status=0 window_id running_agents reset_window pane_exit_hook
    if [[ -n ${TMUX_PANE:-} ]] &&
        window_id=$(tmux display-message -p -t "$TMUX_PANE" '#{window_id}') &&
        tmux set-option -pF -t "$TMUX_PANE" @ai_agy '#{e|+|:#{?@ai_agy,#{@ai_agy},0},1}'; then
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
        command agy "$@" || agent_status=$?
    } always {
        if (( agent_tracked )) &&
            tmux set-option -pF -t "$TMUX_PANE" @ai_agy '#{e|-|:#{@ai_agy},1}' &&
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
