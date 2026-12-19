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
`transitionToTree` does, and a rooty soil is itself plantable soil. 29 of the jar's 30
`rooty_*` blocks are carried; `rooty_water` is a recorded gap.

The rooty soil's fertility (the jar's `SoilBlock.FERTILITY`, 0 depleted to 15 full): a
sprouted tree starts at 15 and every successful growth draws from the soil once per
`soil_longevity` (the jar's default 8; 16 times as rare on a failed pulse). A dry soil
grows nothing. The depletion agent empties it (and is refused on a dry one), the growth
agent fills it and forces pulses until it is dry. The value lives in the tree record, not
in the soil block, and `/dynamictrees info` reads it as `fertility=<n>/15`.

The soil decayer (the jar's `SoilBlockDecayer`): when a tree's trunk base is chopped, the
next pulse prunes its record and its rooty soil returns to the primitive block it covers
(`dynamictrees:rooty_grass_block` → `minecraft:grass_block`); a soil that is not rooty is
left alone.

The jar's mega seed recipe (`dynamictrees:mega_seed`): four seeds of a species with a mega
variant in one crafting grid craft one seed of that mega species (spruce, jungle, crimson,
warped), and the four seeds are consumed. A species without a mega variant (the oak) and a
grid of three seeds craft nothing. It is a mod crafting kind registered at this pin, not a
vanilla recipe, so it has no recipe-book page.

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
has no recipe: the jar marks it inactive). Used on one of a recorded tree's blocks, a
depletion agent stops its growth for 15 attempted pulses, a mega agent turns it into its
mega species (only where one exists: spruce, jungle, crimson and warped), and a burgeoning
agent forces 15 of its pulses; the biochar base has no tree effect. Survival takes the
potion and leaves a glass bottle. The agents' colour tint and the per-agent tooltip are
not ported (client UI).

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

## Not yet ported

- The tree-pack add-on API (`com/dtteam/dynamictrees/api/**`) — Java interfaces a
  Horizon port cannot host; recorded `blocked(cannot-host-java-api)`.
- The cell-kit solver: the port uses a deterministic seeded plan that spends the same
  signal budget instead.
- Rooty soil fertility is carried in the tree record, not in the soil's block entity (the
  pin reverts a block entity's own writes inside its tick), and the soil decayer is not
  modelled. The water soil, branch radius, stripping, rot, disease, fruit, voluntary seed
  drops, the falling-tree entity, leaf age-decay, sounds and particles are not ported.
- The dendro pouch, the manual,
  the config screens, the Jade/WTHIT plugins and worldgen replacement of vanilla trees.
- The dendro potions' client half (the colour tint, the per-agent tooltip) and the
  harvest agent's fruit effect (this port has no fruit model).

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
