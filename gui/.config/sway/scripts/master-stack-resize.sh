#!/bin/bash
# Hyprland-style master/stack layout, single deterministic watcher.
#
# History of why this isn't simpler (see docs/agents/planning.md 21b/45
# for the full story): started as a companion to autotiling-rs (removed —
# its width/height heuristic raced with the resize below and broke once
# the stack grew tall enough for individual stack windows to go
# landscape-shaped). Replaced with a "reassert splith/splitv on every
# focus" approach based on leftmost-x — which turned out to be WORSE:
# sway's `splitv` command unconditionally wraps the target leaf in a
# brand new single-child container every time it's run, even if the leaf
# is already nested inside a shared splitv parent. Re-running it on every
# focus event fragmented the tree until no two stack windows shared a
# parent any more, so equalize_stack's group-by-parent saw N separate
# 1-element groups and silently did nothing.
#
# Fix: only ever wrap once, at the exact moment the stack is founded (the
# master -> 2-window transition). After that, sway's own default "new
# sibling joins the focused window's existing parent" behavior keeps
# nesting further stack windows into that same splitv container on its
# own — no further intervention needed, so there's no more "focus"
# handler and nothing left to fragment.
STACK_WIDTH_PPT=40

LEAVES_DEF='def leaves: if (.nodes|length)==0 then [.] else [.nodes[] | leaves] | add end;'

# Leaves annotated with their *immediate* containing container id, not just
# position — equalize_stack groups by this so a stray top-level sibling
# (e.g. a window opened while master was focused, landing beside master
# instead of inside the stack) never gets swept into the stack's count.
LEAVES_PARENT_DEF='def leaves_pp:
  . as $node | ($node.nodes // []) as $children |
  if ($children|length)==0 then [{id: $node.id, rect: $node.rect, parent: null}]
  else [$children[] | (. as $c | ($c|leaves_pp) | map(if .parent == null then .parent = $node.id else . end))] | add
  end;'

form_stack_once() {
  local con_id="$1" ws_name="$2"
  local leaf_count
  leaf_count=$(swaymsg -t get_tree | jq --arg ws "$ws_name" "
    $LEAVES_DEF
    [.. | objects | select(.type==\"workspace\" and .name==\$ws)][0] | leaves | length
  ")
  [ "$leaf_count" = "2" ] && swaymsg "[con_id=$con_id] resize set width ${STACK_WIDTH_PPT} ppt; splitv" >/dev/null
}

# Sway's default "new window splits whatever container is focused" gives
# uneven fractions as the stack grows (e.g. 50/25/25, not 33/33/33). Force
# every group of siblings that share an immediate parent back to an equal
# 100/N ppt height whenever the stack's membership changes.
equalize_stack() {
  local ws_name="$1"
  local cmd
  cmd=$(swaymsg -t get_tree | jq -r --arg ws "$ws_name" "
    $LEAVES_PARENT_DEF
    ([.. | objects | select(.type==\"workspace\" and .name==\$ws)][0] | leaves_pp) as \$ls |
    (\$ls | group_by(.parent) | map(select(length > 1))) as \$groups |
    (\$groups | map(
      . as \$g | (\$g | length) as \$n | (((100 / \$n) * 100 | round) / 100) as \$h |
      [\$g[] | \"[con_id=\(.id)] resize set height \(\$h) ppt\"]
    ) | add // []) | join(\"; \")
  ")
  [ -n "$cmd" ] && swaymsg "$cmd" >/dev/null
}

swaymsg -t subscribe -m '["window"]' | while read -r event; do
  change=$(jq -r '.change' <<< "$event")
  case "$change" in new|close) ;; *) continue ;; esac

  con_id=$(jq -r '.container.id' <<< "$event")
  floating=$(jq -r '.container.floating' <<< "$event")
  case "$floating" in user_on|auto_on) continue ;; esac

  ws_name=$(swaymsg -t get_workspaces | jq -r 'map(select(.focused))[0].name')

  [ "$change" = "new" ] && form_stack_once "$con_id" "$ws_name"
  equalize_stack "$ws_name"
done
