#!/usr/bin/env bash
# In-game check for Dynamic Trees: the oak grows from an acorn over time, the birch is
# the second species with its own blocks and its own numbers, the acacia is the third,
# the cherry is the fourth, the spruce is the fifth, the dark oak is the sixth, the jungle
# is the seventh, the mangrove is the eighth, the crimson is the ninth, the warped is
# the tenth, the azalea is the eleventh, the apple oak is the twelfth, the cocoa is the
# thirteenth, the swamp oak the fourteenth, the tall birch the fifteenth, the mega spruce
# the sixteenth, the mega jungle the seventeenth, the mega crimson the eighteenth and the
# mega warped the nineteenth.
#
# One offscreen creative launch, then on a grass platform at y=101 in the Overworld:
#   1. the acorn exists in this game (this is the assertion the control run fails:
#      `GAME=$CONTROL_GAME` has no `dynamictrees:oak_seed`, so the leg stops here);
#   2. using the acorn on the top face of grass plants `dynamictrees:oak_sapling`;
#   3. using it on stone plants nothing and spends nothing (upstream's
#      `canSaplingStay`: an acceptable soil, air above, no branch or sapling beside);
#   4. the sapling reads `stage=sapling steps=0/… blocks=0` of species oak;
#   5. a bone-meal click starts it: the sapling is gone, the base is
#      `dynamictrees:oak_branch`, and the readout is `stage=sprout steps=1`;
#   6. it then GROWS OVER TIME: sampled every 20 ticks the block count only rises,
#      the stage walks sprout -> trunk -> branches -> canopy -> mature, and the
#      first sample is nowhere near the finished tree (so it is not one tick);
#   7. the finished tree is a trunk of `oak_branch` blocks with branches and a
#      canopy of `oak_leaves`;
#   8. a second species, the birch, plants from its own seed and grows its own
#      `birch_branch` blocks (the oak beside it gets no birch block);
#   9. the birch survives a relaunch: the game is quit mid-growth, reopened on the
#      same world, the readout reports the same birch at the same species and step
#      (the record is in the save), and growth RESUMES; the finished oak is still
#      in the record too;
#  10. a sapling left alone grows from its own random tick (no bone meal).
#  11. a third species, the acacia, plants from its own seed on grass, bone meals
#      into its own `acacia_branch`, and reads back species=acacia while the oak
#      keeps species=oak and the birch keeps species=birch, with no species'
#      block inside another's tree (the cross-species differential, one run).
#  12. a fourth species, the cherry, plants from its own seed on grass, bone
#      meals into its own `cherry_branch`, and reads back species=cherry while
#      the acacia keeps species=acacia and the oak keeps species=oak, with no
#      cherry block in the acacia's tree and no acacia block in the cherry's.
#  13. a fifth species, the spruce, plants from its own seed on grass, bone
#      meals into its own `spruce_branch`, and reads back species=spruce while
#      the cherry keeps species=cherry and the acacia keeps species=acacia, with
#      no spruce block in the acacia's tree and no cherry block in the spruce's.
#  14. a sixth species, the dark oak, plants from its own seed on grass, bone
#      meals into its own `dark_oak_branch`, and reads back species=dark_oak
#      while the spruce keeps species=spruce and the cherry keeps species=cherry,
#      with no dark oak block in the spruce's tree and no spruce block in the
#      dark oak's.
#  15. a seventh species, the jungle, plants from its own seed on grass, bone
#      meals into its own `jungle_branch`, and reads back species=jungle while
#      the dark oak keeps species=dark_oak and the spruce keeps species=spruce,
#      with no jungle block in their trees and no dark oak/spruce block in the
#      jungle's.
#  16. an eighth species, the mangrove, plants from its own seed on grass, bone
#      meals into its own `mangrove_branch`, and reads back species=mangrove
#      while the jungle keeps species=jungle and the dark oak keeps
#      species=dark_oak, with no mangrove block in their trunk columns and no
#      jungle/dark oak block in the mangrove's.
#  17. a ninth species, the crimson, plants from its own seed on grass, bone
#      meals into its own `crimson_branch`, and reads back species=crimson
#      while the mangrove keeps species=mangrove and the jungle keeps
#      species=jungle, with no crimson block in their trunk columns and no
#      mangrove/jungle block in the crimson's.
#  18. a tenth species, the warped, plants from its own seed on grass, bone
#      meals into its own `warped_branch`, and reads back species=warped
#      while the crimson keeps species=crimson and the mangrove keeps
#      species=mangrove, with no warped block in their trunk columns and no
#      crimson/mangrove block in the warped's.
#  19. an eleventh species, the azalea, plants from its own seed on grass,
#      bone meals into its own `azalea_branch`, and reads back species=azalea
#      while the warped keeps species=warped and the crimson keeps
#      species=crimson, with no azalea block in their trunk columns and no
#      warped/crimson block in the azalea's.
#  20. a twelfth species, the apple oak, plants from its own seed on grass,
#      bone meals into its own `apple_oak_branch`, and reads back
#      species=apple_oak while the warped keeps species=warped and the crimson
#      keeps species=crimson, with no apple oak block in their trunk columns
#      and no warped/crimson block in the apple oak's.
#  21. a thirteenth species, the cocoa, plants from its own seed on grass,
#      bone meals into its own `cocoa_branch`, and reads back species=cocoa
#      while the warped keeps species=warped and the crimson keeps
#      species=crimson, with no cocoa block in their trunk columns and no
#      warped/crimson block in the cocoa's.
#  22. a fourteenth species, the swamp oak, plants from its own seed on grass,
#      bone meals into its own `swamp_oak_branch`, and reads back
#      species=swamp_oak while the warped keeps species=warped and the crimson
#      keeps species=crimson, with no swamp oak block in their trunk columns
#      and no warped/crimson block in the swamp oak's.
#  23. a fifteenth species, the tall birch, plants from its own seed on grass,
#      bone meals into its own `tall_birch_branch`, and reads back
#      species=tall_birch while the warped keeps species=warped and the crimson
#      keeps species=crimson, with no tall birch block in their trunk columns
#      and no warped/crimson block in the tall birch's.
#  24. a sixteenth species, the mega spruce, plants from its own seed on grass,
#      bone meals into its own `mega_spruce_branch`, and reads back
#      species=mega_spruce while the warped keeps species=warped and the crimson
#      keeps species=crimson, with no mega spruce block in their trunk columns
#      and no warped/crimson block in the mega spruce's.
#  25. a seventeenth species, the mega jungle, plants from its own seed on grass,
#      bone meals into its own `mega_jungle_branch`, and reads back
#      species=mega_jungle while the warped keeps species=warped and the crimson
#      keeps species=crimson, with no mega jungle block in their trunk columns
#      and no warped/crimson block in the mega jungle's.
#  26. an eighteenth species, the mega crimson, plants from its own seed on
#      grass, bone meals into its own `mega_crimson_branch`, and reads back
#      species=mega_crimson while the warped keeps species=warped and the
#      crimson keeps species=crimson, with no mega crimson block in their
#      trunk columns and no warped/crimson block in the mega crimson's.
#  27. a nineteenth species, the mega warped, plants from its own seed on
#      grass, bone meals into its own `mega_warped_branch`, and reads back
#      species=mega_warped while the warped keeps species=warped and the
#      crimson keeps species=crimson, with no mega warped block in their
#      trunk columns and no warped/crimson block in the mega warped's.
#  28. the sprouted tree roots its soil: the grass under the oak becomes
#      dynamictrees:rooty_grass_block only when it sprouts (a fresh sapling
#      leaves it minecraft:grass_block), and a sapling grown on rooty soil
#      keeps it rooted.
#  29. the mega seed recipe: four spruce seeds in the 2x2 grid craft one
#      dynamictrees:mega_spruce_seed and the four seeds are consumed, while
#      four oak seeds (the oak has no mega variant) and three spruce seeds
#      craft nothing.
#  30. the undergrowth feature: `place feature dynamictrees:oak_undergrowth` on
#      grass places the tiny oak undergrowth tree (one oak branch and a cap of
#      dynamictrees:oak_undergrowth_leaves), the jungle's own feature places
#      dynamictrees:jungle_undergrowth_leaves, and the same command on stone
#      places nothing; the leaves are in #minecraft:leaves and the trunk in
#      #minecraft:logs, and shearing a leaves block drops the primitive leaves.
#  31. the huge mushroom undergrowth: `place feature
#      dynamictrees:huge_mushroom_undergrowth` on grass places one huge
#      mushroom (a stem column and a brown or red cap), while the same command
#      on stone places nothing.
#  32. the dirt bucket and the seed conversion: dirt over a bucket crafts
#      dynamictrees:dirt_bucket, a dirt bucket with an acorn crafts the oak's
#      primitive sapling (minecraft:oak_sapling) with the acorn consumed and the
#      bucket returned, a dirt bucket with that sapling crafts the acorn back,
#      and a dirt bucket with a stick crafts nothing.
#  33. the Woodland Staff: a fresh staff pastes its sapling code and survival
#      spends it; a copied oak pastes back the same species and the same plan
#      (same length, trunk and branches, so the seed travelled); a copied birch
#      pastes a birch; /dynamictrees createstaff spruce gives a staff that
#      pastes a spruce sapling, and an unknown species is refused.
#  34. the dendro potions and the rooty soil's fertility: the brewing stand brews
#      the biochar base from thick potions and charcoal and the agents from the
#      base; a biochar agent does nothing and is not spent; a freshly sprouted
#      oak's soil reads fertility=15/15, a depletion agent empties it to
#      fertility=0/15 and freezes the oak's steps for the following pulses while
#      a control oak grows, and survival takes the potion and leaves a glass
#      bottle; a mega agent re-species a spruce (its base becomes
#      mega_spruce_branch) and is refused on the oak without consuming it; a
#      growth agent refills the soil to 15/15 and forces pulses until it is dry
#      (after eight forced growths exactly one fertility point is gone, the
#      jar's 1-in-8 draw); a non-biochar base is refused and the harvest agent
#      has no brewing recipe.
#  35. the soil decayer: two oaks sprout on grass (their soils read
#      dynamictrees:rooty_grass_block); chopping the first trunk base makes the
#      next pulse prune its record and its soil returns to minecraft:grass_block,
#      while the untouched neighbour keeps dynamictrees:rooty_grass_block and
#      its branch base.
#
# SELFTEST=1 asserts the depleted oak grew, that four oak seeds crafted a
# mega seed, that the first sample after the bone meal is already `mature`,
# that the undergrowth feature placed a tree on stone, that the huge mushroom
# feature placed a mushroom on stone, that a dirt bucket with a stick crafted
# a seed, that the copied birch pasted the oak, and that the chopped oak's soil
# stayed rooty; none is true, so the run must fail (exit 1) - the potion,
# crafting, growth, feature and decayer assertions are alive.
#
# The control leg is the same command against an unmodified launcher build:
#   GAME=$CONTROL_GAME bash ports/dynamictrees/tools/e2e.sh
# which fails at step 1 with `FAIL:` and exits 1.
#
# SDK layout: GAME must be a launcher-built horizon-client carrying this
# package (`ports/tools/gh-slice.sh prepare <mod>` hosted), because the mod's
# code is compiled into the game. Every native command is typed with
# `ctl chat "/cmd"`: `ctl command` runs the console path and bypasses it.
set -euo pipefail
trap 'echo "FAILED at line $LINENO: $BASH_COMMAND" >&2' ERR

CLONE=${CLONE:-$(cd "$(dirname "$0")/.." && pwd)}
PORT=${PORT:-$CLONE/ports/dynamictrees}
# A hosted slice branch (gh-slice prepare) carries the port's own files at the
# repository root, where the campaign layout's ports/<mod>/ does not exist.
[ -f "$PORT/horizon-mod.toml" ] || PORT=$(cd "$(dirname "$0")/.." && pwd)
CTL=${CTL:-$PORT/target/horizon-ctl}
GAME=${GAME:-$PORT/target/horizon-client}
CONTROL_GAME=${CONTROL_GAME:-}
RES=${RES:-${HORIZON_RES:-/home/adlf/Desktop/horizon/.local/horizon-client/26.3}}
SOCK=${SOCK:-/tmp/opencode/dynamictrees-e2e.sock}
SELFTEST=${SELFTEST:-0}
WORLD=DTGrowthE2E

SEED=dynamictrees:oak_seed
SAPLING=dynamictrees:oak_sapling
BRANCH=dynamictrees:oak_branch
LEAVES=dynamictrees:oak_leaves
BIRCH_SEED=dynamictrees:birch_seed
BIRCH_SAPLING=dynamictrees:birch_sapling
BIRCH_BRANCH=dynamictrees:birch_branch
ACACIA_SEED=dynamictrees:acacia_seed
ACACIA_SAPLING=dynamictrees:acacia_sapling
ACACIA_BRANCH=dynamictrees:acacia_branch
CHERRY_SEED=dynamictrees:cherry_seed
CHERRY_SAPLING=dynamictrees:cherry_sapling
CHERRY_BRANCH=dynamictrees:cherry_branch
SPRUCE_SEED=dynamictrees:spruce_seed
SPRUCE_SAPLING=dynamictrees:spruce_sapling
SPRUCE_BRANCH=dynamictrees:spruce_branch
DARK_OAK_SEED=dynamictrees:dark_oak_seed
DARK_OAK_SAPLING=dynamictrees:dark_oak_sapling
DARK_OAK_BRANCH=dynamictrees:dark_oak_branch
JUNGLE_SEED=dynamictrees:jungle_seed
JUNGLE_SAPLING=dynamictrees:jungle_sapling
JUNGLE_BRANCH=dynamictrees:jungle_branch
MANGROVE_SEED=dynamictrees:mangrove_seed
MANGROVE_SAPLING=dynamictrees:mangrove_sapling
MANGROVE_BRANCH=dynamictrees:mangrove_branch
CRIMSON_SEED=dynamictrees:crimson_seed
CRIMSON_SAPLING=dynamictrees:crimson_sapling
CRIMSON_BRANCH=dynamictrees:crimson_branch
WARPED_SEED=dynamictrees:warped_seed
WARPED_SAPLING=dynamictrees:warped_sapling
WARPED_BRANCH=dynamictrees:warped_branch
AZALEA_SEED=dynamictrees:azalea_seed
AZALEA_SAPLING=dynamictrees:azalea_sapling
AZALEA_BRANCH=dynamictrees:azalea_branch
APPLE_OAK_SEED=dynamictrees:apple_oak_seed
APPLE_OAK_SAPLING=dynamictrees:apple_oak_sapling
APPLE_OAK_BRANCH=dynamictrees:apple_oak_branch
COCOA_SEED=dynamictrees:cocoa_seed
COCOA_SAPLING=dynamictrees:cocoa_sapling
COCOA_BRANCH=dynamictrees:cocoa_branch
SWAMP_OAK_SEED=dynamictrees:swamp_oak_seed
SWAMP_OAK_SAPLING=dynamictrees:swamp_oak_sapling
SWAMP_OAK_BRANCH=dynamictrees:swamp_oak_branch
TALL_BIRCH_SEED=dynamictrees:tall_birch_seed
TALL_BIRCH_SAPLING=dynamictrees:tall_birch_sapling
TALL_BIRCH_BRANCH=dynamictrees:tall_birch_branch
MEGA_SPRUCE_SEED=dynamictrees:mega_spruce_seed
MEGA_SPRUCE_SAPLING=dynamictrees:mega_spruce_sapling
MEGA_SPRUCE_BRANCH=dynamictrees:mega_spruce_branch
MEGA_JUNGLE_SEED=dynamictrees:mega_jungle_seed
MEGA_JUNGLE_SAPLING=dynamictrees:mega_jungle_sapling
MEGA_JUNGLE_BRANCH=dynamictrees:mega_jungle_branch
MEGA_CRIMSON_SEED=dynamictrees:mega_crimson_seed
MEGA_CRIMSON_SAPLING=dynamictrees:mega_crimson_sapling
MEGA_CRIMSON_BRANCH=dynamictrees:mega_crimson_branch
MEGA_WARPED_SEED=dynamictrees:mega_warped_seed
MEGA_WARPED_SAPLING=dynamictrees:mega_warped_sapling
MEGA_WARPED_BRANCH=dynamictrees:mega_warped_branch
OAK_UNDERGROWTH_LEAVES=dynamictrees:oak_undergrowth_leaves
JUNGLE_UNDERGROWTH_LEAVES=dynamictrees:jungle_undergrowth_leaves
DIRT_BUCKET=dynamictrees:dirt_bucket
STAFF=dynamictrees:staff
# The jar's primitive sapling for the oak: a vanilla item, not the port's sapling block.
OAK_PRIMITIVE=minecraft:oak_sapling

[ -x "$CTL" ] || { echo "missing horizon-ctl: $CTL" >&2; exit 1; }
[ -x "$GAME" ] || { echo "missing horizon-client: $GAME" >&2; exit 1; }
[ -d "$RES/assets" ] || { echo "missing prepared resources: $RES" >&2; exit 1; }
[ -f "$PORT/dynamictrees.hmod" ] || { echo "missing package: $PORT/dynamictrees.hmod" >&2; exit 1; }

SCRATCH=$(mktemp -d "${E2E_TMP:-/tmp/opencode}"/dynamictrees-home.XXXXXX)
export HORIZON_HOME=$SCRATCH/game
export HORIZON_LAUNCHER_HOME=$SCRATCH/launcher
export XDG_DATA_HOME=$SCRATCH/data
export XDG_CONFIG_HOME=$SCRATCH/config
export HORIZON_NO_AUDIO=1
mkdir -p "$(dirname "$SOCK")"
rm -f "$SOCK"
cd "$SCRATCH"

ctl() { "$CTL" --socket "$SOCK" "$@"; }
fail() { echo "FAIL: $*" >&2; exit 1; }
say() { echo "== $* =="; }
count_item() { ctl inventory | jq -r --arg i "$1" '.counts[$i] // 0'; }
block_at() { ctl block "$1" "$2" "$3" | jq -r '.block // "unknown"'; }
count_blocks() { # x1 y1 z1 x2 y2 z2 id
    ctl blocks "$1" "$2" "$3" "$4" "$5" "$6" | jq -r --arg i "$7" '.counts[$i] // 0'
}
# A just-planted sapling can take its own random tick before the next read: accept the
# already-advanced branch too. The species readout after it still proves which species.
planted() { # read block, sapling id, branch id
    [ "$1" = "$2" ] || [ "$1" = "$3" ]
}
# Walk to a spot in short verified hops. The server refuses a long jump ("moved too
# quickly") and silently leaves the player where it was, so a phase that reads blocks
# after one big `ctl tp` can fail far from its tree. Each hop is at most 2 blocks on one
# axis and the position is read back; the player's own position is the loop's state.
goto() { # x z
    local want_x=$1 want_z=$2 tries=0 px pz dx dz ex ez
    while [ $tries -lt 60 ]; do
        tries=$((tries + 1))
        px=$(ctl state | jq -r '.player.position[0] | floor')
        pz=$(ctl state | jq -r '.player.position[2] | floor')
        ex=$((px - want_x)); ex=${ex#-}
        ez=$((pz - want_z)); ez=${ez#-}
        if [ "$ex" -le 1 ] && [ "$ez" -le 1 ]; then
            ctl wait 3 >/dev/null
            return 0
        fi
        dx=$((want_x - px)); dz=$((want_z - pz))
        if [ "${dx#-}" -ge "${dz#-}" ]; then
            dx=$(( dx > 2 ? 2 : dx < -2 ? -2 : dx ))
            px=$((px + dx))
        else
            dz=$(( dz > 2 ? 2 : dz < -2 ? -2 : dz ))
            pz=$((pz + dz))
        fi
        # The server-authoritative teleport: `ctl tp` is a client-style move (it
        # writes the player's position) that the server can refuse and silently
        # pull back; a vanilla `/tp` moves the server's own copy.
        ctl command "tp @s $((px)).5 102 $((pz)).5" >/dev/null
        ctl wait 1 >/dev/null
    done
    fail "could not walk to $want_x $want_z (stuck at $px $pz)"
}

# The mod's own readout, typed as chat (the player command path).
info() { # x y z
    ctl chat "/dynamictrees info $1 $2 $3" >/dev/null
    ctl wait 2 >/dev/null
    local reply line
    reply=$(ctl messages 6)
    line=$(printf '%s' "$reply" | jq -r '.chat[]' 2>/dev/null | grep -m1 -E "^dynamictrees: " || true)
    if [ -z "$line" ]; then
        echo "  no readout for /dynamictrees info $1 $2 $3; last chat: $reply" >&2
    fi
    printf '%s\n' "$line"
}
stage_of() { info "$1" "$2" "$3" | sed -n 's/.*stage=\([a-z]*\).*/\1/p'; }
blocks_of() { info "$1" "$2" "$3" | sed -n 's/.*blocks=\([0-9][0-9]*\).*/\1/p'; }
steps_of() { info "$1" "$2" "$3" | sed -n 's/.*steps=\([0-9][0-9]*\)\/.*/\1/p'; }
plan_len_of() { info "$1" "$2" "$3" | sed -n 's/.*steps=[0-9][0-9]*\/\([0-9][0-9]*\).*/\1/p'; }
trunk_of() { info "$1" "$2" "$3" | sed -n 's/.*trunk=\([0-9][0-9]*\).*/\1/p'; }
branches_of() { info "$1" "$2" "$3" | sed -n 's/.*branches=\([0-9][0-9]*\).*/\1/p'; }
species_of() { info "$1" "$2" "$3" | sed -n 's/.*species=\([a-z_]*\).*/\1/p'; }
held_item() { ctl state | jq -r '.held.item // ""'; }
# Put the player beside a block (server-authoritative), one cell north of it.
stand() { # x z
    ctl command "tp @s $1.5 102 $(( $2 - 1 )).5" >/dev/null
    ctl wait 2 >/dev/null
}
# Type a command as chat and return the mod's first reply line.
chat() { # the command
    ctl chat "$1" >/dev/null
    ctl wait 2 >/dev/null
    ctl messages 6 | jq -r '.chat[]' 2>/dev/null | grep -m1 'dynamictrees:' || true
}

cleanup() {
    local status=$?
    ctl quit >/dev/null 2>&1 || true
    sleep 1
    rm -rf "$SCRATCH" || true
    # Last line of every run: `check-e2e-logs.py` reads it as the verdict.
    echo "EXIT:$status"
}
trap cleanup EXIT

launch() { # [world]
    local world=${1:-$WORLD}
    rm -f "$SOCK"
    cd "$SCRATCH"
    say "launch (offscreen, creative, the launcher build carries the package)"
    "$CTL" --socket "$SOCK" launch --game "$GAME" --world "$world" --seed 20261105 \
        --creative --offscreen --wait --game-dir "$SCRATCH/game" --resources "$RES"
    ctl wait-ready 180
    if grep -q "content mods not loaded" "${SOCK}.log" 2>/dev/null; then
        grep "content mods not loaded" "${SOCK}.log" >&2
        fail "the content mod did not load"
    fi
}

# ---------------------------------------------------------------------------
# 1. the acorn exists — the assertion the control run fails
# ---------------------------------------------------------------------------
launch
ctl command "gamerule spawn_mobs false" >/dev/null
ctl command "gamerule random_tick_speed 3" >/dev/null
ctl wait 4

say "the acorn exists in this game"
ctl command "clear @s" >/dev/null
ctl command "item replace entity @s hotbar.0 with $SEED 4" >/dev/null || true
ctl wait 2
SEEDS=$(count_item "$SEED")
echo "acorns in the inventory: $SEEDS"
[ "$SEEDS" -ge 1 ] || fail "the acorn ($SEED) is not in this game, so this is not the modded game"

# ---------------------------------------------------------------------------
# the arena: grass on stone at y=101, air above
# ---------------------------------------------------------------------------
say "an Overworld platform: stone at y=100, grass at y=101"
PX=$(ctl state | jq -r '.player.position[0]' | cut -d. -f1)
PZ=$(ctl state | jq -r '.player.position[2]' | cut -d. -f1)
ctl command "fill $((PX-8)) 100 $((PZ-8)) $((PX+8)) 100 $((PZ+8)) minecraft:stone" >/dev/null
ctl command "fill $((PX-8)) 101 $((PZ-8)) $((PX+8)) 101 $((PZ+8)) minecraft:grass_block" >/dev/null
ctl command "fill $((PX-8)) 102 $((PZ-8)) $((PX+8)) 114 $((PZ+8)) minecraft:air" >/dev/null
ctl tp "$PX.5" 102 "$((PZ+3)).5" >/dev/null
ctl wait 10
ctl command "kill @e[type=!minecraft:player]" >/dev/null
ctl wait 4
# Survival: a planted acorn and a bone meal are spent, as upstream spends them
# (a creative hand gives the item without losing it).
ctl command "gamemode survival @s" >/dev/null
ctl wait 2

# ---------------------------------------------------------------------------
# 1b. the mega seed recipe: four seeds of a species with a mega variant craft its mega seed
# ---------------------------------------------------------------------------
say "the mega seed recipe: four spruce seeds craft one mega spruce seed"
ctl command "clear @s" >/dev/null
ctl command "item replace entity @s hotbar.0 with $SPRUCE_SEED 4" >/dev/null || fail "cannot give the spruce seed"
ctl wait 2 >/dev/null
ctl open-inventory >/dev/null || fail "cannot open the inventory"
ctl click-slot 0 >/dev/null || fail "cannot pick the spruce seeds up"
for slot in 100 101 102 103; do
    ctl click-slot "$slot" right >/dev/null || fail "cannot put a spruce seed in the grid slot $slot"
done
MEGA_RESULT=$(ctl menu | jq -r '.slots[] | select(.slot == 200) | .stack.item' 2>/dev/null || true)
echo "four spruce seeds in the grid give: ${MEGA_RESULT:-nothing}"
[ "$MEGA_RESULT" = "$MEGA_SPRUCE_SEED" ] || fail "four spruce seeds crafted '${MEGA_RESULT:-nothing}', not $MEGA_SPRUCE_SEED"
if [ -n "${SHOT_DIR:-}" ]; then
    mkdir -p "$SHOT_DIR"
    ctl screenshot "$SHOT_DIR/mega_seed_recipe.png" >/dev/null || echo "  screenshot failed" >&2
fi
ctl click-slot 200 shift >/dev/null || fail "cannot take the crafted mega seed"
ctl close >/dev/null
ctl wait 2 >/dev/null
CRAFTED=$(count_item "$MEGA_SPRUCE_SEED")
LEFT=$(count_item "$SPRUCE_SEED")
echo "after the craft: mega spruce seeds=$CRAFTED, spruce seeds left=$LEFT"
[ "$CRAFTED" -ge 1 ] || fail "the crafted mega spruce seed is not in the inventory"
[ "$LEFT" = 0 ] || fail "the four spruce seeds were not consumed ($LEFT left)"

say "the control: four oak seeds craft nothing (the oak has no mega variant)"
ctl command "item replace entity @s hotbar.0 with $SEED 4" >/dev/null || fail "cannot give the acorn"
ctl wait 2 >/dev/null
ctl open-inventory >/dev/null || fail "cannot reopen the inventory"
ctl click-slot 0 >/dev/null || fail "cannot pick the acorns up"
for slot in 100 101 102 103; do
    ctl click-slot "$slot" right >/dev/null || fail "cannot put an acorn in the grid slot $slot"
done
OAK_RESULT=$(ctl menu | jq -r '.slots[] | select(.slot == 200) | .stack.item' 2>/dev/null || true)
echo "four oak seeds in the grid give: ${OAK_RESULT:-nothing}"
[ -z "$OAK_RESULT" ] || fail "four oak seeds crafted '$OAK_RESULT', but the oak has no mega variant"
ctl close >/dev/null
ctl wait 2 >/dev/null

say "the count rule: three spruce seeds craft nothing"
ctl command "item replace entity @s hotbar.0 with $SPRUCE_SEED 3" >/dev/null || fail "cannot give three spruce seeds"
ctl wait 2 >/dev/null
ctl open-inventory >/dev/null || fail "cannot reopen the inventory"
ctl click-slot 0 >/dev/null || fail "cannot pick the spruce seeds up"
for slot in 100 101 102; do
    ctl click-slot "$slot" right >/dev/null || fail "cannot put a spruce seed in the grid slot $slot"
done
THREE_RESULT=$(ctl menu | jq -r '.slots[] | select(.slot == 200) | .stack.item' 2>/dev/null || true)
echo "three spruce seeds in the grid give: ${THREE_RESULT:-nothing}"
[ -z "$THREE_RESULT" ] || fail "three spruce seeds crafted '$THREE_RESULT'"
ctl click-slot 0 >/dev/null || fail "cannot put the carried seed back"
ctl close >/dev/null
ctl wait 2 >/dev/null
# Leave the inventory as the acorn phase expects it: its acorn was given before this
# phase and this phase clears the inventory.
ctl command "clear @s" >/dev/null
ctl command "item replace entity @s hotbar.0 with $SEED 4" >/dev/null || fail "cannot give the acorn back"
ctl wait 2 >/dev/null

X1=$((PX));     Z1=$((PZ + 1))   # the tree that grows now
X2=$((PX - 3)); Z2=$((PZ + 1))   # the sapling left to its random tick
X3=$((PX - 6)); Z3=$((PZ + 1))   # stone: an invalid spot
X4=$((PX + 3)); Z4=$((PZ + 1))   # the birch
Y=102

say "using the acorn on the top face of grass plants a sapling"
# The soil counterfactual below must read before any random tick: a sapling that
# cannot random-tick cannot sprout, and the soil is only rooted by a sprout.
ctl command "gamerule random_tick_speed 0" >/dev/null
ctl wait 2
ctl select 1 >/dev/null || fail "cannot select the acorn's hotbar slot"
ctl wait 2
[ "$(held_item)" = "$SEED" ] || fail "the held item is '$(held_item)', not the acorn"
ctl look-at-block "$X1" 101 "$Z1" up >/dev/null || true
ctl interact "$X1" 101 "$Z1" up >/dev/null || fail "the acorn click failed"
ctl wait 3
PLANTED=$(block_at "$X1" "$Y" "$Z1")
echo "block above the grass: $PLANTED"
planted "$PLANTED" "$SAPLING" "$BRANCH" || fail "the acorn planted '$PLANTED', not $SAPLING"
LEFT=$(count_item "$SEED")
echo "acorns after planting: $LEFT"
[ "$LEFT" = "$((SEEDS - 1))" ] || fail "planting spent $((SEEDS - LEFT)) acorns, expected 1"

LINE=$(info "$X1" "$Y" "$Z1")
echo "readout: $LINE"
[ "$(stage_of "$X1" "$Y" "$Z1")" = sapling ] || fail "a fresh sapling reads '$(stage_of "$X1" "$Y" "$Z1")'"
[ "$(blocks_of "$X1" "$Y" "$Z1")" = 0 ] || fail "a fresh sapling has placed blocks"
[ "$(species_of "$X1" "$Y" "$Z1")" = oak ] || fail "a fresh oak sapling reads species '$(species_of "$X1" "$Y" "$Z1")'"
# The counterfactual for the rooty soil: a sapling that has not sprouted leaves its
# soil alone (upstream roots it in transitionToTree, never at planting).
SOIL_BEFORE=$(block_at "$X1" 101 "$Z1")
echo "soil under the fresh sapling: $SOIL_BEFORE"
[ "$SOIL_BEFORE" = "minecraft:grass_block" ] || fail "the soil under a fresh sapling is '$SOIL_BEFORE', not minecraft:grass_block"
ctl command "gamerule random_tick_speed 3" >/dev/null
ctl wait 2

say "using the acorn on stone plants nothing and spends nothing"
ctl command "setblock $X3 101 $Z3 minecraft:stone" >/dev/null
ctl wait 2
BEFORE=$(count_item "$SEED")
ctl look-at-block "$X3" 101 "$Z3" up >/dev/null || true
ctl interact "$X3" 101 "$Z3" up >/dev/null || true
ctl wait 3
REFUSED=$(block_at "$X3" "$Y" "$Z3")
AFTER=$(count_item "$SEED")
echo "block above the stone: $REFUSED; acorns $BEFORE -> $AFTER"
[ "$REFUSED" = "minecraft:air" ] || fail "an acorn planted on stone: '$REFUSED'"
[ "$AFTER" = "$BEFORE" ] || fail "the refused click spent an acorn ($BEFORE -> $AFTER)"

# ---------------------------------------------------------------------------
# 2. bone meal starts the tree: sprout
# ---------------------------------------------------------------------------
say "a bone-meal click starts the tree"
ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null \
    || ctl give minecraft:bone_meal 8 >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
[ "$(held_item)" = "minecraft:bone_meal" ] || fail "the held item is '$(held_item)', not bone meal"
# The soil read below races a random tick: the grass template turns to dirt when a
# solid block covers it, so the rooted soil could decay between the sprout and the
# read (measured once, run 50300269310). Freeze random ticks for the click and the
# read; the assertion still fails if the sprout never roots the soil.
ctl command "gamerule random_tick_speed 0" >/dev/null
ctl wait 1
# The sapling is a cross-shaped plant: aim at the block itself (its outline), not
# at its top face, which the ray would pass over.
REPLY=$(ctl interact "$X1" "$Y" "$Z1" 2>&1) || { echo "  click reply: $REPLY" >&2; fail "the bone-meal click failed"; }
echo "  click reply: $REPLY"
ctl wait 3
BASE=$(block_at "$X1" "$Y" "$Z1")
echo "the sapling's cell: $BASE"
[ "$BASE" = "$BRANCH" ] || fail "after the bone meal the cell is '$BASE', not $BRANCH"
LINE=$(info "$X1" "$Y" "$Z1")
echo "readout: $LINE"
# The pulse clock is the server's, so a pulse may land between the click and this
# readout: the claim is that the tree started, not that it is exactly one step in.
SPROUT_STAGE=$(stage_of "$X1" "$Y" "$Z1")
SPROUT_STEPS=$(steps_of "$X1" "$Y" "$Z1")
echo "stage after the click: $SPROUT_STAGE (step $SPROUT_STEPS)"
[ "$SPROUT_STAGE" != sapling ] || fail "the bone meal left the sapling in place"
[ "$SPROUT_STEPS" -ge 1 ] || fail "the tree is at step $SPROUT_STEPS after the bone meal"
[ "$(species_of "$X1" "$Y" "$Z1")" = oak ] || fail "the oak tree reads species '$(species_of "$X1" "$Y" "$Z1")'"
# Upstream's transitionToTree roots the soil under the new tree: the grass is now the
# oak's rooty grass block, and the trunk over it is the oak's own branch.
SOIL_AFTER=$(block_at "$X1" 101 "$Z1")
echo "soil under the sprouted oak: $SOIL_AFTER"
[ "$SOIL_AFTER" = "dynamictrees:rooty_grass_block" ] || fail "the soil under the sprouted oak is '$SOIL_AFTER', not dynamictrees:rooty_grass_block"
ctl command "gamerule random_tick_speed 3" >/dev/null

# ---------------------------------------------------------------------------
# 3. growth over time: sampled every 20 ticks
# ---------------------------------------------------------------------------
say "the tree grows over time (one sample every 20 ticks)"
SAMPLES=""
FIRST_BLOCKS=$(blocks_of "$X1" "$Y" "$Z1")
LAST=$FIRST_BLOCKS
STAGES="sprout"
for _ in 1 2 3 4 5 6; do
    ctl wait 20 >/dev/null
    STAGE=$(stage_of "$X1" "$Y" "$Z1")
    BLOCKS=$(blocks_of "$X1" "$Y" "$Z1")
    echo "  sample: stage=$STAGE blocks=$BLOCKS"
    [ -n "$BLOCKS" ] || fail "the readout vanished mid-growth"
    [ "$BLOCKS" -ge "$LAST" ] || fail "the tree shrank: $LAST -> $BLOCKS"
    LAST=$BLOCKS
    STAGES="$STAGES $STAGE"
    SAMPLES="$SAMPLES $BLOCKS"
done
DISTINCT=$(printf '%s\n' $SAMPLES | sort -u | wc -l)
echo "block counts seen: $SAMPLES (distinct: $DISTINCT)"
echo "stages seen: $STAGES"
[ "$DISTINCT" -ge 3 ] || fail "only $DISTINCT distinct block counts in 120 ticks: the tree is not growing over time"
[ "$LAST" -gt "$FIRST_BLOCKS" ] || fail "the tree did not grow in 120 ticks ($FIRST_BLOCKS -> $LAST)"

# ---------------------------------------------------------------------------
# 3b. the undergrowth feature: a tiny tree on soil, nothing on stone
# ---------------------------------------------------------------------------
say "the undergrowth feature: a tiny tree on grass, nothing on stone"
X23=$((PX));     Z23=$((PZ + 6))   # grass: both undergrowth features place
X24=$((PX + 4)); Z24=$((PZ + 6))   # stone: the same feature refuses
X25=$((PX - 3)); Z25=$Z23          # jungle undergrowth: its own leaves
# Clear the spots first: no earlier phase reaches z=PZ+6, but the fill makes
# the reads below independent of anything left behind. The three origins are
# 3+ apart so no bush's five-cell cap reaches another's cells (the feature is
# all-or-nothing: an occupied cell would refuse the whole placement).
ctl command "fill $((PX - 5)) 102 $((PZ + 5)) $((PX + 5)) 104 $((PZ + 7)) minecraft:air" >/dev/null
ctl command "setblock $X23 101 $Z23 minecraft:grass_block" >/dev/null
ctl command "setblock $X24 101 $Z24 minecraft:stone" >/dev/null
ctl command "setblock $X25 101 $Z25 minecraft:grass_block" >/dev/null
ctl wait 4
ctl command "place feature dynamictrees:oak_undergrowth $X23 102 $Z23" >/dev/null \
    || fail "the oak undergrowth feature did not place on grass"
ctl command "place feature dynamictrees:jungle_undergrowth $X25 102 $Z25" >/dev/null \
    || fail "the jungle undergrowth feature did not place on grass"
# On stone the feature answers false, so the command itself fails: ignore it.
ctl command "place feature dynamictrees:oak_undergrowth $X24 102 $Z24" >/dev/null 2>&1 || true
ctl wait 3
UG_TRUNK=$(block_at "$X23" 102 "$Z23")
UG_CAP=$(block_at "$X23" 103 "$Z23")
echo "the undergrowth feature placed: trunk=$UG_TRUNK cap=$UG_CAP"
[ "$UG_TRUNK" = "$BRANCH" ] || fail "the undergrowth trunk is '$UG_TRUNK', not $BRANCH"
[ "$UG_CAP" = "$OAK_UNDERGROWTH_LEAVES" ] || fail "the undergrowth cap is '$UG_CAP', not $OAK_UNDERGROWTH_LEAVES"
JUG_CAP=$(block_at "$X25" 103 "$Z25")
echo "the jungle undergrowth cap: $JUG_CAP"
[ "$JUG_CAP" = "$JUNGLE_UNDERGROWTH_LEAVES" ] || fail "the jungle undergrowth cap is '$JUG_CAP', not $JUNGLE_UNDERGROWTH_LEAVES"
UG_STONE=$(block_at "$X24" 102 "$Z24")
echo "the undergrowth feature on stone placed: $UG_STONE"
[ "$UG_STONE" = "minecraft:air" ] || fail "the undergrowth feature placed '$UG_STONE' on stone"
# The leaves are tagged as leaves and the trunk as a log (which keeps the leaves
# alive), read through the game's own block predicate.
LEAF_TAG=$(ctl command "execute if block $X23 103 $Z23 #minecraft:leaves run say DT_LEAF_TAG")
echo "$LEAF_TAG" | grep -q 'DT_LEAF_TAG' || fail "the undergrowth leaves are not in #minecraft:leaves"
LOG_TAG=$(ctl command "execute if block $X23 102 $Z23 #minecraft:logs run say DT_LOG_TAG")
echo "$LOG_TAG" | grep -q 'DT_LOG_TAG' || fail "the undergrowth trunk is not in #minecraft:logs"
# Its block loot table: shears drop the primitive leaves.
ctl command "clear @s" >/dev/null
ctl command "item replace entity @s hotbar.0 with minecraft:shears 1" >/dev/null
ctl select 1 >/dev/null || fail "cannot select the shears' slot"
ctl wait 2
ctl break "$X23" 103 "$Z23" >/dev/null || fail "cannot break the undergrowth leaves"
ctl wait 5
# The drop may still lie on the ground (the player is over a block away), so read
# both the item entities and the inventory: one oak leaves item is the proof.
ITEMS=$(ctl entities 16 minecraft:item)
echo "item entities after the break: $ITEMS"
DROPPED=$(grep -o '"item":"minecraft:oak_leaves"' <<<"$ITEMS" | wc -l) || true
SHEARED=$(count_item minecraft:oak_leaves)
echo "sheared undergrowth leaves dropped: $DROPPED on the ground, $SHEARED picked up"
[ "$((DROPPED + SHEARED))" -ge 1 ] || fail "the sheared undergrowth leaves dropped no oak leaves"

# ---------------------------------------------------------------------------
# 3c. the huge mushroom undergrowth: a mushroom on soil, nothing on stone
# ---------------------------------------------------------------------------
say "the huge mushroom undergrowth: a mushroom on grass, nothing on stone"
X26=$((PX));     Z26=$((PZ + 11))  # grass: the mushroom places
X27=$((PX + 4)); Z27=$Z26          # stone: the same feature refuses
# Clear the spots first: no earlier phase reaches z=PZ+11, but the fill makes the
# reads below independent of anything left behind. Its x range stops short of
# z=PZ+8's rooty birch at PX+8.
ctl command "fill $((PX - 4)) 102 $((PZ + 8)) $((PX + 4)) 112 $((PZ + 15)) minecraft:air" >/dev/null
ctl command "setblock $X26 101 $Z26 minecraft:grass_block" >/dev/null
ctl command "setblock $X27 101 $Z27 minecraft:stone" >/dev/null
ctl wait 4
ctl command "place feature dynamictrees:huge_mushroom_undergrowth $X26 102 $Z26" >/dev/null \
    || fail "the huge mushroom undergrowth feature did not place on grass"
# On stone the feature answers false, so the command itself fails: ignore it.
ctl command "place feature dynamictrees:huge_mushroom_undergrowth $X27 102 $Z27" >/dev/null 2>&1 || true
ctl wait 3
MUSH_STEMS=0
MUSH_CAPS=0
MUSH_TOP=minecraft:air
for DY in $(seq 0 10); do
    MUSH_CELL=$(block_at "$X26" $((102 + DY)) "$Z26")
    case "$MUSH_CELL" in
        minecraft:mushroom_stem) MUSH_STEMS=$((MUSH_STEMS + 1)) ;;
        minecraft:brown_mushroom_block | minecraft:red_mushroom_block)
            MUSH_CAPS=$((MUSH_CAPS + 1))
            MUSH_TOP=$MUSH_CELL
            ;;
        minecraft:air) ;;
        *) fail "unexpected block in the mushroom column at +$DY: $MUSH_CELL" ;;
    esac
done
echo "the huge mushroom: stems=$MUSH_STEMS cap cells=$MUSH_CAPS top=$MUSH_TOP"
[ "$MUSH_STEMS" -ge 1 ] || fail "the huge mushroom has no stem"
[ "$MUSH_CAPS" -ge 1 ] || fail "the huge mushroom has no cap"
case "$MUSH_TOP" in
    minecraft:brown_mushroom_block | minecraft:red_mushroom_block) ;;
    *) fail "the huge mushroom's top is '$MUSH_TOP', not a cap block" ;;
esac
MUSH_STONE=$(block_at "$X27" 102 "$Z27")
echo "the huge mushroom feature on stone placed: $MUSH_STONE"
[ "$MUSH_STONE" = "minecraft:air" ] || fail "the huge mushroom feature placed '$MUSH_STONE' on stone"

# ---------------------------------------------------------------------------
# 3d. the dirt bucket and the seed conversion: dirt over a bucket crafts the
#     bucket, the bucket turns an acorn into the oak's primitive sapling and
#     back (the jar's dynamictrees:seed_conversion), and a stick converts nothing.
# ---------------------------------------------------------------------------
say "the dirt bucket: dirt over a bucket crafts it"
ctl command "clear @s" >/dev/null
ctl command "item replace entity @s hotbar.0 with minecraft:dirt 1" >/dev/null || fail "cannot give dirt"
ctl command "item replace entity @s hotbar.1 with minecraft:bucket 1" >/dev/null || fail "cannot give a bucket"
ctl wait 2 >/dev/null
ctl open-inventory >/dev/null || fail "cannot open the inventory"
ctl click-slot 0 >/dev/null || fail "cannot pick the dirt up"
ctl click-slot 100 >/dev/null || fail "cannot put the dirt in the grid"
ctl click-slot 1 >/dev/null || fail "cannot pick the bucket up"
ctl click-slot 102 >/dev/null || fail "cannot put the bucket under the dirt"
BUCKET_RESULT=$(ctl menu | jq -r '.slots[] | select(.slot == 200) | .stack.item' 2>/dev/null || true)
echo "dirt over a bucket gives: ${BUCKET_RESULT:-nothing}"
[ "$BUCKET_RESULT" = "$DIRT_BUCKET" ] || fail "dirt over a bucket crafted '${BUCKET_RESULT:-nothing}', not $DIRT_BUCKET"
ctl click-slot 200 shift >/dev/null || fail "cannot take the dirt bucket"
ctl close >/dev/null
ctl wait 2 >/dev/null
DIRT_BUCKETS=$(count_item "$DIRT_BUCKET")
echo "dirt buckets in the inventory: $DIRT_BUCKETS"
[ "$DIRT_BUCKETS" -ge 1 ] || fail "the crafted dirt bucket is not in the inventory"

say "the seed conversion: a dirt bucket with an acorn gives the oak's primitive sapling"
ctl command "clear @s" >/dev/null
ctl command "item replace entity @s hotbar.0 with $DIRT_BUCKET 1" >/dev/null || fail "cannot give the dirt bucket"
ctl command "item replace entity @s hotbar.1 with $SEED 1" >/dev/null || fail "cannot give the acorn"
ctl wait 2 >/dev/null
ctl open-inventory >/dev/null || fail "cannot reopen the inventory"
ctl click-slot 0 >/dev/null || fail "cannot pick the dirt bucket up"
ctl click-slot 100 >/dev/null || fail "cannot put the dirt bucket in the grid"
ctl click-slot 1 >/dev/null || fail "cannot pick the acorn up"
ctl click-slot 101 >/dev/null || fail "cannot put the acorn in the grid"
CONVERT_RESULT=$(ctl menu | jq -r '.slots[] | select(.slot == 200) | .stack.item' 2>/dev/null || true)
echo "a dirt bucket with an acorn gives: ${CONVERT_RESULT:-nothing}"
[ "$CONVERT_RESULT" = "$OAK_PRIMITIVE" ] || fail "a dirt bucket with an acorn crafted '${CONVERT_RESULT:-nothing}', not $OAK_PRIMITIVE"
if [ -n "${SHOT_DIR:-}" ]; then
    mkdir -p "$SHOT_DIR"
    ctl screenshot "$SHOT_DIR/seed_conversion.png" >/dev/null || echo "  screenshot failed" >&2
fi
ctl click-slot 200 shift >/dev/null || fail "cannot take the primitive sapling"
ctl close >/dev/null
ctl wait 2 >/dev/null
SAPLINGS=$(count_item "$OAK_PRIMITIVE")
SEEDS_LEFT=$(count_item "$SEED")
BUCKETS_LEFT=$(count_item "$DIRT_BUCKET")
echo "after the conversion: oak saplings=$SAPLINGS acorns left=$SEEDS_LEFT dirt buckets=$BUCKETS_LEFT"
[ "$SAPLINGS" -ge 1 ] || fail "the converted oak sapling is not in the inventory"
[ "$SEEDS_LEFT" = 0 ] || fail "the acorn was not consumed ($SEEDS_LEFT left)"
[ "$BUCKETS_LEFT" -ge 1 ] || fail "the dirt bucket was not returned by the conversion"

say "the seed conversion back: a dirt bucket with the sapling gives the acorn"
ctl command "clear @s" >/dev/null
ctl command "item replace entity @s hotbar.0 with $DIRT_BUCKET 1" >/dev/null || fail "cannot give the dirt bucket back"
ctl command "item replace entity @s hotbar.1 with $OAK_PRIMITIVE 1" >/dev/null || fail "cannot give the oak sapling"
ctl wait 2 >/dev/null
ctl open-inventory >/dev/null || fail "cannot reopen the inventory"
ctl click-slot 0 >/dev/null || fail "cannot pick the dirt bucket up"
ctl click-slot 100 >/dev/null || fail "cannot put the dirt bucket in the grid"
ctl click-slot 1 >/dev/null || fail "cannot pick the sapling up"
ctl click-slot 101 >/dev/null || fail "cannot put the sapling in the grid"
BACK_RESULT=$(ctl menu | jq -r '.slots[] | select(.slot == 200) | .stack.item' 2>/dev/null || true)
echo "a dirt bucket with the oak sapling gives: ${BACK_RESULT:-nothing}"
[ "$BACK_RESULT" = "$SEED" ] || fail "a dirt bucket with the oak sapling crafted '${BACK_RESULT:-nothing}', not $SEED"
ctl click-slot 200 shift >/dev/null || fail "cannot take the converted acorn"
ctl close >/dev/null
ctl wait 2 >/dev/null
[ "$(count_item "$SEED")" -ge 1 ] || fail "the converted acorn is not in the inventory"

say "the control: a dirt bucket and a stick craft nothing"
ctl command "clear @s" >/dev/null
ctl command "item replace entity @s hotbar.0 with $DIRT_BUCKET 1" >/dev/null || fail "cannot give the dirt bucket"
ctl command "item replace entity @s hotbar.1 with minecraft:stick 1" >/dev/null || fail "cannot give a stick"
ctl wait 2 >/dev/null
ctl open-inventory >/dev/null || fail "cannot reopen the inventory"
ctl click-slot 0 >/dev/null || fail "cannot pick the dirt bucket up"
ctl click-slot 100 >/dev/null || fail "cannot put the dirt bucket in the grid"
ctl click-slot 1 >/dev/null || fail "cannot pick the stick up"
ctl click-slot 101 >/dev/null || fail "cannot put the stick in the grid"
STICK_RESULT=$(ctl menu | jq -r '.slots[] | select(.slot == 200) | .stack.item' 2>/dev/null || true)
echo "a dirt bucket with a stick gives: ${STICK_RESULT:-nothing}"
[ -z "$STICK_RESULT" ] || fail "a dirt bucket with a stick crafted '$STICK_RESULT'"
ctl close >/dev/null
ctl wait 2 >/dev/null

say "the dirt bucket empties onto the ground: it places dirt and leaves a bucket"
ctl command "clear @s" >/dev/null
ctl command "item replace entity @s hotbar.0 with $DIRT_BUCKET 1" >/dev/null || fail "cannot give the dirt bucket again"
X31=$((PX - 8)); Z31=$((PZ - 8))
ctl command "setblock $X31 101 $Z31 minecraft:grass_block" >/dev/null
ctl command "setblock $X31 102 $Z31 minecraft:air" >/dev/null
ctl command "tp @s $X31.5 102 $((Z31 + 2)).5" >/dev/null
ctl wait 4 >/dev/null
ctl select 1 >/dev/null || fail "cannot select the dirt bucket's slot"
ctl wait 2 >/dev/null
[ "$(held_item)" = "$DIRT_BUCKET" ] || fail "the held item is '$(held_item)', not the dirt bucket"
ctl look-at-block "$X31" 101 "$Z31" up >/dev/null || true
ctl interact "$X31" 101 "$Z31" up >/dev/null || fail "the dirt bucket click failed"
ctl wait 3 >/dev/null
EMPTIED=$(block_at "$X31" 102 "$Z31")
echo "the dirt bucket placed: $EMPTIED above the grass"
[ "$EMPTIED" = "minecraft:dirt" ] || fail "the dirt bucket placed '$EMPTIED', not dirt"
BUCKET_IN_HAND=$(held_item)
echo "after emptying: held=$BUCKET_IN_HAND"
[ "$BUCKET_IN_HAND" = "minecraft:bucket" ] || fail "the emptied bucket left '$BUCKET_IN_HAND' in the hand, not a bucket"
# Leave the player where the next phases expect them: their tp is client-style, and the
# server refuses a long jump (the documented "moved too quickly" rule).
ctl command "tp @s $PX.5 102 $((PZ + 3)).5" >/dev/null
ctl wait 4 >/dev/null

# ---------------------------------------------------------------------------
# 3e. the Woodland Staff: a fresh staff pastes its sapling code and survival
#     spends it; a copied oak pastes back the same species and the same plan;
#     a copied birch pastes a birch; /dynamictrees createstaff makes a staff of
#     a named species and refuses an unknown one.
# ---------------------------------------------------------------------------
X32=$((PX - 8)); Z32=$((PZ + 8))   # the oak source
X33=$((PX - 4))                   # the birch source
X34=$((PX))                       # the oak paste
X35=$((PX + 4))                   # the birch paste (and the survival paste)
X36=$((PX + 6))                   # the command paste
ctl command "fill $((X32 - 1)) 101 $((Z32 - 1)) $((X36 + 1)) 101 $((Z32 + 1)) minecraft:grass_block" >/dev/null
ctl command "fill $((X32 - 1)) 102 $((Z32 - 1)) $((X36 + 1)) 114 $((Z32 + 1)) minecraft:air" >/dev/null
# No random ticks through this phase: a sapling pasted in one sub-check must not sprout
# into a record under the next one (the growth pulse is the server tick, not this rule).
ctl command "gamerule random_tick_speed 0" >/dev/null
ctl wait 4 >/dev/null

say "a fresh staff pastes its sapling code, and survival spends it"
ctl command "clear @s" >/dev/null
ctl command "item replace entity @s hotbar.0 with $STAFF 1" >/dev/null || fail "cannot give the staff"
ctl wait 2 >/dev/null
ctl select 1 >/dev/null || fail "cannot select the staff"
[ "$(held_item)" = "$STAFF" ] || fail "the held item is '$(held_item)', not the staff"
stand "$X35" "$Z32"
ctl look-at-block "$X35" 101 "$Z32" up >/dev/null || true
ctl interact "$X35" 101 "$Z32" up >/dev/null || fail "the staff click failed"
ctl wait 3 >/dev/null
FRESH_PASTE=$(block_at "$X35" 102 "$Z32")
echo "a fresh staff pasted: $FRESH_PASTE"
[ "$FRESH_PASTE" = "$SAPLING" ] || fail "a fresh staff pasted '$FRESH_PASTE', not $SAPLING"
HAND_AFTER=$(held_item)
echo "the hand after the survival paste: '${HAND_AFTER}'"
[ "$HAND_AFTER" != "$STAFF" ] || fail "the survival paste left the staff in the hand"

say "/dynamictrees createstaff makes a staff of a named species, and refuses an unknown one"
REPLY=$(chat "/dynamictrees createstaff spruce")
echo "createstaff spruce: $REPLY"
case "$REPLY" in
    *"gave a Woodland Staff of spruce"*) ;;
    *) fail "createstaff spruce answered: $REPLY" ;;
esac
[ "$(count_item "$STAFF")" -ge 1 ] || fail "createstaff gave no staff"
ctl select "$STAFF" >/dev/null || fail "cannot select the created staff"
stand "$X36" "$Z32"
ctl look-at-block "$X36" 101 "$Z32" up >/dev/null || true
ctl interact "$X36" 101 "$Z32" up >/dev/null || fail "the spruce paste click failed"
ctl wait 2 >/dev/null
SPRUCE_PASTE=$(block_at "$X36" 102 "$Z32")
echo "the created staff pasted: $SPRUCE_PASTE"
[ "$SPRUCE_PASTE" = "$SPRUCE_SAPLING" ] || fail "the created spruce staff pasted '$SPRUCE_PASTE', not $SPRUCE_SAPLING"
REPLY=$(chat "/dynamictrees createstaff nope")
echo "createstaff nope: $REPLY"
case "$REPLY" in
    *"unknown species 'nope'"*) ;;
    *) fail "createstaff nope answered: $REPLY" ;;
esac
ctl command "gamemode creative @s" >/dev/null
ctl wait 2 >/dev/null

say "grow two source trees: an oak and a birch"
ctl command "clear @s" >/dev/null
ctl command "item replace entity @s hotbar.0 with $STAFF 1" >/dev/null || fail "cannot give the staff"
ctl command "item replace entity @s hotbar.1 with $SEED 4" >/dev/null || fail "cannot give the acorn"
ctl command "item replace entity @s hotbar.2 with $BIRCH_SEED 4" >/dev/null || fail "cannot give the birch seed"
ctl command "item replace entity @s hotbar.3 with minecraft:bone_meal 16" >/dev/null || fail "cannot give bone meal"
ctl wait 2 >/dev/null
stand "$X32" "$Z32"
ctl select 2 >/dev/null || fail "cannot select the acorn"
ctl interact "$X32" 101 "$Z32" up >/dev/null || fail "the acorn click failed"
ctl wait 2 >/dev/null
stand "$X33" "$Z32"
ctl select 3 >/dev/null || fail "cannot select the birch seed"
ctl interact "$X33" 101 "$Z32" up >/dev/null || fail "the birch seed click failed"
ctl wait 2 >/dev/null
stand "$X32" "$Z32"
ctl select 4 >/dev/null || fail "cannot select the bone meal"
ctl interact "$X32" 102 "$Z32" >/dev/null || fail "the oak bone-meal click failed"
ctl wait 2 >/dev/null
stand "$X33" "$Z32"
ctl interact "$X33" 102 "$Z32" >/dev/null || fail "the birch bone-meal click failed"
ctl wait 2 >/dev/null
for _ in $(seq 1 15); do
    [ "$(steps_of "$X32" 102 "$Z32")" -ge 3 ] && [ "$(steps_of "$X33" 102 "$Z32")" -ge 2 ] && break
    ctl wait 20 >/dev/null
done
SRC_STEPS=$(steps_of "$X32" 102 "$Z32")
SRC_LEN=$(plan_len_of "$X32" 102 "$Z32")
SRC_TRUNK=$(trunk_of "$X32" 102 "$Z32")
SRC_BRANCHES=$(branches_of "$X32" 102 "$Z32")
echo "the oak source: $(info "$X32" 102 "$Z32")"
[ "$SRC_STEPS" -ge 3 ] || fail "the oak source stopped at step $SRC_STEPS"
echo "the birch source: $(info "$X33" 102 "$Z32")"
[ "$(steps_of "$X33" 102 "$Z32")" -ge 2 ] || fail "the birch source stopped at step $(steps_of "$X33" 102 "$Z32")"

say "a copied oak pastes the same species and the same plan"
stand "$X32" "$Z32"
ctl select 1 >/dev/null || fail "cannot select the staff"
ctl interact "$X32" 102 "$Z32" >/dev/null || fail "the staff copy click failed"
ctl wait 2 >/dev/null
stand "$X34" "$Z32"
ctl look-at-block "$X34" 101 "$Z32" up >/dev/null || true
ctl interact "$X34" 101 "$Z32" up >/dev/null || fail "the staff paste click failed"
ctl wait 2 >/dev/null
PST_SPECIES=$(species_of "$X34" 102 "$Z32")
PST_LEN=$(plan_len_of "$X34" 102 "$Z32")
PST_TRUNK=$(trunk_of "$X34" 102 "$Z32")
PST_BRANCHES=$(branches_of "$X34" 102 "$Z32")
PST_STEPS=$(steps_of "$X34" 102 "$Z32")
echo "the pasted oak: $(info "$X34" 102 "$Z32")"
[ "$PST_SPECIES" = oak ] || fail "the copied oak pasted species '$PST_SPECIES'"
[ "$PST_LEN" = "$SRC_LEN" ] || fail "the pasted plan has $PST_LEN steps, the source $SRC_LEN: the seed was not copied"
[ "$PST_TRUNK" = "$SRC_TRUNK" ] || fail "the pasted trunk is $PST_TRUNK, the source $SRC_TRUNK"
[ "$PST_BRANCHES" = "$SRC_BRANCHES" ] || fail "the pasted branches are $PST_BRANCHES, the source $SRC_BRANCHES"
[ "$PST_STEPS" -ge "$SRC_STEPS" ] || fail "the pasted tree is at step $PST_STEPS, behind the copied $SRC_STEPS"
[ "$(block_at "$X34" 102 "$Z32")" = "$BRANCH" ] || fail "the paste placed no trunk at its base: $(block_at "$X34" 102 "$Z32")"
[ "$(block_at "$X34" 103 "$Z32")" = "$BRANCH" ] || fail "the paste placed no second trunk block: $(block_at "$X34" 103 "$Z32")"

say "a copied birch pastes a birch, not the oak"
stand "$X33" "$Z32"
ctl interact "$X33" 102 "$Z32" >/dev/null || fail "the birch copy click failed"
ctl wait 2 >/dev/null
stand "$X35" "$Z32"
ctl look-at-block "$X35" 101 "$Z32" up >/dev/null || true
ctl interact "$X35" 101 "$Z32" up >/dev/null || fail "the birch paste click failed"
ctl wait 2 >/dev/null
PST_BIRCH=$(species_of "$X35" 102 "$Z32")
echo "the pasted birch: $(info "$X35" 102 "$Z32")"
[ "$PST_BIRCH" = birch ] || fail "the copied birch pasted species '$PST_BIRCH', not birch"

# Clean up this phase's strip: later phases walk this row, and a leftover tree in
# their path would stand in for their click. The cleared trees prune on the next pulse.
ctl command "fill $((X32 - 1)) 102 $((Z32 - 1)) $((X36 + 1)) 114 $((Z32 + 1)) minecraft:air" >/dev/null
ctl command "fill $((X32 - 1)) 101 $((Z32 - 1)) $((X36 + 1)) 101 $((Z32 + 1)) minecraft:grass_block" >/dev/null
ctl wait 25 >/dev/null
ctl command "gamemode survival @s" >/dev/null
ctl command "gamerule random_tick_speed 3" >/dev/null
ctl command "tp @s $PX.5 102 $((PZ + 3)).5" >/dev/null
ctl wait 4 >/dev/null

# ---------------------------------------------------------------------------
# 3f. the dendro potions and the rooty soil's fertility: the brewing stand
#     brews the biochar base from thick potions and charcoal and the agents
#     from the base (the jar's recipes, carried as data); the soil starts full
#     and a pulse draws from it; a depletion agent empties it and freezes the
#     tree while a control tree grows; a growth agent refills it and forces
#     pulses; a mega agent re-species a spruce and is refused on the oak; a
#     non-biochar base is refused and the harvest agent has no recipe at all.
# ---------------------------------------------------------------------------
XA=$((PX - 8)); XB=$((PX - 4)); XC=$((PX)); XS=$((PX + 8))
Z37=$((PZ + 12))
POTION=dynamictrees:dendro_potion
THICK='minecraft:potion[minecraft:potion_contents={potion:"minecraft:thick"}]'
ctl command "fill $((XA - 1)) 100 $((Z37 - 1)) $((XS + 1)) 100 $((Z37 + 1)) minecraft:stone" >/dev/null
ctl command "fill $((XA - 1)) 101 $((Z37 - 1)) $((XS + 1)) 101 $((Z37 + 1)) minecraft:grass_block" >/dev/null
ctl command "fill $((XA - 1)) 102 $((Z37 - 1)) $((XS + 1)) 114 $((Z37 + 1)) minecraft:air" >/dev/null
ctl command "setblock $XS 101 $Z37 minecraft:brewing_stand" >/dev/null
ctl command "tp @s $PX.5 102 $Z37.5" >/dev/null
ctl command "gamerule random_tick_speed 0" >/dev/null
ctl wait 6 >/dev/null

# The stand's five slots: 0-2 the bottles, 3 the ingredient, 4 the fuel.
brew_slot() { ctl command "item replace block $XS 101 $Z37 container.$1 with $2" >/dev/null || fail "cannot write the stand slot $1"; }
brew_items() { ctl container "$XS" 101 "$Z37" | jq -r '[.slots[] | select(.item != null and .count > 0) | "\(.item)x\(.count)"] | join(",")'; }
take_slot() { ctl command "item replace entity @s hotbar.$2 from block $XS 101 $Z37 container.$1" >/dev/null || fail "cannot copy the stand slot $1"; }
# Wait for the brew of the ingredient to finish: the stand consumes it at the end.
brew_done() { # ingredient
    for _ in $(seq 1 30); do
        ctl wait 20 >/dev/null
        case "$(brew_items)" in
            *"$1"*) ;;
            *) return 0 ;;
        esac
    done
    fail "the brew of $1 never finished"
}
# One brewing cycle of the three bottles + charcoal into the base.
brew_base() {
    brew_slot 0 "$THICK"
    brew_slot 1 "$THICK"
    brew_slot 2 "$THICK"
    brew_slot 3 "minecraft:charcoal 1"
    brew_slot 4 "minecraft:blaze_powder 1"
    brew_done "minecraft:charcoal"
}
# The steps and one counter of a tree, out of ONE readout so they cannot race.
steps_field() { sed -n 's/.*steps=\([0-9][0-9]*\)\/.*/\1/p' <<< "$1"; }
counter_field() { sed -n "s/.*$2=\([0-9][0-9]*\).*/\1/p" <<< "$1"; }
flag_field() { sed -n "s/.*$2=\([a-z]*\).*/\1/p" <<< "$1"; }
plant() { # x seed
    stand "$1" "$Z37"
    ctl command "item replace entity @s hotbar.0 with $2 4" >/dev/null || fail "cannot give $2"
    ctl wait 2 >/dev/null
    ctl select 1 >/dev/null || fail "cannot select $2"
    ctl interact "$1" 101 "$Z37" up >/dev/null || fail "the $2 click failed"
    ctl wait 2 >/dev/null
}
sprout() { # x
    stand "$1" "$Z37"
    ctl command "item replace entity @s hotbar.1 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
    ctl wait 2 >/dev/null
    ctl select 2 >/dev/null || fail "cannot select the bone meal"
    ctl interact "$1" 102 "$Z37" >/dev/null || fail "the bone-meal click failed"
    ctl wait 2 >/dev/null
}
grow_to() { # x steps
    for _ in $(seq 1 15); do
        [ "$(steps_of "$1" 102 "$Z37")" -ge "$2" ] && return 0
        ctl wait 20 >/dev/null
    done
    fail "the tree at $1 stopped at step $(steps_of "$1" 102 "$Z37")"
}

say "the brewing stand brews the four agents into the hotbar"
brew_base
take_slot 0 2
echo "after the biochar copy: stand=$(brew_items) inventory=$(ctl inventory | jq -c '.counts')"
brew_slot 3 "minecraft:slime_ball 1"
brew_done "minecraft:slime_ball"
take_slot 0 3
echo "after the depletion copy: stand=$(brew_items) inventory=$(ctl inventory | jq -c '.counts')"
brew_base
brew_slot 3 "minecraft:brown_mushroom 1"
brew_done "minecraft:brown_mushroom"
take_slot 0 4
echo "after the mega copy: stand=$(brew_items) inventory=$(ctl inventory | jq -c '.counts')"
brew_base
brew_slot 3 "minecraft:bone_block 1"
brew_done "minecraft:bone_block"
take_slot 0 5
echo "after the burgeoning copy: stand=$(brew_items) inventory=$(ctl inventory | jq -c '.counts')"
AGENTS_HELD=$(count_item "$POTION")
echo "the four agents in the hotbar: $AGENTS_HELD"
[ "$AGENTS_HELD" = 4 ] || fail "the four brews gave $AGENTS_HELD potions, not four"

say "a biochar agent does nothing to a tree and is not spent"
plant "$XA" "$SEED"
sprout "$XA"
grow_to "$XA" 2
A_LINE=$(info "$XA" 102 "$Z37")
A_FERT=$(counter_field "$A_LINE" fertility)
echo "the fresh oak's soil: $A_LINE"
[ "$A_FERT" = 15 ] || fail "a freshly grown oak has fertility '$A_FERT', not the full 15"
ctl select 3 >/dev/null || fail "cannot select the biochar agent"
stand "$XA" "$Z37"
ctl interact "$XA" 102 "$Z37" >/dev/null || fail "the biochar click failed"
ctl wait 3 >/dev/null
BIOCHAR_INFO=$(info "$XA" 102 "$Z37")
BIOCHAR_COUNT=$(count_item "$POTION")
echo "the biochar click: count=$BIOCHAR_COUNT $BIOCHAR_INFO"
[ "$BIOCHAR_COUNT" = 4 ] || fail "the biochar agent was spent ($BIOCHAR_COUNT left, not 4)"
[ "$(counter_field "$BIOCHAR_INFO" fertility)" = 15 ] && [ "$(flag_field "$BIOCHAR_INFO" burgeoning)" = false ] \
    || fail "the biochar agent changed the tree: $BIOCHAR_INFO"

say "the depletion agent empties the soil and freezes the oak"
ctl select 4 >/dev/null || fail "cannot select the depletion agent"
stand "$XA" "$Z37"
ctl interact "$XA" 102 "$Z37" >/dev/null || fail "the depletion click failed"
ctl wait 3 >/dev/null
A_LINE=$(info "$XA" 102 "$Z37")
echo "the depletion click: $A_LINE"
A_BEFORE=$(steps_field "$A_LINE")
A_FERT=$(counter_field "$A_LINE" fertility)
[ "$A_FERT" = 0 ] || fail "the depletion agent left fertility '$A_FERT', not 0"
[ "$(held_item)" = "minecraft:glass_bottle" ] || fail "the spent agent left '$(held_item)', not a glass bottle"
[ "$(count_item "$POTION")" = 3 ] || fail "the depletion agent was not consumed"
# Exactly two pulses pass in 40 ticks, and the dry tree must place none.
ctl wait 40 >/dev/null
A_40=$(steps_of "$XA" 102 "$Z37")
[ "$A_40" = "$A_BEFORE" ] || fail "the depleted oak grew within 40 ticks ($A_BEFORE -> $A_40)"
plant "$XB" "$SEED"
sprout "$XB"
grow_to "$XB" 2
B_BEFORE=$(steps_of "$XB" 102 "$Z37")
B_AFTER=$B_BEFORE
for _ in $(seq 1 6); do
    ctl wait 20 >/dev/null
    B_AFTER=$(steps_of "$XB" 102 "$Z37")
    [ "$B_AFTER" -gt "$B_BEFORE" ] && break
done
A_AFTER=$(steps_of "$XA" 102 "$Z37")
echo "after the wait: the depleted oak $A_BEFORE -> $A_AFTER, the control oak $B_BEFORE -> $B_AFTER"
[ "$B_AFTER" -gt "$B_BEFORE" ] || fail "the control oak did not grow ($B_BEFORE -> $B_AFTER)"
[ "$A_AFTER" = "$A_BEFORE" ] || fail "the depleted oak grew from $A_BEFORE to $A_AFTER"

say "the mega agent makes a spruce its mega species and is refused on the oak"
plant "$XC" "$SPRUCE_SEED"
sprout "$XC"
grow_to "$XC" 2
ctl select 5 >/dev/null || fail "cannot select the mega agent"
stand "$XB" "$Z37"
ctl interact "$XB" 102 "$Z37" >/dev/null || fail "the mega-on-oak click failed"
ctl wait 3 >/dev/null
[ "$(species_of "$XB" 102 "$Z37")" = oak ] || fail "the mega agent changed the oak's species"
[ "$(count_item "$POTION")" = 3 ] || fail "the refused mega agent was consumed"
stand "$XC" "$Z37"
ctl interact "$XC" 102 "$Z37" >/dev/null || fail "the mega click failed"
ctl wait 3 >/dev/null
C_INFO=$(info "$XC" 102 "$Z37")
echo "the mega agent on the spruce: $C_INFO"
[ "$(species_of "$XC" 102 "$Z37")" = mega_spruce ] || fail "the mega agent made '$(species_of "$XC" 102 "$Z37")', not mega_spruce"
[ "$(block_at "$XC" 102 "$Z37")" = "dynamictrees:mega_spruce_branch" ] || fail "the mega tree's base is $(block_at "$XC" 102 "$Z37"), not its own branch"
[ "$(count_item "$POTION")" = 2 ] || fail "the applied mega agent was not consumed"

say "the growth agent refills the soil and forces pulses until it is dry"
ctl select 6 >/dev/null || fail "cannot select the growth agent"
stand "$XA" "$Z37"
ctl interact "$XA" 102 "$Z37" >/dev/null || fail "the growth agent click failed"
ctl wait 3 >/dev/null
D_LINE=$(info "$XA" 102 "$Z37")
echo "the growth agent click: $D_LINE"
D_STEPS0=$(steps_field "$D_LINE")
D_FERT0=$(counter_field "$D_LINE" fertility)
[ "$D_FERT0" = 15 ] || fail "the growth agent left fertility '$D_FERT0', not the refilled 15"
[ "$(flag_field "$D_LINE" burgeoning)" = true ] || fail "the growth agent did not activate: $D_LINE"
[ "$(count_item "$POTION")" = 1 ] || fail "the applied growth agent was not consumed"
# Eight pulses pass in 160 ticks; each forced pulse grows, and the soil is drawn
# once per eight growths (the jar's 1-in-8), so the exact draw count is computable.
ctl wait 160 >/dev/null
D_LINE2=$(info "$XA" 102 "$Z37")
D_STEPS1=$(steps_field "$D_LINE2")
D_FERT1=$(counter_field "$D_LINE2" fertility)
D_GAINED=$((D_STEPS1 - D_STEPS0))
D_DRAWS=$(( (D_STEPS1 - 1) / 8 - (D_STEPS0 - 1) / 8 ))
echo "growth agent: gained $D_GAINED steps, fertility $D_FERT0 -> $D_FERT1 ($D_DRAWS draw(s))"
[ "$D_GAINED" -ge 8 ] || fail "the growth agent forced $D_GAINED pulses, not eight"
[ "$D_DRAWS" -ge 1 ] || fail "eight growths crossed no fertility draw"
[ "$D_FERT1" = "$((15 - D_DRAWS))" ] || fail "after $D_DRAWS draw(s) the soil is '$D_FERT1', not $((15 - D_DRAWS))"

say "the agent recipes refuse a non-biochar base, and the harvest agent has no recipe"
brew_slot 3 "minecraft:brown_mushroom 1"
ctl wait 420 >/dev/null
NEG=$(brew_items)
echo "the stand after the mushroom on a non-biochar base: $NEG"
case "$NEG" in
    *"minecraft:brown_mushroom"*) ;;
    *) fail "the wrong-base mushroom was consumed: $NEG" ;;
esac
brew_slot 3 "minecraft:glistering_melon_slice 1"
ctl wait 420 >/dev/null
NEG=$(brew_items)
echo "the stand after the melon slice: $NEG"
case "$NEG" in
    *"minecraft:glistering_melon_slice"*) ;;
    *) fail "the harvest ingredient brewed (it is inactive): $NEG" ;;
esac

if [ -n "${SHOT_DIR:-}" ]; then
    stand "$XA" "$Z37"
    ctl look-at-block "$XA" 102 "$Z37" >/dev/null || true
    mkdir -p "$SHOT_DIR"
    ctl screenshot "$SHOT_DIR/dendro_potions.png" >/dev/null || echo "  screenshot failed" >&2
fi

# Clear the potion row: the leftover trees prune on the next pulse.
ctl command "fill $((XA - 1)) 102 $((Z37 - 1)) $((XS + 1)) 114 $((Z37 + 1)) minecraft:air" >/dev/null
ctl command "setblock $XS 101 $Z37 minecraft:air" >/dev/null
ctl wait 25 >/dev/null
ctl command "gamerule random_tick_speed 3" >/dev/null
ctl command "tp @s $PX.5 102 $((PZ + 3)).5" >/dev/null
ctl wait 4 >/dev/null

# ---------------------------------------------------------------------------
# 3g. the soil decayer: when a tree's base cell is gone the next pulse prunes
#     its record and its rooty soil returns to the primitive block, while an
#     untouched tree beside it keeps its rooty soil.
# ---------------------------------------------------------------------------
say "a chopped oak's rooty soil decays to grass, an untouched oak keeps its rooty soil"
Z38=$((PZ + 20))
XD=$((PX - 4)); XK=$((PX))
ctl command "fill $((XD - 1)) 100 $((Z38 - 1)) $((XK + 1)) 100 $((Z38 + 1)) minecraft:stone" >/dev/null
ctl command "fill $((XD - 1)) 101 $((Z38 - 1)) $((XK + 1)) 101 $((Z38 + 1)) minecraft:grass_block" >/dev/null
ctl command "fill $((XD - 1)) 102 $((Z38 - 1)) $((XK + 1)) 114 $((Z38 + 1)) minecraft:air" >/dev/null
ctl wait 4
# The soil below a fresh sapling is vanilla grass, which can turn to dirt under it
# on a random tick before the sprout roots it: freeze random ticks for the reads.
ctl command "gamerule random_tick_speed 0" >/dev/null
ctl wait 1
decay_plant() { # x - plant an acorn on grass and bone meal it
    stand "$1" "$Z38"
    ctl command "item replace entity @s hotbar.0 with $SEED 4" >/dev/null || fail "cannot give the acorn"
    ctl wait 2 >/dev/null
    ctl select 1 >/dev/null || fail "cannot select the acorn"
    ctl look-at-block "$1" 101 "$Z38" up >/dev/null || true
    ctl interact "$1" 101 "$Z38" up >/dev/null || fail "the acorn click failed at $1"
    ctl wait 2 >/dev/null
    ctl command "item replace entity @s hotbar.1 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
    ctl wait 2 >/dev/null
    ctl select 2 >/dev/null || fail "cannot select the bone meal"
    ctl interact "$1" 102 "$Z38" >/dev/null || fail "the bone-meal click failed at $1"
    ctl wait 2 >/dev/null
}
decay_plant "$XD"
decay_plant "$XK"
D_SOIL_BEFORE=$(block_at "$XD" 101 "$Z38")
K_SOIL_BEFORE=$(block_at "$XK" 101 "$Z38")
echo "soil under the two sprouted oaks: to chop=$D_SOIL_BEFORE kept=$K_SOIL_BEFORE"
[ "$D_SOIL_BEFORE" = "dynamictrees:rooty_grass_block" ] || fail "the oak's soil is '$D_SOIL_BEFORE', not rooty"
[ "$K_SOIL_BEFORE" = "dynamictrees:rooty_grass_block" ] || fail "the neighbour oak's soil is '$K_SOIL_BEFORE', not rooty"
ctl command "gamerule random_tick_speed 3" >/dev/null
# Chop the trunk base: the next pulse finds no tree and prunes the record.
ctl command "setblock $XD 102 $Z38 minecraft:air" >/dev/null
ctl wait 25
DECAY_SOIL=$(block_at "$XD" 101 "$Z38")
KEEP_SOIL=$(block_at "$XK" 101 "$Z38")
echo "soil after the chop: chopped=$DECAY_SOIL kept=$KEEP_SOIL"
[ "$DECAY_SOIL" = "minecraft:grass_block" ] || fail "the chopped oak's soil is '$DECAY_SOIL', not minecraft:grass_block"
[ "$KEEP_SOIL" = "dynamictrees:rooty_grass_block" ] || fail "the untouched neighbour's soil became '$KEEP_SOIL'"
KEEP_BASE=$(block_at "$XK" 102 "$Z38")
echo "the untouched neighbour's base: $KEEP_BASE"
[ "$KEEP_BASE" = "$BRANCH" ] || fail "the untouched neighbour's base is '$KEEP_BASE', not $BRANCH"
ctl command "tp @s $PX.5 102 $((PZ + 3)).5" >/dev/null
ctl wait 4 >/dev/null
if [ "$SELFTEST" = 1 ]; then
    say "selftest: expect the chopped oak's soil to have stayed rooty (must fail)"
    [ "$DECAY_SOIL" = "dynamictrees:rooty_grass_block" ] || fail "SELFTEST: the chopped oak's soil is '$DECAY_SOIL', not rooty (selftest, must fail)"
    echo "SELFTEST unexpectedly saw the chopped oak stay rooty"
fi

if [ "$SELFTEST" = 1 ]; then
    say "selftest: expect the depleted oak to have grown (must fail)"
    [ "$A_AFTER" -gt "$A_BEFORE" ] || fail "SELFTEST: the depleted oak stayed at step $A_AFTER (selftest, must fail)"
    echo "SELFTEST unexpectedly saw the depleted oak grow"
    say "selftest: expect a dirt bucket and a stick to have crafted a seed (must fail)"
    [ "$STICK_RESULT" = "$SEED" ] || fail "SELFTEST: a dirt bucket with a stick crafted '${STICK_RESULT:-nothing}', not $SEED (selftest, must fail)"
    echo "SELFTEST unexpectedly saw a seed from a stick"
    say "selftest: expect the emptied dirt bucket to still be in hand (must fail)"
    [ "$BUCKET_IN_HAND" = "$DIRT_BUCKET" ] || fail "SELFTEST: the emptied dirt bucket left '$BUCKET_IN_HAND', not itself (selftest, must fail)"
    echo "SELFTEST unexpectedly saw the dirt bucket still in hand"
    say "selftest: expect the undergrowth feature to have placed a tree on stone (must fail)"
    [ "$UG_STONE" != "minecraft:air" ] || fail "SELFTEST: the undergrowth feature placed '$UG_STONE' on stone, not a tree (selftest, must fail)"
    echo "SELFTEST unexpectedly saw an undergrowth tree on stone"
    say "selftest: expect the huge mushroom feature to have placed a mushroom on stone (must fail)"
    [ "$MUSH_STONE" != "minecraft:air" ] || fail "SELFTEST: the huge mushroom feature placed '$MUSH_STONE' on stone, not a mushroom (selftest, must fail)"
    echo "SELFTEST unexpectedly saw a huge mushroom on stone"
    say "selftest: expect four oak seeds to have crafted a mega seed (must fail)"
    [ "$OAK_RESULT" = "$MEGA_SPRUCE_SEED" ] || fail "SELFTEST: four oak seeds crafted '${OAK_RESULT:-nothing}', not $MEGA_SPRUCE_SEED (selftest, must fail)"
    echo "SELFTEST unexpectedly saw a mega seed from oak seeds"
    say "selftest: expect the first sample to be a finished tree (must fail)"
    [ "$FIRST_BLOCKS" -ge 40 ] || fail "SELFTEST: the first sample has $FIRST_BLOCKS blocks, not a whole tree (selftest, must fail)"
    echo "SELFTEST unexpectedly saw a finished tree at the first sample"
    say "selftest: expect the copied birch to have pasted the oak (must fail)"
    [ "$PST_BIRCH" = oak ] || fail "SELFTEST: the copied birch pasted '$PST_BIRCH', not oak (selftest, must fail)"
    echo "SELFTEST unexpectedly saw an oak from a birch copy"
    exit 0
fi

# ---------------------------------------------------------------------------
# 4. grow the oak to maturity and read the finished tree
# ---------------------------------------------------------------------------
say "the oak finishes"
for _ in $(seq 1 24); do
    [ "$(stage_of "$X1" "$Y" "$Z1")" = mature ] && break
    ctl wait 20 >/dev/null
done
STAGE=$(stage_of "$X1" "$Y" "$Z1")
echo "final readout: $(info "$X1" "$Y" "$Z1")"
[ "$STAGE" = mature ] || fail "the tree stopped at stage '$STAGE', not mature"
TREE_BRANCH=$(count_blocks "$((X1-2))" "$Y" "$((Z1-2))" "$((X1+2))" "$((Y+8))" "$((Z1+2))" "$BRANCH")
TREE_LEAVES=$(count_blocks "$((X1-2))" "$Y" "$((Z1-2))" "$((X1+2))" "$((Y+8))" "$((Z1+2))" "$LEAVES")
TREE_SAPLINGS=$(count_blocks "$((X1-2))" "$Y" "$((Z1-2))" "$((X1+2))" "$((Y+8))" "$((Z1+2))" "$SAPLING")
echo "oak_branch=$TREE_BRANCH oak_leaves=$TREE_LEAVES oak_sapling=$TREE_SAPLINGS"
[ "$TREE_BRANCH" -ge 5 ] || fail "the tree has $TREE_BRANCH branch blocks, expected a trunk of 5 or more"
[ "$TREE_LEAVES" -ge 20 ] || fail "the tree has $TREE_LEAVES leaf blocks, expected a canopy of 20 or more"
[ "$TREE_SAPLINGS" = 0 ] || fail "the sapling is still standing ($TREE_SAPLINGS)"
[ "$(block_at "$X1" "$((Y+1))" "$Z1")" = "$BRANCH" ] || fail "the trunk's second block is not a branch block"
# The rooted soil stays rooted under the finished tree.
[ "$(block_at "$X1" 101 "$Z1")" = "dynamictrees:rooty_grass_block" ] \
    || fail "the finished oak's soil is '$(block_at "$X1" 101 "$Z1")', not rooty"

# ---------------------------------------------------------------------------
# 5. a second species: the birch plants and grows with its own blocks
# ---------------------------------------------------------------------------
say "a second species: the birch plants and grows with its own blocks"
ctl command "item replace entity @s hotbar.0 with $BIRCH_SEED 4" >/dev/null || fail "cannot give the birch seed"
ctl select 1 >/dev/null || fail "cannot select the birch seed's slot"
ctl wait 2
[ "$(held_item)" = "$BIRCH_SEED" ] || fail "the held item is '$(held_item)', not the birch seed"
ctl look-at-block "$X4" 101 "$Z4" up >/dev/null || true
ctl interact "$X4" 101 "$Z4" up >/dev/null || fail "the birch seed click failed"
ctl wait 3
B_PLANTED=$(block_at "$X4" "$Y" "$Z4")
echo "block above the grass: $B_PLANTED"
planted "$B_PLANTED" "$BIRCH_SAPLING" "$BIRCH_BRANCH" || fail "the birch seed planted '$B_PLANTED', not $BIRCH_SAPLING"
[ "$(species_of "$X4" "$Y" "$Z4")" = birch ] || fail "a fresh birch sapling reads species '$(species_of "$X4" "$Y" "$Z4")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
REPLY=$(ctl interact "$X4" "$Y" "$Z4" 2>&1) || { echo "  click reply: $REPLY" >&2; fail "the birch bone-meal click failed"; }
echo "  click reply: $REPLY"
ctl wait 3
B_BASE=$(block_at "$X4" "$Y" "$Z4")
echo "the birch sapling's cell: $B_BASE"
[ "$B_BASE" = "$BIRCH_BRANCH" ] || fail "after the bone meal the birch cell is '$B_BASE', not $BIRCH_BRANCH"
[ "$(species_of "$X4" "$Y" "$Z4")" = birch ] || fail "the growing birch reads species '$(species_of "$X4" "$Y" "$Z4")'"
B_FIRST=$(blocks_of "$X4" "$Y" "$Z4")
ctl wait 20 >/dev/null
B_SECOND=$(blocks_of "$X4" "$Y" "$Z4")
echo "the birch grows: blocks $B_FIRST -> $B_SECOND"
[ "$B_SECOND" -gt "$B_FIRST" ] || fail "the birch did not grow in 20 ticks ($B_FIRST -> $B_SECOND)"
# The oak beside it never received a birch block: the plan writes each species' own ids.
[ "$(count_blocks "$X1" "$Y" "$Z1" "$X1" "$((Y+4))" "$Z1" "$BIRCH_BRANCH")" = 0 ] \
    || fail "a birch block appeared in the oak's trunk"
B_STEPS_BEFORE=$(steps_of "$X4" "$Y" "$Z4")
B_BLOCKS_BEFORE=$(blocks_of "$X4" "$Y" "$Z4")
OAK_STEPS_BEFORE=$(steps_of "$X1" "$Y" "$Z1")

# ---------------------------------------------------------------------------
# 6. the birch survives a relaunch, and resumes
# ---------------------------------------------------------------------------
say "the birch survives a relaunch"
echo "before the quit: birch steps=$B_STEPS_BEFORE blocks=$B_BLOCKS_BEFORE, oak steps=$OAK_STEPS_BEFORE"
[ "$B_STEPS_BEFORE" -ge 2 ] || fail "the birch is at step $B_STEPS_BEFORE; nothing to persist"
ctl quit >/dev/null 2>&1 || true
sleep 3

launch "$WORLD"
ctl command "gamerule random_tick_speed 3" >/dev/null
ctl tp "$PX.5" 102 "$((PZ+3)).5" >/dev/null
ctl wait 20
OAK_LINE=$(info "$X1" "$Y" "$Z1")
echo "the oak after the relaunch: $OAK_LINE"
[ -n "$OAK_LINE" ] || fail "the oak record is gone: no tree at $X1 $Y $Z1 after the relaunch"
[ "$(steps_of "$X1" "$Y" "$Z1")" -ge "$OAK_STEPS_BEFORE" ] \
    || fail "the relaunch lost oak progress: step $OAK_STEPS_BEFORE -> $(steps_of "$X1" "$Y" "$Z1")"
BIRCH_LINE=$(info "$X4" "$Y" "$Z4")
echo "the birch after the relaunch: $BIRCH_LINE"
[ -n "$BIRCH_LINE" ] || fail "the birch record is gone: no tree at $X4 $Y $Z4 after the relaunch"
B_STEPS_AFTER=$(steps_of "$X4" "$Y" "$Z4")
B_BLOCKS_AFTER=$(blocks_of "$X4" "$Y" "$Z4")
echo "birch steps $B_STEPS_BEFORE -> $B_STEPS_AFTER, blocks $B_BLOCKS_BEFORE -> $B_BLOCKS_AFTER"
[ "$B_STEPS_AFTER" -ge "$B_STEPS_BEFORE" ] \
    || fail "the relaunch lost birch progress: step $B_STEPS_BEFORE -> $B_STEPS_AFTER"
[ "$(species_of "$X4" "$Y" "$Z4")" = birch ] \
    || fail "the relaunched birch reads species '$(species_of "$X4" "$Y" "$Z4")'"

say "growth resumes after the relaunch"
RESUMED=0
LAST=$B_BLOCKS_AFTER
for _ in $(seq 1 12); do
    ctl wait 20 >/dev/null
    BLOCKS=$(blocks_of "$X4" "$Y" "$Z4")
    [ -n "$BLOCKS" ] || fail "the birch readout vanished after the relaunch"
    [ "$BLOCKS" -gt "$LAST" ] && RESUMED=1
    LAST=$BLOCKS
done
echo "birch blocks after the relaunch: $LAST"
[ "$RESUMED" = 1 ] || fail "the birch did not grow after the relaunch (blocks stayed $LAST)"

# ---------------------------------------------------------------------------
# 6b. a third species: acacia, and the cross-species differential
# ---------------------------------------------------------------------------
say "a third species: the acacia, beside the oak and the birch"
X5=$((PX + 6)); Z5=$((PZ + 1))
# Stand by the acacia: the birch's cell is 6 blocks away, past the interaction reach.
ctl tp "$((X5)).5" 102 "$((Z5 + 2)).5" >/dev/null
ctl wait 4
ctl command "item replace entity @s hotbar.0 with $ACACIA_SEED 4" >/dev/null || true
ctl select 1 >/dev/null || fail "cannot select the acacia seed's slot"
ctl wait 2
[ "$(held_item)" = "$ACACIA_SEED" ] || fail "the held item is '$(held_item)', not the acacia seed"
A_SEEDS=$(count_item "$ACACIA_SEED")
echo "acacia seeds in the inventory: $A_SEEDS"
[ "$A_SEEDS" -ge 1 ] || fail "the acacia seed ($ACACIA_SEED) is not in this game"
ctl look-at-block "$X5" 101 "$Z5" up >/dev/null || true
ctl interact "$X5" 101 "$Z5" up >/dev/null || fail "the acacia seed click failed"
ctl wait 3
A_PLANTED=$(block_at "$X5" "$Y" "$Z5")
echo "block above the grass: $A_PLANTED"
planted "$A_PLANTED" "$ACACIA_SAPLING" "$ACACIA_BRANCH" || fail "the acacia seed planted '$A_PLANTED', not $ACACIA_SAPLING"
[ "$(species_of "$X5" "$Y" "$Z5")" = acacia ] || fail "a fresh acacia sapling reads species '$(species_of "$X5" "$Y" "$Z5")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
REPLY=$(ctl interact "$X5" "$Y" "$Z5" 2>&1) || { echo "  click reply: $REPLY" >&2; fail "the acacia bone-meal click failed"; }
echo "  click reply: $REPLY"
ctl wait 3
A_BASE=$(block_at "$X5" "$Y" "$Z5")
echo "the acacia sapling's cell: $A_BASE"
[ "$A_BASE" = "$ACACIA_BRANCH" ] || fail "after the bone meal the acacia cell is '$A_BASE', not $ACACIA_BRANCH"
[ "$(species_of "$X5" "$Y" "$Z5")" = acacia ] || fail "the growing acacia reads species '$(species_of "$X5" "$Y" "$Z5")'"
A_FIRST=$(blocks_of "$X5" "$Y" "$Z5")
A_RISING=0
for _ in 1 2 3 4 5 6; do
    ctl wait 20 >/dev/null
    A_NOW=$(blocks_of "$X5" "$Y" "$Z5")
    [ -n "$A_NOW" ] || fail "the acacia readout vanished mid-growth"
    [ "$A_NOW" -gt "$A_FIRST" ] && A_RISING=1 && break
done
echo "the acacia grows: blocks $A_FIRST -> $A_NOW"
[ "$A_RISING" = 1 ] || fail "the acacia did not grow in 120 ticks (blocks stayed $A_FIRST)"

# The cross-species differential, in one run: each species reads its own id and no
# species' block appears in another's tree.
echo "the three species read back: oak=$(species_of "$X1" "$Y" "$Z1") birch=$(species_of "$X4" "$Y" "$Z4") acacia=$(species_of "$X5" "$Y" "$Z5")"
[ "$(species_of "$X1" "$Y" "$Z1")" = oak ] || fail "the oak reads species '$(species_of "$X1" "$Y" "$Z1")' after the acacia grew"
[ "$(species_of "$X4" "$Y" "$Z4")" = birch ] || fail "the birch reads species '$(species_of "$X4" "$Y" "$Z4")' after the acacia grew"
[ "$(species_of "$X5" "$Y" "$Z5")" = acacia ] || fail "the acacia reads species '$(species_of "$X5" "$Y" "$Z5")'"
[ "$(count_blocks "$X4" "$Y" "$Z4" "$X4" "$((Y+4))" "$Z4" "$ACACIA_BRANCH")" = 0 ] \
    || fail "an acacia block appeared in the birch's tree"
[ "$(count_blocks "$X5" "$Y" "$Z5" "$X5" "$((Y+4))" "$Z5" "$BIRCH_BRANCH")" = 0 ] \
    || fail "a birch block appeared in the acacia's tree"

# ---------------------------------------------------------------------------
# 6c. a fourth species: cherry, with the acacia and the oak as differentials
# ---------------------------------------------------------------------------
say "a fourth species: the cherry, beside the oak and the acacia"
X6=$((PX - 6)); Z6=$((PZ - 2))
# Stand by the cherry: every other tree is at least 4 blocks away in x or z.
ctl tp "$((X6)).5" 102 "$((Z6 + 2)).5" >/dev/null
ctl wait 4
ctl command "item replace entity @s hotbar.0 with $CHERRY_SEED 4" >/dev/null || true
ctl select 1 >/dev/null || fail "cannot select the cherry seed's slot"
ctl wait 2
[ "$(held_item)" = "$CHERRY_SEED" ] || fail "the held item is '$(held_item)', not the cherry seed"
C_SEEDS=$(count_item "$CHERRY_SEED")
echo "cherry seeds in the inventory: $C_SEEDS"
[ "$C_SEEDS" -ge 1 ] || fail "the cherry seed ($CHERRY_SEED) is not in this game"
ctl look-at-block "$X6" 101 "$Z6" up >/dev/null || true
ctl interact "$X6" 101 "$Z6" up >/dev/null || fail "the cherry seed click failed"
ctl wait 3
C_PLANTED=$(block_at "$X6" "$Y" "$Z6")
echo "block above the grass: $C_PLANTED"
planted "$C_PLANTED" "$CHERRY_SAPLING" "$CHERRY_BRANCH" || fail "the cherry seed planted '$C_PLANTED', not $CHERRY_SAPLING"
[ "$(species_of "$X6" "$Y" "$Z6")" = cherry ] || fail "a fresh cherry sapling reads species '$(species_of "$X6" "$Y" "$Z6")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
REPLY=$(ctl interact "$X6" "$Y" "$Z6" 2>&1) || { echo "  click reply: $REPLY" >&2; fail "the cherry bone-meal click failed"; }
echo "  click reply: $REPLY"
ctl wait 3
C_BASE=$(block_at "$X6" "$Y" "$Z6")
echo "the cherry sapling's cell: $C_BASE"
[ "$C_BASE" = "$CHERRY_BRANCH" ] || fail "after the bone meal the cherry cell is '$C_BASE', not $CHERRY_BRANCH"
[ "$(species_of "$X6" "$Y" "$Z6")" = cherry ] || fail "the growing cherry reads species '$(species_of "$X6" "$Y" "$Z6")'"
C_FIRST=$(blocks_of "$X6" "$Y" "$Z6")
C_RISING=0
for _ in 1 2 3 4 5 6; do
    ctl wait 20 >/dev/null
    C_NOW=$(blocks_of "$X6" "$Y" "$Z6")
    [ -n "$C_NOW" ] || fail "the cherry readout vanished mid-growth"
    [ "$C_NOW" -gt "$C_FIRST" ] && C_RISING=1 && break
done
echo "the cherry grows: blocks $C_FIRST -> $C_NOW"
[ "$C_RISING" = 1 ] || fail "the cherry did not grow in 120 ticks (blocks stayed $C_FIRST)"

# The cross-species differential, in one run: each species reads its own id and no
# species' branch block appears in another's tree.
echo "the three species read back: oak=$(species_of "$X1" "$Y" "$Z1") acacia=$(species_of "$X5" "$Y" "$Z5") cherry=$(species_of "$X6" "$Y" "$Z6")"
[ "$(species_of "$X1" "$Y" "$Z1")" = oak ] || fail "the oak reads species '$(species_of "$X1" "$Y" "$Z1")' after the cherry grew"
[ "$(species_of "$X5" "$Y" "$Z5")" = acacia ] || fail "the acacia reads species '$(species_of "$X5" "$Y" "$Z5")' after the cherry grew"
[ "$(species_of "$X6" "$Y" "$Z6")" = cherry ] || fail "the cherry reads species '$(species_of "$X6" "$Y" "$Z6")'"
[ "$(count_blocks "$X5" "$Y" "$Z5" "$X5" "$((Y+4))" "$Z5" "$CHERRY_BRANCH")" = 0 ] \
    || fail "a cherry block appeared in the acacia's tree"
[ "$(count_blocks "$X6" "$Y" "$Z6" "$X6" "$((Y+4))" "$Z6" "$ACACIA_BRANCH")" = 0 ] \
    || fail "an acacia block appeared in the cherry's tree"

# ---------------------------------------------------------------------------
# 6d. a fifth species: spruce, with the cherry and the acacia as differentials
# ---------------------------------------------------------------------------
say "a fifth species: the spruce, beside the acacia and the cherry"
X7=$((PX)); Z7=$((PZ - 6))
# Stand by the spruce: every other tree is at least 4 blocks away in x or z.
ctl tp "$((X7)).5" 102 "$((Z7 + 2)).5" >/dev/null
ctl wait 4
ctl command "item replace entity @s hotbar.0 with $SPRUCE_SEED 4" >/dev/null || true
ctl select 1 >/dev/null || fail "cannot select the spruce seed's slot"
ctl wait 2
[ "$(held_item)" = "$SPRUCE_SEED" ] || fail "the held item is '$(held_item)', not the spruce seed"
S_SEEDS=$(count_item "$SPRUCE_SEED")
echo "spruce seeds in the inventory: $S_SEEDS"
[ "$S_SEEDS" -ge 1 ] || fail "the spruce seed ($SPRUCE_SEED) is not in this game"
ctl look-at-block "$X7" 101 "$Z7" up >/dev/null || true
ctl interact "$X7" 101 "$Z7" up >/dev/null || fail "the spruce seed click failed"
ctl wait 3
S_PLANTED=$(block_at "$X7" "$Y" "$Z7")
echo "block above the grass: $S_PLANTED"
planted "$S_PLANTED" "$SPRUCE_SAPLING" "$SPRUCE_BRANCH" || fail "the spruce seed planted '$S_PLANTED', not $SPRUCE_SAPLING"
[ "$(species_of "$X7" "$Y" "$Z7")" = spruce ] || fail "a fresh spruce sapling reads species '$(species_of "$X7" "$Y" "$Z7")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
REPLY=$(ctl interact "$X7" "$Y" "$Z7" 2>&1) || { echo "  click reply: $REPLY" >&2; fail "the spruce bone-meal click failed"; }
echo "  click reply: $REPLY"
ctl wait 3
S_BASE=$(block_at "$X7" "$Y" "$Z7")
echo "the spruce sapling's cell: $S_BASE"
[ "$S_BASE" = "$SPRUCE_BRANCH" ] || fail "after the bone meal the spruce cell is '$S_BASE', not $SPRUCE_BRANCH"
[ "$(species_of "$X7" "$Y" "$Z7")" = spruce ] || fail "the growing spruce reads species '$(species_of "$X7" "$Y" "$Z7")'"
S_FIRST=$(blocks_of "$X7" "$Y" "$Z7")
S_RISING=0
for _ in 1 2 3 4 5 6; do
    ctl wait 20 >/dev/null
    S_NOW=$(blocks_of "$X7" "$Y" "$Z7")
    [ -n "$S_NOW" ] || fail "the spruce readout vanished mid-growth"
    [ "$S_NOW" -gt "$S_FIRST" ] && S_RISING=1 && break
done
echo "the spruce grows: blocks $S_FIRST -> $S_NOW"
[ "$S_RISING" = 1 ] || fail "the spruce did not grow in 120 ticks (blocks stayed $S_FIRST)"

# The cross-species differential, in one run: each species reads its own id and no
# species' branch block appears in another's tree.
echo "the three species read back: acacia=$(species_of "$X5" "$Y" "$Z5") cherry=$(species_of "$X6" "$Y" "$Z6") spruce=$(species_of "$X7" "$Y" "$Z7")"
[ "$(species_of "$X5" "$Y" "$Z5")" = acacia ] || fail "the acacia reads species '$(species_of "$X5" "$Y" "$Z5")' after the spruce grew"
[ "$(species_of "$X6" "$Y" "$Z6")" = cherry ] || fail "the cherry reads species '$(species_of "$X6" "$Y" "$Z6")' after the spruce grew"
[ "$(species_of "$X7" "$Y" "$Z7")" = spruce ] || fail "the spruce reads species '$(species_of "$X7" "$Y" "$Z7")'"
[ "$(count_blocks "$X5" "$Y" "$Z5" "$X5" "$((Y+4))" "$Z5" "$SPRUCE_BRANCH")" = 0 ] \
    || fail "a spruce block appeared in the acacia's tree"
[ "$(count_blocks "$X7" "$Y" "$Z7" "$X7" "$((Y+4))" "$Z7" "$CHERRY_BRANCH")" = 0 ] \
    || fail "a cherry block appeared in the spruce's tree"

# ---------------------------------------------------------------------------
# 6e. a sixth species: dark oak, with the spruce and the cherry as differentials
# ---------------------------------------------------------------------------
say "a sixth species: the dark oak, beside the cherry and the spruce"
X8=$((PX + 6)); Z8=$((PZ - 6))
# Stand by the dark oak: every other tree is at least 4 blocks away in x or z.
ctl tp "$((X8)).5" 102 "$((Z8 + 2)).5" >/dev/null
ctl wait 4
ctl command "item replace entity @s hotbar.0 with $DARK_OAK_SEED 4" >/dev/null || true
ctl select 1 >/dev/null || fail "cannot select the dark oak seed's slot"
ctl wait 2
[ "$(held_item)" = "$DARK_OAK_SEED" ] || fail "the held item is '$(held_item)', not the dark oak seed"
D_SEEDS=$(count_item "$DARK_OAK_SEED")
echo "dark oak seeds in the inventory: $D_SEEDS"
[ "$D_SEEDS" -ge 1 ] || fail "the dark oak seed ($DARK_OAK_SEED) is not in this game"
ctl look-at-block "$X8" 101 "$Z8" up >/dev/null || true
ctl interact "$X8" 101 "$Z8" up >/dev/null || fail "the dark oak seed click failed"
ctl wait 3
D_PLANTED=$(block_at "$X8" "$Y" "$Z8")
echo "block above the grass: $D_PLANTED"
planted "$D_PLANTED" "$DARK_OAK_SAPLING" "$DARK_OAK_BRANCH" || fail "the dark oak seed planted '$D_PLANTED', not $DARK_OAK_SAPLING"
[ "$(species_of "$X8" "$Y" "$Z8")" = dark_oak ] || fail "a fresh dark oak sapling reads species '$(species_of "$X8" "$Y" "$Z8")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
REPLY=$(ctl interact "$X8" "$Y" "$Z8" 2>&1) || { echo "  click reply: $REPLY" >&2; fail "the dark oak bone-meal click failed"; }
echo "  click reply: $REPLY"
ctl wait 3
D_BASE=$(block_at "$X8" "$Y" "$Z8")
echo "the dark oak sapling's cell: $D_BASE"
[ "$D_BASE" = "$DARK_OAK_BRANCH" ] || fail "after the bone meal the dark oak cell is '$D_BASE', not $DARK_OAK_BRANCH"
[ "$(species_of "$X8" "$Y" "$Z8")" = dark_oak ] || fail "the growing dark oak reads species '$(species_of "$X8" "$Y" "$Z8")'"
D_FIRST=$(blocks_of "$X8" "$Y" "$Z8")
D_RISING=0
for _ in 1 2 3 4 5 6; do
    ctl wait 20 >/dev/null
    D_NOW=$(blocks_of "$X8" "$Y" "$Z8")
    [ -n "$D_NOW" ] || fail "the dark oak readout vanished mid-growth"
    [ "$D_NOW" -gt "$D_FIRST" ] && D_RISING=1 && break
done
echo "the dark oak grows: blocks $D_FIRST -> $D_NOW"
[ "$D_RISING" = 1 ] || fail "the dark oak did not grow in 120 ticks (blocks stayed $D_FIRST)"

# The cross-species differential, in one run: each species reads its own id and no
# species' branch block appears in another's tree.
echo "the three species read back: spruce=$(species_of "$X7" "$Y" "$Z7") cherry=$(species_of "$X6" "$Y" "$Z6") dark_oak=$(species_of "$X8" "$Y" "$Z8")"
[ "$(species_of "$X7" "$Y" "$Z7")" = spruce ] || fail "the spruce reads species '$(species_of "$X7" "$Y" "$Z7")' after the dark oak grew"
[ "$(species_of "$X6" "$Y" "$Z6")" = cherry ] || fail "the cherry reads species '$(species_of "$X6" "$Y" "$Z6")' after the dark oak grew"
[ "$(species_of "$X8" "$Y" "$Z8")" = dark_oak ] || fail "the dark oak reads species '$(species_of "$X8" "$Y" "$Z8")'"
[ "$(count_blocks "$X7" "$Y" "$Z7" "$X7" "$((Y+4))" "$Z7" "$DARK_OAK_BRANCH")" = 0 ] \
    || fail "a dark oak block appeared in the spruce's tree"
[ "$(count_blocks "$X8" "$Y" "$Z8" "$X8" "$((Y+4))" "$Z8" "$SPRUCE_BRANCH")" = 0 ] \
    || fail "a spruce block appeared in the dark oak's tree"

# ---------------------------------------------------------------------------
# 6f. a seventh species: jungle, with the dark oak and the spruce as differentials
# ---------------------------------------------------------------------------
say "a seventh species: the jungle, beside the dark oak and the spruce"
X9=$((PX - 6)); Z9=$((PZ - 6))
# Stand by the jungle: the cherry is 4 blocks north, the spruce 6 blocks east.
ctl tp "$((X9)).5" 102 "$((Z9 + 2)).5" >/dev/null
ctl wait 4
ctl command "item replace entity @s hotbar.0 with $JUNGLE_SEED 4" >/dev/null || true
ctl select 1 >/dev/null || fail "cannot select the jungle seed's slot"
ctl wait 2
[ "$(held_item)" = "$JUNGLE_SEED" ] || fail "the held item is '$(held_item)', not the jungle seed"
J_SEEDS=$(count_item "$JUNGLE_SEED")
echo "jungle seeds in the inventory: $J_SEEDS"
[ "$J_SEEDS" -ge 1 ] || fail "the jungle seed ($JUNGLE_SEED) is not in this game"
ctl look-at-block "$X9" 101 "$Z9" up >/dev/null || true
ctl interact "$X9" 101 "$Z9" up >/dev/null || fail "the jungle seed click failed"
ctl wait 3
J_PLANTED=$(block_at "$X9" "$Y" "$Z9")
echo "block above the grass: $J_PLANTED"
planted "$J_PLANTED" "$JUNGLE_SAPLING" "$JUNGLE_BRANCH" || fail "the jungle seed planted '$J_PLANTED', not $JUNGLE_SAPLING"
[ "$(species_of "$X9" "$Y" "$Z9")" = jungle ] || fail "a fresh jungle sapling reads species '$(species_of "$X9" "$Y" "$Z9")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
REPLY=$(ctl interact "$X9" "$Y" "$Z9" 2>&1) || { echo "  click reply: $REPLY" >&2; fail "the jungle bone-meal click failed"; }
echo "  click reply: $REPLY"
ctl wait 3
J_BASE=$(block_at "$X9" "$Y" "$Z9")
echo "the jungle sapling's cell: $J_BASE"
[ "$J_BASE" = "$JUNGLE_BRANCH" ] || fail "after the bone meal the jungle cell is '$J_BASE', not $JUNGLE_BRANCH"
[ "$(species_of "$X9" "$Y" "$Z9")" = jungle ] || fail "the growing jungle reads species '$(species_of "$X9" "$Y" "$Z9")'"
J_FIRST=$(blocks_of "$X9" "$Y" "$Z9")
J_RISING=0
for _ in 1 2 3 4 5 6; do
    ctl wait 20 >/dev/null
    J_NOW=$(blocks_of "$X9" "$Y" "$Z9")
    [ -n "$J_NOW" ] || fail "the jungle readout vanished mid-growth"
    [ "$J_NOW" -gt "$J_FIRST" ] && J_RISING=1 && break
done
echo "the jungle grows: blocks $J_FIRST -> $J_NOW"
[ "$J_RISING" = 1 ] || fail "the jungle did not grow in 120 ticks (blocks stayed $J_FIRST)"

# The cross-species differential, in one run: each species reads its own id and no
# species' branch block appears in another's tree (dark oak + spruce partners).
echo "the three species read back: dark_oak=$(species_of "$X8" "$Y" "$Z8") spruce=$(species_of "$X7" "$Y" "$Z7") jungle=$(species_of "$X9" "$Y" "$Z9")"
[ "$(species_of "$X8" "$Y" "$Z8")" = dark_oak ] || fail "the dark oak reads species '$(species_of "$X8" "$Y" "$Z8")' after the jungle grew"
[ "$(species_of "$X7" "$Y" "$Z7")" = spruce ] || fail "the spruce reads species '$(species_of "$X7" "$Y" "$Z7")' after the jungle grew"
[ "$(species_of "$X9" "$Y" "$Z9")" = jungle ] || fail "the jungle reads species '$(species_of "$X9" "$Y" "$Z9")'"
[ "$(count_blocks "$X7" "$Y" "$Z7" "$X7" "$((Y+4))" "$Z7" "$JUNGLE_BRANCH")" = 0 ] \
    || fail "a jungle block appeared in the spruce's tree"
[ "$(count_blocks "$X8" "$Y" "$Z8" "$X8" "$((Y+4))" "$Z8" "$JUNGLE_BRANCH")" = 0 ] \
    || fail "a jungle block appeared in the dark oak's tree"
[ "$(count_blocks "$X9" "$Y" "$Z9" "$X9" "$((Y+4))" "$Z9" "$SPRUCE_BRANCH")" = 0 ] \
    || fail "a spruce block appeared in the jungle's tree"
[ "$(count_blocks "$X9" "$Y" "$Z9" "$X9" "$((Y+4))" "$Z9" "$DARK_OAK_BRANCH")" = 0 ] \
    || fail "a dark oak block appeared in the jungle's tree"

# ---------------------------------------------------------------------------
# 6g. an eighth species: mangrove, with the jungle and the dark oak as differentials
# ---------------------------------------------------------------------------
say "an eighth species: the mangrove, beside the jungle and the dark oak"
X10=$((PX)); Z10=$((PZ - 2))
# Stand by the mangrove: every other tree is at least 2 blocks away in x or z.
ctl tp "$((X10)).5" 102 "$((Z10 + 2)).5" >/dev/null
ctl wait 4
ctl command "item replace entity @s hotbar.0 with $MANGROVE_SEED 4" >/dev/null || true
ctl select 1 >/dev/null || fail "cannot select the mangrove seed's slot"
ctl wait 2
[ "$(held_item)" = "$MANGROVE_SEED" ] || fail "the held item is '$(held_item)', not the mangrove seed"
MG_SEEDS=$(count_item "$MANGROVE_SEED")
echo "mangrove seeds in the inventory: $MG_SEEDS"
[ "$MG_SEEDS" -ge 1 ] || fail "the mangrove seed ($MANGROVE_SEED) is not in this game"
ctl look-at-block "$X10" 101 "$Z10" up >/dev/null || true
ctl interact "$X10" 101 "$Z10" up >/dev/null || fail "the mangrove seed click failed"
ctl wait 3
MG_PLANTED=$(block_at "$X10" "$Y" "$Z10")
echo "block above the grass: $MG_PLANTED"
planted "$MG_PLANTED" "$MANGROVE_SAPLING" "$MANGROVE_BRANCH" || fail "the mangrove seed planted '$MG_PLANTED', not $MANGROVE_SAPLING"
[ "$(species_of "$X10" "$Y" "$Z10")" = mangrove ] || fail "a fresh mangrove sapling reads species '$(species_of "$X10" "$Y" "$Z10")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
REPLY=$(ctl interact "$X10" "$Y" "$Z10" 2>&1) || { echo "  click reply: $REPLY" >&2; fail "the mangrove bone-meal click failed"; }
echo "  click reply: $REPLY"
ctl wait 3
MG_BASE=$(block_at "$X10" "$Y" "$Z10")
echo "the mangrove sapling's cell: $MG_BASE"
[ "$MG_BASE" = "$MANGROVE_BRANCH" ] || fail "after the bone meal the mangrove cell is '$MG_BASE', not $MANGROVE_BRANCH"
[ "$(species_of "$X10" "$Y" "$Z10")" = mangrove ] || fail "the growing mangrove reads species '$(species_of "$X10" "$Y" "$Z10")'"
MG_FIRST=$(blocks_of "$X10" "$Y" "$Z10")
MG_RISING=0
# Eight samples: the mangrove's gate is 0.6, the lowest yet, so one pulse may refuse.
for _ in 1 2 3 4 5 6 7 8; do
    ctl wait 20 >/dev/null
    MG_NOW=$(blocks_of "$X10" "$Y" "$Z10")
    [ -n "$MG_NOW" ] || fail "the mangrove readout vanished mid-growth"
    [ "$MG_NOW" -gt "$MG_FIRST" ] && MG_RISING=1 && break
done
echo "the mangrove grows: blocks $MG_FIRST -> $MG_NOW"
[ "$MG_RISING" = 1 ] || fail "the mangrove did not grow in 160 ticks (blocks stayed $MG_FIRST)"

# The cross-species differential, in one run: each species reads its own id and no
# species' branch block appears in another's trunk column (jungle + dark oak partners).
echo "the three species read back: jungle=$(species_of "$X9" "$Y" "$Z9") dark_oak=$(species_of "$X8" "$Y" "$Z8") mangrove=$(species_of "$X10" "$Y" "$Z10")"
[ "$(species_of "$X9" "$Y" "$Z9")" = jungle ] || fail "the jungle reads species '$(species_of "$X9" "$Y" "$Z9")' after the mangrove grew"
[ "$(species_of "$X8" "$Y" "$Z8")" = dark_oak ] || fail "the dark oak reads species '$(species_of "$X8" "$Y" "$Z8")' after the mangrove grew"
[ "$(species_of "$X10" "$Y" "$Z10")" = mangrove ] || fail "the mangrove reads species '$(species_of "$X10" "$Y" "$Z10")'"
[ "$(count_blocks "$X9" "$Y" "$Z9" "$X9" "$((Y+4))" "$Z9" "$MANGROVE_BRANCH")" = 0 ] \
    || fail "a mangrove block appeared in the jungle's tree"
[ "$(count_blocks "$X8" "$Y" "$Z8" "$X8" "$((Y+4))" "$Z8" "$MANGROVE_BRANCH")" = 0 ] \
    || fail "a mangrove block appeared in the dark oak's tree"
[ "$(count_blocks "$X10" "$Y" "$Z10" "$X10" "$((Y+4))" "$Z10" "$JUNGLE_BRANCH")" = 0 ] \
    || fail "a jungle block appeared in the mangrove's tree"
[ "$(count_blocks "$X10" "$Y" "$Z10" "$X10" "$((Y+4))" "$Z10" "$DARK_OAK_BRANCH")" = 0 ] \
    || fail "a dark oak block appeared in the mangrove's tree"

# ---------------------------------------------------------------------------
# 6h. a ninth species: crimson, with the mangrove and the jungle as differentials
# ---------------------------------------------------------------------------
say "a ninth species: the crimson, beside the mangrove and the jungle"
X11=$((PX + 3)); Z11=$((PZ - 2))
# Stand by the crimson: every other tree is at least 3 blocks away in x or z.
ctl tp "$((X11)).5" 102 "$((Z11 + 2)).5" >/dev/null
ctl wait 4
ctl command "item replace entity @s hotbar.0 with $CRIMSON_SEED 4" >/dev/null || true
ctl select 1 >/dev/null || fail "cannot select the crimson seed's slot"
ctl wait 2
[ "$(held_item)" = "$CRIMSON_SEED" ] || fail "the held item is '$(held_item)', not the crimson seed"
CR_SEEDS=$(count_item "$CRIMSON_SEED")
echo "crimson seeds in the inventory: $CR_SEEDS"
[ "$CR_SEEDS" -ge 1 ] || fail "the crimson seed ($CRIMSON_SEED) is not in this game"
ctl look-at-block "$X11" 101 "$Z11" up >/dev/null || true
ctl interact "$X11" 101 "$Z11" up >/dev/null || fail "the crimson seed click failed"
ctl wait 3
CR_PLANTED=$(block_at "$X11" "$Y" "$Z11")
echo "block above the grass: $CR_PLANTED"
planted "$CR_PLANTED" "$CRIMSON_SAPLING" "$CRIMSON_BRANCH" || fail "the crimson seed planted '$CR_PLANTED', not $CRIMSON_SAPLING"
[ "$(species_of "$X11" "$Y" "$Z11")" = crimson ] || fail "a fresh crimson sapling reads species '$(species_of "$X11" "$Y" "$Z11")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
REPLY=$(ctl interact "$X11" "$Y" "$Z11" 2>&1) || { echo "  click reply: $REPLY" >&2; fail "the crimson bone-meal click failed"; }
echo "  click reply: $REPLY"
ctl wait 3
CR_BASE=$(block_at "$X11" "$Y" "$Z11")
echo "the crimson sapling's cell: $CR_BASE"
[ "$CR_BASE" = "$CRIMSON_BRANCH" ] || fail "after the bone meal the crimson cell is '$CR_BASE', not $CRIMSON_BRANCH"
[ "$(species_of "$X11" "$Y" "$Z11")" = crimson ] || fail "the growing crimson reads species '$(species_of "$X11" "$Y" "$Z11")'"
CR_FIRST=$(blocks_of "$X11" "$Y" "$Z11")
CR_RISING=0
for _ in 1 2 3 4 5 6; do
    ctl wait 20 >/dev/null
    CR_NOW=$(blocks_of "$X11" "$Y" "$Z11")
    [ -n "$CR_NOW" ] || fail "the crimson readout vanished mid-growth"
    [ "$CR_NOW" -gt "$CR_FIRST" ] && CR_RISING=1 && break
done
echo "the crimson grows: blocks $CR_FIRST -> $CR_NOW"
[ "$CR_RISING" = 1 ] || fail "the crimson did not grow in 120 ticks (blocks stayed $CR_FIRST)"

# The cross-species differential, in one run: each species reads its own id and no
# species' branch block appears in another's trunk column (mangrove + jungle partners).
echo "the three species read back: mangrove=$(species_of "$X10" "$Y" "$Z10") jungle=$(species_of "$X9" "$Y" "$Z9") crimson=$(species_of "$X11" "$Y" "$Z11")"
[ "$(species_of "$X10" "$Y" "$Z10")" = mangrove ] || fail "the mangrove reads species '$(species_of "$X10" "$Y" "$Z10")' after the crimson grew"
[ "$(species_of "$X9" "$Y" "$Z9")" = jungle ] || fail "the jungle reads species '$(species_of "$X9" "$Y" "$Z9")' after the crimson grew"
[ "$(species_of "$X11" "$Y" "$Z11")" = crimson ] || fail "the crimson reads species '$(species_of "$X11" "$Y" "$Z11")'"
[ "$(count_blocks "$X10" "$Y" "$Z10" "$X10" "$((Y+4))" "$Z10" "$CRIMSON_BRANCH")" = 0 ] \
    || fail "a crimson block appeared in the mangrove's tree"
[ "$(count_blocks "$X9" "$Y" "$Z9" "$X9" "$((Y+4))" "$Z9" "$CRIMSON_BRANCH")" = 0 ] \
    || fail "a crimson block appeared in the jungle's tree"
[ "$(count_blocks "$X11" "$Y" "$Z11" "$X11" "$((Y+4))" "$Z11" "$MANGROVE_BRANCH")" = 0 ] \
    || fail "a mangrove block appeared in the crimson's tree"
[ "$(count_blocks "$X11" "$Y" "$Z11" "$X11" "$((Y+4))" "$Z11" "$JUNGLE_BRANCH")" = 0 ] \
    || fail "a jungle block appeared in the crimson's tree"

# ---------------------------------------------------------------------------
# 6i. a tenth species: warped, with the crimson and the mangrove as differentials
# ---------------------------------------------------------------------------
say "a tenth species: the warped, beside the crimson and the mangrove"
X12=$((PX - 3)); Z12=$((PZ - 2))
# Stand by the warped: every other tree is at least 3 blocks away in x or z.
ctl tp "$((X12)).5" 102 "$((Z12 - 2)).5" >/dev/null
ctl wait 4
ctl command "item replace entity @s hotbar.0 with $WARPED_SEED 4" >/dev/null || true
ctl select 1 >/dev/null || fail "cannot select the warped seed's slot"
ctl wait 2
[ "$(held_item)" = "$WARPED_SEED" ] || fail "the held item is '$(held_item)', not the warped seed"
W_SEEDS=$(count_item "$WARPED_SEED")
echo "warped seeds in the inventory: $W_SEEDS"
[ "$W_SEEDS" -ge 1 ] || fail "the warped seed ($WARPED_SEED) is not in this game"
ctl look-at-block "$X12" 101 "$Z12" up >/dev/null || true
ctl interact "$X12" 101 "$Z12" up >/dev/null || fail "the warped seed click failed"
ctl wait 3
W_PLANTED=$(block_at "$X12" "$Y" "$Z12")
echo "block above the grass: $W_PLANTED"
planted "$W_PLANTED" "$WARPED_SAPLING" "$WARPED_BRANCH" || fail "the warped seed planted '$W_PLANTED', not $WARPED_SAPLING"
[ "$(species_of "$X12" "$Y" "$Z12")" = warped ] || fail "a fresh warped sapling reads species '$(species_of "$X12" "$Y" "$Z12")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
REPLY=$(ctl interact "$X12" "$Y" "$Z12" 2>&1) || { echo "  click reply: $REPLY" >&2; fail "the warped bone-meal click failed"; }
echo "  click reply: $REPLY"
ctl wait 3
W_BASE=$(block_at "$X12" "$Y" "$Z12")
echo "the warped sapling's cell: $W_BASE"
[ "$W_BASE" = "$WARPED_BRANCH" ] || fail "after the bone meal the warped cell is '$W_BASE', not $WARPED_BRANCH"
[ "$(species_of "$X12" "$Y" "$Z12")" = warped ] || fail "the growing warped reads species '$(species_of "$X12" "$Y" "$Z12")'"
W_FIRST=$(blocks_of "$X12" "$Y" "$Z12")
W_RISING=0
for _ in 1 2 3 4 5 6; do
    ctl wait 20 >/dev/null
    W_NOW=$(blocks_of "$X12" "$Y" "$Z12")
    [ -n "$W_NOW" ] || fail "the warped readout vanished mid-growth"
    [ "$W_NOW" -gt "$W_FIRST" ] && W_RISING=1 && break
done
echo "the warped grows: blocks $W_FIRST -> $W_NOW"
[ "$W_RISING" = 1 ] || fail "the warped did not grow in 120 ticks (blocks stayed $W_FIRST)"

# The cross-species differential, in one run: each species reads its own id and no
# species' branch block appears in another's trunk column (crimson + mangrove partners).
echo "the three species read back: crimson=$(species_of "$X11" "$Y" "$Z11") mangrove=$(species_of "$X10" "$Y" "$Z10") warped=$(species_of "$X12" "$Y" "$Z12")"
[ "$(species_of "$X11" "$Y" "$Z11")" = crimson ] || fail "the crimson reads species '$(species_of "$X11" "$Y" "$Z11")' after the warped grew"
[ "$(species_of "$X10" "$Y" "$Z10")" = mangrove ] || fail "the mangrove reads species '$(species_of "$X10" "$Y" "$Z10")' after the warped grew"
[ "$(species_of "$X12" "$Y" "$Z12")" = warped ] || fail "the warped reads species '$(species_of "$X12" "$Y" "$Z12")'"
[ "$(count_blocks "$X11" "$Y" "$Z11" "$X11" "$((Y+4))" "$Z11" "$WARPED_BRANCH")" = 0 ] \
    || fail "a warped block appeared in the crimson's tree"
[ "$(count_blocks "$X10" "$Y" "$Z10" "$X10" "$((Y+4))" "$Z10" "$WARPED_BRANCH")" = 0 ] \
    || fail "a warped block appeared in the mangrove's tree"
[ "$(count_blocks "$X12" "$Y" "$Z12" "$X12" "$((Y+4))" "$Z12" "$CRIMSON_BRANCH")" = 0 ] \
    || fail "a crimson block appeared in the warped's tree"
[ "$(count_blocks "$X12" "$Y" "$Z12" "$X12" "$((Y+4))" "$Z12" "$MANGROVE_BRANCH")" = 0 ] \
    || fail "a mangrove block appeared in the warped's tree"

# ---------------------------------------------------------------------------
# 6j. an eleventh species: azalea, with the warped and the crimson as differentials
# ---------------------------------------------------------------------------
say "an eleventh species: the azalea, beside the warped and the crimson"
X13=$((PX + 3)); Z13=$((PZ - 6))
# Stand diagonally by the azalea: its branches leave from height 0 (cardinal, 2 out) and
# its canopy ring reaches Manhattan 3, so a diagonal 2/2 spot can never be written into.
ctl tp "$((X13 + 2)).5" 102 "$((Z13 + 2)).5" >/dev/null
ctl wait 4
ctl command "item replace entity @s hotbar.0 with $AZALEA_SEED 4" >/dev/null || true
ctl select 1 >/dev/null || fail "cannot select the azalea seed's slot"
ctl wait 2
[ "$(held_item)" = "$AZALEA_SEED" ] || fail "the held item is '$(held_item)', not the azalea seed"
AZ_SEEDS=$(count_item "$AZALEA_SEED")
echo "azalea seeds in the inventory: $AZ_SEEDS"
[ "$AZ_SEEDS" -ge 1 ] || fail "the azalea seed ($AZALEA_SEED) is not in this game"
ctl look-at-block "$X13" 101 "$Z13" up >/dev/null || true
ctl interact "$X13" 101 "$Z13" up >/dev/null || fail "the azalea seed click failed"
ctl wait 3
AZ_PLANTED=$(block_at "$X13" "$Y" "$Z13")
echo "block above the grass: $AZ_PLANTED"
planted "$AZ_PLANTED" "$AZALEA_SAPLING" "$AZALEA_BRANCH" || fail "the azalea seed planted '$AZ_PLANTED', not $AZALEA_SAPLING"
[ "$(species_of "$X13" "$Y" "$Z13")" = azalea ] || fail "a fresh azalea sapling reads species '$(species_of "$X13" "$Y" "$Z13")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
REPLY=$(ctl interact "$X13" "$Y" "$Z13" 2>&1) || { echo "  click reply: $REPLY" >&2; fail "the azalea bone-meal click failed"; }
echo "  click reply: $REPLY"
ctl wait 3
AZ_BASE=$(block_at "$X13" "$Y" "$Z13")
echo "the azalea sapling's cell: $AZ_BASE"
[ "$AZ_BASE" = "$AZALEA_BRANCH" ] || fail "after the bone meal the azalea cell is '$AZ_BASE', not $AZALEA_BRANCH"
[ "$(species_of "$X13" "$Y" "$Z13")" = azalea ] || fail "the growing azalea reads species '$(species_of "$X13" "$Y" "$Z13")'"
AZ_FIRST=$(blocks_of "$X13" "$Y" "$Z13")
AZ_RISING=0
for _ in 1 2 3 4 5 6; do
    ctl wait 20 >/dev/null
    AZ_NOW=$(blocks_of "$X13" "$Y" "$Z13")
    [ -n "$AZ_NOW" ] || fail "the azalea readout vanished mid-growth"
    [ "$AZ_NOW" -gt "$AZ_FIRST" ] && AZ_RISING=1 && break
done
echo "the azalea grows: blocks $AZ_FIRST -> $AZ_NOW"
[ "$AZ_RISING" = 1 ] || fail "the azalea did not grow in 120 ticks (blocks stayed $AZ_FIRST)"

# The cross-species differential, in one run: each species reads its own id and no
# species' branch block appears in another's trunk column (warped + crimson partners).
echo "the three species read back: warped=$(species_of "$X12" "$Y" "$Z12") crimson=$(species_of "$X11" "$Y" "$Z11") azalea=$(species_of "$X13" "$Y" "$Z13")"
[ "$(species_of "$X12" "$Y" "$Z12")" = warped ] || fail "the warped reads species '$(species_of "$X12" "$Y" "$Z12")' after the azalea grew"
[ "$(species_of "$X11" "$Y" "$Z11")" = crimson ] || fail "the crimson reads species '$(species_of "$X11" "$Y" "$Z11")' after the azalea grew"
[ "$(species_of "$X13" "$Y" "$Z13")" = azalea ] || fail "the azalea reads species '$(species_of "$X13" "$Y" "$Z13")'"
[ "$(count_blocks "$X12" "$Y" "$Z12" "$X12" "$((Y+4))" "$Z12" "$AZALEA_BRANCH")" = 0 ] \
    || fail "an azalea block appeared in the warped's tree"
[ "$(count_blocks "$X11" "$Y" "$Z11" "$X11" "$((Y+4))" "$Z11" "$AZALEA_BRANCH")" = 0 ] \
    || fail "an azalea block appeared in the crimson's tree"
[ "$(count_blocks "$X13" "$Y" "$Z13" "$X13" "$((Y+4))" "$Z13" "$WARPED_BRANCH")" = 0 ] \
    || fail "a warped block appeared in the azalea's tree"
[ "$(count_blocks "$X13" "$Y" "$Z13" "$X13" "$((Y+4))" "$Z13" "$CRIMSON_BRANCH")" = 0 ] \
    || fail "a crimson block appeared in the azalea's tree"

# ---------------------------------------------------------------------------
# 6k. a twelfth species: apple oak, with the warped and the crimson as differentials
# ---------------------------------------------------------------------------
say "a twelfth species: the apple oak, beside the warped and the crimson"
X14=$((PX - 3)); Z14=$((PZ - 6))
# Stand diagonally by the apple oak: its branches are cardinal and reach 2, its canopy
# ring reaches Manhattan 3, so a diagonal 2/2 spot can never be written into.
ctl tp "$((X14 + 2)).5" 102 "$((Z14 + 2)).5" >/dev/null
ctl wait 4
ctl command "item replace entity @s hotbar.0 with $APPLE_OAK_SEED 4" >/dev/null || true
ctl select 1 >/dev/null || fail "cannot select the apple oak seed's slot"
ctl wait 2
[ "$(held_item)" = "$APPLE_OAK_SEED" ] || fail "the held item is '$(held_item)', not the apple oak seed"
AO_SEEDS=$(count_item "$APPLE_OAK_SEED")
echo "apple oak seeds in the inventory: $AO_SEEDS"
[ "$AO_SEEDS" -ge 1 ] || fail "the apple oak seed ($APPLE_OAK_SEED) is not in this game"
ctl look-at-block "$X14" 101 "$Z14" up >/dev/null || true
ctl interact "$X14" 101 "$Z14" up >/dev/null || fail "the apple oak seed click failed"
ctl wait 3
AO_PLANTED=$(block_at "$X14" "$Y" "$Z14")
echo "block above the grass: $AO_PLANTED"
planted "$AO_PLANTED" "$APPLE_OAK_SAPLING" "$APPLE_OAK_BRANCH" || fail "the apple oak seed planted '$AO_PLANTED', not $APPLE_OAK_SAPLING"
[ "$(species_of "$X14" "$Y" "$Z14")" = apple_oak ] || fail "a fresh apple oak sapling reads species '$(species_of "$X14" "$Y" "$Z14")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
REPLY=$(ctl interact "$X14" "$Y" "$Z14" 2>&1) || { echo "  click reply: $REPLY" >&2; fail "the apple oak bone-meal click failed"; }
echo "  click reply: $REPLY"
ctl wait 3
AO_BASE=$(block_at "$X14" "$Y" "$Z14")
echo "the apple oak sapling's cell: $AO_BASE"
[ "$AO_BASE" = "$APPLE_OAK_BRANCH" ] || fail "after the bone meal the apple oak cell is '$AO_BASE', not $APPLE_OAK_BRANCH"
[ "$(species_of "$X14" "$Y" "$Z14")" = apple_oak ] || fail "the growing apple oak reads species '$(species_of "$X14" "$Y" "$Z14")'"
AO_FIRST=$(blocks_of "$X14" "$Y" "$Z14")
AO_RISING=0
for _ in 1 2 3 4 5 6; do
    ctl wait 20 >/dev/null
    AO_NOW=$(blocks_of "$X14" "$Y" "$Z14")
    [ -n "$AO_NOW" ] || fail "the apple oak readout vanished mid-growth"
    [ "$AO_NOW" -gt "$AO_FIRST" ] && AO_RISING=1 && break
done
echo "the apple oak grows: blocks $AO_FIRST -> $AO_NOW"
[ "$AO_RISING" = 1 ] || fail "the apple oak did not grow in 120 ticks (blocks stayed $AO_FIRST)"

# The cross-species differential, in one run: each species reads its own id and no
# species' branch block appears in another's trunk column (warped + crimson partners).
echo "the three species read back: warped=$(species_of "$X12" "$Y" "$Z12") crimson=$(species_of "$X11" "$Y" "$Z11") apple_oak=$(species_of "$X14" "$Y" "$Z14")"
[ "$(species_of "$X12" "$Y" "$Z12")" = warped ] || fail "the warped reads species '$(species_of "$X12" "$Y" "$Z12")' after the apple oak grew"
[ "$(species_of "$X11" "$Y" "$Z11")" = crimson ] || fail "the crimson reads species '$(species_of "$X11" "$Y" "$Z11")' after the apple oak grew"
[ "$(species_of "$X14" "$Y" "$Z14")" = apple_oak ] || fail "the apple oak reads species '$(species_of "$X14" "$Y" "$Z14")'"
[ "$(count_blocks "$X12" "$Y" "$Z12" "$X12" "$((Y+4))" "$Z12" "$APPLE_OAK_BRANCH")" = 0 ] \
    || fail "an apple oak block appeared in the warped's tree"
[ "$(count_blocks "$X11" "$Y" "$Z11" "$X11" "$((Y+4))" "$Z11" "$APPLE_OAK_BRANCH")" = 0 ] \
    || fail "an apple oak block appeared in the crimson's tree"
[ "$(count_blocks "$X14" "$Y" "$Z14" "$X14" "$((Y+4))" "$Z14" "$WARPED_BRANCH")" = 0 ] \
    || fail "a warped block appeared in the apple oak's tree"
[ "$(count_blocks "$X14" "$Y" "$Z14" "$X14" "$((Y+4))" "$Z14" "$CRIMSON_BRANCH")" = 0 ] \
    || fail "a crimson block appeared in the apple oak's tree"

# ---------------------------------------------------------------------------
# 6l. a thirteenth species: cocoa, with the warped and the crimson as differentials
# ---------------------------------------------------------------------------
say "a thirteenth species: the cocoa, beside the warped and the crimson"
X15=$((PX + 6)); Z15=$((PZ - 2))
# Stand diagonally by the cocoa: its branches are cardinal and reach 2, its canopy
# ring reaches Manhattan 3, so a diagonal 2/2 spot can never be written into.
# `goto` walks in short verified hops: one long jump can trip the server's
# "moved too quickly" check and silently put the player back.
goto "$((X15 + 2))" "$((Z15 + 2))"
echo "  stood at $(ctl state | jq -c '{pos:.player.position,screen:.screen}')"
echo "  the clicked cell above the grass: $(block_at "$X15" "$Y" "$Z15")"
ctl command "item replace entity @s hotbar.0 with $COCOA_SEED 4" >/dev/null || true
ctl select 1 >/dev/null || fail "cannot select the cocoa seed's slot"
ctl wait 2
[ "$(held_item)" = "$COCOA_SEED" ] || fail "the held item is '$(held_item)', not the cocoa seed"
CO_SEEDS=$(count_item "$COCOA_SEED")
echo "cocoa seeds in the inventory: $CO_SEEDS"
[ "$CO_SEEDS" -ge 1 ] || fail "the cocoa seed ($COCOA_SEED) is not in this game"
ctl look-at-block "$X15" 101 "$Z15" up >/dev/null || true
REPLY=$(ctl interact "$X15" 101 "$Z15" up 2>&1) || { echo "  click reply: $REPLY" >&2; fail "the cocoa seed click failed"; }
echo "  click reply: $REPLY"
ctl wait 3
CO_PLANTED=$(block_at "$X15" "$Y" "$Z15")
echo "block above the grass: $CO_PLANTED"
planted "$CO_PLANTED" "$COCOA_SAPLING" "$COCOA_BRANCH" || fail "the cocoa seed planted '$CO_PLANTED', not $COCOA_SAPLING"
[ "$(species_of "$X15" "$Y" "$Z15")" = cocoa ] || fail "a fresh cocoa sapling reads species '$(species_of "$X15" "$Y" "$Z15")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
REPLY=$(ctl interact "$X15" "$Y" "$Z15" 2>&1) || { echo "  click reply: $REPLY" >&2; fail "the cocoa bone-meal click failed"; }
echo "  click reply: $REPLY"
ctl wait 3
CO_BASE=$(block_at "$X15" "$Y" "$Z15")
echo "the cocoa sapling's cell: $CO_BASE"
[ "$CO_BASE" = "$COCOA_BRANCH" ] || fail "after the bone meal the cocoa cell is '$CO_BASE', not $COCOA_BRANCH"
[ "$(species_of "$X15" "$Y" "$Z15")" = cocoa ] || fail "the growing cocoa reads species '$(species_of "$X15" "$Y" "$Z15")'"
CO_FIRST=$(blocks_of "$X15" "$Y" "$Z15")
CO_RISING=0
for _ in 1 2 3 4 5 6; do
    ctl wait 20 >/dev/null
    CO_NOW=$(blocks_of "$X15" "$Y" "$Z15")
    [ -n "$CO_NOW" ] || fail "the cocoa readout vanished mid-growth"
    [ "$CO_NOW" -gt "$CO_FIRST" ] && CO_RISING=1 && break
done
echo "the cocoa grows: blocks $CO_FIRST -> $CO_NOW"
[ "$CO_RISING" = 1 ] || fail "the cocoa did not grow in 120 ticks (blocks stayed $CO_FIRST)"

# The cross-species differential, in one run: each species reads its own id and no
# species' branch block appears in another's trunk column (warped + crimson partners).
echo "the three species read back: warped=$(species_of "$X12" "$Y" "$Z12") crimson=$(species_of "$X11" "$Y" "$Z11") cocoa=$(species_of "$X15" "$Y" "$Z15")"
[ "$(species_of "$X12" "$Y" "$Z12")" = warped ] || fail "the warped reads species '$(species_of "$X12" "$Y" "$Z12")' after the cocoa grew"
[ "$(species_of "$X11" "$Y" "$Z11")" = crimson ] || fail "the crimson reads species '$(species_of "$X11" "$Y" "$Z11")' after the cocoa grew"
[ "$(species_of "$X15" "$Y" "$Z15")" = cocoa ] || fail "the cocoa reads species '$(species_of "$X15" "$Y" "$Z15")'"
[ "$(count_blocks "$X12" "$Y" "$Z12" "$X12" "$((Y+4))" "$Z12" "$COCOA_BRANCH")" = 0 ] \
    || fail "a cocoa block appeared in the warped's tree"
[ "$(count_blocks "$X11" "$Y" "$Z11" "$X11" "$((Y+4))" "$Z11" "$COCOA_BRANCH")" = 0 ] \
    || fail "a cocoa block appeared in the crimson's tree"
[ "$(count_blocks "$X15" "$Y" "$Z15" "$X15" "$((Y+4))" "$Z15" "$WARPED_BRANCH")" = 0 ] \
    || fail "a warped block appeared in the cocoa's tree"
[ "$(count_blocks "$X15" "$Y" "$Z15" "$X15" "$((Y+4))" "$Z15" "$CRIMSON_BRANCH")" = 0 ] \
    || fail "a crimson block appeared in the cocoa's tree"

# ---------------------------------------------------------------------------
# 6m. a fourteenth species: swamp oak, with the warped and the crimson as differentials
# ---------------------------------------------------------------------------
say "a fourteenth species: the swamp oak, beside the warped and the crimson"
X16=$((PX)); Z16=$((PZ + 4))
# Stand diagonally by the swamp oak: its branches are cardinal and reach 2, its canopy
# ring reaches Manhattan 3, so a diagonal 2/2 spot can never be written into. `goto`
# walks in short verified hops so a refused jump cannot leave the player elsewhere.
goto "$((X16 + 2))" "$((Z16 + 2))"
ctl command "item replace entity @s hotbar.0 with $SWAMP_OAK_SEED 4" >/dev/null || true
ctl select 1 >/dev/null || fail "cannot select the swamp oak seed's slot"
ctl wait 2
[ "$(held_item)" = "$SWAMP_OAK_SEED" ] || fail "the held item is '$(held_item)', not the swamp oak seed"
SO_SEEDS=$(count_item "$SWAMP_OAK_SEED")
echo "swamp oak seeds in the inventory: $SO_SEEDS"
[ "$SO_SEEDS" -ge 1 ] || fail "the swamp oak seed ($SWAMP_OAK_SEED) is not in this game"
ctl look-at-block "$X16" 101 "$Z16" up >/dev/null || true
ctl interact "$X16" 101 "$Z16" up >/dev/null || fail "the swamp oak seed click failed"
ctl wait 3
SO_PLANTED=$(block_at "$X16" "$Y" "$Z16")
echo "block above the grass: $SO_PLANTED"
planted "$SO_PLANTED" "$SWAMP_OAK_SAPLING" "$SWAMP_OAK_BRANCH" || fail "the swamp oak seed planted '$SO_PLANTED', not $SWAMP_OAK_SAPLING"
[ "$(species_of "$X16" "$Y" "$Z16")" = swamp_oak ] || fail "a fresh swamp oak sapling reads species '$(species_of "$X16" "$Y" "$Z16")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
REPLY=$(ctl interact "$X16" "$Y" "$Z16" 2>&1) || { echo "  click reply: $REPLY" >&2; fail "the swamp oak bone-meal click failed"; }
echo "  click reply: $REPLY"
ctl wait 3
SO_BASE=$(block_at "$X16" "$Y" "$Z16")
echo "the swamp oak sapling's cell: $SO_BASE"
[ "$SO_BASE" = "$SWAMP_OAK_BRANCH" ] || fail "after the bone meal the swamp oak cell is '$SO_BASE', not $SWAMP_OAK_BRANCH"
[ "$(species_of "$X16" "$Y" "$Z16")" = swamp_oak ] || fail "the growing swamp oak reads species '$(species_of "$X16" "$Y" "$Z16")'"
SO_FIRST=$(blocks_of "$X16" "$Y" "$Z16")
SO_RISING=0
for _ in 1 2 3 4 5 6; do
    ctl wait 20 >/dev/null
    SO_NOW=$(blocks_of "$X16" "$Y" "$Z16")
    [ -n "$SO_NOW" ] || fail "the swamp oak readout vanished mid-growth"
    [ "$SO_NOW" -gt "$SO_FIRST" ] && SO_RISING=1 && break
done
echo "the swamp oak grows: blocks $SO_FIRST -> $SO_NOW"
[ "$SO_RISING" = 1 ] || fail "the swamp oak did not grow in 120 ticks (blocks stayed $SO_FIRST)"

# The cross-species differential, in one run: each species reads its own id and no
# species' branch block appears in another's trunk column (warped + crimson partners).
echo "the three species read back: warped=$(species_of "$X12" "$Y" "$Z12") crimson=$(species_of "$X11" "$Y" "$Z11") swamp_oak=$(species_of "$X16" "$Y" "$Z16")"
[ "$(species_of "$X12" "$Y" "$Z12")" = warped ] || fail "the warped reads species '$(species_of "$X12" "$Y" "$Z12")' after the swamp oak grew"
[ "$(species_of "$X11" "$Y" "$Z11")" = crimson ] || fail "the crimson reads species '$(species_of "$X11" "$Y" "$Z11")' after the swamp oak grew"
[ "$(species_of "$X16" "$Y" "$Z16")" = swamp_oak ] || fail "the swamp oak reads species '$(species_of "$X16" "$Y" "$Z16")'"
[ "$(count_blocks "$X12" "$Y" "$Z12" "$X12" "$((Y+4))" "$Z12" "$SWAMP_OAK_BRANCH")" = 0 ] \
    || fail "a swamp oak block appeared in the warped's tree"
[ "$(count_blocks "$X11" "$Y" "$Z11" "$X11" "$((Y+4))" "$Z11" "$SWAMP_OAK_BRANCH")" = 0 ] \
    || fail "a swamp oak block appeared in the crimson's tree"
[ "$(count_blocks "$X16" "$Y" "$Z16" "$X16" "$((Y+4))" "$Z16" "$WARPED_BRANCH")" = 0 ] \
    || fail "a warped block appeared in the swamp oak's tree"
[ "$(count_blocks "$X16" "$Y" "$Z16" "$X16" "$((Y+4))" "$Z16" "$CRIMSON_BRANCH")" = 0 ] \
    || fail "a crimson block appeared in the swamp oak's tree"

# ---------------------------------------------------------------------------
# 6n. a fifteenth species: tall birch, with the warped and the crimson as differentials
# ---------------------------------------------------------------------------
say "a fifteenth species: the tall birch, beside the warped and the crimson"
X17=$((PX - 6)); Z17=$((PZ + 4))
# Stand diagonally by the tall birch: its branches are cardinal and reach 2, its canopy
# ring reaches Manhattan 3, so a diagonal 2/2 spot can never be written into. `goto`
# walks in short verified hops so a refused jump cannot leave the player elsewhere.
goto "$((X17 + 2))" "$((Z17 + 2))"
ctl command "item replace entity @s hotbar.0 with $TALL_BIRCH_SEED 4" >/dev/null || true
ctl select 1 >/dev/null || fail "cannot select the tall birch seed's slot"
ctl wait 2
[ "$(held_item)" = "$TALL_BIRCH_SEED" ] || fail "the held item is '$(held_item)', not the tall birch seed"
TB_SEEDS=$(count_item "$TALL_BIRCH_SEED")
echo "tall birch seeds in the inventory: $TB_SEEDS"
[ "$TB_SEEDS" -ge 1 ] || fail "the tall birch seed ($TALL_BIRCH_SEED) is not in this game"
ctl look-at-block "$X17" 101 "$Z17" up >/dev/null || true
ctl interact "$X17" 101 "$Z17" up >/dev/null || fail "the tall birch seed click failed"
ctl wait 3
TB_PLANTED=$(block_at "$X17" "$Y" "$Z17")
echo "block above the grass: $TB_PLANTED"
planted "$TB_PLANTED" "$TALL_BIRCH_SAPLING" "$TALL_BIRCH_BRANCH" || fail "the tall birch seed planted '$TB_PLANTED', not $TALL_BIRCH_SAPLING"
[ "$(species_of "$X17" "$Y" "$Z17")" = tall_birch ] || fail "a fresh tall birch sapling reads species '$(species_of "$X17" "$Y" "$Z17")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
REPLY=$(ctl interact "$X17" "$Y" "$Z17" 2>&1) || { echo "  click reply: $REPLY" >&2; fail "the tall birch bone-meal click failed"; }
echo "  click reply: $REPLY"
ctl wait 3
TB_BASE=$(block_at "$X17" "$Y" "$Z17")
echo "the tall birch sapling's cell: $TB_BASE"
[ "$TB_BASE" = "$TALL_BIRCH_BRANCH" ] || fail "after the bone meal the tall birch cell is '$TB_BASE', not $TALL_BIRCH_BRANCH"
[ "$(species_of "$X17" "$Y" "$Z17")" = tall_birch ] || fail "the growing tall birch reads species '$(species_of "$X17" "$Y" "$Z17")'"
TB_FIRST=$(blocks_of "$X17" "$Y" "$Z17")
TB_RISING=0
for _ in 1 2 3 4 5 6; do
    ctl wait 20 >/dev/null
    TB_NOW=$(blocks_of "$X17" "$Y" "$Z17")
    [ -n "$TB_NOW" ] || fail "the tall birch readout vanished mid-growth"
    [ "$TB_NOW" -gt "$TB_FIRST" ] && TB_RISING=1 && break
done
echo "the tall birch grows: blocks $TB_FIRST -> $TB_NOW"
[ "$TB_RISING" = 1 ] || fail "the tall birch did not grow in 120 ticks (blocks stayed $TB_FIRST)"

# The cross-species differential, in one run: each species reads its own id and no
# species' branch block appears in another's trunk column (warped + crimson partners).
echo "the three species read back: warped=$(species_of "$X12" "$Y" "$Z12") crimson=$(species_of "$X11" "$Y" "$Z11") tall_birch=$(species_of "$X17" "$Y" "$Z17")"
[ "$(species_of "$X12" "$Y" "$Z12")" = warped ] || fail "the warped reads species '$(species_of "$X12" "$Y" "$Z12")' after the tall birch grew"
[ "$(species_of "$X11" "$Y" "$Z11")" = crimson ] || fail "the crimson reads species '$(species_of "$X11" "$Y" "$Z11")' after the tall birch grew"
[ "$(species_of "$X17" "$Y" "$Z17")" = tall_birch ] || fail "the tall birch reads species '$(species_of "$X17" "$Y" "$Z17")'"
[ "$(count_blocks "$X12" "$Y" "$Z12" "$X12" "$((Y+4))" "$Z12" "$TALL_BIRCH_BRANCH")" = 0 ] \
    || fail "a tall birch block appeared in the warped's tree"
[ "$(count_blocks "$X11" "$Y" "$Z11" "$X11" "$((Y+4))" "$Z11" "$TALL_BIRCH_BRANCH")" = 0 ] \
    || fail "a tall birch block appeared in the crimson's tree"
[ "$(count_blocks "$X17" "$Y" "$Z17" "$X17" "$((Y+4))" "$Z17" "$WARPED_BRANCH")" = 0 ] \
    || fail "a warped block appeared in the tall birch's tree"
[ "$(count_blocks "$X17" "$Y" "$Z17" "$X17" "$((Y+4))" "$Z17" "$CRIMSON_BRANCH")" = 0 ] \
    || fail "a crimson block appeared in the tall birch's tree"

# ---------------------------------------------------------------------------
# 6o. a sixteenth species: mega spruce, with the warped and the crimson as differentials
# ---------------------------------------------------------------------------
say "a sixteenth species: the mega spruce, beside the warped and the crimson"
X18=$((PX + 6)); Z18=$((PZ + 4))
# Stand diagonally by the mega spruce: its branches are cardinal and reach 2, its canopy
# ring reaches Manhattan 3, so a diagonal 2/2 spot can never be written into. `goto`
# walks in short verified hops so a refused jump cannot leave the player elsewhere.
goto "$((X18 + 2))" "$((Z18 + 2))"
ctl command "item replace entity @s hotbar.0 with $MEGA_SPRUCE_SEED 4" >/dev/null || true
ctl select 1 >/dev/null || fail "cannot select the mega spruce seed's slot"
ctl wait 2
[ "$(held_item)" = "$MEGA_SPRUCE_SEED" ] || fail "the held item is '$(held_item)', not the mega spruce seed"
MS_SEEDS=$(count_item "$MEGA_SPRUCE_SEED")
echo "mega spruce seeds in the inventory: $MS_SEEDS"
[ "$MS_SEEDS" -ge 1 ] || fail "the mega spruce seed ($MEGA_SPRUCE_SEED) is not in this game"
ctl look-at-block "$X18" 101 "$Z18" up >/dev/null || true
ctl interact "$X18" 101 "$Z18" up >/dev/null || fail "the mega spruce seed click failed"
ctl wait 3
MS_PLANTED=$(block_at "$X18" "$Y" "$Z18")
echo "block above the grass: $MS_PLANTED"
planted "$MS_PLANTED" "$MEGA_SPRUCE_SAPLING" "$MEGA_SPRUCE_BRANCH" || fail "the mega spruce seed planted '$MS_PLANTED', not $MEGA_SPRUCE_SAPLING"
[ "$(species_of "$X18" "$Y" "$Z18")" = mega_spruce ] || fail "a fresh mega spruce sapling reads species '$(species_of "$X18" "$Y" "$Z18")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
REPLY=$(ctl interact "$X18" "$Y" "$Z18" 2>&1) || { echo "  click reply: $REPLY" >&2; fail "the mega spruce bone-meal click failed"; }
echo "  click reply: $REPLY"
ctl wait 3
MS_BASE=$(block_at "$X18" "$Y" "$Z18")
echo "the mega spruce sapling's cell: $MS_BASE"
[ "$MS_BASE" = "$MEGA_SPRUCE_BRANCH" ] || fail "after the bone meal the mega spruce cell is '$MS_BASE', not $MEGA_SPRUCE_BRANCH"
[ "$(species_of "$X18" "$Y" "$Z18")" = mega_spruce ] || fail "the growing mega spruce reads species '$(species_of "$X18" "$Y" "$Z18")'"
MS_FIRST=$(blocks_of "$X18" "$Y" "$Z18")
MS_RISING=0
for _ in 1 2 3 4 5 6; do
    ctl wait 20 >/dev/null
    MS_NOW=$(blocks_of "$X18" "$Y" "$Z18")
    [ -n "$MS_NOW" ] || fail "the mega spruce readout vanished mid-growth"
    [ "$MS_NOW" -gt "$MS_FIRST" ] && MS_RISING=1 && break
done
echo "the mega spruce grows: blocks $MS_FIRST -> $MS_NOW"
[ "$MS_RISING" = 1 ] || fail "the mega spruce did not grow in 120 ticks (blocks stayed $MS_FIRST)"

# The cross-species differential, in one run: each species reads its own id and no
# species' branch block appears in another's trunk column (warped + crimson partners).
echo "the three species read back: warped=$(species_of "$X12" "$Y" "$Z12") crimson=$(species_of "$X11" "$Y" "$Z11") mega_spruce=$(species_of "$X18" "$Y" "$Z18")"
[ "$(species_of "$X12" "$Y" "$Z12")" = warped ] || fail "the warped reads species '$(species_of "$X12" "$Y" "$Z12")' after the mega spruce grew"
[ "$(species_of "$X11" "$Y" "$Z11")" = crimson ] || fail "the crimson reads species '$(species_of "$X11" "$Y" "$Z11")' after the mega spruce grew"
[ "$(species_of "$X18" "$Y" "$Z18")" = mega_spruce ] || fail "the mega spruce reads species '$(species_of "$X18" "$Y" "$Z18")'"
[ "$(count_blocks "$X12" "$Y" "$Z12" "$X12" "$((Y+4))" "$Z12" "$MEGA_SPRUCE_BRANCH")" = 0 ] \
    || fail "a mega spruce block appeared in the warped's tree"
[ "$(count_blocks "$X11" "$Y" "$Z11" "$X11" "$((Y+4))" "$Z11" "$MEGA_SPRUCE_BRANCH")" = 0 ] \
    || fail "a mega spruce block appeared in the crimson's tree"
[ "$(count_blocks "$X18" "$Y" "$Z18" "$X18" "$((Y+4))" "$Z18" "$WARPED_BRANCH")" = 0 ] \
    || fail "a warped block appeared in the mega spruce's tree"
[ "$(count_blocks "$X18" "$Y" "$Z18" "$X18" "$((Y+4))" "$Z18" "$CRIMSON_BRANCH")" = 0 ] \
    || fail "a crimson block appeared in the mega spruce's tree"

# ---------------------------------------------------------------------------
# 6p. a seventeenth species: mega jungle, with the warped and the crimson as differentials
# ---------------------------------------------------------------------------
say "a seventeenth species: the mega jungle, beside the warped and the crimson"
X19=$((PX - 6)); Z19=$((PZ))
# Stand diagonally by the mega jungle: its branches are cardinal and reach 2, its canopy
# ring reaches Manhattan 3, so a diagonal 2/2 spot can never be written into. `goto`
# walks in short verified hops so a refused jump cannot leave the player elsewhere.
goto "$((X19 + 2))" "$((Z19 + 2))"
ctl command "item replace entity @s hotbar.0 with $MEGA_JUNGLE_SEED 4" >/dev/null || true
ctl select 1 >/dev/null || fail "cannot select the mega jungle seed's slot"
ctl wait 2
[ "$(held_item)" = "$MEGA_JUNGLE_SEED" ] || fail "the held item is '$(held_item)', not the mega jungle seed"
MJ_SEEDS=$(count_item "$MEGA_JUNGLE_SEED")
echo "mega jungle seeds in the inventory: $MJ_SEEDS"
[ "$MJ_SEEDS" -ge 1 ] || fail "the mega jungle seed ($MEGA_JUNGLE_SEED) is not in this game"
ctl look-at-block "$X19" 101 "$Z19" up >/dev/null || true
ctl interact "$X19" 101 "$Z19" up >/dev/null || fail "the mega jungle seed click failed"
ctl wait 3
MJ_PLANTED=$(block_at "$X19" "$Y" "$Z19")
echo "block above the grass: $MJ_PLANTED"
planted "$MJ_PLANTED" "$MEGA_JUNGLE_SAPLING" "$MEGA_JUNGLE_BRANCH" || fail "the mega jungle seed planted '$MJ_PLANTED', not $MEGA_JUNGLE_SAPLING"
[ "$(species_of "$X19" "$Y" "$Z19")" = mega_jungle ] || fail "a fresh mega jungle sapling reads species '$(species_of "$X19" "$Y" "$Z19")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
REPLY=$(ctl interact "$X19" "$Y" "$Z19" 2>&1) || { echo "  click reply: $REPLY" >&2; fail "the mega jungle bone-meal click failed"; }
echo "  click reply: $REPLY"
ctl wait 3
MJ_BASE=$(block_at "$X19" "$Y" "$Z19")
echo "the mega jungle sapling's cell: $MJ_BASE"
[ "$MJ_BASE" = "$MEGA_JUNGLE_BRANCH" ] || fail "after the bone meal the mega jungle cell is '$MJ_BASE', not $MEGA_JUNGLE_BRANCH"
[ "$(species_of "$X19" "$Y" "$Z19")" = mega_jungle ] || fail "the growing mega jungle reads species '$(species_of "$X19" "$Y" "$Z19")'"
MJ_FIRST=$(blocks_of "$X19" "$Y" "$Z19")
MJ_RISING=0
for _ in 1 2 3 4 5 6; do
    ctl wait 20 >/dev/null
    MJ_NOW=$(blocks_of "$X19" "$Y" "$Z19")
    [ -n "$MJ_NOW" ] || fail "the mega jungle readout vanished mid-growth"
    [ "$MJ_NOW" -gt "$MJ_FIRST" ] && MJ_RISING=1 && break
done
echo "the mega jungle grows: blocks $MJ_FIRST -> $MJ_NOW"
[ "$MJ_RISING" = 1 ] || fail "the mega jungle did not grow in 120 ticks (blocks stayed $MJ_FIRST)"

# The cross-species differential, in one run: each species reads its own id and no
# species' branch block appears in another's trunk column (warped + crimson partners).
echo "the three species read back: warped=$(species_of "$X12" "$Y" "$Z12") crimson=$(species_of "$X11" "$Y" "$Z11") mega_jungle=$(species_of "$X19" "$Y" "$Z19")"
[ "$(species_of "$X12" "$Y" "$Z12")" = warped ] || fail "the warped reads species '$(species_of "$X12" "$Y" "$Z12")' after the mega jungle grew"
[ "$(species_of "$X11" "$Y" "$Z11")" = crimson ] || fail "the crimson reads species '$(species_of "$X11" "$Y" "$Z11")' after the mega jungle grew"
[ "$(species_of "$X19" "$Y" "$Z19")" = mega_jungle ] || fail "the mega jungle reads species '$(species_of "$X19" "$Y" "$Z19")'"
[ "$(count_blocks "$X12" "$Y" "$Z12" "$X12" "$((Y+4))" "$Z12" "$MEGA_JUNGLE_BRANCH")" = 0 ] \
    || fail "a mega jungle block appeared in the warped's tree"
[ "$(count_blocks "$X11" "$Y" "$Z11" "$X11" "$((Y+4))" "$Z11" "$MEGA_JUNGLE_BRANCH")" = 0 ] \
    || fail "a mega jungle block appeared in the crimson's tree"
[ "$(count_blocks "$X19" "$Y" "$Z19" "$X19" "$((Y+4))" "$Z19" "$WARPED_BRANCH")" = 0 ] \
    || fail "a warped block appeared in the mega jungle's tree"
[ "$(count_blocks "$X19" "$Y" "$Z19" "$X19" "$((Y+4))" "$Z19" "$CRIMSON_BRANCH")" = 0 ] \
    || fail "a crimson block appeared in the mega jungle's tree"

# ---------------------------------------------------------------------------
# 6q. an eighteenth species: mega crimson, with the warped and the crimson as differentials
# ---------------------------------------------------------------------------
say "an eighteenth species: the mega crimson, beside the warped and the crimson"
X20=$((PX - 3)); Z20=$((PZ + 4))
# Stand diagonally by the mega crimson: its branches are cardinal and reach 2, its canopy
# ring reaches Manhattan 3, so a diagonal 2/2 spot can never be written into. `goto`
# walks in short verified hops so a refused jump cannot leave the player elsewhere.
goto "$((X20 + 2))" "$((Z20 + 2))"
ctl command "item replace entity @s hotbar.0 with $MEGA_CRIMSON_SEED 4" >/dev/null || true
ctl select 1 >/dev/null || fail "cannot select the mega crimson seed's slot"
ctl wait 2
[ "$(held_item)" = "$MEGA_CRIMSON_SEED" ] || fail "the held item is '$(held_item)', not the mega crimson seed"
MC_SEEDS=$(count_item "$MEGA_CRIMSON_SEED")
echo "mega crimson seeds in the inventory: $MC_SEEDS"
[ "$MC_SEEDS" -ge 1 ] || fail "the mega crimson seed ($MEGA_CRIMSON_SEED) is not in this game"
ctl look-at-block "$X20" 101 "$Z20" up >/dev/null || true
ctl interact "$X20" 101 "$Z20" up >/dev/null || fail "the mega crimson seed click failed"
ctl wait 3
MC_PLANTED=$(block_at "$X20" "$Y" "$Z20")
echo "block above the grass: $MC_PLANTED"
planted "$MC_PLANTED" "$MEGA_CRIMSON_SAPLING" "$MEGA_CRIMSON_BRANCH" || fail "the mega crimson seed planted '$MC_PLANTED', not $MEGA_CRIMSON_SAPLING"
[ "$(species_of "$X20" "$Y" "$Z20")" = mega_crimson ] || fail "a fresh mega crimson sapling reads species '$(species_of "$X20" "$Y" "$Z20")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
REPLY=$(ctl interact "$X20" "$Y" "$Z20" 2>&1) || { echo "  click reply: $REPLY" >&2; fail "the mega crimson bone-meal click failed"; }
echo "  click reply: $REPLY"
ctl wait 3
MC_BASE=$(block_at "$X20" "$Y" "$Z20")
echo "the mega crimson sapling's cell: $MC_BASE"
[ "$MC_BASE" = "$MEGA_CRIMSON_BRANCH" ] || fail "after the bone meal the mega crimson cell is '$MC_BASE', not $MEGA_CRIMSON_BRANCH"
[ "$(species_of "$X20" "$Y" "$Z20")" = mega_crimson ] || fail "the growing mega crimson reads species '$(species_of "$X20" "$Y" "$Z20")'"
MC_FIRST=$(blocks_of "$X20" "$Y" "$Z20")
MC_RISING=0
for _ in 1 2 3 4 5 6; do
    ctl wait 20 >/dev/null
    MC_NOW=$(blocks_of "$X20" "$Y" "$Z20")
    [ -n "$MC_NOW" ] || fail "the mega crimson readout vanished mid-growth"
    [ "$MC_NOW" -gt "$MC_FIRST" ] && MC_RISING=1 && break
done
echo "the mega crimson grows: blocks $MC_FIRST -> $MC_NOW"
[ "$MC_RISING" = 1 ] || fail "the mega crimson did not grow in 120 ticks (blocks stayed $MC_FIRST)"

# The cross-species differential, in one run: each species reads its own id and no
# species' branch block appears in another's trunk column (warped + crimson partners).
echo "the three species read back: warped=$(species_of "$X12" "$Y" "$Z12") crimson=$(species_of "$X11" "$Y" "$Z11") mega_crimson=$(species_of "$X20" "$Y" "$Z20")"
[ "$(species_of "$X12" "$Y" "$Z12")" = warped ] || fail "the warped reads species '$(species_of "$X12" "$Y" "$Z12")' after the mega crimson grew"
[ "$(species_of "$X11" "$Y" "$Z11")" = crimson ] || fail "the crimson reads species '$(species_of "$X11" "$Y" "$Z11")' after the mega crimson grew"
[ "$(species_of "$X20" "$Y" "$Z20")" = mega_crimson ] || fail "the mega crimson reads species '$(species_of "$X20" "$Y" "$Z20")'"
[ "$(count_blocks "$X12" "$Y" "$Z12" "$X12" "$((Y+4))" "$Z12" "$MEGA_CRIMSON_BRANCH")" = 0 ] \
    || fail "a mega crimson block appeared in the warped's tree"
[ "$(count_blocks "$X11" "$Y" "$Z11" "$X11" "$((Y+4))" "$Z11" "$MEGA_CRIMSON_BRANCH")" = 0 ] \
    || fail "a mega crimson block appeared in the crimson's tree"
[ "$(count_blocks "$X20" "$Y" "$Z20" "$X20" "$((Y+4))" "$Z20" "$WARPED_BRANCH")" = 0 ] \
    || fail "a warped block appeared in the mega crimson's tree"
[ "$(count_blocks "$X20" "$Y" "$Z20" "$X20" "$((Y+4))" "$Z20" "$CRIMSON_BRANCH")" = 0 ] \
    || fail "a crimson block appeared in the mega crimson's tree"

# ---------------------------------------------------------------------------
# 6r. a nineteenth species: mega warped, with the warped and the crimson as differentials
# ---------------------------------------------------------------------------
say "a nineteenth species: the mega warped, beside the warped and the crimson"
X21=$((PX + 3)); Z21=$((PZ + 4))
# Stand diagonally by the mega warped: its branches are cardinal and reach 2, its canopy
# ring reaches Manhattan 3, so a diagonal 2/2 spot can never be written into. `goto`
# walks in short verified hops so a refused jump cannot leave the player elsewhere.
goto "$((X21 + 2))" "$((Z21 + 2))"
ctl command "item replace entity @s hotbar.0 with $MEGA_WARPED_SEED 4" >/dev/null || true
ctl select 1 >/dev/null || fail "cannot select the mega warped seed's slot"
ctl wait 2
[ "$(held_item)" = "$MEGA_WARPED_SEED" ] || fail "the held item is '$(held_item)', not the mega warped seed"
MW_SEEDS=$(count_item "$MEGA_WARPED_SEED")
echo "mega warped seeds in the inventory: $MW_SEEDS"
[ "$MW_SEEDS" -ge 1 ] || fail "the mega warped seed ($MEGA_WARPED_SEED) is not in this game"
ctl look-at-block "$X21" 101 "$Z21" up >/dev/null || true
ctl interact "$X21" 101 "$Z21" up >/dev/null || fail "the mega warped seed click failed"
ctl wait 3
MW_PLANTED=$(block_at "$X21" "$Y" "$Z21")
echo "block above the grass: $MW_PLANTED"
planted "$MW_PLANTED" "$MEGA_WARPED_SAPLING" "$MEGA_WARPED_BRANCH" || fail "the mega warped seed planted '$MW_PLANTED', not $MEGA_WARPED_SAPLING"
[ "$(species_of "$X21" "$Y" "$Z21")" = mega_warped ] || fail "a fresh mega warped sapling reads species '$(species_of "$X21" "$Y" "$Z21")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
REPLY=$(ctl interact "$X21" "$Y" "$Z21" 2>&1) || { echo "  click reply: $REPLY" >&2; fail "the mega warped bone-meal click failed"; }
echo "  click reply: $REPLY"
ctl wait 3
MW_BASE=$(block_at "$X21" "$Y" "$Z21")
echo "the mega warped sapling's cell: $MW_BASE"
[ "$MW_BASE" = "$MEGA_WARPED_BRANCH" ] || fail "after the bone meal the mega warped cell is '$MW_BASE', not $MEGA_WARPED_BRANCH"
[ "$(species_of "$X21" "$Y" "$Z21")" = mega_warped ] || fail "the growing mega warped reads species '$(species_of "$X21" "$Y" "$Z21")'"
MW_FIRST=$(blocks_of "$X21" "$Y" "$Z21")
MW_RISING=0
for _ in 1 2 3 4 5 6; do
    ctl wait 20 >/dev/null
    MW_NOW=$(blocks_of "$X21" "$Y" "$Z21")
    [ -n "$MW_NOW" ] || fail "the mega warped readout vanished mid-growth"
    [ "$MW_NOW" -gt "$MW_FIRST" ] && MW_RISING=1 && break
done
echo "the mega warped grows: blocks $MW_FIRST -> $MW_NOW"
[ "$MW_RISING" = 1 ] || fail "the mega warped did not grow in 120 ticks (blocks stayed $MW_FIRST)"

# The cross-species differential, in one run: each species reads its own id and no
# species' branch block appears in another's trunk column (warped + crimson partners).
echo "the three species read back: warped=$(species_of "$X12" "$Y" "$Z12") crimson=$(species_of "$X11" "$Y" "$Z11") mega_warped=$(species_of "$X21" "$Y" "$Z21")"
[ "$(species_of "$X12" "$Y" "$Z12")" = warped ] || fail "the warped reads species '$(species_of "$X12" "$Y" "$Z12")' after the mega warped grew"
[ "$(species_of "$X11" "$Y" "$Z11")" = crimson ] || fail "the crimson reads species '$(species_of "$X11" "$Y" "$Z11")' after the mega warped grew"
[ "$(species_of "$X21" "$Y" "$Z21")" = mega_warped ] || fail "the mega warped reads species '$(species_of "$X21" "$Y" "$Z21")'"
[ "$(count_blocks "$X12" "$Y" "$Z12" "$X12" "$((Y+4))" "$Z12" "$MEGA_WARPED_BRANCH")" = 0 ] \
    || fail "a mega warped block appeared in the warped's tree"
[ "$(count_blocks "$X11" "$Y" "$Z11" "$X11" "$((Y+4))" "$Z11" "$MEGA_WARPED_BRANCH")" = 0 ] \
    || fail "a mega warped block appeared in the crimson's tree"
[ "$(count_blocks "$X21" "$Y" "$Z21" "$X21" "$((Y+4))" "$Z21" "$WARPED_BRANCH")" = 0 ] \
    || fail "a warped block appeared in the mega warped's tree"
[ "$(count_blocks "$X21" "$Y" "$Z21" "$X21" "$((Y+4))" "$Z21" "$CRIMSON_BRANCH")" = 0 ] \
    || fail "a crimson block appeared in the mega warped's tree"

# ---------------------------------------------------------------------------
# 6s. a sapling on rooty soil grows there and leaves the soil rooted
# ---------------------------------------------------------------------------
say "a sapling on rooty soil grows there and leaves the soil rooted"
X22=$((PX + 8)); Z22=$((PZ + 8))
ctl command "setblock $X22 101 $Z22 dynamictrees:rooty_grass_block" >/dev/null
ctl wait 2
R_SOIL_BEFORE=$(block_at "$X22" 101 "$Z22")
echo "the rooty soil placed: $R_SOIL_BEFORE"
[ "$R_SOIL_BEFORE" = "dynamictrees:rooty_grass_block" ] || fail "the rooty grass block did not stand ('$R_SOIL_BEFORE')"
goto "$((X22 - 2))" "$Z22"
ctl command "item replace entity @s hotbar.0 with $BIRCH_SEED 4" >/dev/null || true
ctl select 1 >/dev/null || fail "cannot select the birch seed's slot"
ctl wait 2
[ "$(held_item)" = "$BIRCH_SEED" ] || fail "the held item is '$(held_item)', not the birch seed"
ctl look-at-block "$X22" 101 "$Z22" up >/dev/null || true
ctl interact "$X22" 101 "$Z22" up >/dev/null || fail "the birch seed click on rooty soil failed"
ctl wait 3
R_PLANTED=$(block_at "$X22" "$Y" "$Z22")
echo "block above the rooty soil: $R_PLANTED"
planted "$R_PLANTED" "$BIRCH_SAPLING" "$BIRCH_BRANCH" || fail "the birch seed on rooty soil planted '$R_PLANTED', not $BIRCH_SAPLING"
ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
REPLY=$(ctl interact "$X22" "$Y" "$Z22" 2>&1) || { echo "  click reply: $REPLY" >&2; fail "the rooty birch bone-meal click failed"; }
echo "  click reply: $REPLY"
ctl wait 3
R_BASE=$(block_at "$X22" "$Y" "$Z22")
echo "the rooty sapling's cell: $R_BASE"
[ "$R_BASE" = "$BIRCH_BRANCH" ] || fail "after the bone meal the rooty cell is '$R_BASE', not $BIRCH_BRANCH"
R_SOIL_AFTER=$(block_at "$X22" 101 "$Z22")
echo "soil after the rooty sprout: $R_SOIL_AFTER"
[ "$R_SOIL_AFTER" = "dynamictrees:rooty_grass_block" ] || fail "the rooty soil changed to '$R_SOIL_AFTER'"
R_BLOCKS=$(blocks_of "$X22" "$Y" "$Z22")
echo "the rooty birch has $R_BLOCKS blocks"
[ "$R_BLOCKS" -ge 1 ] || fail "the birch on rooty soil placed no blocks"

# ---------------------------------------------------------------------------
# 7. a sapling left alone grows from its own random tick
# ---------------------------------------------------------------------------
say "a sapling left alone grows from its own random tick (no bone meal)"
ctl command "setblock $X2 $Y $Z2 $SAPLING" >/dev/null
ctl wait 2
[ "$(block_at "$X2" "$Y" "$Z2")" = "$SAPLING" ] || fail "the second sapling did not stand"
STAGE=$(stage_of "$X2" "$Y" "$Z2")
[ -n "$STAGE" ] || fail "a setblock sapling is not registered (no readout)"
# A random tick can advance the fresh sapling between the two reads; a sapling
# still standing must read stage=sapling, and an already-advanced one is stronger.
if [ "$(block_at "$X2" "$Y" "$Z2")" = "$SAPLING" ] && [ "$STAGE" != sapling ]; then
    fail "a standing sapling reads stage '$STAGE'"
fi
echo "the setblock sapling reads stage '$STAGE'"
ctl command "gamerule random_tick_speed 40" >/dev/null
SPROUTED=0
for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
    ctl wait 20 >/dev/null
    STAGE=$(stage_of "$X2" "$Y" "$Z2")
    if [ "$STAGE" != sapling ] && [ -n "$STAGE" ]; then SPROUTED=1; break; fi
done
ctl command "gamerule random_tick_speed 3" >/dev/null
echo "the random-ticked sapling reached stage '$(stage_of "$X2" "$Y" "$Z2")'"
[ "$SPROUTED" = 1 ] || fail "the sapling never grew from its own random tick in 400 ticks"
# The advanced block is the oak's own tree, not a neighbour's branch growing over it.
[ "$(species_of "$X2" "$Y" "$Z2")" = oak ] \
    || fail "the random-ticked sapling reads species '$(species_of "$X2" "$Y" "$Z2")', not oak"

# ---------------------------------------------------------------------------
# 8. a frame of the oak's rooted soil, for the visual check
# ---------------------------------------------------------------------------
# The launch is --offscreen, so a screenshot renders; the hosted workflow sets
# SHOT_DIR and exports e2e-shots/ as an artifact. Taken after every main
# assertion passed, inside this same default leg.
if [ -n "${SHOT_DIR:-}" ]; then
    say "a frame of the oak's rooty soil"
    mkdir -p "$SHOT_DIR"
    # Stand diagonally by the oak (2/2): its branch and canopy cells never reach it.
    goto "$((X1 + 2))" "$((Z1 + 2))"
    ctl wait 5 >/dev/null
    ctl look-at-block "$X1" 101 "$Z1" up >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
    ctl screenshot "$SHOT_DIR/rooty_oak.png" >/dev/null || echo "  screenshot failed" >&2
    say "a frame of the undergrowth feature"
    goto "$((X23 + 2))" "$((Z23 + 2))"
    ctl wait 5 >/dev/null
    ctl look-at-block "$X23" 102 "$Z23" up >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
    ctl screenshot "$SHOT_DIR/undergrowth.png" >/dev/null || echo "  screenshot failed" >&2
    say "a frame of the huge mushroom"
    goto "$((X26 + 2))" "$((PZ + 8))"
    ctl wait 5 >/dev/null
    ctl look-at-block "$X26" 103 "$Z26" up >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
    ctl screenshot "$SHOT_DIR/huge_mushroom.png" >/dev/null || echo "  screenshot failed" >&2
fi

echo "PASS: the dendro potions brew at a brewing stand and act on the rooty soil's fertility (a biochar agent is inert and unspent, a freshly grown oak reads fertility=15/15, a depletion agent empties it to 0/15 and freezes the steps for 40 ticks while a control oak grows and leaves a glass bottle, a mega agent re-species a spruce and is refused on an oak, a growth agent refills it to 15/15 and forces pulses with one point drawn per eight growths, a wrong base is refused and the harvest agent has no recipe); the acorn plants an oak sapling on soil and refuses stone; a bone-meal click sprouts it; it grows through sprout -> trunk -> branches -> canopy -> mature with a strictly rising block count; the finished tree is $TREE_BRANCH branch blocks and $TREE_LEAVES leaves with no sapling left; a birch plants from its own seed and grows its own branch blocks; the birch record survives a quit and relaunch and growth resumes; an acacia plants from its own seed, grows its own branch blocks and reads back species=acacia while the oak keeps species=oak and the birch keeps species=birch with no cross-species block; a cherry plants from its own seed, grows its own branch blocks and reads back species=cherry while the acacia keeps species=acacia and the oak keeps species=oak with no cross-species block; a spruce plants from its own seed, grows its own branch blocks and reads back species=spruce while the cherry keeps species=cherry and the acacia keeps species=acacia with no cross-species block; a dark oak plants from its own seed, grows its own branch blocks and reads back species=dark_oak while the spruce keeps species=spruce and the cherry keeps species=cherry with no cross-species block; a jungle plants from its own seed, grows its own branch blocks and reads back species=jungle while the dark oak keeps species=dark_oak and the spruce keeps species=spruce with no cross-species block; a mangrove plants from its own seed, grows its own branch blocks and reads back species=mangrove while the jungle keeps species=jungle and the dark oak keeps species=dark_oak with no cross-species block; a crimson plants from its own seed, grows its own branch blocks and reads back species=crimson while the mangrove keeps species=mangrove and the jungle keeps species=jungle with no cross-species block; a warped plants from its own seed, grows its own branch blocks and reads back species=warped while the crimson keeps species=crimson and the mangrove keeps species=mangrove with no cross-species block; an azalea plants from its own seed, grows its own branch blocks and reads back species=azalea while the warped keeps species=warped and the crimson keeps species=crimson with no cross-species block; an apple oak plants from its own seed, grows its own branch blocks and reads back species=apple_oak while the warped keeps species=warped and the crimson keeps species=crimson with no cross-species block; a cocoa plants from its own seed, grows its own branch blocks and reads back species=cocoa while the warped keeps species=warped and the crimson keeps species=crimson with no cross-species block; a swamp oak plants from its own seed, grows its own branch blocks and reads back species=swamp_oak while the warped keeps species=warped and the crimson keeps species=crimson with no cross-species block; a tall birch plants from its own seed, grows its own branch blocks and reads back species=tall_birch while the warped keeps species=warped and the crimson keeps species=crimson with no cross-species block; a mega spruce plants from its own seed, grows its own branch blocks and reads back species=mega_spruce while the warped keeps species=warped and the crimson keeps species=crimson with no cross-species block; a mega jungle plants from its own seed, grows its own branch blocks and reads back species=mega_jungle while the warped keeps species=warped and the crimson keeps species=crimson with no cross-species block; a mega crimson plants from its own seed, grows its own branch blocks and reads back species=mega_crimson while the warped keeps species=warped and the crimson keeps species=crimson with no cross-species block; a mega warped plants from its own seed, grows its own branch blocks and reads back species=mega_warped while the warped keeps species=warped and the crimson keeps species=crimson with no cross-species block; a sprouted tree roots its soil (the grass under the oak becomes dynamictrees:rooty_grass_block, and a fresh sapling leaves it minecraft:grass_block) and a sapling grown on rooty soil keeps it rooted; a chopped oak's rooty soil decays back to grass on the next pulse while an untouched oak keeps its rooty soil; a sapling left alone grows from its own random tick; four spruce seeds in the 2x2 grid craft one mega spruce seed and are consumed, while four oak seeds and three spruce seeds craft nothing; the undergrowth feature places a tiny oak undergrowth tree on grass (one oak branch and a cap of oak undergrowth leaves) and its jungle twin places jungle undergrowth leaves, while the same feature on stone places nothing, the leaves read as #minecraft:leaves and the trunk as #minecraft:logs, and shearing the leaves drops oak leaves; the huge mushroom feature places a stem column and a cap on grass and nothing on stone; dirt over a bucket crafts the dirt bucket, which converts an acorn to the oak's primitive sapling and back with the acorn consumed and the bucket returned (a stick converts nothing), and emptying it on the ground places dirt and leaves a bucket"
