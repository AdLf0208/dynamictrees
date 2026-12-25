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
#  36. the no-record decayer: a rooty soil with no tree above it decays to its
#      primitive from its own random tick (upstream's SoilBlock.updateTree),
#      while the rooty soil under a living oak is kept.
#  37. rooty water: the last rooty block is carried, and placed in a water pool
#      it reads back as dynamictrees:rooty_water.
#  38. the falling tree: chopping a branch of a grown oak fells the whole tree
#      into a dynamictrees:falling_tree entity - the tree's blocks are gone at
#      once but its drops are NOT (the entity carries them), and they appear
#      when it lands after 60 ticks; an untouched oak beside it keeps its trunk,
#      and the same axe on oak planks breaks them at once.
#  39. the crush: the fall hurts the cow standing beside the trunk with the
#      jar's own dynamictrees:falling_tree damage type, and the cow eight
#      blocks away (outside the fall's reach) keeps its health.
#  40. the fall's sounds: the client hears the jar's start event at the chop and
#      its end event (and the water splash) at the landing; every event of the
#      carried sounds.json resolves through /playsound and an unknown one does not.
#  41. the apple oak's fruit: a mature apple oak's plan ends with a
#      dynamictrees:apple under a leaf; its random tick grows it 0 -> 3 with the
#      jar's 0.2 chance per tick; a ripe fruit drops an apple when broken or
#      hand-harvested, an unripe one drops nothing.
#  42. the harvest agent's fruit effect: given the harvest agent (the jar's
#      inactive potion type) on a tree, it re-places a harvested fruit at the
#      plan's site and ripens a young one with its forced growth pulses.
#  43. branch stripping: an axe on a placed oak branch turns the cell into
#      dynamictrees:stripped_oak_branch and wears the axe by exactly one; an
#      empty hand and a stick leave the branch; the apple oak's stripped base
#      is still its branch, so its record survives a pulse; the stripped branch
#      is in #dynamictrees:stripped_branches_that_burn and drops its stripped log.
#  44. the leaves' seed drop: a leaves cell whose seed-entry roll passes drops
#      its species' seed and a refused one drops none (the readout names both);
#      the apple oak's leaves (its seed is in its fruit) and the cocoa's (the
#      jar's drop_seeds false) always refuse.
#  45. the voluntary seed drops: a grown oak drops its seed on the ground by
#      itself on a passing pulse and none on a refused one; a young tree drops
#      none on the way. The roll is deterministic (the tree's seed and the
#      pulse), so the readout names the next passing and refusing pulse and the
#      harness waits for each instead of guessing.
#  46. the leaves' age-decay: a leaves cell beside its branch reads branch
#      distance 1 and hydro 4, and a grid of isolated dynamic cells under
#      random_tick_speed 1000 loses at least one to the jar's 1-in-100 age in
#      200 ticks while the supported cell stays; a vanilla
#      oak_leaves[distance=7] differential decays in the same window.
#  47. the branch radius: a placed oak branch reads its radius state back
#      (ctl block and the readout), and a leaves cell beside a radius-4 branch
#      reads hydro 0 and ages to air in a grid while the same cell beside a
#      radius-1 twig reads hydro 4 and stays (the jar's getCellForBranch
#      answers from the primary thickness only).
#
# SELFTEST=1 asserts that the axe left the branch unstripped (it stripped it),
# that the depleted oak grew, that four oak seeds crafted a
# mega seed, that the first sample after the bone meal is already `mature`,
# that the undergrowth feature placed a tree on stone, that the huge mushroom
# feature placed a mushroom on stone, that a dirt bucket with a stick crafted
# a seed, that the copied birch pasted the oak, that an abandoned rooty soil
# stayed rooty, that rooty water read back as water, that the chopped oak's
# soil stayed rooty, that the unknown sound resolved, that the felled tree
# dropped its payload at once, that a hash-refused fruit tip bore a fruit,
# that the harvest agent left the fruit site
# empty, that an unripe fruit dropped an apple and that the cow beside it kept
# its health, that a refused leaves cell dropped a seed, that a refused
# voluntary pulse dropped a seed, that the branch-supported leaves cell decayed,
# that the twig-supported leaves cell decayed; none is true, so the run
# must fail (exit 1) - the potion,
# crafting, growth, feature, decayer, falling-tree, crush, sound, fruit,
# leaves and voluntary-drop assertions are alive.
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

# One retry for a failed `interact`: a just-walked player can be a tick behind the
# server's reach check. A failed interact had no effect, so a retry is safe; the
# caller still sees the final exit status and reply.
ctl() {
    "$CTL" --socket "$SOCK" "$@" && return 0
    local rc=$?
    if [ "${1:-}" = interact ]; then
        sleep 0.2
        "$CTL" --socket "$SOCK" "$@"
        return $?
    fi
    return $rc
}
fail() { echo "FAIL: $*" >&2; exit 1; }
say() { echo "== $* =="; }
count_item() { ctl inventory | jq -r --arg i "$1" '.counts[$i] // 0'; }
# The item entities of one item id near the player, their counts summed: a drop may
# still lie on the ground instead of being picked up.
count_ground() {
    ctl entities 24 minecraft:item | jq -r --arg i "$1" '[.entities[] | select(.kind == "item" and (.item.item // "") == $i) | .item.count] | add // 0'
}
block_at() { ctl block "$1" "$2" "$3" | jq -r '.block // "unknown"'; }
# The whole block state at a cell, as the game spells it (`dynamictrees:oak_branch[radius=4]`).
state_at() { ctl block "$1" "$2" "$3" | jq -r '.state // "unknown"'; }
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
# Teleport to a spot with server-authoritative /tp, then verify it landed. A long
# /tp is acknowledged by the server ("Teleported to ...") while the client can keep
# its old position for a long time (measured run 50630369242: 16 server tps, the
# state still read the old spot), so a failed try also moves the client side to the
# same spot (the server is already there and accepts the matching move) and, past
# half the tries, walks there in short hops that stream the chunks in. Every failed
# try prints its reply and the state.
teleport_to() { # x z
    local tries=0 px pz reply hop_x hop_z dx dz
    while [ $tries -lt 16 ]; do
        tries=$((tries + 1))
        if [ $tries -le 8 ]; then
            hop_x=$1; hop_z=$2
        else
            dx=$(( $1 - px )); dz=$(( $2 - pz ))
            dx=$(( dx > 8 ? 8 : dx < -8 ? -8 : dx ))
            dz=$(( dz > 8 ? 8 : dz < -8 ? -8 : dz ))
            hop_x=$(( px + dx )); hop_z=$(( pz + dz ))
        fi
        reply=$(ctl command "tp @s $hop_x.5 103 $hop_z.5" 2>&1)
        ctl wait 8 >/dev/null
        px=$(ctl state | jq -r '.player.position[0] | floor')
        pz=$(ctl state | jq -r '.player.position[2] | floor')
        if [ $((px - $1)) -le 2 ] && [ $((px - $1)) -ge -2 ] \
            && [ $((pz - $2)) -le 2 ] && [ $((pz - $2)) -ge -2 ]; then
            ctl wait 3 >/dev/null
            return 0
        fi
        echo "  teleport try $tries to $hop_x $hop_z: $reply (at $px $pz)"
        if [ $tries -le 8 ]; then
            # The client kept its old position: move it to where the server is.
            ctl tp "$1" 103 "$2" >/dev/null 2>&1 || true
            ctl wait 5 >/dev/null
            px=$(ctl state | jq -r '.player.position[0] | floor')
            pz=$(ctl state | jq -r '.player.position[2] | floor')
            if [ $((px - $1)) -le 2 ] && [ $((px - $1)) -ge -2 ] \
                && [ $((pz - $2)) -le 2 ] && [ $((pz - $2)) -ge -2 ]; then
                ctl wait 3 >/dev/null
                return 0
            fi
            echo "  after the client tp: at $px $pz"
        fi
    done
    ctl state >&2 || true
    fail "could not teleport to $1 $2 (at $px $pz)"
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
# One field of a tree readout by its name (`pulse`, `vol_pass`): the value, or empty.
tree_field() { # x y z field
    info "$1" "$2" "$3" | sed -n "s/.*$4=\([^ ]*\).*/\1/p"
}
# Wait (in one chunk per try) until the tree's pulse counter reaches `target`:
# the voluntary readout names the pulse to wait for, so the harness never guesses.
wait_pulse() { # x y z target
    local p
    for _ in $(seq 1 40); do
        p=$(tree_field "$1" "$2" "$3" pulse)
        [ -n "$p" ] || return 1
        [ "$p" -ge "$4" ] && return 0
        ctl wait $(( ($4 - p) * 20 )) >/dev/null
    done
    return 1
}
stage_of() { info "$1" "$2" "$3" | sed -n 's/.*stage=\([a-z]*\).*/\1/p'; }
blocks_of() { info "$1" "$2" "$3" | sed -n 's/.*blocks=\([0-9][0-9]*\).*/\1/p'; }
steps_of() { info "$1" "$2" "$3" | sed -n 's/.*steps=\([0-9][0-9]*\)\/.*/\1/p'; }
plan_len_of() { info "$1" "$2" "$3" | sed -n 's/.*steps=[0-9][0-9]*\/\([0-9][0-9]*\).*/\1/p'; }
trunk_of() { info "$1" "$2" "$3" | sed -n 's/.*trunk=\([0-9][0-9]*\).*/\1/p'; }
branches_of() { info "$1" "$2" "$3" | sed -n 's/.*branches=\([0-9][0-9]*\).*/\1/p'; }
species_of() { info "$1" "$2" "$3" | sed -n 's/.*species=\([a-z_]*\).*/\1/p'; }
held_item() { ctl state | jq -r '.held.item // ""'; }
# The block state at a cell, as the game spells it (`dynamictrees:apple[age=0]`).
state_at() { ctl block "$1" "$2" "$3" | jq -r '.block // "unknown"'; }
# Whether the cell holds dynamictrees:apple at `age`, asked through the command
# parser (the block state predicate), the path a player's click resolves against.
has_age() { # x y z age
    ctl command "execute if block $1 $2 $3 dynamictrees:apple[age=$4] run say DT_AGE" \
        | grep -q DT_AGE
}
# The age of the fruit at a cell, empty when no age matches.
age_of() { # x y z
    local age
    for age in 0 1 2 3; do
        if has_age "$1" "$2" "$3" "$age"; then
            echo "$age"
            return 0
        fi
    done
    echo ""
}
# The fruit cell a tree's readout names (`x,y,z`, or none).
fruit_cell() { info "$1" "$2" "$3" | sed -n 's/.*fruit=\([^ ]*\).*/\1/p'; }
# Every fruit cell the tree placed, and every branch tip, as `x,y,z;...` (or none).
fruits_cells() { info "$1" "$2" "$3" | sed -n 's/.*fruits=\([^ ]*\).*/\1/p'; }
tips_cells() { info "$1" "$2" "$3" | sed -n 's/.*tips=\([^ ]*\).*/\1/p'; }
# The jar's fruit placement gate at a cell: CoordUtils.coordHashCode(pos, 0) & 3.
# The factors are the jar's first ready-made triple (4111, 271, 3067), the XOR is
# taken before the shift as Java's parentheses do, and the 16-bit mask does not
# change the low two bits. Bash's arithmetic is 64-bit: at these world
# coordinates no product wraps where Java's int would not.
coord_gate() { # x y z
    local hash=$(( ( $1 * 4111 ^ $2 * 271 ^ $3 * 3067 ) >> 1 ))
    echo $(( hash & 3 ))
}
# Put the player beside a block (server-authoritative), one cell north of it.
stand() { # x z
    ctl command "tp @s $1.5 102 $(( $2 - 1 )).5" >/dev/null
    ctl wait 2 >/dev/null
}

# Right-click the top face of the soil at (x, 101, z) with the held item: one
# retry with the reply kept on failure (a just-walked player can be a tick behind
# the server's reach check).
soil_click() { # x z label
    local x=$1 z=$2 label=$3 reply
    ctl look-at-block "$x" 101 "$z" up >/dev/null || true
    if ! reply=$(ctl interact "$x" 101 "$z" up 2>&1); then
        echo "  ${label} click reply: $reply; retrying once" >&2
        ctl wait 2 >/dev/null
        ctl look-at-block "$x" 101 "$z" up >/dev/null || true
        reply=$(ctl interact "$x" 101 "$z" up 2>&1) || fail "${label} click failed: $reply"
    fi
}

# Right-click the sapling at (x, Y, z) with the held bone meal: sets REPLY, one
# retry with the reply kept on failure.
meal_click() { # x z label
    local x=$1 z=$2 label=$3
    REPLY=$(ctl interact "$x" "$Y" "$z" 2>&1) || {
        echo "  ${label} bone-meal click reply: $REPLY; retrying once" >&2
        ctl wait 2 >/dev/null
        REPLY=$(ctl interact "$x" "$Y" "$z" 2>&1) || fail "the ${label} bone-meal click failed: $REPLY"
    }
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
soil_click "$X1" "$Z1" "acorn"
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
# 3a. voluntary seed drops: a grown tree drops its seed by itself on a passing
#     pulse, at the jar's voluntary chance, and none on a refused one. The roll
#     is deterministic (the tree's seed and the pulse), so the readout names
#     the next passing and refusing pulse and the harness waits for each.
# ---------------------------------------------------------------------------
say "a grown tree drops its seed on a passing voluntary pulse and none on a refused one"
# The phase's commands are traced into the log: a silent exit names its exact step.
set -x
# A spot of its own, far from every other tree: the item count below must see only
# this tree's drops, and no earlier phase reaches it. Its seed was chosen so the
# first passing pulse comes a few pulses after it matures (the readout names it
# anyway, so the harness never relies on that).
XV=$((PX)); ZV=$((PZ - 31))
# A platform of its own (the arena fill ends at PZ-8), built before the player
# goes there: the spot is inside the loaded view distance, so the fill answers,
# and the player never falls into the terrain below. A fill that changes nothing
# answers a failure, which is fine here.
ctl command "fill $((XV - 2)) 100 $((ZV - 2)) $((XV + 2)) 100 $((ZV + 2)) minecraft:stone" >/dev/null || true
ctl command "fill $((XV - 2)) 101 $((ZV - 2)) $((XV + 2)) 101 $((ZV + 2)) minecraft:grass_block" >/dev/null || true
ctl command "fill $((XV - 2)) 102 $((ZV - 2)) $((XV + 2)) 114 $((ZV + 2)) minecraft:air" >/dev/null || true
ctl wait 4
teleport_to "$XV" "$((ZV + 3))"
# An already-empty inventory makes `clear` answer a failure; that is fine here.
CLEAR_REPLY=$(ctl command "clear @s" 2>&1) || echo "  clear reply: $CLEAR_REPLY"
ctl command "item replace entity @s hotbar.0 with $SEED 4" >/dev/null || fail "cannot give the acorn"
ctl select 1 >/dev/null || fail "cannot select the acorn's slot"
ctl wait 2
[ "$(held_item)" = "$SEED" ] || fail "the held item is '$(held_item)', not the acorn"
ctl look-at-block "$XV" 101 "$ZV" up >/dev/null || true
ctl interact "$XV" 101 "$ZV" up >/dev/null || fail "the acorn click on the voluntary soil failed"
ctl wait 3
V_PLANTED=$(block_at "$XV" "$Y" "$ZV")
echo "block above the voluntary soil: $V_PLANTED"
planted "$V_PLANTED" "$SAPLING" "$BRANCH" || fail "the acorn planted '$V_PLANTED', not $SAPLING"
ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
V_REPLY=$(ctl interact "$XV" "$Y" "$ZV" 2>&1) || { echo "  click reply: $V_REPLY" >&2; fail "the voluntary sapling's bone-meal click failed"; }
echo "  click reply: $V_REPLY"
ctl wait 3
[ "$(block_at "$XV" "$Y" "$ZV")" = "$BRANCH" ] || fail "the voluntary sapling did not sprout"
# A young tree drops none: this tree's rolls all refuse while it grows.
V_YOUNG=$(( $(count_item "$SEED") + $(count_ground "$SEED") ))
for _ in $(seq 1 40); do
    [ "$(stage_of "$XV" "$Y" "$ZV")" = mature ] && break
    ctl wait 20 >/dev/null
done
[ "$(stage_of "$XV" "$Y" "$ZV")" = mature ] || fail "the voluntary oak did not mature"
V_GROWN=$(( $(count_item "$SEED") + $(count_ground "$SEED") ))
echo "seeds while the voluntary oak was young: $((V_GROWN - V_YOUNG))"
[ "$V_GROWN" = "$V_YOUNG" ] || fail "the young voluntary oak dropped a seed"
V_LINE=$(info "$XV" "$Y" "$ZV")
echo "readout: $V_LINE"
V_REFUSE=$(tree_field "$XV" "$Y" "$ZV" vol_refuse)
V_PASS=$(tree_field "$XV" "$Y" "$ZV" vol_pass)
V_CHANCE=$(tree_field "$XV" "$Y" "$ZV" vol_chance)
echo "  voluntary chance $V_CHANCE: next refuse pulse $V_REFUSE, next pass pulse $V_PASS"
[ -n "$V_REFUSE" ] && [ -n "$V_PASS" ] || fail "the readout names no voluntary pulses: '$V_LINE'"
[ "$V_REFUSE" -lt "$V_PASS" ] || fail "the voluntary readout has pass $V_PASS before refuse $V_REFUSE"
# The refused pulse drops nothing.
V_BEFORE=$(( $(count_item "$SEED") + $(count_ground "$SEED") ))
wait_pulse "$XV" "$Y" "$ZV" "$V_REFUSE" || fail "the voluntary oak never reached the refused pulse $V_REFUSE"
V_REFUSED=$(( $(count_item "$SEED") + $(count_ground "$SEED") ))
V_REFUSE_GAIN=$((V_REFUSED - V_BEFORE))
echo "  the refused voluntary pulse dropped: $V_REFUSE_GAIN oak seed(s)"
[ "$V_REFUSE_GAIN" -eq 0 ] || fail "the refused voluntary pulse dropped $V_REFUSE_GAIN oak seed(s)"
# The passing pulse drops the seed.
V_BEFORE=$(( $(count_item "$SEED") + $(count_ground "$SEED") ))
wait_pulse "$XV" "$Y" "$ZV" "$V_PASS" || fail "the voluntary oak never reached the passing pulse $V_PASS"
ctl wait 10 >/dev/null
V_AFTER=$(( $(count_item "$SEED") + $(count_ground "$SEED") ))
V_PASS_GAIN=$((V_AFTER - V_BEFORE))
echo "  the passing voluntary pulse dropped: $V_PASS_GAIN oak seed(s)"
[ "$V_PASS_GAIN" -ge 1 ] || fail "the passing voluntary pulse dropped no oak seed"
if [ -n "${SHOT_DIR:-}" ]; then
    say "a frame of the voluntary tree"
    mkdir -p "$SHOT_DIR"
    stand "$XV" "$((ZV + 2))"
    ctl look-at-block "$XV" 104 "$ZV" >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
    ctl screenshot "$SHOT_DIR/voluntary_drop.png" >/dev/null || echo "  screenshot failed" >&2
fi
# Clear the tree and its seed: the record prunes on the next pulse and the soil
# returns to grass, so no later phase sees it.
ctl command "fill $((XV - 2)) 102 $((ZV - 2)) $((XV + 2)) 114 $((ZV + 2)) minecraft:air" >/dev/null || true
ctl command "kill @e[type=minecraft:item]" >/dev/null || true
ctl wait 25 >/dev/null
ctl command "tp @s $PX.5 102 $((PZ + 3)).5" >/dev/null
ctl wait 4 >/dev/null

set +x
if [ "$SELFTEST" = 1 ]; then
    say "selftest: expect the refused voluntary pulse to have dropped a seed (must fail)"
    [ "$V_REFUSE_GAIN" -ge 1 ] || fail "SELFTEST: the refused voluntary pulse dropped no seed (selftest, must fail)"
    echo "SELFTEST unexpectedly saw a seed from a refused voluntary pulse"
fi

# ---------------------------------------------------------------------------
# 3b. the undergrowth feature: a tiny tree on soil, nothing on stone
# ---------------------------------------------------------------------------
say "the undergrowth feature: a tiny tree on grass, nothing on stone"
# No random tick while the bush is read: its cap leaf is placed at distance 7 (no
# neighbour update reaches it), so its first random tick would decay it.
ctl command "gamerule random_tick_speed 0" >/dev/null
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
ctl command "gamerule random_tick_speed 3" >/dev/null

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
ctl wait 2 >/dev/null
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
ctl wait 2 >/dev/null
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
soil_click "$X31" "$Z31" "dirt bucket"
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
soil_click "$X35" "$Z32" "staff"
ctl wait 3 >/dev/null
FRESH_PASTE=$(block_at "$X35" 102 "$Z32")
echo "a fresh staff pasted: $FRESH_PASTE"
[ "$FRESH_PASTE" = "$SAPLING" ] || fail "a fresh staff pasted '$FRESH_PASTE', not $SAPLING"
HAND_AFTER=$(held_item)
echo "the hand after the survival paste: '${HAND_AFTER}'"
[ "$HAND_AFTER" != "$STAFF" ] || fail "the survival paste left the staff in the hand"
# Clear the fresh staff's sapling: the birch paste below targets the grass face at
# the same block, and a block above it hides that face from `ctl interact`.
ctl command "setblock $X35 102 $Z32 minecraft:air" >/dev/null
ctl wait 2 >/dev/null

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
soil_click "$X36" "$Z32" "spruce paste"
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
soil_click "$X32" "$Z32" "acorn"
ctl wait 2 >/dev/null
stand "$X33" "$Z32"
ctl select 3 >/dev/null || fail "cannot select the birch seed"
BIRCH_CLICK=$(ctl interact "$X33" 101 "$Z32" up 2>&1) || {
    # One retry: a just-teleported player can be a tick behind the click's reach check.
    stand "$X33" "$Z32"
    ctl wait 2 >/dev/null
    BIRCH_CLICK=$(ctl interact "$X33" 101 "$Z32" up 2>&1) \
        || fail "the birch seed click failed: $BIRCH_CLICK"
}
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
soil_click "$X34" "$Z32" "staff paste"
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
BIRCH_PASTE=$(ctl interact "$X35" 101 "$Z32" up 2>&1) || {
    # One retry: a just-teleported player can be a tick behind the click's reach check.
    stand "$X35" "$Z32"
    ctl wait 2 >/dev/null
    BIRCH_PASTE=$(ctl interact "$X35" 101 "$Z32" up 2>&1) \
        || fail "the birch paste click failed: $BIRCH_PASTE"
}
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

# ---------------------------------------------------------------------------
# 3h. the no-record decayer: a rooty soil with no tree above it decays from its
#     own random tick (upstream's SoilBlock.updateTree), while the rooty soil
#     under a living oak is kept.
# ---------------------------------------------------------------------------
say "an abandoned rooty soil decays from its random tick, a living oak's rooty soil is kept"
ZA=$((Z38 + 4))
ctl command "fill $((XD - 1)) 100 $ZA $((XK + 1)) 100 $ZA minecraft:stone" >/dev/null
ctl command "fill $((XD - 1)) 101 $ZA $((XK + 1)) 101 $ZA minecraft:grass_block" >/dev/null
ctl command "fill $((XD - 1)) 102 $ZA $((XK + 1)) 114 $ZA minecraft:air" >/dev/null
ctl wait 2
ctl command "setblock $XD 101 $ZA dynamictrees:rooty_grass_block" >/dev/null
ctl wait 2
ABANDONED=$(block_at "$XD" 101 "$ZA")
echo "the abandoned rooty soil placed: $ABANDONED"
[ "$ABANDONED" = "dynamictrees:rooty_grass_block" ] || fail "the rooty soil did not place: '$ABANDONED'"
# The soil's own random tick decides: no tree stands above the $XD cell, and the
# $XK cell beside it is under the living oak.
ctl command "gamerule random_tick_speed 40" >/dev/null
for _ in $(seq 1 60); do
    ctl wait 20 >/dev/null
    ABANDONED=$(block_at "$XD" 101 "$ZA")
    [ "$ABANDONED" != "dynamictrees:rooty_grass_block" ] && break
done
KEPT_AFTER=$(block_at "$XK" 101 "$Z38")
echo "after random ticks: abandoned=$ABANDONED kept=$KEPT_AFTER"
[ "$ABANDONED" = "minecraft:grass_block" ] || fail "the abandoned rooty soil is '$ABANDONED', not minecraft:grass_block"
[ "$KEPT_AFTER" = "dynamictrees:rooty_grass_block" ] || fail "the living oak's rooty soil became '$KEPT_AFTER'"
ctl command "gamerule random_tick_speed 3" >/dev/null

# ---------------------------------------------------------------------------
# 3i. rooty water: the last rooty block, carried on the pin's water cross
# ---------------------------------------------------------------------------
say "rooty water is carried and reads back as its own block in a water pool"
ZW=$((Z38 + 8))
ctl command "fill $((XD - 1)) 100 $ZW $((XK + 1)) 100 $ZW minecraft:stone" >/dev/null
ctl command "fill $((XD - 1)) 101 $ZW $((XK + 1)) 103 $ZW minecraft:water" >/dev/null
ctl wait 2
# No random tick may decay it before the read: with water above, no tree stands on it.
ctl command "gamerule random_tick_speed 0" >/dev/null
ctl wait 1
ctl command "setblock $XD 101 $ZW dynamictrees:rooty_water" >/dev/null
ctl wait 2
ROOTY_WATER=$(block_at "$XD" 101 "$ZW")
echo "rooty water in the pool: $ROOTY_WATER"
[ "$ROOTY_WATER" = "dynamictrees:rooty_water" ] || fail "rooty water reads '$ROOTY_WATER', not dynamictrees:rooty_water"
ctl command "gamerule random_tick_speed 3" >/dev/null
ctl command "tp @s $PX.5 102 $((PZ + 3)).5" >/dev/null
ctl wait 4 >/dev/null

# ---------------------------------------------------------------------------
# 3j. the falling tree: chopping a branch fells the whole tree into a
#     dynamictrees:falling_tree entity, whose payload drops when it lands, so
#     the tree's drops are NOT there right after the chop and are after it.
# ---------------------------------------------------------------------------
say "a chopped oak falls as an entity: its drops wait for the landing"
Z39=$((Z38 + 12))
XF=$((PX - 6)); XC=$((PX - 2))
# The platform runs east far enough for the crush phase's control cow (XF+8).
ctl command "fill $((XF - 2)) 100 $((Z39 - 1)) $((XC + 6)) 100 $((Z39 + 1)) minecraft:stone" >/dev/null
ctl command "fill $((XF - 2)) 101 $((Z39 - 1)) $((XC + 6)) 101 $((Z39 + 1)) minecraft:grass_block" >/dev/null
ctl command "fill $((XF - 2)) 102 $((Z39 - 1)) $((XC + 6)) 114 $((Z39 + 1)) minecraft:air" >/dev/null
ctl wait 4
# No random tick may grow the saplings or decay the soil while the fall is read.
ctl command "gamerule random_tick_speed 0" >/dev/null
ctl wait 1
fall_plant() { # x - plant an acorn on grass and bone meal it into a tree
    stand "$1" "$Z39"
    ctl command "item replace entity @s hotbar.0 with $SEED 4" >/dev/null || fail "cannot give the acorn"
    ctl wait 2 >/dev/null
    ctl select 1 >/dev/null || fail "cannot select the acorn"
    ctl look-at-block "$1" 101 "$Z39" up >/dev/null || true
    ctl interact "$1" 101 "$Z39" up >/dev/null || fail "the acorn click failed at $1"
    ctl wait 2 >/dev/null
    ctl command "item replace entity @s hotbar.1 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
    ctl wait 2 >/dev/null
    ctl select 2 >/dev/null || fail "cannot select the bone meal"
    ctl interact "$1" 102 "$Z39" >/dev/null || fail "the bone-meal click failed at $1"
    ctl wait 2 >/dev/null
}
fall_plant "$XF"
fall_plant "$XC"
# Fell the oak only once its plan has fully grown: a tree read mid-growth has fewer
# placed blocks than the plan's trunk, and the payload compared against the plan then
# reads short. One step per pulse, a pulse every 20 ticks.
for _ in $(seq 1 40); do
    [ "$(stage_of "$XF" 102 "$Z39")" = mature ] && break
    ctl wait 20 >/dev/null
done
[ "$(stage_of "$XF" 102 "$Z39")" = mature ] || fail "the felled oak did not mature"
F_TRUNK=$(trunk_of "$XF" 102 "$Z39")
echo "the felled oak's trunk height: ${F_TRUNK:-?}"
[ -n "$F_TRUNK" ] || fail "no readout for the felled oak"
# Only this tree's drops are counted: earlier phases' item entities and logs are cleared.
ctl command "kill @e[type=minecraft:item]" >/dev/null
ctl command "clear @s minecraft:oak_log" >/dev/null
ctl wait 2
ctl command "item replace entity @s hotbar.0 with minecraft:iron_axe 1" >/dev/null || fail "cannot give the axe"
ctl wait 2 >/dev/null
ctl select 1 >/dev/null || fail "cannot select the axe"
ctl wait 2 >/dev/null
# The crush: a cow beside the trunk (inside the fall's reach) and one eight blocks
# away (outside it), both frozen and named, read by health.
crush_cow() { # name x z
    ctl command "summon minecraft:cow $2.5 102 $3.5 {NoAI:1b,Silent:1b,PersistenceRequired:1b,CustomName:'\"$1\"'}" >/dev/null
}
cow_health() { # x z: the health of the cow in that cell, empty when none is there
    ctl entities 24 cow | jq -r --argjson x "$1" --argjson z "$2" \
        '[.entities[] | select(.pos[0] >= ($x - 0.6) and .pos[0] <= ($x + 0.6) and .pos[2] >= ($z - 0.6) and .pos[2] <= ($z + 0.6))] | first | .health // empty'
}
crush_cow DT_CRUSHED "$((XF + 1))" "$Z39"
crush_cow DT_SAFE "$((XF + 8))" "$Z39"
ctl wait 10 >/dev/null
HP_A_BEFORE=$(cow_health "$((XF + 1))" "$Z39")
HP_B_BEFORE=$(cow_health "$((XF + 8))" "$Z39")
echo "the cows before the chop: beside=$HP_A_BEFORE outside=$HP_B_BEFORE"
[ -n "$HP_A_BEFORE" ] && [ -n "$HP_B_BEFORE" ] \
    || fail "the cows were not summoned (beside='$HP_A_BEFORE' outside='$HP_B_BEFORE')"
stand "$XF" "$Z39"
BREAK_REPLY=$(ctl break "$XF" 102 "$Z39" 2>&1) || fail "the tree break failed: $BREAK_REPLY"
# The player steps out of the fall's reach: upstream crushes the player too.
ctl command "tp @s $((XF + 9)).5 102 $((Z39)).5" >/dev/null
ctl wait 1 >/dev/null
echo "the break reply: $BREAK_REPLY"
BASE_AFTER=$(block_at "$XF" 102 "$Z39")
MID_LOGS=$(( $(count_item minecraft:oak_log) + $(count_ground minecraft:oak_log) ))
echo "right after the chop: base=$BASE_AFTER oak logs=$MID_LOGS (the entity carries them)"
[ "$BASE_AFTER" = "minecraft:air" ] || fail "the felled oak's base is '$BASE_AFTER', not air"
[ "$MID_LOGS" = 0 ] || fail "the felled tree dropped $MID_LOGS logs at once: nothing carried the fall"
# The fall's own sounds: the port plays the jar's start event at the chop and its end
# event at the landing; this client heard them (its play-sound hook records them), and
# the carried sounds.json is what makes the mod's events resolve (read through the
# client's loaded sound events below, since /playsound takes any resource name).
heard() { # print and clear this client's captured falling-tree sound names
    ctl chat "/dynamictrees-heard" >/dev/null
    ctl wait 2 >/dev/null
    ctl messages 6 | jq -r '.chat[]' 2>/dev/null | grep -m1 '^dynamictrees-heard:' || true
}
ctl wait 5
HEARD_AT_CHOP=$(heard)
echo "the sounds the client heard at the chop: ${HEARD_AT_CHOP:-nothing}"
case "$HEARD_AT_CHOP" in
    *dynamictrees:falling_tree_medium_start*) ;;
    *) fail "the fall's start sound was not heard at the chop ('${HEARD_AT_CHOP:-nothing}')" ;;
esac
# The fall lands after FALL_TICKS (60): the payload is spawned then, not before.
ctl wait 80
AFTER_LOGS=$(( $(count_item minecraft:oak_log) + $(count_ground minecraft:oak_log) ))
echo "after the landing: oak logs=$AFTER_LOGS (trunk was $F_TRUNK)"
[ "$AFTER_LOGS" -ge "$F_TRUNK" ] || fail "the felled oak dropped $AFTER_LOGS logs, under its trunk of $F_TRUNK"
HEARD_AT_LANDING=$(heard)
echo "the sounds the client heard at the landing: ${HEARD_AT_LANDING:-nothing}"
case "$HEARD_AT_LANDING" in
    *dynamictrees:falling_tree_medium_end*) ;;
    *) fail "the fall's end sound was not heard at the landing ('${HEARD_AT_LANDING:-nothing}')" ;;
esac
OK_EVENT=$(ctl command "playsound dynamictrees:falling_tree_medium_end master @s" | jq -r '.ok // false')
OK_UNKNOWN=$(ctl command "playsound dynamictrees:not_a_sound master @s" | jq -r '.ok // false')
echo "playsound: dynamictrees:falling_tree_medium_end ok=$OK_EVENT, dynamictrees:not_a_sound ok=$OK_UNKNOWN (the command sends any resource name)"
[ "$OK_EVENT" = true ] || fail "the playsound command failed (ok=$OK_EVENT)"
# /playsound takes any resource name (measured: the unknown one answers ok=true
# too), so whether an event really resolves is read from the client's loaded sound
# events instead: the carried sounds.json is the only thing that defines the mod's.
known() { # event: this client's membership line
    ctl chat "/dynamictrees-known $1" >/dev/null
    ctl wait 2 >/dev/null
    ctl messages 6 | jq -r '.chat[]' 2>/dev/null | grep -m1 '^dynamictrees-known:' || true
}
KNOWN_EVENT=$(known dynamictrees:falling_tree_medium_end)
KNOWN_UNKNOWN=$(known dynamictrees:not_a_sound)
echo "the client's sound events: ${KNOWN_EVENT:-nothing}; ${KNOWN_UNKNOWN:-nothing}"
case "$KNOWN_EVENT" in
    *true*) ;;
    *) fail "the carried sound event does not resolve ('${KNOWN_EVENT:-nothing}')" ;;
esac
case "$KNOWN_UNKNOWN" in
    *false*) ;;
    *) fail "an unknown sound resolves ('${KNOWN_UNKNOWN:-nothing}')" ;;
esac
# The crush: the fall hurt the cow beside the trunk (its health fell or it died) and
# left the cow outside its reach alone.
HP_A_AFTER=$(cow_health "$((XF + 1))" "$Z39")
HP_B_AFTER=$(cow_health "$((XF + 8))" "$Z39")
echo "the cows after the landing: beside=${HP_A_AFTER:-dead} outside=$HP_B_AFTER"
{ [ -z "$HP_A_AFTER" ] || awk -v a="$HP_A_AFTER" -v b="$HP_A_BEFORE" 'BEGIN { exit !(a < b) }'; } \
    || fail "the cow beside the felled oak was not hurt ($HP_A_BEFORE -> $HP_A_AFTER)"
[ "$HP_B_AFTER" = "$HP_B_BEFORE" ] \
    || fail "the cow outside the fall's reach was hurt ($HP_B_BEFORE -> $HP_B_AFTER)"
CTRL_BASE=$(block_at "$XC" 102 "$Z39")
echo "the untouched oak's base: $CTRL_BASE"
[ "$CTRL_BASE" = "$BRANCH" ] || fail "the untouched oak's base is '$CTRL_BASE', not $BRANCH"
# The differential: the same axe on a plain block breaks it at once. The planks sit at
# the tree's own base height (y=102) and the player stands beside them, the geometry the
# tree break above used.
ctl command "setblock $((XF + 4)) 102 $Z39 minecraft:oak_planks" >/dev/null
ctl wait 2
stand "$((XF + 4))" "$Z39"
P_START=$(date +%s%3N)
PLANK_REPLY=$(ctl break "$((XF + 4))" 102 "$Z39" 2>&1) || fail "the planks break failed: $PLANK_REPLY"
P_END=$(date +%s%3N)
P_MS=$((P_END - P_START))
PLANKS=$(block_at "$((XF + 4))" 102 "$Z39")
echo "the same axe on oak planks: ${P_MS} ms, block=$PLANKS"
[ "$PLANKS" = "minecraft:air" ] || fail "the planks are '$PLANKS', not air"
# The splash: a third oak is chopped and its base cell then filled with water, so the
# trunk comes down in water and the jar's water event plays. It runs after the crush,
# so the water that spreads can disturb nothing read afterwards.
XW=$((PX - 8))
fall_plant "$XW"
stand "$XW" "$Z39"
ctl break "$XW" 102 "$Z39" >/dev/null || fail "the splash oak break failed"
ctl command "setblock $XW 102 $Z39 minecraft:water" >/dev/null
ctl wait 80
HEARD_WATER=$(heard)
echo "the sounds the client heard at the water landing: ${HEARD_WATER:-nothing}"
case "$HEARD_WATER" in
    *dynamictrees:falling_tree_hit_water*) ;;
    *) fail "the landing in water made no splash ('${HEARD_WATER:-nothing}')" ;;
esac
if [ -n "${SHOT_DIR:-}" ]; then
    say "a frame of the felled oak's landing"
    mkdir -p "$SHOT_DIR"
    ctl command "tp @s $((XF + 4)).5 102 $((Z39)).5" >/dev/null
    ctl wait 5 >/dev/null
    ctl look-at-block "$XF" 102 "$Z39" up >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
    ctl screenshot "$SHOT_DIR/fall_crush.png" >/dev/null || echo "  screenshot failed" >&2
fi
ctl command "gamerule random_tick_speed 3" >/dev/null
ctl command "tp @s $PX.5 102 $((PZ + 3)).5" >/dev/null
ctl wait 4 >/dev/null

# ---------------------------------------------------------------------------
# 3k. the apple oak's fruit: its plan places a dynamictrees:apple at every
#     branch tip whose coordinate hash passes the jar's gate (one in four)
#     and none at a refused one, at most the jar's QUANTITY 4; its random tick
#     ages it to 3; a ripe fruit drops an apple when it is broken, an unripe
#     one drops nothing.
# ---------------------------------------------------------------------------
say "the apple oak bears a fruit: it ages to 3 and a ripe one drops an apple"
# The crush phase can kill the survival player under the falling tree; a dead
# player cannot click. Respawn (a no-op error when alive) and heal before the
# phase's own setup.
ctl respawn >/dev/null 2>&1 || true
ctl command "effect give @s minecraft:instant_health 1 10" >/dev/null 2>&1 || true
ctl command "effect give @s minecraft:regeneration 20 4" >/dev/null 2>&1 || true
ctl wait 5 >/dev/null
# Its own platform, more than a chunk away from the arena: the random ticks
# forced below must not run on the arena's trees (they are per chunk section).
# It is wide enough for eight candidate bases at stride 6: the hash gate is
# one in four, so a plan with both a passing and a refused tip is found by
# probing the sapling readouts before any tree is grown.
XF=$((PX + 24)); ZF=$((PZ + 24))
ctl command "fill $((XF - 3)) 100 $((ZF - 3)) $((XF + 45)) 100 $((ZF + 3)) minecraft:stone" >/dev/null
ctl command "fill $((XF - 3)) 101 $((ZF - 3)) $((XF + 45)) 101 $((ZF + 3)) minecraft:grass_block" >/dev/null
ctl command "fill $((XF - 3)) 102 $((ZF - 3)) $((XF + 45)) 114 $((ZF + 3)) minecraft:air" >/dev/null
teleport_to "$XF" "$((ZF - 2))"
stand "$XF" "$ZF"
ctl command "gamerule random_tick_speed 0" >/dev/null
FOUND=""
for K in 0 1 2 3 4 5 6 7; do
    GX=$((XF + 6 * K))
    ctl command "setblock $GX 102 $ZF $APPLE_OAK_SAPLING" >/dev/null
    ctl wait 2 >/dev/null
    PROBE_TIPS=$(tips_cells "$GX" 102 "$ZF")
    PASS_N=0; REFUSE_N=0
    for CELL in ${PROBE_TIPS//;/ }; do
        IFS=',' read -r TX TY TZ <<< "$CELL"
        if [ "$(coord_gate "$TX" "$TY" "$TZ")" = 0 ]; then PASS_N=$((PASS_N + 1)); else REFUSE_N=$((REFUSE_N + 1)); fi
    done
    ctl command "setblock $GX 102 $ZF minecraft:air" >/dev/null
    echo "  probe $GX,$ZF: tips=$PROBE_TIPS pass=$PASS_N refused=$REFUSE_N"
    if [ "$PASS_N" -gt 0 ] && [ "$REFUSE_N" -gt 0 ]; then FOUND=$GX; break; fi
done
ctl command "gamerule random_tick_speed 3" >/dev/null
[ -n "$FOUND" ] || fail "no apple oak plan with both a passing and a refused fruit tip in eight probes"
XF=$FOUND
stand "$XF" "$ZF"
ctl command "item replace entity @s hotbar.0 with $APPLE_OAK_SEED 4" >/dev/null || fail "cannot give the apple oak seed"
ctl select 1 >/dev/null || fail "cannot select the apple oak seed"
ctl wait 2 >/dev/null
ctl look-at-block "$XF" 101 "$ZF" up >/dev/null || true
REPLY=$(ctl interact "$XF" 101 "$ZF" up 2>&1) || {
    # A click can flake on timing right after the teleport: retry once, reply kept.
    echo "  seed click reply: $REPLY; retrying once"
    stand "$XF" "$ZF"
    ctl wait 3 >/dev/null
    REPLY=$(ctl interact "$XF" 101 "$ZF" up 2>&1) || fail "the apple oak seed click failed: $REPLY"
}
ctl wait 3 >/dev/null
ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone meal"
ctl wait 2 >/dev/null
REPLY=$(ctl interact "$XF" 102 "$ZF" 2>&1) || {
    echo "  bone-meal click reply: $REPLY; retrying once"
    stand "$XF" "$ZF"
    ctl wait 3 >/dev/null
    REPLY=$(ctl interact "$XF" 102 "$ZF" 2>&1) || fail "the apple oak bone-meal click failed: $REPLY"
}
ctl wait 3 >/dev/null
# The fruit is the plan's last step: wait for the tree to mature.
for _ in $(seq 1 40); do
    [ "$(stage_of "$XF" 102 "$ZF")" = mature ] && break
    ctl wait 20 >/dev/null
done
[ "$(stage_of "$XF" 102 "$ZF")" = mature ] || fail "the apple oak did not mature"
say "the plan's fruits sit only at tips whose hash passes"
TIPS=$(tips_cells "$XF" 102 "$ZF")
FRUITS=$(fruits_cells "$XF" 102 "$ZF")
EXPECTED=""
FRUIT_N=0
REFUSED_TIP=""
for CELL in ${TIPS//;/ }; do
    IFS=',' read -r TX TY TZ <<< "$CELL"
    GATE=$(coord_gate "$TX" "$TY" "$TZ")
    BLOCK=$(state_at "$TX" "$TY" "$TZ")
    BLOCK_ID=${BLOCK%%\[*}
    if [ "$GATE" = 0 ]; then
        [ "$BLOCK_ID" = dynamictrees:apple ] || fail "the passing tip $TX $TY $TZ holds '$BLOCK', not a fruit"
        FRUIT_N=$((FRUIT_N + 1))
        EXPECTED="${EXPECTED:+$EXPECTED;}$TX,$TY,$TZ"
    else
        [ "$BLOCK_ID" != dynamictrees:apple ] || fail "the hash-refused tip $TX $TY $TZ holds a fruit"
        REFUSED_TIP="$TX,$TY,$TZ"
    fi
done
echo "the plan's tips: $TIPS"
echo "the fruits in the world: $FRUIT_N ($EXPECTED)"
echo "the readout's fruits: $FRUITS"
[ "$FRUITS" = "$EXPECTED" ] || fail "the readout's fruits '$FRUITS' are not the passing tips '$EXPECTED'"
[ "$FRUIT_N" -le 4 ] || fail "the tree bears $FRUIT_N fruits, more than the jar's QUANTITY 4"
[ -n "$REFUSED_TIP" ] || fail "no hash-refused tip to invert"
FRUIT=$(fruit_cell "$XF" 102 "$ZF")
echo "the apple oak's fruit: $FRUIT"
[ -n "$FRUIT" ] && [ "$FRUIT" != none ] || fail "a mature apple oak has no fruit ('$FRUIT')"
IFS=',' read -r FX FY FZ <<< "$FRUIT"
echo "the fruit block: $(state_at "$FX" "$FY" "$FZ")"
for AGE in 0 1 2 3; do
    echo "  age=$AGE: $(has_age "$FX" "$FY" "$FZ" "$AGE" && echo yes || echo no)"
done
[ "$(age_of "$FX" "$FY" "$FZ")" = 0 ] || fail "a fresh fruit is at age '$(age_of "$FX" "$FY" "$FZ")', not 0"
LEAF_ABOVE=$(block_at "$FX" "$((FY + 1))" "$FZ")
case "$LEAF_ABOVE" in
    *_leaves*) ;;
    *) fail "the fruit does not hang under a leaf ('$LEAF_ABOVE')" ;;
esac

say "the fruit ages from its random ticks"
ctl command "gamerule random_tick_speed 1000" >/dev/null
FRUIT_AGE_SEEN=0
for _ in $(seq 1 40); do
    FRUIT_AGE_SEEN=$(age_of "$FX" "$FY" "$FZ")
    [ "$FRUIT_AGE_SEEN" = 3 ] && break
    ctl wait 5 >/dev/null
done
ctl command "gamerule random_tick_speed 3" >/dev/null
echo "the fruit aged to $FRUIT_AGE_SEEN"
[ "$FRUIT_AGE_SEEN" = 3 ] || fail "the fruit stopped at age '$FRUIT_AGE_SEEN', not 3"

if [ -n "${SHOT_DIR:-}" ]; then
    say "a frame of the ripe fruit"
    mkdir -p "$SHOT_DIR"
    stand "$XF" "$ZF"
    ctl look-at-block "$FX" "$FY" "$FZ" up >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
    ctl screenshot "$SHOT_DIR/apple_fruit.png" >/dev/null || echo "  screenshot failed" >&2
fi

say "a ripe fruit drops an apple and an unripe one drops nothing"
# Frozen random ticks from here: the support leaves of the probes below must not
# decay before their fruit is read and broken.
ctl command "gamerule random_tick_speed 0" >/dev/null
ctl command "clear @s minecraft:apple" >/dev/null || true
ctl wait 2 >/dev/null
APPLE_BEFORE=$(( $(count_item minecraft:apple) + $(count_ground minecraft:apple) ))
RIPE_REPLY=$(ctl break "$FX" "$FY" "$FZ" 2>&1) || fail "the ripe fruit break failed: $RIPE_REPLY"
ctl wait 5 >/dev/null
APPLE_AFTER=$(( $(count_item minecraft:apple) + $(count_ground minecraft:apple) ))
echo "a ripe fruit dropped: $((APPLE_AFTER - APPLE_BEFORE)) apple(s)"
[ "$APPLE_AFTER" -gt "$APPLE_BEFORE" ] || fail "the ripe fruit dropped no apple"
# An unripe fruit under a leaf drops nothing: the loot table's age=3 condition.
# It sits at y=104 with its leaf at 105: the eye (103.62) looks up at its bottom
# face at a steep angle, well clear of the support leaf above the box.
UNRIPE_X=$((XF + 2)); UNRIPE_Y=104; UNRIPE_Z=$((ZF + 2))
stand "$UNRIPE_X" "$UNRIPE_Z"
ctl command "setblock $UNRIPE_X $((UNRIPE_Y + 1)) $UNRIPE_Z dynamictrees:apple_oak_leaves" >/dev/null
ctl command "setblock $UNRIPE_X $UNRIPE_Y $UNRIPE_Z dynamictrees:apple[age=0]" >/dev/null
ctl wait 3 >/dev/null
echo "the unripe fruit placed: $(state_at "$UNRIPE_X" "$UNRIPE_Y" "$UNRIPE_Z")"
[ "$(age_of "$UNRIPE_X" "$UNRIPE_Y" "$UNRIPE_Z")" = 0 ] || fail "the unripe fruit is not at age 0"
UNRIPE_BEFORE=$(( $(count_item minecraft:apple) + $(count_ground minecraft:apple) ))
UNRIPE_REPLY=$(ctl break "$UNRIPE_X" "$UNRIPE_Y" "$UNRIPE_Z" 2>&1) || fail "the unripe fruit break failed: $UNRIPE_REPLY"
ctl wait 5 >/dev/null
UNRIPE_GAIN=$(( $(count_item minecraft:apple) + $(count_ground minecraft:apple) - UNRIPE_BEFORE ))
echo "an unripe fruit dropped: $UNRIPE_GAIN apple(s)"
[ "$UNRIPE_GAIN" = 0 ] || fail "an unripe fruit dropped $UNRIPE_GAIN apple(s)"
# A ripe fruit is harvested by hand too (upstream's useWithoutItem): an empty-hand
# click destroys it with its drops. The click names the fruit's visible bottom face
# and its reply is printed either way: it says which block was clicked.
ctl command "setblock $UNRIPE_X $UNRIPE_Y $UNRIPE_Z dynamictrees:apple[age=3]" >/dev/null
ctl wait 3 >/dev/null
ctl command "clear @s" >/dev/null
ctl wait 2 >/dev/null
echo "the ripe probe: $(state_at "$UNRIPE_X" "$UNRIPE_Y" "$UNRIPE_Z") age=$(age_of "$UNRIPE_X" "$UNRIPE_Y" "$UNRIPE_Z")"
USE_BEFORE=$(( $(count_item minecraft:apple) + $(count_ground minecraft:apple) ))
USE_REPLY=$(ctl interact "$UNRIPE_X" "$UNRIPE_Y" "$UNRIPE_Z" down 2>&1) || fail "the ripe fruit hand click failed: $USE_REPLY"
ctl wait 5 >/dev/null
USE_AFTER=$(( $(count_item minecraft:apple) + $(count_ground minecraft:apple) ))
echo "  hand harvest reply: $USE_REPLY"
echo "a hand harvest dropped: $((USE_AFTER - USE_BEFORE)) apple(s)"
[ "$USE_AFTER" -gt "$USE_BEFORE" ] || fail "the ripe fruit hand harvest dropped no apple"
# The harvest agent (upstream's HarvestSubstance), the last inactive dendro agent:
# it force-ticks the tree's fruit and forces the fruit feature's placement. At
# random_tick_speed 0 both halves are the agent's work, not a random tick's: the
# harvested site gets a fresh fruit and a young one ripens.
say "the harvest agent re-places a harvested fruit and ripens it"
EMPTY_AGE=$(age_of "$FX" "$FY" "$FZ")
[ -z "$EMPTY_AGE" ] || fail "the fruit site is not empty before the harvest agent ('$EMPTY_AGE')"
HARVEST_POTION="$POTION[minecraft:custom_data={\"dynamictrees:potion_index\":4}]"
# The agent is spent like every dendro potion (the potion phase measured it): give one
# before each click.
give_harvest() {
    ctl command "item replace entity @s hotbar.0 with $HARVEST_POTION" >/dev/null || fail "cannot give the harvest agent"
    ctl select 1 >/dev/null || fail "cannot select the harvest agent"
}
stand "$XF" "$ZF"
give_harvest
ctl interact "$XF" 102 "$ZF" >/dev/null || fail "the harvest agent click failed"
ctl wait 5 >/dev/null
REPLACED_AGE=$(age_of "$FX" "$FY" "$FZ")
echo "the harvest agent placed a fruit at age '${REPLACED_AGE:-none}'"
[ "$REPLACED_AGE" = 0 ] || fail "the harvest agent placed no fresh fruit (age '${REPLACED_AGE:-none}')"
give_harvest
ctl interact "$XF" 102 "$ZF" >/dev/null || fail "the second harvest agent click failed"
ctl wait 5 >/dev/null
RIPENED_AGE=$(age_of "$FX" "$FY" "$FZ")
echo "the harvest agent ripened it to age '${RIPENED_AGE:-none}'"
[ "$RIPENED_AGE" = 3 ] || fail "the harvest agent did not ripen the fruit (age '${RIPENED_AGE:-none}')"
ctl command "gamerule random_tick_speed 3" >/dev/null

# ---------------------------------------------------------------------------
# 3l. branch stripping: an axe on a branch turns it into the species'
#     stripped branch and wears the axe by exactly one; an empty hand and a
#     non-axe item leave it alone; a stripped base is still the tree's branch,
#     so the record survives a pulse.
# ---------------------------------------------------------------------------
say "an axe strips a branch into its stripped branch and wears by one"
STRIP_X=$((XF + 8)); STRIP_Y=102; STRIP_Z=$ZF
ctl command "setblock $STRIP_X $STRIP_Y $STRIP_Z $BRANCH" >/dev/null
stand "$STRIP_X" "$STRIP_Z"
ctl command "gamemode survival @s" >/dev/null
ctl command "item replace entity @s hotbar.0 with minecraft:iron_axe 1" >/dev/null || fail "cannot give the axe"
ctl wait 2 >/dev/null
ctl select 1 >/dev/null || fail "cannot select the axe"
ctl wait 2 >/dev/null
AXE_BEFORE=$(ctl inventory | jq -r '.held.damage // 0')
STRIP_REPLY=$(ctl interact "$STRIP_X" "$STRIP_Y" "$STRIP_Z" 2>&1) || fail "the axe click failed: $STRIP_REPLY"
ctl wait 2 >/dev/null
AXE_AFTER=$(ctl inventory | jq -r '.held.damage // 0')
STRIPPED_BLOCK=$(state_at "$STRIP_X" "$STRIP_Y" "$STRIP_Z")
echo "  axe click reply: $STRIP_REPLY"
echo "  the branch after the axe: $STRIPPED_BLOCK, axe damage $AXE_BEFORE -> $AXE_AFTER"
[ "${STRIPPED_BLOCK%%\[*}" = dynamictrees:stripped_oak_branch ] \
    || fail "the axe left '$STRIPPED_BLOCK', not dynamictrees:stripped_oak_branch"
[ "$AXE_AFTER" = "$((AXE_BEFORE + 1))" ] \
    || fail "the axe damage went $AXE_BEFORE -> $AXE_AFTER, not by one"

say "an empty hand and a stick leave a branch alone"
HAND_X=$((STRIP_X + 2))
ctl command "setblock $HAND_X $STRIP_Y $STRIP_Z $BRANCH" >/dev/null
stand "$HAND_X" "$STRIP_Z"
ctl command "clear @s" >/dev/null
ctl wait 2 >/dev/null
ctl interact "$HAND_X" "$STRIP_Y" "$STRIP_Z" >/dev/null 2>&1 || true
ctl wait 2 >/dev/null
HAND_BLOCK=$(state_at "$HAND_X" "$STRIP_Y" "$STRIP_Z")
echo "  after the empty-hand click: $HAND_BLOCK"
[ "${HAND_BLOCK%%\[*}" = "$BRANCH" ] || fail "the empty hand changed the branch to '$HAND_BLOCK'"
ctl command "item replace entity @s hotbar.0 with minecraft:stick 1" >/dev/null || fail "cannot give the stick"
ctl select 1 >/dev/null || fail "cannot select the stick"
ctl wait 2 >/dev/null
ctl interact "$HAND_X" "$STRIP_Y" "$STRIP_Z" >/dev/null 2>&1 || true
ctl wait 2 >/dev/null
STICK_BLOCK=$(state_at "$HAND_X" "$STRIP_Y" "$STRIP_Z")
echo "  after the stick click: $STICK_BLOCK"
[ "${STICK_BLOCK%%\[*}" = "$BRANCH" ] || fail "a stick changed the branch to '$STICK_BLOCK'"

say "a stripped base is still the tree's branch: the record survives"
stand "$XF" "$ZF"
ctl command "item replace entity @s hotbar.0 with minecraft:iron_axe 1" >/dev/null || fail "cannot give the second axe"
ctl select 1 >/dev/null || fail "cannot select the second axe"
ctl wait 2 >/dev/null
BASE_REPLY=$(ctl interact "$XF" 102 "$ZF" 2>&1) || fail "the axe click on the tree's base failed: $BASE_REPLY"
ctl wait 2 >/dev/null
BASE_STRIPPED=$(state_at "$XF" 102 "$ZF")
BASE_INFO=$(info "$XF" 102 "$ZF")
echo "  the tree's base after the axe: $BASE_STRIPPED"
echo "  the tree's readout: $BASE_INFO"
[ "${BASE_STRIPPED%%\[*}" = dynamictrees:stripped_apple_oak_branch ] \
    || fail "the tree's base is '$BASE_STRIPPED', not its stripped branch"
case "$BASE_INFO" in
    *species=apple_oak*) ;;
    *) fail "the record was lost when its base was stripped: '$BASE_INFO'" ;;
esac
ctl wait 25 >/dev/null
BASE_INFO_AFTER=$(info "$XF" 102 "$ZF")
echo "  the tree's readout after a pulse: $BASE_INFO_AFTER"
case "$BASE_INFO_AFTER" in
    *species=apple_oak*) ;;
    *) fail "the next pulse pruned the tree whose base was stripped: '$BASE_INFO_AFTER'" ;;
esac

if [ -n "${SHOT_DIR:-}" ]; then
    say "a frame of the stripped branch"
    mkdir -p "$SHOT_DIR"
    stand "$STRIP_X" "$STRIP_Z"
    ctl look-at-block "$STRIP_X" "$STRIP_Y" "$STRIP_Z" up >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
    ctl screenshot "$SHOT_DIR/stripped_branch.png" >/dev/null || echo "  screenshot failed" >&2
fi

# The stripped branch is the jar's own tag member (the block predicate a player's
# tool and the game's log tags resolve against), and it drops its stripped log.
say "the stripped branch is tagged and drops its stripped log"
TAGGED=$(ctl command "execute if block $STRIP_X $STRIP_Y $STRIP_Z #dynamictrees:stripped_branches_that_burn run say DT_STRIPPED_TAG" | grep -c DT_STRIPPED_TAG || true)
echo "  in #dynamictrees:stripped_branches_that_burn: $TAGGED"
[ "$TAGGED" -ge 1 ] || fail "the stripped branch is not in #dynamictrees:stripped_branches_that_burn"
ctl command "item replace entity @s hotbar.0 with minecraft:iron_axe 1" >/dev/null || fail "cannot give the third axe"
ctl select 1 >/dev/null || fail "cannot select the third axe"
ctl command "clear @s minecraft:stripped_oak_log" >/dev/null || true
ctl wait 2 >/dev/null
STRIP_BEFORE=$(( $(count_item minecraft:stripped_oak_log) + $(count_ground minecraft:stripped_oak_log) ))
STRIP_BREAK_REPLY=$(ctl break "$STRIP_X" "$STRIP_Y" "$STRIP_Z" 2>&1) || fail "the stripped branch break failed: $STRIP_BREAK_REPLY"
ctl wait 5 >/dev/null
STRIP_AFTER=$(( $(count_item minecraft:stripped_oak_log) + $(count_ground minecraft:stripped_oak_log) ))
echo "  the stripped branch dropped: $((STRIP_AFTER - STRIP_BEFORE)) stripped oak log(s)"
[ "$STRIP_AFTER" -gt "$STRIP_BEFORE" ] || fail "the stripped branch dropped no stripped oak log"
ctl command "gamemode creative @s" >/dev/null

# ---------------------------------------------------------------------------
# 3m. seed drops from leaves: a species' leaves drop its seed when the
#     seed-entry roll passes and none when it refuses. The roll is
#     deterministic (the tree's seed and the cell), so the readout names it
#     and the harness picks one cell of each instead of guessing.
# ---------------------------------------------------------------------------
say "leaves drop their seed only when the seed-entry roll passes"
# The scan's drops are counted near the player, so stand by the scan area first.
teleport_to "$PX" "$((PZ + 3))"
# Frozen random ticks: the scanned leaves must not decay before they are read
# and broken (they have no log beside them).
ctl command "gamerule random_tick_speed 0" >/dev/null
SEED_CELL=""; SEED_REFUSE_CELL=""
for i in $(seq 0 599); do
    SX=$((PX + 10 + i % 6))
    SY=$((103 + (i / 6) % 12))
    SZ=$((PZ - 4 + (i / 72) % 6))
    ctl command "setblock $SX $SY $SZ $LEAVES" >/dev/null
    LINE=$(info "$SX" "$SY" "$SZ")
    case "$LINE" in
        *seed_drop=pass*) [ -n "$SEED_CELL" ] || SEED_CELL="$SX $SY $SZ" ;;
        *seed_drop=refuse*) [ -n "$SEED_REFUSE_CELL" ] || SEED_REFUSE_CELL="$SX $SY $SZ" ;;
    esac
    [ -n "$SEED_CELL" ] && [ -n "$SEED_REFUSE_CELL" ] && break
done
[ -n "$SEED_CELL" ] || fail "no leaves cell in the scan has a passing seed roll"
[ -n "$SEED_REFUSE_CELL" ] || fail "no leaves cell in the scan refuses its seed roll"
echo "  passing leaves cell: $SEED_CELL; refusing: $SEED_REFUSE_CELL"
read -r SX SY SZ <<< "$SEED_CELL"
read -r RX RY RZ <<< "$SEED_REFUSE_CELL"
ctl command "clear @s minecraft:oak_seed" >/dev/null || true
ctl wait 3 >/dev/null
BEFORE=$(( $(count_item $SEED) + $(count_ground $SEED) ))
# A level-side break with its loot: the same `Block.dropResources` path a player's
# break runs (the cell may be above the platform, out of the player's reach).
ctl command "setblock $SX $SY $SZ air destroy" >/dev/null
ctl wait 5 >/dev/null
AFTER=$(( $(count_item $SEED) + $(count_ground $SEED) ))
echo "  the passing leaves cell dropped: $((AFTER - BEFORE)) oak seed(s)"
[ "$AFTER" -gt "$BEFORE" ] || fail "the passing leaves cell dropped no oak seed"
BEFORE=$(( $(count_item $SEED) + $(count_ground $SEED) ))
ctl command "setblock $RX $RY $RZ air destroy" >/dev/null
ctl wait 5 >/dev/null
AFTER=$(( $(count_item $SEED) + $(count_ground $SEED) ))
REFUSE_GAIN=$((AFTER - BEFORE))
echo "  the refused leaves cell dropped: $REFUSE_GAIN oak seed(s)"
[ "$REFUSE_GAIN" -eq 0 ] || fail "the refused leaves cell dropped $REFUSE_GAIN oak seed(s)"

say "a fruiting species and the cocoa keep their seeds out of the leaves"
for pair in "dynamictrees:apple_oak_leaves apple_oak" "dynamictrees:cocoa_leaves cocoa"; do
    read -r LEAF_ID SPECIES_ID <<< "$pair"
    ctl command "setblock $((PX + 10)) 104 $((PZ - 4)) $LEAF_ID" >/dev/null
    LINE=$(info "$((PX + 10))" 104 "$((PZ - 4))")
    echo "  $LEAF_ID: $LINE"
    case "$LINE" in
        *"species=$SPECIES_ID"*seed_drop=refuse*) ;;
        *) fail "$LEAF_ID does not refuse its seed: '$LINE'" ;;
    esac
done
ctl command "gamerule random_tick_speed 3" >/dev/null

if [ -n "${SHOT_DIR:-}" ]; then
    say "a frame of the leaves"
    mkdir -p "$SHOT_DIR"
    ctl look-at-block "$((PX + 10))" 104 "$((PZ - 4))" >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
    ctl screenshot "$SHOT_DIR/leaves_seed.png" >/dev/null || echo "  screenshot failed" >&2
fi

if [ "$SELFTEST" = 1 ]; then
    say "selftest: expect the refused leaves cell to have dropped a seed (must fail)"
    [ "$REFUSE_GAIN" -ge 1 ] || fail "SELFTEST: the refused leaves cell dropped no seed (selftest, must fail)"
    echo "SELFTEST unexpectedly saw a seed from a refused cell"
fi

if [ "$SELFTEST" = 1 ]; then
    say "selftest: expect the axe to have left the branch (must fail)"
    [ "${STRIPPED_BLOCK%%\[*}" = "$BRANCH" ] || fail "SELFTEST: the branch was stripped to '$STRIPPED_BLOCK' (selftest, must fail)"
    echo "SELFTEST unexpectedly saw the branch unstripped"
fi

teleport_to "$PX" "$((PZ + 3))"
stand "$PX" "$((PZ + 3))"

if [ "$SELFTEST" = 1 ]; then
    say "selftest: expect a fruit at a hash-refused tip (must fail)"
    IFS=',' read -r RX RY RZ <<< "$REFUSED_TIP"
    REFUSED_BLOCK=$(state_at "$RX" "$RY" "$RZ")
    [ "${REFUSED_BLOCK%%\[*}" = dynamictrees:apple ] || fail "SELFTEST: the hash-refused tip $REFUSED_TIP holds no fruit ('$REFUSED_BLOCK') (selftest, must fail)"
    echo "SELFTEST unexpectedly saw a fruit at a refused tip"
fi

if [ "$SELFTEST" = 1 ]; then
    say "selftest: expect the harvest agent to have left the site empty (must fail)"
    [ -z "$RIPENED_AGE" ] || fail "SELFTEST: the harvest agent left age '$RIPENED_AGE' (selftest, must fail)"
    echo "SELFTEST unexpectedly saw an empty fruit site"
fi

if [ "$SELFTEST" = 1 ]; then
    say "selftest: expect the unripe fruit to have dropped an apple (must fail)"
    [ "$UNRIPE_GAIN" -ge 1 ] || fail "SELFTEST: the age-0 fruit dropped no apple (selftest, must fail)"
    echo "SELFTEST unexpectedly saw an apple from an unripe fruit"
fi

if [ "$SELFTEST" = 1 ]; then
    say "selftest: expect the unknown sound to have resolved (must fail)"
    case "$KNOWN_UNKNOWN" in
        *true*) ;;
        *) fail "SELFTEST: dynamictrees:not_a_sound does not resolve ('${KNOWN_UNKNOWN:-nothing}') (selftest, must fail)" ;;
    esac
    echo "SELFTEST unexpectedly saw the unknown sound resolve"
fi

if [ "$SELFTEST" = 1 ]; then
    say "selftest: expect the cow beside the tree to have kept its health (must fail)"
    { [ -n "$HP_A_AFTER" ] && awk -v a="$HP_A_AFTER" -v b="$HP_A_BEFORE" 'BEGIN { exit !(a >= b) }'; } \
        || fail "SELFTEST: the cow beside the felled oak was hurt ($HP_A_BEFORE -> ${HP_A_AFTER:-dead}) (selftest, must fail)"
    echo "SELFTEST unexpectedly saw the cow unhurt"
fi

if [ "$SELFTEST" = 1 ]; then
    say "selftest: expect the felled tree to have dropped its logs at once (must fail)"
    [ "$MID_LOGS" -ge 1 ] || fail "SELFTEST: right after the chop the felled tree had dropped $MID_LOGS logs, not its payload (selftest, must fail)"
    echo "SELFTEST unexpectedly saw the payload before the landing"
fi

if [ "$SELFTEST" = 1 ]; then
    say "selftest: expect the abandoned rooty soil to have stayed rooty (must fail)"
    [ "$ABANDONED" = "dynamictrees:rooty_grass_block" ] || fail "SELFTEST: the abandoned rooty soil is '$ABANDONED', not rooty (selftest, must fail)"
    echo "SELFTEST unexpectedly saw the abandoned rooty soil stay rooty"
    say "selftest: expect rooty water to have read back as water (must fail)"
    [ "$ROOTY_WATER" = "minecraft:water" ] || fail "SELFTEST: rooty water reads '$ROOTY_WATER', not water (selftest, must fail)"
    echo "SELFTEST unexpectedly saw rooty water read back as water"
fi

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

# The readout names one passing and one refusing leaves cell of the tree, and each
# cell's own readout agrees: the roll is the tree's seed and the cell, the same both ways.
OAK_INFO=$(info "$X1" "$Y" "$Z1")
OAK_SEED_PASS=$(sed -n 's/.*seed_pass=\([^ ]*\).*/\1/p' <<< "$OAK_INFO")
OAK_SEED_REFUSE=$(sed -n 's/.*seed_refuse=\([^ ]*\).*/\1/p' <<< "$OAK_INFO")
echo "the oak's seed-drop cells: pass=$OAK_SEED_PASS refuse=$OAK_SEED_REFUSE"
[ -n "$OAK_SEED_REFUSE" ] && [ "$OAK_SEED_REFUSE" != none ] \
    || fail "the oak's readout names no refusing leaves cell: '$OAK_INFO'"
IFS=',' read -r RSX RSY RSZ <<< "$OAK_SEED_REFUSE"
REFUSE_LINE=$(info "$RSX" "$RSY" "$RSZ")
case "$REFUSE_LINE" in
    *seed_drop=refuse*) ;;
    *) fail "the named refusing cell $OAK_SEED_REFUSE does not refuse: '$REFUSE_LINE'" ;;
esac
if [ "$OAK_SEED_PASS" != none ]; then
    IFS=',' read -r PSX PSY PSZ <<< "$OAK_SEED_PASS"
    PASS_LINE=$(info "$PSX" "$PSY" "$PSZ")
    case "$PASS_LINE" in
        *seed_drop=pass*) ;;
        *) fail "the named passing cell $OAK_SEED_PASS does not pass: '$PASS_LINE'" ;;
    esac
fi

# ---------------------------------------------------------------------------
# 5. a second species: the birch plants and grows with its own blocks
# ---------------------------------------------------------------------------
say "a second species: the birch plants and grows with its own blocks"
ctl command "item replace entity @s hotbar.0 with $BIRCH_SEED 4" >/dev/null || fail "cannot give the birch seed"
ctl select 1 >/dev/null || fail "cannot select the birch seed's slot"
ctl wait 2
[ "$(held_item)" = "$BIRCH_SEED" ] || fail "the held item is '$(held_item)', not the birch seed"
ctl look-at-block "$X4" 101 "$Z4" up >/dev/null || true
soil_click "$X4" "$Z4" "birch seed"
ctl wait 3
B_PLANTED=$(block_at "$X4" "$Y" "$Z4")
echo "block above the grass: $B_PLANTED"
planted "$B_PLANTED" "$BIRCH_SAPLING" "$BIRCH_BRANCH" || fail "the birch seed planted '$B_PLANTED', not $BIRCH_SAPLING"
[ "$(species_of "$X4" "$Y" "$Z4")" = birch ] || fail "a fresh birch sapling reads species '$(species_of "$X4" "$Y" "$Z4")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
meal_click "$X4" "$Z4" "birch"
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
soil_click "$X5" "$Z5" "acacia seed"
ctl wait 3
A_PLANTED=$(block_at "$X5" "$Y" "$Z5")
echo "block above the grass: $A_PLANTED"
planted "$A_PLANTED" "$ACACIA_SAPLING" "$ACACIA_BRANCH" || fail "the acacia seed planted '$A_PLANTED', not $ACACIA_SAPLING"
[ "$(species_of "$X5" "$Y" "$Z5")" = acacia ] || fail "a fresh acacia sapling reads species '$(species_of "$X5" "$Y" "$Z5")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
meal_click "$X5" "$Z5" "acacia"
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
soil_click "$X6" "$Z6" "cherry seed"
ctl wait 3
C_PLANTED=$(block_at "$X6" "$Y" "$Z6")
echo "block above the grass: $C_PLANTED"
planted "$C_PLANTED" "$CHERRY_SAPLING" "$CHERRY_BRANCH" || fail "the cherry seed planted '$C_PLANTED', not $CHERRY_SAPLING"
[ "$(species_of "$X6" "$Y" "$Z6")" = cherry ] || fail "a fresh cherry sapling reads species '$(species_of "$X6" "$Y" "$Z6")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
meal_click "$X6" "$Z6" "cherry"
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
soil_click "$X7" "$Z7" "spruce seed"
ctl wait 3
S_PLANTED=$(block_at "$X7" "$Y" "$Z7")
echo "block above the grass: $S_PLANTED"
planted "$S_PLANTED" "$SPRUCE_SAPLING" "$SPRUCE_BRANCH" || fail "the spruce seed planted '$S_PLANTED', not $SPRUCE_SAPLING"
[ "$(species_of "$X7" "$Y" "$Z7")" = spruce ] || fail "a fresh spruce sapling reads species '$(species_of "$X7" "$Y" "$Z7")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
meal_click "$X7" "$Z7" "spruce"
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
soil_click "$X8" "$Z8" "dark oak seed"
ctl wait 3
D_PLANTED=$(block_at "$X8" "$Y" "$Z8")
echo "block above the grass: $D_PLANTED"
planted "$D_PLANTED" "$DARK_OAK_SAPLING" "$DARK_OAK_BRANCH" || fail "the dark oak seed planted '$D_PLANTED', not $DARK_OAK_SAPLING"
[ "$(species_of "$X8" "$Y" "$Z8")" = dark_oak ] || fail "a fresh dark oak sapling reads species '$(species_of "$X8" "$Y" "$Z8")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
meal_click "$X8" "$Z8" "dark oak"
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
soil_click "$X9" "$Z9" "jungle seed"
ctl wait 3
J_PLANTED=$(block_at "$X9" "$Y" "$Z9")
echo "block above the grass: $J_PLANTED"
planted "$J_PLANTED" "$JUNGLE_SAPLING" "$JUNGLE_BRANCH" || fail "the jungle seed planted '$J_PLANTED', not $JUNGLE_SAPLING"
[ "$(species_of "$X9" "$Y" "$Z9")" = jungle ] || fail "a fresh jungle sapling reads species '$(species_of "$X9" "$Y" "$Z9")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
meal_click "$X9" "$Z9" "jungle"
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
soil_click "$X10" "$Z10" "mangrove seed"
ctl wait 3
MG_PLANTED=$(block_at "$X10" "$Y" "$Z10")
echo "block above the grass: $MG_PLANTED"
planted "$MG_PLANTED" "$MANGROVE_SAPLING" "$MANGROVE_BRANCH" || fail "the mangrove seed planted '$MG_PLANTED', not $MANGROVE_SAPLING"
[ "$(species_of "$X10" "$Y" "$Z10")" = mangrove ] || fail "a fresh mangrove sapling reads species '$(species_of "$X10" "$Y" "$Z10")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
meal_click "$X10" "$Z10" "mangrove"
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
soil_click "$X11" "$Z11" "crimson seed"
ctl wait 3
CR_PLANTED=$(block_at "$X11" "$Y" "$Z11")
echo "block above the grass: $CR_PLANTED"
planted "$CR_PLANTED" "$CRIMSON_SAPLING" "$CRIMSON_BRANCH" || fail "the crimson seed planted '$CR_PLANTED', not $CRIMSON_SAPLING"
[ "$(species_of "$X11" "$Y" "$Z11")" = crimson ] || fail "a fresh crimson sapling reads species '$(species_of "$X11" "$Y" "$Z11")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
meal_click "$X11" "$Z11" "crimson"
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
soil_click "$X12" "$Z12" "warped seed"
ctl wait 3
W_PLANTED=$(block_at "$X12" "$Y" "$Z12")
echo "block above the grass: $W_PLANTED"
planted "$W_PLANTED" "$WARPED_SAPLING" "$WARPED_BRANCH" || fail "the warped seed planted '$W_PLANTED', not $WARPED_SAPLING"
[ "$(species_of "$X12" "$Y" "$Z12")" = warped ] || fail "a fresh warped sapling reads species '$(species_of "$X12" "$Y" "$Z12")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
meal_click "$X12" "$Z12" "warped"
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
soil_click "$X13" "$Z13" "azalea seed"
ctl wait 3
AZ_PLANTED=$(block_at "$X13" "$Y" "$Z13")
echo "block above the grass: $AZ_PLANTED"
planted "$AZ_PLANTED" "$AZALEA_SAPLING" "$AZALEA_BRANCH" || fail "the azalea seed planted '$AZ_PLANTED', not $AZALEA_SAPLING"
[ "$(species_of "$X13" "$Y" "$Z13")" = azalea ] || fail "a fresh azalea sapling reads species '$(species_of "$X13" "$Y" "$Z13")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
meal_click "$X13" "$Z13" "azalea"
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
soil_click "$X14" "$Z14" "apple oak seed"
ctl wait 3
AO_PLANTED=$(block_at "$X14" "$Y" "$Z14")
echo "block above the grass: $AO_PLANTED"
planted "$AO_PLANTED" "$APPLE_OAK_SAPLING" "$APPLE_OAK_BRANCH" || fail "the apple oak seed planted '$AO_PLANTED', not $APPLE_OAK_SAPLING"
[ "$(species_of "$X14" "$Y" "$Z14")" = apple_oak ] || fail "a fresh apple oak sapling reads species '$(species_of "$X14" "$Y" "$Z14")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
meal_click "$X14" "$Z14" "apple oak"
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
soil_click "$X15" "$Z15" "cocoa seed"
ctl wait 3
CO_PLANTED=$(block_at "$X15" "$Y" "$Z15")
echo "block above the grass: $CO_PLANTED"
planted "$CO_PLANTED" "$COCOA_SAPLING" "$COCOA_BRANCH" || fail "the cocoa seed planted '$CO_PLANTED', not $COCOA_SAPLING"
[ "$(species_of "$X15" "$Y" "$Z15")" = cocoa ] || fail "a fresh cocoa sapling reads species '$(species_of "$X15" "$Y" "$Z15")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
meal_click "$X15" "$Z15" "cocoa"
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
soil_click "$X16" "$Z16" "swamp oak seed"
ctl wait 3
SO_PLANTED=$(block_at "$X16" "$Y" "$Z16")
echo "block above the grass: $SO_PLANTED"
planted "$SO_PLANTED" "$SWAMP_OAK_SAPLING" "$SWAMP_OAK_BRANCH" || fail "the swamp oak seed planted '$SO_PLANTED', not $SWAMP_OAK_SAPLING"
[ "$(species_of "$X16" "$Y" "$Z16")" = swamp_oak ] || fail "a fresh swamp oak sapling reads species '$(species_of "$X16" "$Y" "$Z16")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
meal_click "$X16" "$Z16" "swamp oak"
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
soil_click "$X17" "$Z17" "tall birch seed"
ctl wait 3
TB_PLANTED=$(block_at "$X17" "$Y" "$Z17")
echo "block above the grass: $TB_PLANTED"
planted "$TB_PLANTED" "$TALL_BIRCH_SAPLING" "$TALL_BIRCH_BRANCH" || fail "the tall birch seed planted '$TB_PLANTED', not $TALL_BIRCH_SAPLING"
[ "$(species_of "$X17" "$Y" "$Z17")" = tall_birch ] || fail "a fresh tall birch sapling reads species '$(species_of "$X17" "$Y" "$Z17")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
meal_click "$X17" "$Z17" "tall birch"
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
soil_click "$X18" "$Z18" "mega spruce seed"
ctl wait 3
MS_PLANTED=$(block_at "$X18" "$Y" "$Z18")
echo "block above the grass: $MS_PLANTED"
planted "$MS_PLANTED" "$MEGA_SPRUCE_SAPLING" "$MEGA_SPRUCE_BRANCH" || fail "the mega spruce seed planted '$MS_PLANTED', not $MEGA_SPRUCE_SAPLING"
[ "$(species_of "$X18" "$Y" "$Z18")" = mega_spruce ] || fail "a fresh mega spruce sapling reads species '$(species_of "$X18" "$Y" "$Z18")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
meal_click "$X18" "$Z18" "mega spruce"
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
soil_click "$X19" "$Z19" "mega jungle seed"
ctl wait 3
MJ_PLANTED=$(block_at "$X19" "$Y" "$Z19")
echo "block above the grass: $MJ_PLANTED"
planted "$MJ_PLANTED" "$MEGA_JUNGLE_SAPLING" "$MEGA_JUNGLE_BRANCH" || fail "the mega jungle seed planted '$MJ_PLANTED', not $MEGA_JUNGLE_SAPLING"
[ "$(species_of "$X19" "$Y" "$Z19")" = mega_jungle ] || fail "a fresh mega jungle sapling reads species '$(species_of "$X19" "$Y" "$Z19")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
meal_click "$X19" "$Z19" "mega jungle"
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
soil_click "$X20" "$Z20" "mega crimson seed"
ctl wait 3
MC_PLANTED=$(block_at "$X20" "$Y" "$Z20")
echo "block above the grass: $MC_PLANTED"
planted "$MC_PLANTED" "$MEGA_CRIMSON_SAPLING" "$MEGA_CRIMSON_BRANCH" || fail "the mega crimson seed planted '$MC_PLANTED', not $MEGA_CRIMSON_SAPLING"
[ "$(species_of "$X20" "$Y" "$Z20")" = mega_crimson ] || fail "a fresh mega crimson sapling reads species '$(species_of "$X20" "$Y" "$Z20")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
meal_click "$X20" "$Z20" "mega crimson"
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
soil_click "$X21" "$Z21" "mega warped seed"
ctl wait 3
MW_PLANTED=$(block_at "$X21" "$Y" "$Z21")
echo "block above the grass: $MW_PLANTED"
planted "$MW_PLANTED" "$MEGA_WARPED_SAPLING" "$MEGA_WARPED_BRANCH" || fail "the mega warped seed planted '$MW_PLANTED', not $MEGA_WARPED_SAPLING"
[ "$(species_of "$X21" "$Y" "$Z21")" = mega_warped ] || fail "a fresh mega warped sapling reads species '$(species_of "$X21" "$Y" "$Z21")'"

ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
meal_click "$X21" "$Z21" "mega warped"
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
soil_click "$X22" "$Z22" "birch seed on rooty soil"
ctl wait 3
R_PLANTED=$(block_at "$X22" "$Y" "$Z22")
echo "block above the rooty soil: $R_PLANTED"
planted "$R_PLANTED" "$BIRCH_SAPLING" "$BIRCH_BRANCH" || fail "the birch seed on rooty soil planted '$R_PLANTED', not $BIRCH_SAPLING"
ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give bone meal"
ctl select 1 >/dev/null || fail "cannot select the bone-meal slot"
ctl wait 2
meal_click "$X22" "$Z22" "rooty birch"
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
for _ in $(seq 1 60); do
    ctl wait 20 >/dev/null
    STAGE=$(stage_of "$X2" "$Y" "$Z2")
    if [ "$STAGE" != sapling ] && [ -n "$STAGE" ]; then SPROUTED=1; break; fi
done
ctl command "gamerule random_tick_speed 3" >/dev/null
echo "the random-ticked sapling reached stage '$(stage_of "$X2" "$Y" "$Z2")'"
[ "$SPROUTED" = 1 ] || fail "the sapling never grew from its own random tick in 1200 ticks"
# The advanced block is the oak's own tree, not a neighbour's branch growing over it.
[ "$(species_of "$X2" "$Y" "$Z2")" = oak ] \
    || fail "the random-ticked sapling reads species '$(species_of "$X2" "$Y" "$Z2")', not oak"

# ---------------------------------------------------------------------------
# 3n. the leaves' age-decay: a leaves cell keeps itself beside its branch (the
#     readout names its nearest-branch distance and hydro) and isolated cells
#     age to air on their own random tick. The jar ages a cell at 1 in 100 on
#     half of its random ticks, so one cell is a coin flip and a grid of
#     isolated cells is the decidable assertion.
# ---------------------------------------------------------------------------
say "leaves keep beside a branch and isolated cells age to air"
ctl command "gamerule random_tick_speed 0" >/dev/null
BX=$((PX - 10)); BY=103; BZ=$((PZ + 2))
ctl command "setblock $BX $BY $BZ $LEAVES" >/dev/null
ctl command "setblock $((BX - 1)) $BY $BZ $BRANCH" >/dev/null
ctl wait 2
SUP_LINE=$(info "$BX" "$BY" "$BZ")
echo "  supported: $SUP_LINE"
SUP_DIST=$(sed -n 's/.*leaf_dist=\([^ ]*\).*/\1/p' <<< "$SUP_LINE")
SUP_HYDRO=$(sed -n 's/.*leaf_hydro=\([0-9]*\).*/\1/p' <<< "$SUP_LINE")
echo "  supported branch distance=$SUP_DIST hydro=$SUP_HYDRO"
[ "$SUP_DIST" = 1 ] || fail "the branch-supported cell reads branch distance '$SUP_DIST', not 1"
[ "$SUP_HYDRO" = 4 ] || fail "the branch-supported cell reads hydro '$SUP_HYDRO', not 4"
# The vanilla differential: the same random ticks must decay vanilla's own
# distance-7 leaves, or the random ticks below prove nothing.
VX=$((PX - 13)); VY=$BY; VZ=$BZ
ctl command "setblock $VX $VY $VZ minecraft:oak_leaves[distance=7]" >/dev/null
# A grid of isolated dynamic cells, two apart so none is another's neighbour.
POP_X1=$((PX - 22)); POP_X2=$((PX - 16))
POP_Y1=$BY; POP_Y2=$((BY + 6))
POP_Z1=$BZ; POP_Z2=$((BZ + 4))
for i in 0 1 2 3; do
    for j in 0 1 2 3; do
        for k in 0 1 2; do
            ctl command "setblock $((PX - 16 - i * 2)) $((BY + j * 2)) $((BZ + k * 2)) $LEAVES" >/dev/null
        done
    done
done
ctl wait 1 >/dev/null
POP_START=$(count_blocks "$POP_X1" "$POP_Y1" "$POP_Z1" "$POP_X2" "$POP_Y2" "$POP_Z2" "$LEAVES")
echo "  isolated leaves cells placed: $POP_START"
[ "$POP_START" -ge 32 ] || fail "only $POP_START isolated leaves cells are in the grid"
ctl command "gamerule random_tick_speed 1000" >/dev/null
VAN=0
LEFT=$POP_START
for _ in $(seq 1 20); do
    [ "$(block_at "$VX" "$VY" "$VZ")" = "minecraft:oak_leaves" ] || { VAN=1; }
    LEFT=$(count_blocks "$POP_X1" "$POP_Y1" "$POP_Z1" "$POP_X2" "$POP_Y2" "$POP_Z2" "$LEAVES")
    [ "$VAN" = 1 ] && [ "$LEFT" -lt "$POP_START" ] && break
    ctl wait 10 >/dev/null
done
echo "  the vanilla differential decayed: $VAN"
[ "$VAN" = 1 ] || fail "the vanilla leaves did not decay in 200 ticks: random ticks are not running"
echo "  $((POP_START - LEFT)) of $POP_START isolated leaves cells aged to air in 200 ticks"
[ "$LEFT" -lt "$POP_START" ] || fail "no isolated leaves cell aged in 200 ticks"
SUP_NOW=$(block_at "$BX" "$BY" "$BZ")
echo "  the supported cell after the random ticks: $SUP_NOW"
[ "${SUP_NOW%%\[*}" = "$LEAVES" ] || fail "the branch-supported leaves cell decayed ('$SUP_NOW')"
ctl command "gamerule random_tick_speed 3" >/dev/null

if [ -n "${SHOT_DIR:-}" ]; then
    say "a frame of the leaves"
    mkdir -p "$SHOT_DIR"
    goto "$((BX + 2))" "$((BZ + 2))"
    ctl look-at-block "$BX" "$BY" "$BZ" >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
    ctl screenshot "$SHOT_DIR/leaf_decay.png" >/dev/null || echo "  screenshot failed" >&2
fi

if [ "$SELFTEST" = 1 ] || [ "$SELFTEST" = leaf-decay ]; then
    say "selftest: expect the branch-supported leaves cell to have decayed (must fail)"
    SUP_END=$(block_at "$BX" "$BY" "$BZ")
    [ "${SUP_END%%\[*}" != "$LEAVES" ] || fail "SELFTEST: the branch-supported leaves cell did not decay (selftest: must fail)"
    echo "SELFTEST unexpectedly saw the supported leaves cell decay"
fi

# ---------------------------------------------------------------------------
# 3o. the branch radius: a branch block carries the jar's radius state
#     (BranchBlock.RADIUS) and the leaves' cell kit reads only a twig
#     (CellKits.getCellForBranch: a branch of radius 1 hydrates, a thick one is
#     a null cell). A grid of leaves around thick branches ages to air; the
#     twig-supported cell stays.
# ---------------------------------------------------------------------------
say "a branch carries its radius and the leaves read only a twig"
ctl command "gamerule random_tick_speed 0" >/dev/null
# A fresh oak on its own clear platform (Z = PZ + 40, used by no earlier phase):
# the radius states are read back in the same session that wrote them.
ROX=$((PX + 2)); ROZ=$((PZ + 40))
ctl command "fill $((ROX - 4)) 100 $((ROZ - 4)) $((ROX + 4)) 100 $((ROZ + 4)) minecraft:stone" >/dev/null
ctl command "fill $((ROX - 4)) 101 $((ROZ - 4)) $((ROX + 4)) 101 $((ROZ + 4)) minecraft:grass_block" >/dev/null
ctl command "fill $((ROX - 4)) 102 $((ROZ - 4)) $((ROX + 4)) 114 $((ROZ + 4)) minecraft:air" >/dev/null
teleport_to "$ROX" "$ROZ"
stand "$ROX" "$ROZ"
ctl command "gamemode survival @s" >/dev/null
ctl command "item replace entity @s hotbar.0 with $SEED 4" >/dev/null || fail "cannot give the radius acorn"
ctl select 1 >/dev/null || fail "cannot select the radius acorn"
ctl wait 2 >/dev/null
ctl look-at-block "$ROX" 101 "$ROZ" up >/dev/null || true
R_PLANT=$(ctl interact "$ROX" 101 "$ROZ" up 2>&1) || {
    stand "$ROX" "$ROZ"
    ctl wait 2 >/dev/null
    R_PLANT=$(ctl interact "$ROX" 101 "$ROZ" up 2>&1) || fail "the radius oak's acorn click failed: $R_PLANT"
}
ctl wait 2 >/dev/null
R_PLANTED=$(block_at "$ROX" "$Y" "$ROZ")
echo "  the radius oak's sapling: $R_PLANTED"
planted "$R_PLANTED" "$SAPLING" "$BRANCH" || fail "the radius oak planted '$R_PLANTED', not a sapling"
ctl command "item replace entity @s hotbar.0 with minecraft:bone_meal 8" >/dev/null || fail "cannot give the radius bone meal"
ctl select 1 >/dev/null || fail "cannot select the radius bone meal"
ctl wait 2 >/dev/null
R_SPROUT=$(ctl interact "$ROX" "$Y" "$ROZ" 2>&1) || {
    stand "$ROX" "$ROZ"
    ctl wait 2 >/dev/null
    R_SPROUT=$(ctl interact "$ROX" "$Y" "$ROZ" 2>&1) || fail "the radius oak's bone-meal click failed: $R_SPROUT"
}
echo "  radius oak sprout reply: $R_SPROUT"
ctl wait 3 >/dev/null
for _ in $(seq 1 80); do
    [ "$(stage_of "$ROX" "$Y" "$ROZ")" = mature ] && break
    ctl wait 20 >/dev/null
done
[ "$(stage_of "$ROX" "$Y" "$ROZ")" = mature ] || fail "the radius oak did not mature (stage $(stage_of "$ROX" "$Y" "$ROZ"))"
echo "  the radius oak: $(info "$ROX" "$Y" "$ROZ")"
# Its trunk base is thick and its tips are twigs (the plan's radii), so both the
# readback and the leaves' kit are proved on the product's own states.
R_BASE_STATE=$(state_at "$ROX" "$Y" "$ROZ")
echo "  the trunk base reads: $R_BASE_STATE"
case "$R_BASE_STATE" in dynamictrees:oak_branch\[radius=*) ;; *) fail "the trunk base reads '$R_BASE_STATE', no radius state" ;; esac
R_BASE=$(sed -n 's/.*radius=\([0-9][0-9]*\).*/\1/p' <<< "$R_BASE_STATE")
echo "  trunk base radius=$R_BASE"
[ "$R_BASE" -ge 2 ] || fail "the trunk base radius is $R_BASE, not thick"
R_LINE=$(info "$ROX" "$Y" "$ROZ")
R_TIPS=$(sed -n 's/.*tips=\([^ ]*\).*/\1/p' <<< "$R_LINE")
[ -n "$R_TIPS" ] && [ "$R_TIPS" != none ] || fail "the radius oak names no tips: $R_LINE"
TIP=${R_TIPS%%;*}
TIP_X=${TIP%%,*}; TIP_REST=${TIP#*,}; TIP_Y=${TIP_REST%%,*}; TIP_Z=${TIP_REST#*,}
TIP_STATE=$(state_at "$TIP_X" "$TIP_Y" "$TIP_Z")
echo "  the first tip reads: $TIP_STATE"
[ "$TIP_STATE" = "dynamictrees:oak_branch[radius=1]" ] || fail "the tip reads '$TIP_STATE', not a radius-1 twig"
# The canopy leaf above the twig: distance 1, hydro 4 (the kit answers from a twig).
TW_LINE=$(info "$TIP_X" "$((TIP_Y + 1))" "$TIP_Z")
echo "  twig: $TW_LINE"
TW_DIST=$(sed -n 's/.*leaf_dist=\([^ ]*\).*/\1/p' <<< "$TW_LINE")
TW_HYDRO=$(sed -n 's/.*leaf_hydro=\([0-9][0-9]*\).*/\1/p' <<< "$TW_LINE")
TW_RAD=$(sed -n 's/.*branch_radius=\([^ ]*\).*/\1/p' <<< "$TW_LINE")
[ "$TW_DIST" = 1 ] || fail "the twig-supported cell reads distance '$TW_DIST', not 1"
[ "$TW_HYDRO" = 4 ] || fail "the twig-supported cell reads hydro '$TW_HYDRO', not 4"
[ "$TW_RAD" = 1 ] || fail "the twig-supported cell reads branch_radius '$TW_RAD', not 1"
# Leaves beside the thick trunk: the kit answers null, so hydro 0.
TH_X=$((ROX + 1)); TH_Y=$Y; TH_Z=$ROZ
ctl command "setblock $TH_X $TH_Y $TH_Z $LEAVES" >/dev/null
ctl wait 2
TH_LINE=$(info "$TH_X" "$TH_Y" "$TH_Z")
echo "  thick: $TH_LINE"
TH_HYDRO=$(sed -n 's/.*leaf_hydro=\([0-9][0-9]*\).*/\1/p' <<< "$TH_LINE")
TH_RAD=$(sed -n 's/.*branch_radius=\([^ ]*\).*/\1/p' <<< "$TH_LINE")
[ "$TH_HYDRO" = 0 ] || fail "a thick branch hydrates ($TH_HYDRO)"
[ "$TH_RAD" = "$R_BASE" ] || fail "the leaves read branch_radius '$TH_RAD', not $R_BASE"
# A shell of leaves around the thick trunk cells: all hydro 0, and at least one ages
# to air under random ticks while the twig-supported cell stays.
for DX in -1 1; do
    for DY in 0 1 2; do
        ctl command "setblock $((ROX + DX)) $((Y + DY)) $ROZ $LEAVES" >/dev/null
    done
done
for DZ in -1 1; do
    for DY in 0 1 2; do
        ctl command "setblock $ROX $((Y + DY)) $((ROZ + DZ)) $LEAVES" >/dev/null
    done
done
ctl wait 1 >/dev/null
T_START=$(count_blocks "$((ROX - 1))" "$Y" "$((ROZ - 1))" "$((ROX + 1))" "$((Y + 2))" "$((ROZ + 1))" "$LEAVES")
echo "  thick-branch leaves cells placed: $T_START"
[ "$T_START" -ge 8 ] || fail "only $T_START thick-branch leaves cells"
ctl command "gamerule random_tick_speed 1000" >/dev/null
T_LEFT=$T_START
for _ in $(seq 1 80); do
    T_LEFT=$(count_blocks "$((ROX - 1))" "$Y" "$((ROZ - 1))" "$((ROX + 1))" "$((Y + 2))" "$((ROZ + 1))" "$LEAVES")
    [ "$T_LEFT" -lt "$T_START" ] && break
    ctl wait 10 >/dev/null
done
echo "  $((T_START - T_LEFT)) of $T_START thick-branch leaves cells aged to air"
[ "$T_LEFT" -lt "$T_START" ] || fail "no leaves cell beside the thick trunk aged"
TW_NOW=$(state_at "$TIP_X" "$((TIP_Y + 1))" "$TIP_Z")
echo "  the twig-supported cell after the random ticks: $TW_NOW"
[ "${TW_NOW%%\[*}" = "$LEAVES" ] || fail "the twig-supported leaves cell decayed ('$TW_NOW')"
ctl command "gamerule random_tick_speed 3" >/dev/null
ctl command "gamemode creative @s" >/dev/null

if [ -n "${SHOT_DIR:-}" ]; then
    say "a frame of the branch radius"
    mkdir -p "$SHOT_DIR"
    goto "$((ROX + 3))" "$((ROZ + 3))"
    ctl look-at-block "$ROX" "$((Y + 2))" "$ROZ" >/dev/null 2>&1 || true
    ctl wait 2 >/dev/null
    ctl screenshot "$SHOT_DIR/branch_radius.png" >/dev/null || echo "  screenshot failed" >&2
fi

if [ "$SELFTEST" = 1 ] || [ "$SELFTEST" = branch-radius ]; then
    say "selftest: expect the twig-supported leaves cell to have decayed (must fail)"
    TW_END=$(state_at "$TIP_X" "$((TIP_Y + 1))" "$TIP_Z")
    [ "${TW_END%%\[*}" != "$LEAVES" ] || fail "SELFTEST: the twig-supported leaves cell did not decay (selftest: must fail)"
    echo "SELFTEST unexpectedly saw the twig-supported leaves cell decay"
fi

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

echo "PASS: the dendro potions brew at a brewing stand and act on the rooty soil's fertility (a biochar agent is inert and unspent, a freshly grown oak reads fertility=15/15, a depletion agent empties it to 0/15 and freezes the steps for 40 ticks while a control oak grows and leaves a glass bottle, a mega agent re-species a spruce and is refused on an oak, a growth agent refills it to 15/15 and forces pulses with one point drawn per eight growths, a wrong base is refused and the harvest agent has no recipe); the acorn plants an oak sapling on soil and refuses stone; a bone-meal click sprouts it; it grows through sprout -> trunk -> branches -> canopy -> mature with a strictly rising block count; the finished tree is $TREE_BRANCH branch blocks and $TREE_LEAVES leaves with no sapling left; a birch plants from its own seed and grows its own branch blocks; the birch record survives a quit and relaunch and growth resumes; an acacia plants from its own seed, grows its own branch blocks and reads back species=acacia while the oak keeps species=oak and the birch keeps species=birch with no cross-species block; a cherry plants from its own seed, grows its own branch blocks and reads back species=cherry while the acacia keeps species=acacia and the oak keeps species=oak with no cross-species block; a spruce plants from its own seed, grows its own branch blocks and reads back species=spruce while the cherry keeps species=cherry and the acacia keeps species=acacia with no cross-species block; a dark oak plants from its own seed, grows its own branch blocks and reads back species=dark_oak while the spruce keeps species=spruce and the cherry keeps species=cherry with no cross-species block; a jungle plants from its own seed, grows its own branch blocks and reads back species=jungle while the dark oak keeps species=dark_oak and the spruce keeps species=spruce with no cross-species block; a mangrove plants from its own seed, grows its own branch blocks and reads back species=mangrove while the jungle keeps species=jungle and the dark oak keeps species=dark_oak with no cross-species block; a crimson plants from its own seed, grows its own branch blocks and reads back species=crimson while the mangrove keeps species=mangrove and the jungle keeps species=jungle with no cross-species block; a warped plants from its own seed, grows its own branch blocks and reads back species=warped while the crimson keeps species=crimson and the mangrove keeps species=mangrove with no cross-species block; an azalea plants from its own seed, grows its own branch blocks and reads back species=azalea while the warped keeps species=warped and the crimson keeps species=crimson with no cross-species block; an apple oak plants from its own seed, grows its own branch blocks and reads back species=apple_oak while the warped keeps species=warped and the crimson keeps species=crimson with no cross-species block; a cocoa plants from its own seed, grows its own branch blocks and reads back species=cocoa while the warped keeps species=warped and the crimson keeps species=crimson with no cross-species block; a swamp oak plants from its own seed, grows its own branch blocks and reads back species=swamp_oak while the warped keeps species=warped and the crimson keeps species=crimson with no cross-species block; a tall birch plants from its own seed, grows its own branch blocks and reads back species=tall_birch while the warped keeps species=warped and the crimson keeps species=crimson with no cross-species block; a mega spruce plants from its own seed, grows its own branch blocks and reads back species=mega_spruce while the warped keeps species=warped and the crimson keeps species=crimson with no cross-species block; a mega jungle plants from its own seed, grows its own branch blocks and reads back species=mega_jungle while the warped keeps species=warped and the crimson keeps species=crimson with no cross-species block; a mega crimson plants from its own seed, grows its own branch blocks and reads back species=mega_crimson while the warped keeps species=warped and the crimson keeps species=crimson with no cross-species block; a mega warped plants from its own seed, grows its own branch blocks and reads back species=mega_warped while the warped keeps species=warped and the crimson keeps species=crimson with no cross-species block; a sprouted tree roots its soil (the grass under the oak becomes dynamictrees:rooty_grass_block, and a fresh sapling leaves it minecraft:grass_block) and a sapling grown on rooty soil keeps it rooted; a chopped oak's rooty soil decays back to grass on the next pulse while an untouched oak keeps its rooty soil; an abandoned rooty soil decays to grass from its own random tick while a living oak's rooty soil is kept; rooty water is carried and reads back as itself in a water pool; a sapling left alone grows from its own random tick; four spruce seeds in the 2x2 grid craft one mega spruce seed and are consumed, while four oak seeds and three spruce seeds craft nothing; the undergrowth feature places a tiny oak undergrowth tree on grass (one oak branch and a cap of oak undergrowth leaves) and its jungle twin places jungle undergrowth leaves, while the same feature on stone places nothing, the leaves read as #minecraft:leaves and the trunk as #minecraft:logs, and shearing the leaves drops oak leaves; the huge mushroom feature places a stem column and a cap on grass and nothing on stone; dirt over a bucket crafts the dirt bucket, which converts an acorn to the oak's primitive sapling and back with the acorn consumed and the bucket returned (a stick converts nothing), and emptying it on the ground places dirt and leaves a bucket; chopping a grown oak's branch fells it into a falling entity whose payload drops only when it lands (the untouched oak keeps its trunk, and the same axe on oak planks breaks them at once); the fall crushes the cow beside the trunk while the cow outside its reach keeps its health; the fall plays the jar's start sound at the chop and its end sound and water splash at the landing, the carried sound events resolve and an unknown one does not; the apple oak's fruit ages to 3 under random ticks, a ripe one drops an apple when broken or hand-harvested and an unripe one drops nothing, the harvest agent re-places the harvested fruit and ripens it, and the plan's fruits sit only at branch tips whose coordinate hash passes the jar's gate (a refused tip bears none); an axe strips a branch into its species' stripped branch and wears by exactly one, an empty hand and a stick leave it, a stripped base is still the tree's branch so its record survives a pulse, and the stripped branch is tagged and drops its stripped log; a species' leaves drop its seed only when the seed-entry roll passes (the readout names a passing cell that drops an oak seed and a refused cell that drops none), while the apple oak's leaves and the cocoa's always refuse; a leaves cell beside its branch reads hydro=4 at branch distance 1 and stays while under random ticks at least one of a grid of isolated dynamic leaves cells ages to air and a vanilla oak_leaves differential decays; a branch reads its radius state back and the leaves beside a thick branch read hydro=0 and age to air while the leaves beside a radius-1 twig read hydro=4 and stay"
