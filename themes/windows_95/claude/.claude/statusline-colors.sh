# windows_95: colors for common/claude's statusline.sh, sourced by it. "r;g;b".
# The Win95 system palette: a face-gray taskbar, the navy active title bar
# for the model, the gray inactive title bar for git/cost.

# separators between segments (powerline arrows)
SL_SEP_L=$'' SL_SEP_R=$''

SL_BAR_BG='192;192;192'    # button face: the taskbar
SL_BAR_FG='0;0;0'          # directory text on the bar
SL_SEG_BG='128;128;128'    # inactive title bar
SL_SEG_FG='192;192;192'    # inactive title text
SL_ACCENT_FG='255;255;255' # text on the model and context segments

# model segment: the active title bar, the same navy for every model
SL_MODEL_OPUS='0;0;128'
SL_MODEL_SONNET='0;0;128'
SL_MODEL_HAIKU='0;0;128'
SL_MODEL_FABLE='0;0;128'
SL_MODEL_OTHER='0;0;128'

# context % segment: blends low -> mid (50%) -> high (100%),
# desktop teal -> olive -> maroon from the 16-color system palette
SL_CTX_LOW='0;128;128'
SL_CTX_MID='128;128;0'
SL_CTX_HIGH='128;0;0'
