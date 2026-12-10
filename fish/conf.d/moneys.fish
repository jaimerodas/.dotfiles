# Defaults for the moneys function, and a warning at the prompt when a fava
# session ended without a push (a closed window, a failed push).

set -q MONEYS_REPO; or set -g MONEYS_REPO ~/Developer/beancount-ledger
set -q MONEYS_FAVA_DIR; or set -g MONEYS_FAVA_DIR ~/Developer/custom-fava

function _moneys_warn --on-event fish_prompt
    test -e $MONEYS_REPO/.git/MONEYS_DIRTY; or return
    pgrep -qf "fava $MONEYS_REPO/moneys.beancount"; and return
    set_color yellow; echo "moneys: ledger edits are not pushed. Run moneys."; set_color normal
end
