# Dynamic Trees — Horizon port

A clean-room Rust port of **Dynamic Trees 1.7.2**
([`DynamicTreesTeam/DynamicTrees`](https://github.com/DynamicTreesTeam/DynamicTrees),
branch `release/1.21.1`, commit `8bf66d83…`, **MIT**) to Horizon / Minecraft Java 26.3.

Dynamic Trees replaces vanilla tree growth with trees that grow procedurally over time.
A seed planted on soil becomes a sapling; the sapling's own random tick or a bone-meal
click starts the tree; and it then grows through named stages — sprout, trunk, branches,
canopy, mature — placing trunk, branches and leaves progressively, and resuming after a
relaunch from a world-level record (`<save>/horizon-mod-data/dynamictrees/trees.tsv`).

## Implemented so far

Nineteen species, each with its own ids and its own numbers from the jar's data files:

- **oak** (`oak_seed`, `oak_sapling`, `oak_branch`, `oak_leaves`)
- **birch** (`birch_seed`, `birch_sapling`, `birch_branch`, `birch_leaves`)
- **acacia** (`acacia_seed`, `acacia_sapling`, `acacia_branch`, `acacia_leaves`)
- **cherry** (`cherry_seed`, `cherry_sapling`, `cherry_branch`, `cherry_leaves`)
- **spruce** (`spruce_seed`, `spruce_sapling`, `spruce_branch`, `spruce_leaves`)
- **dark oak** (`dark_oak_seed`, `dark_oak_sapling`, `dark_oak_branch`, `dark_oak_leaves`)
- **jungle** (`jungle_seed`, `jungle_sapling`, `jungle_branch`, `jungle_leaves`)
- **mangrove** (`mangrove_seed`, `mangrove_sapling`, `mangrove_branch`, `mangrove_leaves`)
- **crimson** (`crimson_seed`, `crimson_sapling`, `crimson_branch`, `crimson_leaves`)
- **warped** (`warped_seed`, `warped_sapling`, `warped_branch`, `warped_leaves`)
- **azalea** (`azalea_seed`, `azalea_sapling`, `azalea_branch`, `azalea_leaves`)
- **apple oak** (`apple_oak_seed`, `apple_oak_sapling`, `apple_oak_branch`, `apple_oak_leaves`)
- **cocoa** (`cocoa_seed`, `cocoa_sapling`, `cocoa_branch`, `cocoa_leaves`)
- **swamp oak** (`swamp_oak_seed`, `swamp_oak_sapling`, `swamp_oak_branch`, `swamp_oak_leaves`)
- **tall birch** (`tall_birch_seed`, `tall_birch_sapling`, `tall_birch_branch`, `tall_birch_leaves`)
- **mega spruce** (`mega_spruce_seed`, `mega_spruce_sapling`, `mega_spruce_branch`, `mega_spruce_leaves`)
- **mega jungle** (`mega_jungle_seed`, `mega_jungle_sapling`, `mega_jungle_branch`, `mega_jungle_leaves`)
- **mega crimson** (`mega_crimson_seed`, `mega_crimson_sapling`, `mega_crimson_branch`, `mega_crimson_leaves`)
- **mega warped** (`mega_warped_seed`, `mega_warped_sapling`, `mega_warped_branch`, `mega_warped_leaves`)

The growth plan honours each species' `signal_energy`, `growth_rate`,
`lowest_branch_height` and `tapering` (the last recorded, not modelled). `/dynamictrees
info <pos>` and `/dynamictrees list` report the species, stage, steps and block counts.

The rooty soils: when a sapling sprouts, the soil under it becomes the matching rooty
block (`minecraft:grass_block` → `dynamictrees:rooty_grass_block`), as upstream's
`transitionToTree` does, and a rooty soil is itself plantable soil. All 30 of the jar's
`rooty_*` blocks are carried; `rooty_water` is the jar's water-roots cross, declared on the
pin's `seagrass` template because its primitive soil is water, a fluid with no block model.

The rooty soil's fertility (the jar's `SoilBlock.FERTILITY`, 0 depleted to 15 full): a
sprouted tree starts at 15 and every successful growth draws from the soil once per
`soil_longevity` (the jar's default 8; 16 times as rare on a failed pulse). A dry soil
grows nothing. The depletion agent empties it (and is refused on a dry one), the growth
agent fills it and forces pulses until it is dry. The value lives in the tree record, not
in the soil block, and `/dynamictrees info` reads it as `fertility=<n>/15`.

The soil decayer (the jar's `SoilBlockDecayer`): when a tree's trunk base is chopped, the
next pulse prunes its record and its rooty soil returns to the primitive block it covers
(`dynamictrees:rooty_grass_block` → `minecraft:grass_block`); a soil that is not rooty is
left alone. A rooty soil with no tree on it also decays from its own random tick
(upstream's `SoilBlock.updateTree`), so a soil left behind without a record still returns
to its primitive.

The jar's mega seed recipe (`dynamictrees:mega_seed`): four seeds of a species with a mega
variant in one crafting grid craft one seed of that mega species (spruce, jungle, crimson,
warped), and the four seeds are consumed. A species without a mega variant (the oak) and a
grid of three seeds craft nothing. It is a mod crafting kind registered at this pin, not a
vanilla recipe, so it has no recipe-book page.

The falling tree (the jar's `FallingTreeEntity`): chopping a branch of a recorded tree fells
the whole tree at once into a `dynamictrees:falling_tree` general entity, which carries the
felled blocks' drops and spawns them where the trunk stood when it lands, 60 ticks later
(upstream's fallover window is 20 ticks at the earliest and `120 + trunkHeight` at the
latest). On landing it also crushes: every living entity under the fallen tree's reach (its
trunk's height around the base) takes the jar's own `dynamictrees:falling_tree` damage type
(its `damage_type` data file is carried), once, for 3 damage per wood block; the jar's
immune entity types (the bee, the turtle and the allay, from its
`falling_tree_damage_immune` tag) are spared. An untouched tree keeps its trunk, and the
same axe on a plain block breaks it at once. The fall's rotation and gravity are render-only
and are not modelled; the entity is not saved. Its sounds are the jar's own: the start event
plays at the chop and the end event at the landing through the pin's sound helpers, pitched
by the wood as upstream does, with the fungus set for the crimson, warped and mega fungus
species and the water splash when it lands in water; all eleven events of the jar's
`sounds.json` and their 29 samples are carried.

The dirt bucket (`dynamictrees:dirt_bucket`, dirt over a bucket) and the jar's seed
conversion (`dynamictrees:seed_conversion`): the bucket plus a species' seed in a crafting
grid gives that species' primitive sapling (the vanilla sapling, fungus, propagule or the
apple oak's apple), and the bucket plus the primitive item gives the seed back; the bucket is
its own crafting remainder, so it survives the craft. A stick converts nothing. Right-clicking
with the bucket empties it: it drops a dirt block and leaves an empty bucket (a creative hand
keeps it).

The Woodland Staff (`dynamictrees:staff`): upstream's creative tool that copies and pastes
tree states, as this port's own state. Right-clicking one of a tree's blocks copies its
species, the seed its plan was drawn from and how far it had grown; sneaking copies the
species alone, keeping the code. Right-clicking a soil pastes it: a sapling for a sapling
code, otherwise the copied plan placed up to its step and recorded as a growing tree. A
survival paste spends the staff. `/dynamictrees createstaff <species>` makes a staff of a
named species (upstream's `/dt createstaff`; the pin has no item-entity spawn, so it goes to
the player). The JoCode itself is the cell-kit solver's, which this port does not model: the
code is the port's own plan state, so a staff copies a tree of this port, not a Java JoCode.

The dendro potions (`dynamictrees:dendro_potion`): the jar's agents, brewed at a brewing
stand. A thick potion and charcoal brew the biochar base; the base and a slime ball, brown
mushroom or bone block brew the depletion, mega and burgeoning agents (the harvest agent
has no recipe: the jar marks it inactive, but its fruit effect works when it is given).
Used on one of a recorded tree's blocks, a
depletion agent stops its growth for 15 attempted pulses, a mega agent turns it into its
mega species (only where one exists: spruce, jungle, crimson and warped), a burgeoning
agent forces 15 of its pulses, and the harvest agent re-places a harvested fruit and
ripens a young one with its forced fruit ticks; the biochar base has no tree effect.
Survival takes the potion and leaves a glass bottle. The agents' colour tint and the
per-agent tooltip are not ported (client UI).

The undergrowth species (`oak_undergrowth`, `jungle_undergrowth`): upstream places them only
from a post-generation worldgen feature this port has no host for, so they are carried as a
`dynamictrees:undergrowth` feature type (the pin's `register_feature_type`) with their two
leaves blocks. `place feature dynamictrees:oak_undergrowth` on an acceptable soil places one
tiny tree (one trunk and a five-leaf cap); on stone it places nothing. The feature's config
names the species (`{"type": "dynamictrees:undergrowth", "species": "jungle_undergrowth"}`).

The huge mushroom undergrowth: upstream's `HugeMushroomUndergrowthGenFeature` scatters small
huge mushrooms under a dark oak canopy in worldgen, which this port has no host for, so one
huge mushroom is a `dynamictrees:huge_mushroom_undergrowth` feature type instead, with
upstream's `HugeMushroomGenFeature` cap voxmaps and height rule (a stem column and a brown or
red cap, 5 to 10 blocks tall). `place feature dynamictrees:huge_mushroom_undergrowth` on an
acceptable soil places one mushroom; on stone it places nothing. An optional `height` config
field forces the height (anything below 2 draws a random one, as upstream does).

The apple oak's fruit (the jar's `FruitBlock` and `FruitGenFeature`): the apple oak's plan
places a `dynamictrees:apple` block at every branch tip whose coordinate hash passes the
jar's gate (`(CoordUtils.coordHashCode(pos, 0) & 3) == 0`, one position in four), up to the
jar's `QUANTITY` (4), each hanging under its canopy. It
has vanilla's `age` 0-3: its own random tick grows it one step with the jar's 0.2 growth
chance (`random.nextFloat() < growthChance`), and at age 3 it drops an
apple when it is broken or harvested by hand; a younger fruit drops nothing. The jar's
blockstate, its four age models and its apple texture are carried byte-identically;
`/dynamictrees info` names every fruit's cell and every branch tip.

Branch stripping (the jar's `BranchBlock.stripBranch`): clicking a branch with an axe
turns the cell into that species' `dynamictrees:stripped_<species>_branch` and wears the axe
by one (a creative hand wears nothing). An empty hand or a non-axe item leaves the branch.
A stripped branch is still the tree's branch: its base is not pruned, and chopping it fells
the tree like the branch. The jar's radius gate (`minRadiusForStrip`), the radius-1 write
and the `axeDamageMode` config are not modelled (this port's branch cells have no radius).

The leaves' seed drop (the jar's `SeedItemLootPoolEntry` and `SeasonalSeedDropChance`):
breaking a species' leaves drops that species' seed at the jar's table-bonus chance (1/64
with no fortune, up to 1/16 with fortune III) when the seasonal condition passes (always
full without a seasons mod, which is upstream's null season provider), and only for a
species that drops seeds - the apple oak (whose seed is in its fruit) and the cocoa (the
jar's `drop_seeds: false`) never do. Shears or silk touch take the leaves item instead, as
upstream's loot alternatives do. The roll is deterministic (the tree's seed and the cell),
so `/dynamictrees info <leaves pos>` names it before the break; the jar draws the loot
random.

The voluntary seed drops (the jar's `Species.getVoluntaryDrops` and
`VoluntarySeedDropChance`): on a natural pulse a grown tree rolls the jar's voluntary chance
(1 % by default: the config rate times the seasonal factor, full without a seasons mod) and,
when it passes, drops its species' seed one block above a branch end, where it falls to the
ground. A growth agent's forced pulses are upstream's non-natural updates and drop nothing.
The roll is deterministic (the tree's seed and the pulse), so `/dynamictrees info <tree pos>`
names `pulse`, the next `vol_pass` and `vol_refuse` pulse and `vol_chance` before they run;
the jar draws the loot random.

The leaves' age-decay (the jar's `DynamicLeavesBlock`): a leaves cell keeps itself alive
from the branches around it through its species' cell kit (the jar's `CellKit` - deciduous,
conifer, acacia, dark oak, azalea or nether fungus), and a cell with no branch within that
kit's reach turns to air. It ages on its own random tick at the jar's rate (the
`treeGrowthMultiplier` 0.5 gate, then a 1-in-100 chance) and writes the resulting hydro into
vanilla's `distance` property. `/dynamictrees info <leaves pos>` names `leaf_kit`,
`leaf_dist` (the nearest branch through the canopy) and `leaf_hydro`. The jar's incremental
cell updates are modelled as the kit's distance chain; the neighbour-driven scheduled tick,
the light, smother and waterlogging removals and the leaf regrowth around a hydrated cell
are not modelled.

## Not yet ported

- The tree-pack add-on API (`com/dtteam/dynamictrees/api/**`) — Java interfaces a
  Horizon port cannot host; recorded `blocked(cannot-host-java-api)`.
- The cell-kit solver: the port uses a deterministic seeded plan that spends the same
  signal budget instead.
- Rooty soil fertility is carried in the tree record, not in the soil's block entity (the
  pin reverts a block entity's own writes inside its tick). Branch radius is modelled:
  a branch carries its radius state, the trunk tapers from a thick base to a twig, and
  the leaves' cell kit reads a branch only at the primary thickness. Rot, disease and
  particles are not ported (the
  falling tree's own sounds are; an axe strips a branch into the species' stripped branch
  and wears by one, but the strip's radius gate and the radius-1 write are not modelled).
  The falling tree's fall animation (rotation, gravity, bounces) is not modelled: the entity
  crushes what is under it, carries the payload and drops it when it lands, and is not
  saved.
- The dendro pouch, the manual,
  the config screens, the Jade/WTHIT plugins and worldgen replacement of vanilla trees.
- The dendro potions' client half (the colour tint, the per-agent tooltip) and the
  harvest agent's lingering effector entity (its effect is applied at once, as every
  agent's is).

## The package (flat SDK layout, mod API 0.2)

```text
dynamictrees.hmod      the delivered package (built by `cargo horizon-mod build`)
horizon-mod.toml       the manifest and the only identity: id, version, api, [native] pins
Cargo.toml             one crate; its only dependency is the pinned SDK's API crate
src/lib.rs             the one `impl mod_api::Hooks` (the Parts, the tick, the command)
src/runtime.rs         the pure rules (species table, plan, stages, record rows) + tests
src/glue.rs            the game-side transport (Parts, growth tick, record, readout)
assets/ data/          the carried content (blocks, items, models, loot, tags, lang)
LICENSE                MIT, the upstream licence
LICENSE-NOTICE.md      licence provenance
tools/carry.py         the carry manifest and its `--check`
tools/e2e.sh           the in-game scenario (needs a launcher-built game; see its header)
```

The delivered package is `dynamictrees.hmod` at the port root, built from this tree by
`cargo horizon-mod build`; `RECEIPT.md` carries its size, SHA-256 and version, and
`notes.md` the full record.

`notes.md` is the full record (gate, per-slice verification, coverage table, gaps);
`VALIDATION.md` has the in-game transcripts.
