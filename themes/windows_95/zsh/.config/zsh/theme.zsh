# windows_95: shell-side colors, sourced by ~/.zshrc
# fzf uses the terminal's own 16 ANSI colors, which kitty sets to the VGA
# palette, so the picker looks like an MS-DOS prompt list
export FZF_DEFAULT_OPTS="
  --color=16
  --color=fg:7,bg:0,hl:14
  --color=fg+:15,bg+:4,hl+:11
  --color=info:3,prompt:15,pointer:15
  --color=marker:10,spinner:11,header:14
"
export BAT_THEME="ansi"
