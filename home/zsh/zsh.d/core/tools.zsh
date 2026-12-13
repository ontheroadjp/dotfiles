#-------------------------------------------------
# core-toolkit-for-shell
#-------------------------------------------------
# dirmarks
source $(ghq root)/github.com/ontheroadjp/core-toolkit-for-shell/dirmarks/dirmarks.fnc

# shell-stash
alias ss="$(ghq root)/github.com/ontheroadjp/core-toolkit-for-shell/shell-stash/shell-stash.sh"
alias pop="$(ghq root)/github.com/ontheroadjp/core-toolkit-for-shell/shell-stash/shell-stash.sh p"

# backup
alias bk="$(ghq root)/github.com/ontheroadjp/core-toolkit-for-shell/backup/backup.sh bk"
alias brrm="$(ghq root)/github.com/ontheroadjp/core-toolkit-for-shell/backup/backup.sh bkrm"
alias kb="$(ghq root)/github.com/ontheroadjp/core-toolkit-for-shell/backup/backup.sh kb"
alias kbrm="$(ghq root)/github.com/ontheroadjp/core-toolkit-for-shell/backup/backup.sh kbrm"

# quick-memo
alias qm="quick-memo"

# deeple-translate
_deepl_translate() {
  local lang=$1; shift
  local script=$(ghq root)/github.com/ontheroadjp/shell-tools/tools/utilities/deepl-translater/deepl-translater.py
  if [ $# -gt 0 ]; then
    printf '%s\n' "$*" | python3 "$script" -o "$lang"
  else
    python3 "$script" -o "$lang"
  fi
}
ja() { _deepl_translate ja "$@"; }
en() { _deepl_translate en "$@"; }
ko() { _deepl_translate ko "$@"; }
zh() { _deepl_translate zh "$@"; }

# major ID
#
#  ┌──────────────┬─────────────────────────────────────────────────┐
#  │    キャラ    │                   スタイル=ID                   │
#  ├──────────────┼─────────────────────────────────────────────────┤
#  │              │ ノーマル=3、あまあま=1、ツンツン=7、セクシー=5  │
#  │ ずんだもん   │ 、ささやき=22、ヒソヒソ=38、ヘロヘロ=75、なみだ │
#  │              │ め=76                                           │
#  ├──────────────┼─────────────────────────────────────────────────┤
#  │ 四国めたん   │ ノーマル=2、あまあま=0、ツンツン=6、セクシー=4  │
#  ├──────────────┼─────────────────────────────────────────────────┤
#  │ 春日部つむぎ │ ノーマル=8                                      │
#  ├──────────────┼─────────────────────────────────────────────────┤
#  │ 青山龍星     │ ノーマル=13、熱血=81                            │
#  ├──────────────┼─────────────────────────────────────────────────┤
#  │ No.7         │ アナウンス=30、読み聞かせ=31                    │
#  ├──────────────┼─────────────────────────────────────────────────┤
#  │ 東北ずん子   │ ノーマル=107                                    │
#  └──────────────┴─────────────────────────────────────────────────┘
#
# see all：
# curl -s 127.0.0.1:50021/speakers | jq -r '.[] | "\(.name): \(.styles
#  | map("\(.name)=\(.id)") | join(" "))"'


voice() {
    local speaker=${VOICE_SPEAKER:-81} # <- ID
    local host=http://127.0.0.1:50021
    local text tmp
    if [ $# -gt 0 ]; then text="$*"; else text=$(cat); fi
    [ -z "$text" ] && return 1
    tmp=$(mktemp --suffix=.wav) || return 1
    curl -s -X POST -G --data-urlencode "text=$text" "$host/audio_query?speaker=$speaker" \
        | curl -s -X POST -H 'Content-Type: application/json' -d @- "$host/synthesis?speaker=$speaker" -o "$tmp" \
        && paplay "$tmp"
    rm -f "$tmp"
}


# calc
alias calc='noglob calc'

# dict
dict() {
    local url='https://api.starton.jp/dict/english/api/words'
    curl ${url}/$1 -s /concern | \
        jq -r '.headword,.part_of_speech,.meanings[].ja'
}

# yt-dlp
alias ytmp4='yt-dlp -t mp4'
alias ytmp3='yt-dlp -x --audio-format mp3 --audio-quality 0'
alias ytseg='yt-dlp --cookies-from-browser chrome'

