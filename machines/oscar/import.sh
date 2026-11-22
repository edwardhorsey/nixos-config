#!/usr/bin/env bash
set -e

sources=(/mnt/jas/downloads/sabnzbd/complete /mnt/jas/slskd/downloads)
library=/mnt/music/music-library
bold= reset=
if [[ -t 1 && -z ${NO_COLOR+x} ]]; then
  bold=$'\e[1;36m' reset=$'\e[0m'
fi

heading() { printf '\n%s%s%s\n' "$bold" "$1" "$reset"; }
confirm() {
  local answer
  read -r -p "$1 [y/N] " answer || return 1
  [[ $answer == [yY] || $answer == [yY][eE][sS] ]]
}

show_files() {
  local prefix=$1 path dir last=
  shift
  if (( $# == 0 )); then
    printf '  (none)\n'
    return
  fi
  while IFS= read -r -d '' path; do
    path=${path#"$prefix"/}
    if [[ -d $prefix/$path && ! -L $prefix/$path ]]; then
      printf '\n%s/ (empty)\n' "$path"
      last=
      continue
    fi
    dir=${path%/*}
    [[ $dir != "$path" ]] || dir=.
    if [[ $dir != "$last" ]]; then
      printf '\n%s/\n' "$dir"
      last=$dir
    fi
    printf '  %s\n' "${path##*/}"
  done < <(printf '%s\0' "$@" | sort -z)
}

show_sources() {
  local root
  local -a files
  for root in "${sources[@]}"; do
    heading "$root"
    # Match cleanup: preserve root dotfiles, include hidden files inside releases.
    mapfile -d '' -t files < <(
      find "$root" -mindepth 1 \( -path "$root/.*" -prune \) -o \
        \( -type f -o -type l -o -type d -empty \) -print0
    )
    show_files "$root" "${files[@]}"
  done
}

for root in "${sources[@]}"; do
  [[ -d $root ]] || { printf 'Missing directory: %s\n' "$root" >&2; exit 1; }
done

heading 'IMPORT PREVIEW'
show_sources
confirm 'Import into Beets?' || exit 0

before=$(beet ls -f '$id' | wc -l)

for root in "${sources[@]}"; do
  beet import "$root"
done

after=$(beet ls -f '$id' | wc -l)
added=$(( after > before ? after - before : 0 ))
heading "RECENTLY ADDED / $added new + up to 10 previous tracks"
mapfile -t recent < <(beet ls -p added- | head -n "$((added + 10))")
show_files "$library" "${recent[@]}"

heading 'DELETE PREVIEW'
show_sources
printf '\nRoot dotfiles are kept. Listed folders and their contents will be deleted.\n\n'
confirm 'Delete remaining files and folders?' || exit 0
for root in "${sources[@]}"; do
  rm -rf -- "$root"/*
done
printf 'Cleanup complete.\n'
