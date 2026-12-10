#!/bin/sh
JQ=$(command -v jq || echo /opt/homebrew/bin/jq)
input=$(cat)
dir=$(printf '%s' "$input" | "$JQ" -r '.cwd // empty')
branch=$([ -n "$dir" ] && git -C "$dir" branch --show-current 2>/dev/null)
printf '%s' "$input" | "$JQ" -r --arg branch "$branch" '
  def c($code): "\u001b[\($code)m\(.)\u001b[0m";
  # ~ for $HOME: ~/Developer/moneys
  def short: $ENV.HOME as $h
    | if $h and (. == $h or startswith($h + "/")) then "~" + .[($h|length):] else . end;
  # 10-cell bar: green under 50 %, yellow under 80 %, red from 80 %; the empty part is dim
  def meter($label): ([., 0] | max | [., 100] | min | round) as $p
    | ($p / 10 | round) as $n
    | (if $p >= 80 then "31" elif $p >= 50 then "33" else "32" end) as $c
    | "\($label) \u001b[\($c)m\("██████████"[:$n])\u001b[0;2m\("░░░░░░░░░░"[:10 - $n])\u001b[0m "
      + ("\($p)%" | c("1;\($c)"));
  [
    ( (.cwd // empty) | (short | c("1;34"))
      + (if $branch != "" then " " + ("(\($branch))" | c("35")) else "" end) ),
    ( (.model.display_name // empty) as $m | .effort.level as $e
      | ($m | c("1;36")) + (if $e then " " + ("(\($e))" | c("2")) else "" end) ),
    ((.context_window.used_percentage // empty) | meter("Context")),
    ( (.rate_limits.five_hour // empty)
      | ((.used_percentage // empty) | meter("5h"))
        + (if .resets_at then " " + ("(reset \(.resets_at | localtime | strftime("%H:%M")))" | c("2")) else "" end) )
  ] | join(" " + ("·" | c("2")) + " ")
'
