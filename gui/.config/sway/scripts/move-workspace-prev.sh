#!/bin/bash
# Swaps the whole current workspace (all windows, incl. floating) with the previous
# workspace number: this workspace's windows move to the previous slot, and whatever
# was on the previous slot moves back into this one. Unlike move-to-prev-workspace.sh
# (relocates only the focused container), this relocates every window on both
# workspaces, so the two workspaces effectively swap places.

get_leaves() {
    local ws=$1
    swaymsg -t get_tree | jq -r --argjson ws "$ws" '
        def leaves: if (.nodes == [] and .floating_nodes == []) then [.]
            else (((.nodes // []) + (.floating_nodes // [])) | map(leaves) | add) end;
        ([.. | objects | select(.type == "workspace" and .num == $ws)] | first) as $w
        | if $w == null then [] else ($w | leaves | map(.id)) end
        | .[]
    '
}

current_workspace=$(swaymsg -t get_workspaces | jq '.[] | select(.focused == true) | .num')
new_workspace=$((current_workspace - 1))

if [ "$new_workspace" -lt 1 ]; then
    new_workspace=1
fi

if [ "$new_workspace" -eq "$current_workspace" ]; then
    exit 0
fi

mapfile -t src_ids < <(get_leaves "$current_workspace")
mapfile -t dst_ids < <(get_leaves "$new_workspace")

for id in "${src_ids[@]}"; do
    swaymsg "[con_id=$id] move container to workspace number $new_workspace"
done

for id in "${dst_ids[@]}"; do
    swaymsg "[con_id=$id] move container to workspace number $current_workspace"
done

swaymsg workspace number "$new_workspace"
