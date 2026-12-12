#!/bin/sh
JQ=$(command -v jq || echo /opt/homebrew/bin/jq)
input=$(cat)
dir=$(printf '%s' "$input" | "$JQ" -r '.cwd // empty')
branch=$([ -n "$dir" ] && git -C "$dir" branch --show-current 2>/dev/null)
# Claude Code sets COLUMNS; a line that fills it gets cut with …, so keep 4 spare
max=$(( ${COLUMNS:-80} - 4 ))
printf '%s' "$input" | "$JQ" -r --arg branch "$branch" --argjson max "$max" '
  def c($code): "\u001b[\($code)m\(.)\u001b[0m";
  # ~ for $HOME: ~/Developer/moneys
  def short: $ENV.HOME as $h
    | if $h and (. == $h or startswith($h + "/")) then "~" + .[($h|length):] else . end;
  # 10-cell bar: green under 50 %, yellow under 80 %, red from 80 %; the empty part is dim
  def meter($label; $bar): ([., 0] | max | [., 100] | min | round) as $p
    | ($p / 10 | round) as $n
    | (if $p >= 80 then "31" elif $p >= 50 then "33" else "32" end) as $c
    | "\($label) "
      + (if $bar then "\u001b[\($c)m\("██████████"[:$n])\u001b[0;2m\("░░░░░░░░░░"[:10 - $n])\u001b[0m " else "" end)
      + ("\($p)%" | c("1;\($c)"));
  # $l: 0 full, 1 no bars, 2 last folder only, 3 one-letter effort and no reset time, 4 no effort, 5 no 5h limit
  def line($l): [
    ( (.cwd // empty) | (short | if $l >= 2 then split("/") | last else . end | c("1;34"))
      + (if $branch != "" then " " + ("(\($branch))" | c("35")) else "" end) ),
    ( (.model.display_name // empty) as $m | .effort.level as $e
      | ($m | c("1;36")) + (if $e and $l < 4 then " " + ("(\(if $l < 3 then $e elif $e == "max" then "M" else $e[:1] end))" | c("2")) else "" end) ),
    ((.context_window.used_percentage // empty) | meter("Context"; $l < 1)),
    ( select($l < 5) | (.rate_limits.five_hour // empty)
      | ((.used_percentage // empty) | meter("5h"; $l < 1))
        + (if .resets_at and $l < 3 then " " + ("(reset \(.resets_at | localtime | strftime("%H:%M")))" | c("2")) else "" end) )
  ] | join(" " + ("·" | c("2")) + " ");
  def width: gsub("\u001b\\[[0-9;]*m"; "") | length;
  . as $in
  | first(range(0; 6) as $l | $in | line($l) | select(width <= $max)) // line(5)
'
