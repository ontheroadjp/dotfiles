# -------------------------------------------------
# Settings
# -------------------------------------------------
export FZF_TMUX=1
export FZF_TMUX_OPTS="-p 80%"

export FZF_DEFAULT_OPTS="
    -0 -1 --reverse --height=100% --pointer='👉' --prompt=': ' \
    --color='bg+:#242C43,bg:#29324D,spinner:#81A1C1,hl:#616E88' \
    --color='fg:#D8DEE9,header:#616E88,info:#81A1C1,pointer:#81A1C1' \
    --color='marker:#81A1C1,fg+:#A9D889,prompt:#81A1C1,hl+:#81A1C1' \
    --bind ctrl-l:abort \
"

function _fzf_open() {
    fzf | xargs -r -d '\n' xdg-open
}
alias fzfopen='_fzf_open'


# -------------------------------------------------
# Copy Directory path
# -------------------------------------------------
function ,() {
  local dir="$PWD"
  local name="${PWD:t}"
  local selected

  selected=$(printf '%s\n' \
    "Full path: $dir" \
    "Directory: $name" |
    fzf --height=~10 --reverse --no-multi) || return 0

  case "$selected" in
    "Full path: "*)  selected="${selected#Full path: }" ;;
    "Directory: "*)  selected="${selected#Directory: }" ;;
  esac

  if (( $+commands[xclip] )); then
    print -rn -- "$selected" | xclip -selection clipboard -in
  elif (( $+commands[pbcopy] )); then
    print -rn -- "$selected" | pbcopy
  elif (( $+commands[wl-copy] )); then
    print -rn -- "$selected" | wl-copy
  else
    print -u2 "Clipboard command not found"
    return 1
  fi
}

# -------------------------------------------------
# Copy File path
# -------------------------------------------------
function ,,() {
  local file selected
  local -a files

  files=(*(N.))
  (( ${#files} )) || return 0

  file=$(printf '%s\n' "${files[@]}" |
    fzf --height=~40% --reverse --no-multi) || return 0

  selected=$(printf '%s\n' \
    "Full path: $PWD/$file" \
    "Filename: $file" |
    fzf --height=~10 --reverse --no-multi) || return 0

  case "$selected" in
    "Full path: "*) selected="${selected#Full path: }" ;;
    "Filename: "*)  selected="${selected#Filename: }" ;;
  esac

  if (( $+commands[wl-copy] )); then
    print -rn -- "$selected" | wl-copy
  elif (( $+commands[xclip] )); then
    print -rn -- "$selected" | xclip -selection clipboard
  elif (( $+commands[pbcopy] )); then
    print -rn -- "$selected" | pbcopy
  else
    print -u2 "Clipboard command not found"
    return 1
  fi
}

# -------------------------------------------------
# mp4 check: H264 & AAC
# -------------------------------------------------
# 例: 選択したファイルの「ファイル名」をコピーした上でコーデック判定を実行
_264aac() {
  local target
  target=$(fzf --prompt="Select MP4 > ") || return
  [ -z "$target" ] && return

  basename "$target" | tr -d '\n' | wl-copy
  echo "Copied: $(basename "$target")"

  if [[ $(ffprobe -v error -select_streams v:0 -show_entries stream=codec_name -of default=nokey=1:noprint_wrappers=1 "$target") == "h264" ]] && \
     [[ $(ffprobe -v error -select_streams a:0 -show_entries stream=codec_name -of default=nokey=1:noprint_wrappers=1 "$target") == "aac" ]]; then
    echo "OK: H.264 / AAC です"
  else
    echo "NG: 別のコーデックが含まれています"
    ffprobe -v error -show_entries stream=codec_type,codec_name -of csv=p=0 "$target"
  fi
}
alias 264='_264aac'
alias aac='_264aac'
alias 246aac='_264aac'

# -------------------------------------------------
# fzf-powered shell launcher
# -------------------------------------------------
_fzf_powered_shell_fd() {
    local mode="$1"
    local action="$2"
    local target
    local dir
    local ext=()

    # mode
    case "${mode}" in
        dir)    local kind="d" ;;
        file)   local kind="f" ;;
        *)      echo "Error: invalid mode: ${mode}"
                return 1
                ;;
    esac

    # Action Limit
    case "${action}" in
        cd|echo|vim|mkdir) ;;
        *)  echo "Error: invalid action: ${action}"
            return 1
            ;;
    esac

    # Target dir
    case "$3" in
        sub) dir="." ;;
        d|dd) dir="${HOME}/dotfiles" ;;
        w|ww) dir="${HOME}/WORKSPACE" ;;
        r|rr) dir="$(ghq root)" ;;
        *) dir="${3:-.}" ;;
    esac

    # ext
    if [[ $action == "vim" ]]; then
        [[ -n "${4:-}" ]] && ext=(-e "$4")
    fi

    # Generate selection
    _fzf_source() {
        fd  "${ext[@]}" --type "${kind}" \
            --exclude .DS_Store \
            --exclude .git \
            --exclude node_modules \
            --exclude venv \
            --exclude __pycache__ \
            --exclude gems \
            --hidden \
            --no-ignore \
            '' "${dir}"
    }

    # fzf Run
    if [[ "${mode}" == "file" || "${mode}" == 'grep' ]]; then
        target=$(_fzf_source | fzf-tmux \
            --delimiter : \
            -p 90% \
            --preview '[[ -f {} ]] && bat --color=always {}' \
            --preview-window=right:55%)
    else
        target=$(_fzf_source | fzf-tmux -p 50% --ansi)
    fi

    [[ -z "${target}" ]] && return 0

    # Action Execution
    case "${action}" in
        cd)   cd "${target}" ;;
        echo) echo "${target}" ;;
        vim)  vim "${target}" ;;
        mkdir) mkdir -p "${target}/$4" && echo "mkdir: ${target}/$4";;
    esac
}

# directory navigation
ff() { _fzf_powered_shell_fd dir cd . }
dd() { _fzf_powered_shell_fd dir cd d }
ww() { _fzf_powered_shell_fd dir cd w }
rr() { _fzf_powered_shell_fd dir cd r }

# open with vim
ffvim() { _fzf_powered_shell_fd file vim . "$@" }
ddvim() { _fzf_powered_shell_fd file vim d "$@" }
wwvim() { _fzf_powered_shell_fd file vim w "$@" }
rrvim() { _fzf_powered_shell_fd file vim r "$@" }

_fzf_show_relative_to() {
    local root="$1"
    local line

    while IFS= read -r line; do
        printf '%s\x1f%s\n' "${line#"${root}/"}" "$line"
    done | fzf --delimiter=$'\x1f' --with-nth=1 | cut -d $'\x1f' -f2-
}

# open search result with vim
vimfd () {
    local repo_root
    local selected

    repo_root=$(git rev-parse --show-toplevel 2>/dev/null)
    selected=$(fd --type file -E docs "$1" "${repo_root}" | _fzf_show_relative_to "${repo_root}")

    [[ -z "$selected" ]] && return 0

    vim "+${2:-1}" "$selected"
}

vimrg () {
    local -a rg_options=()
    local -a rg_patterns=()
    local repo_root
    local selected
    local file
    local match
    local line
    local mode="and"
    local pattern
    local term

    case "${1:-}" in
        -o|--or)
            mode="or"
            shift
            ;;
        --)
            shift
            ;;
    esac

    [[ "${1:-}" == "--" ]] && shift

    if [[ "$mode" == "or" ]]; then
        for term in "$@"; do
            rg_patterns+=(-e "$term")
        done

        (( $# == 0 )) && rg_patterns=(-e "")
    elif (( $# > 1 )); then
        pattern=""
        rg_options=(--pcre2)

        for term in "$@"; do
            pattern+="(?=.*(?:${term}))"
        done
        rg_patterns=(-e "$pattern")
    else
        rg_patterns=(-e "${1:-}")
    fi

    repo_root=$(git rev-parse --show-toplevel 2>/dev/null)
    selected=$(rg "${rg_options[@]}" "${rg_patterns[@]}" \
        --line-number --with-filename --field-match-separator=$'\t' -- "${repo_root}" \
        | _fzf_show_relative_to "${repo_root}")

    [[ -z "$selected" ]] && return 0

    file=${selected%%$'\t'*}
    match=${selected#*$'\t'}
    line=${match%%$'\t'*}

    vim "+${line}" "$file"
}


# display dir/file path
ff.() { _fzf_powered_shell_fd file echo . }
dd.() { _fzf_powered_shell_fd file echo d }
ww.() { _fzf_powered_shell_fd file echo w }
rr.() { _fzf_powered_shell_fd file echo r }

# mkdir
mkdirf() { _fzf_powered_shell_fd dir mkdir . "$@" }
mkdird() { _fzf_powered_shell_fd dir mkdir d "$@" }
mkdirw() { _fzf_powered_shell_fd dir mkdir w "$@" }
mkdirr() { _fzf_powered_shell_fd dir mkdir r "$@" }

# _fzf_powered_shell_rg() {
#     local dir
#     local ext
#     local rg_opts=()
#     local match
#     local file
#     local line
#     local col
#
#     case "$1" in
#         sub)  dir="." ;;
#         d|dd) dir="${HOME}/dotfiles" ;;
#         w|ww) dir="${HOME}/WORKSPACE" ;;
#         r|rr) dir="$(ghq root)" ;;
#         *)    dir="." ;;
#     esac
#
#     ext="${2:-}"
#
#     [[ -n "$ext" ]] && rg_opts=(-g "*.${ext}")
#
#     match=$(
#         rg \
#             -uu \
#             --color=always \
#             "${rg_opts[@]}" \
#             . "${dir}" \
#         | fzf-tmux -p 90% --ansi
#     )
#
#     [[ -z "$match" ]] && return 0
#
#     file=$(printf '%s\n' "$match" | cut -d: -f1)
#     line=$(printf '%s\n' "$match" | cut -d: -f2)
#     col=$(printf '%s\n' "$match" | cut -d: -f3)
#
#     vim "+call cursor(${line}, ${col})" "$file"
# }
# vimff() { _fzf_powered_shell_rg sub "$@"; }
# vimdd()  { _fzf_powered_shell_rg d "$@"; }
# vimww()  { _fzf_powered_shell_rg w "$@"; }
# vimrr()  { _fzf_powered_shell_rg r "$@"; }

#-------------------------------------------------
# Command History
#-------------------------------------------------
_history_selection_fzf() {
    local selected

    selected=$(
        fc "$@" -rln 1 |
        grep -v '^git commit -m' |
        awk '!seen[$0]++' |
        fzf --no-sort --nth=1 --reverse --height=40% --query="$BUFFER" \
            --bind=ctrl-h:abort,ctrl-alt-h:abort
    )

    [[ -z "$selected" ]] && {
        zle reset-prompt
        return
    }

    BUFFER="$selected"
    CURSOR=${#BUFFER}

    zle reset-prompt
}

_local_history_selection_fzf() {
    _history_selection_fzf -IL
}

zle -N history-selection-fzf _history_selection_fzf
zle -N local-history-selection-fzf _local_history_selection_fzf
bindkey -M viins '^H' local-history-selection-fzf
bindkey -M viins '^[^H' history-selection-fzf
# CSI-u: Ctrl+Shift+h (lowercase key code with Shift, or uppercase with Ctrl).
bindkey -M viins '^[[104;6u' history-selection-fzf
bindkey -M viins '^[[72;5u' history-selection-fzf

#-------------------------------------------------
# Memo
#-------------------------------------------------
function _my_memo_fzf() {
    local md=$(rg -tmd -i --files ${WORKSPACE}/Dropbox/note \
        | fzf-tmux \
            --delimiter : \
            -p 90% \
            --preview '[[ -f {} ]] && bat --color=always {}' \
            --preview-window=right:55%)
	[ ! -z ${md}  ] && open ${md}
}
alias memo="_my_memo_fzf $@"

#-------------------------------------------------
# ghq + gh repo list
#-------------------------------------------------
function _ghq_from_gh_repo_list() {
    local ghq_root selected repo local_path

    ghq_root=$(ghq root)

    selected=$(
        gh repo list --limit 1000 \
            --json nameWithOwner,description,visibility \
            --jq '.[] | [.nameWithOwner, .visibility, (.description // "")] | @tsv' \
        | column -t -s $'\t' \
        | fzf-tmux -p 80% --ansi
    )

    [[ -z "$selected" ]] && return 0

    repo=$(echo "$selected" | awk '{print $1}')
    local_path="${ghq_root}/github.com/${repo}"

    if [[ -d "${local_path}" ]]; then
        cd "${local_path}"
    else
        echo "Not found locally. Running: ghq get git@github.com:${repo}.git"
        ghq get "git@github.com:${repo}.git" && cd "${local_path}"
    fi
}
alias repo='_ghq_from_gh_repo_list'

#-------------------------------------------------
# eject external hdd
#-------------------------------------------------
# Safely eject any external drive (regular FS / APFS-FUSE) using fzf
function _eject-external-hard-drive() {
    # Check required dependencies
    for cmd in fzf findmnt lsblk; do
        if ! command -v "$cmd" >/dev/null 2>&1; then
            echo "❌ Error: Required command '$cmd' is not installed." >&2
            return 1
        fi
    done

    # List removable candidates mounted under /run/media, /media, or /mnt
    # Output columns: TARGET (mount point), SOURCE (device), FSTYPE, SIZE, LABEL
    local mount_lines
    mount_lines=$(findmnt -ln -o TARGET,SOURCE,FSTYPE,SIZE,LABEL | grep -E '^/(run/media|media|mnt)/')

    if [[ -z "$mount_lines" ]]; then
        echo "⚠️  No removable mounted drives found."
        return 1
    fi

    # Interactive selection via fzf
    # +1 (+no-select-1): Always prompt even if there is only 1 device
    # +0 (+no-exit-0): Do not auto-exit
    local selected
    selected=$(echo "$mount_lines" | fzf +1 +0 \
        --header="Select a drive to eject (ESC / Ctrl-C to cancel)" \
        --prompt="Eject Drive > " \
        --height=40% \
        --reverse)

        # Cancel if no selection was made
        if [[ -z "$selected" ]]; then
            echo "🚫 Eject cancelled."
            return 0
        fi

        # Extract fields from the selected entry
        local target_mount source_dev fstype
        target_mount=$(echo "$selected" | awk '{print $1}')
        source_dev=$(echo "$selected" | awk '{print $2}')
        fstype=$(echo "$selected" | awk '{print $3}')

        echo "💾 Flushing file system buffers (sync)..."
        sync

        echo "🛑 Unmounting: $target_mount ($source_dev)"

        # Branch unmount command based on filesystem type
        if [[ "$fstype" =~ ^fuse ]]; then
            if ! sudo fusermount -u "$target_mount" 2>/dev/null; then
                echo "   fusermount failed; attempting lazy unmount..."
                sudo umount -l "$target_mount" 2>/dev/null
            fi
            # Terminate any dangling apfs-fuse processes for this target
            sudo pkill -9 -f "apfs-fuse.*$target_mount" 2>/dev/null || true
        else
            if ! udisksctl unmount -b "$source_dev" 2>/dev/null; then
                echo "   udisksctl failed; attempting fallback unmount..."
                sudo umount "$target_mount" 2>/dev/null || sudo umount -l "$target_mount" 2>/dev/null
            fi
        fi

        # Identify parent block device and power it off
        local parent_dev=""
        if [[ "$source_dev" =~ ^/dev/ ]]; then
            local pkname
            pkname=$(lsblk -no PKNAME "$source_dev" 2>/dev/null)
            if [[ -n "$pkname" ]]; then
                parent_dev="/dev/$pkname"
            else
                parent_dev="$source_dev"
            fi
        fi

        if [[ -n "$parent_dev" && -b "$parent_dev" ]]; then
            echo "⚡ Powering off device: $parent_dev"
            udisksctl power-off -b "$parent_dev" 2>/dev/null || true
        fi

        echo "✅ Safe to disconnect the drive."
}
alias eject='_eject-external-hard-drive'

