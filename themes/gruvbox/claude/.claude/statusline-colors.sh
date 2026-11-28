# gruvbox: colors for common/claude's statusline.sh, sourced by it. "r;g;b".

# separators between segments (powerline arrows)
SL_SEP_L=$'' SL_SEP_R=$''

SL_BAR_BG='60;56;54'      # bar background (middle fill)
SL_BAR_FG='168;153;132'   # directory text on the bar
SL_SEG_BG='80;73;69'      # git and cost segments
SL_SEG_FG='235;219;178'
SL_ACCENT_FG='40;40;40'   # text on the model and context segments

# model segment background, by model family
SL_MODEL_OPUS='211;134;155'
SL_MODEL_SONNET='142;192;124'
SL_MODEL_HAIKU='250;189;47'
SL_MODEL_FABLE='131;165;152'
SL_MODEL_OTHER='168;153;132'

# context % segment: blends low -> mid (50%) -> high (100%)
SL_CTX_LOW='184;187;38'
SL_CTX_MID='250;189;47'
SL_CTX_HIGH='251;73;52'
