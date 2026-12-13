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

