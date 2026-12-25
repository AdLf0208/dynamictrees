#!/usr/bin/env python3
"""Carry the species this port grows out of the Dynamic Trees jar, and prove it.

Every file this package carries is listed in ``carry/MANIFEST.tsv`` with where it came
from. Three provenances exist:

* ``jar:<entry>``     the packaged bytes are byte-identical to that entry in
  ``var/dynamictrees/dynamictrees.jar`` (a texture, a blockstate, a loot table);
* ``vanilla:<path>``  the packaged bytes are byte-identical to a file in the prepared
  26.3 resources (never used here — the port has no vanilla copies — but kept so a
  later carry can say so honestly);
* ``derived:<entry>`` the file was written for this port from that jar entry (or ``-``
  for one with no jar source), and ``tools/carry.py`` holds the note saying what changed
  and why.

``--check`` re-reads the jar and the prepared resources and verifies all of it, plus
that no file under ``assets/`` or ``data/`` is missing from the manifest and that the
jar's own licence is still the MIT the notice claims. Exit 0 only when every check
passes.

    python3 tools/carry.py --write   # regenerate the manifest from the tree
    python3 tools/carry.py --check   # verify the tree against it
"""

from __future__ import annotations

import argparse
import hashlib
import json
import sys
import zipfile
from pathlib import Path

PORT = Path(__file__).resolve().parents[1]
ROOT = PORT.parents[1]
JAR = ROOT / "var" / "dynamictrees" / "dynamictrees.jar"
RES = Path("/home/adlf/Desktop/horizon/.local/horizon-client/26.3")
MANIFEST = PORT / "carry" / "MANIFEST.tsv"
CARRIED_ROOTS = ("assets", "data")

# Every derived file, with the jar entry it was modelled on and what changed.
# The branch blockstates (19) repeat their one model for each value of the radius state
# property, and the branch block declarations (19) carry that property (BranchBlock.RADIUS);
# entries written before the radius slice may name only the model.
DERIVED: dict[str, tuple[str, str]] = {
    "assets/dynamictrees/blockstates/oak_sapling.json": (
        "assets/dynamictrees/blockstates/oak_sapling.json",
        "same single-variant shape; the model path is this port's own sapling model",
    ),
    "assets/dynamictrees/blockstates/oak_branch.json": (
        "assets/dynamictrees/blockstates/oak_branch.json",
        "same shape; the model is this port's log-shaped branch model, one variant per radius value",
    ),
    "assets/dynamictrees/models/block/saplings/oak.json": (
        "assets/dynamictrees/models/block/saplings/oak.json",
        "upstream's dynamictrees:smartmodel/sapling is not portable; a vanilla cross model "
        "with the oak sapling texture",
    ),
    "assets/dynamictrees/models/block/oak_branch.json": (
        "assets/dynamictrees/models/block/oak_branch.json",
        "upstream's dynamictrees:branch model loader is not portable; vanilla's oak log model",
    ),
    "assets/dynamictrees/items/oak_seed.json": (
        "-",
        "26.3 item definition (assets/<ns>/items/) naming this port's item model",
    ),
    "assets/dynamictrees/models/item/oak_seed.json": (
        "assets/dynamictrees/models/item/oak_seed.json",
        "upstream parents dynamictrees:item/standard_seed, which is item/generated; inlined",
    ),
    "assets/dynamictrees/lang/en_us.json": (
        "assets/dynamictrees/lang/en_us.json",
        "the species keys this port carries; the rooty block names the jar lacks are added "
        "(the jar names only rooty_water, which is carried as its own 'Water Roots'), the "
        "two undergrowth leaves blocks, the Woodland Staff and the Dendro Potion, and the "
        "falling tree's name and its two crush death messages",
    ),
    "data/dynamictrees/horizon/block/oak_sapling.json": (
        "-",
        "content declaration: template minecraft:poppy, random_ticks true, no item",
    ),
    "data/dynamictrees/horizon/block/oak_branch.json": (
        "-",
        "content declaration: template minecraft:oak_planks with the radius state property, no item",
    ),
    "data/dynamictrees/horizon/block/oak_leaves.json": (
        "-",
        "content declaration: template minecraft:oak_leaves, no item",
    ),
    "data/dynamictrees/horizon/item/oak_seed.json": (
        "-",
        "content declaration: template minecraft:stick (a plain 64-stack item, no use)",
    ),
    "data/dynamictrees/horizon/creative_tab/dynamictrees.json": (
        "-",
        "the jar's itemGroup.dynamictrees tab, with every item this port carries (the "
        "Woodland Staff and the Dendro Potion were added with the dirt bucket)",
    ),
    "data/dynamictrees/loot_table/blocks/oak_sapling.json": (
        "data/dynamictrees/loot_table/blocks/oak_leaves.json",
        "upstream drops the species' seed (DynamicSaplingBlock.getDrops); 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/oak_branch.json": (
        "data/dynamictrees/loot_table/trees/branches/oak.json",
        "upstream's multiply_logs_count/multiply_sticks_count are its own code; one oak log "
        "plus 1-2 sticks, 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/oak_leaves.json": (
        "data/dynamictrees/loot_table/blocks/oak_leaves.json",
        "upstream's seed_item entry type and seasonal_seed_drop_chance condition are its own "
        "code; oak_seed at the same table_bonus chances, sticks as upstream",
    ),
    "data/dynamictrees/tags/block/branches.json": (
        "data/dynamictrees/tags/block/branches.json",
        "the burning branches plus the crimson and the warped: a nether fungus stem is in "
        "minecraft:logs but not logs_that_burn, as vanilla's crimson and warped stems are",
    ),
    "data/dynamictrees/tags/block/branches_that_burn.json": (
        "data/dynamictrees/tags/block/branches_that_burn.json",
        "every species branch whose family log burns (the crimson and the warped are not here)",
    ),
    "data/dynamictrees/tags/block/leaves.json": (
        "data/dynamictrees/tags/block/leaves.json",
        "every species' leaves block, and the jar's two undergrowth leaves",
    ),
    "data/dynamictrees/tags/block/saplings.json": (
        "data/dynamictrees/tags/block/saplings.json",
        "every species' sapling block",
    ),
    "data/dynamictrees/tags/item/seeds.json": (
        "data/dynamictrees/tags/item/seeds.json",
        "every species' seed item",
    ),
    "data/minecraft/tags/block/logs.json": (
        "data/dynamictrees/tags/block/branches.json",
        "upstream adds #dynamictrees:branches to minecraft:logs; the oak branch keeps leaves "
        "alive (prevents_nearby_leaf_decay is #minecraft:logs)",
    ),
    "data/minecraft/tags/block/logs_that_burn.json": (
        "data/dynamictrees/tags/block/branches_that_burn.json",
        "upstream adds #dynamictrees:branches_that_burn and #dynamictrees:"
        "stripped_branches_that_burn to minecraft:logs_that_burn",
    ),
    "data/minecraft/tags/block/leaves.json": (
        "data/dynamictrees/tags/block/leaves.json",
        "upstream adds #dynamictrees:leaves to minecraft:leaves",
    ),
    "data/minecraft/tags/block/saplings.json": (
        "data/dynamictrees/tags/block/saplings.json",
        "upstream adds #dynamictrees:saplings to minecraft:saplings",
    ),
    "data/minecraft/tags/item/saplings.json": (
        "data/dynamictrees/tags/item/seeds.json",
        "upstream adds #dynamictrees:seeds to minecraft:saplings (item tag)",
    ),
    "assets/dynamictrees/blockstates/birch_sapling.json": (
        "assets/dynamictrees/blockstates/birch_sapling.json",
        "same single-variant shape; the model path is this port's birch sapling model",
    ),
    "assets/dynamictrees/blockstates/birch_branch.json": (
        "assets/dynamictrees/blockstates/birch_branch.json",
        "same shape; the model is this port's log-shaped branch model, one variant per radius value",
    ),
    "assets/dynamictrees/blockstates/birch_leaves.json": (
        "assets/dynamictrees/blockstates/birch_leaves.json",
        "same shape; the model is vanilla's birch leaves model",
    ),
    "assets/dynamictrees/models/block/saplings/birch.json": (
        "assets/dynamictrees/models/block/saplings/birch.json",
        "upstream's dynamictrees:smartmodel/sapling is not portable; a vanilla cross model "
        "with the birch sapling texture",
    ),
    "assets/dynamictrees/models/block/birch_branch.json": (
        "assets/dynamictrees/models/block/birch_branch.json",
        "upstream's dynamictrees:branch model loader is not portable; vanilla's birch log model",
    ),
    "assets/dynamictrees/items/birch_seed.json": (
        "-",
        "26.3 item definition (assets/<ns>/items/) naming this port's item model",
    ),
    "assets/dynamictrees/models/item/birch_seed.json": (
        "assets/dynamictrees/models/item/birch_seed.json",
        "upstream parents dynamictrees:item/standard_seed, which is item/generated; inlined",
    ),
    "data/dynamictrees/horizon/block/birch_sapling.json": (
        "-",
        "content declaration: template minecraft:poppy, random_ticks true, no item",
    ),
    "data/dynamictrees/horizon/block/birch_branch.json": (
        "-",
        "content declaration: template minecraft:birch_planks with the radius state property, no item",
    ),
    "data/dynamictrees/horizon/block/birch_leaves.json": (
        "-",
        "content declaration: template minecraft:oak_leaves, no item",
    ),
    "data/dynamictrees/horizon/item/birch_seed.json": (
        "-",
        "content declaration: template minecraft:stick (a plain 64-stack item, no use)",
    ),
    "data/dynamictrees/loot_table/blocks/birch_sapling.json": (
        "data/dynamictrees/loot_table/blocks/birch_leaves.json",
        "upstream drops the species' seed (DynamicSaplingBlock.getDrops); 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/birch_branch.json": (
        "data/dynamictrees/loot_table/trees/branches/birch.json",
        "upstream's multiply_logs_count/multiply_sticks_count are its own code; one birch log "
        "plus 1-2 sticks, 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/birch_leaves.json": (
        "data/dynamictrees/loot_table/blocks/birch_leaves.json",
        "upstream's seed_item entry type and seasonal_seed_drop_chance condition are its own "
        "code; birch_seed at the same table_bonus chances, sticks as upstream",
    ),
    "assets/dynamictrees/blockstates/acacia_sapling.json": (
        "assets/dynamictrees/blockstates/acacia_sapling.json",
        "same single-variant shape; the model path is this port's acacia sapling model",
    ),
    "assets/dynamictrees/blockstates/acacia_branch.json": (
        "assets/dynamictrees/blockstates/acacia_branch.json",
        "same shape; the model is this port's log-shaped branch model, one variant per radius value",
    ),
    "assets/dynamictrees/blockstates/acacia_leaves.json": (
        "assets/dynamictrees/blockstates/acacia_leaves.json",
        "same shape; the model is vanilla's acacia leaves model",
    ),
    "assets/dynamictrees/models/block/saplings/acacia.json": (
        "assets/dynamictrees/models/block/saplings/acacia.json",
        "upstream's dynamictrees:smartmodel/sapling is not portable; a vanilla cross model "
        "with the acacia sapling texture",
    ),
    "assets/dynamictrees/models/block/acacia_branch.json": (
        "assets/dynamictrees/models/block/acacia_branch.json",
        "upstream's dynamictrees:branch model loader is not portable; vanilla's acacia log model",
    ),
    "assets/dynamictrees/items/acacia_seed.json": (
        "-",
        "26.3 item definition (assets/<ns>/items/) naming this port's item model",
    ),
    "assets/dynamictrees/models/item/acacia_seed.json": (
        "assets/dynamictrees/models/item/acacia_seed.json",
        "upstream parents dynamictrees:item/standard_seed, which is item/generated; inlined",
    ),
    "data/dynamictrees/horizon/block/acacia_sapling.json": (
        "-",
        "content declaration: template minecraft:poppy, random_ticks true, no item",
    ),
    "data/dynamictrees/horizon/block/acacia_branch.json": (
        "-",
        "content declaration: template minecraft:acacia_planks with the radius state property, no item",
    ),
    "data/dynamictrees/horizon/block/acacia_leaves.json": (
        "-",
        "content declaration: template minecraft:oak_leaves, no item",
    ),
    "data/dynamictrees/horizon/item/acacia_seed.json": (
        "-",
        "content declaration: template minecraft:stick (a plain 64-stack item, no use)",
    ),
    "data/dynamictrees/loot_table/blocks/acacia_sapling.json": (
        "data/dynamictrees/loot_table/blocks/acacia_leaves.json",
        "upstream drops the species' seed (DynamicSaplingBlock.getDrops); 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/acacia_branch.json": (
        "data/dynamictrees/loot_table/trees/branches/acacia.json",
        "upstream's multiply_logs_count/multiply_sticks_count are its own code; one acacia log "
        "plus 1-2 sticks, 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/acacia_leaves.json": (
        "data/dynamictrees/loot_table/blocks/acacia_leaves.json",
        "upstream's seed_item entry type and seasonal_seed_drop_chance condition are its own "
        "code; acacia_seed at the same table_bonus chances, sticks as upstream",
    ),
    "assets/dynamictrees/blockstates/cherry_sapling.json": (
        "assets/dynamictrees/blockstates/cherry_sapling.json",
        "same single-variant shape; the model path is this port's cherry sapling model",
    ),
    "assets/dynamictrees/blockstates/cherry_branch.json": (
        "assets/dynamictrees/blockstates/cherry_branch.json",
        "same shape; the model is this port's log-shaped branch model, one variant per radius value",
    ),
    "assets/dynamictrees/blockstates/cherry_leaves.json": (
        "assets/dynamictrees/blockstates/cherry_leaves.json",
        "same shape; the model is vanilla's cherry leaves model",
    ),
    "assets/dynamictrees/models/block/saplings/cherry.json": (
        "assets/dynamictrees/models/block/saplings/cherry.json",
        "upstream's dynamictrees:smartmodel/sapling is not portable; a vanilla cross model "
        "with the cherry sapling texture",
    ),
    "assets/dynamictrees/models/block/cherry_branch.json": (
        "assets/dynamictrees/models/block/cherry_branch.json",
        "upstream's dynamictrees:branch model loader is not portable; vanilla's cherry log model",
    ),
    "assets/dynamictrees/items/cherry_seed.json": (
        "-",
        "26.3 item definition (assets/<ns>/items/) naming this port's item model",
    ),
    "assets/dynamictrees/models/item/cherry_seed.json": (
        "assets/dynamictrees/models/item/cherry_seed.json",
        "upstream parents dynamictrees:item/standard_seed, which is item/generated; inlined",
    ),
    "data/dynamictrees/horizon/block/cherry_sapling.json": (
        "-",
        "content declaration: template minecraft:poppy, random_ticks true, no item",
    ),
    "data/dynamictrees/horizon/block/cherry_branch.json": (
        "-",
        "content declaration: template minecraft:cherry_planks with the radius state property, no item",
    ),
    "data/dynamictrees/horizon/block/cherry_leaves.json": (
        "-",
        "content declaration: template minecraft:oak_leaves, no item",
    ),
    "data/dynamictrees/horizon/item/cherry_seed.json": (
        "-",
        "content declaration: template minecraft:stick (a plain 64-stack item, no use)",
    ),
    "data/dynamictrees/loot_table/blocks/cherry_sapling.json": (
        "data/dynamictrees/loot_table/blocks/cherry_leaves.json",
        "upstream drops the species' seed (DynamicSaplingBlock.getDrops); 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/cherry_branch.json": (
        "data/dynamictrees/loot_table/trees/branches/cherry.json",
        "upstream's multiply_logs_count/multiply_sticks_count are its own code; one cherry log "
        "plus 1-2 sticks, 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/cherry_leaves.json": (
        "data/dynamictrees/loot_table/blocks/cherry_leaves.json",
        "upstream's seed_item entry type and seasonal_seed_drop_chance condition are its own "
        "code; cherry_seed at the same table_bonus chances, sticks as upstream",
    ),
    "assets/dynamictrees/blockstates/spruce_sapling.json": (
        "assets/dynamictrees/blockstates/spruce_sapling.json",
        "same single-variant shape; the model path is this port's spruce sapling model",
    ),
    "assets/dynamictrees/blockstates/spruce_branch.json": (
        "assets/dynamictrees/blockstates/spruce_branch.json",
        "same shape; the model is this port's log-shaped branch model, one variant per radius value",
    ),
    "assets/dynamictrees/blockstates/spruce_leaves.json": (
        "assets/dynamictrees/blockstates/spruce_leaves.json",
        "same shape; the model is vanilla's spruce leaves model",
    ),
    "assets/dynamictrees/models/block/saplings/spruce.json": (
        "assets/dynamictrees/models/block/saplings/spruce.json",
        "upstream's dynamictrees:smartmodel/sapling is not portable; a vanilla cross model "
        "with the spruce sapling texture",
    ),
    "assets/dynamictrees/models/block/spruce_branch.json": (
        "assets/dynamictrees/models/block/spruce_branch.json",
        "upstream's dynamictrees:branch model loader is not portable; vanilla's spruce log model",
    ),
    "assets/dynamictrees/items/spruce_seed.json": (
        "-",
        "26.3 item definition (assets/<ns>/items/) naming this port's item model",
    ),
    "assets/dynamictrees/models/item/spruce_seed.json": (
        "assets/dynamictrees/models/item/spruce_seed.json",
        "upstream parents dynamictrees:item/standard_seed, which is item/generated; inlined",
    ),
    "data/dynamictrees/horizon/block/spruce_sapling.json": (
        "-",
        "content declaration: template minecraft:poppy, random_ticks true, no item",
    ),
    "data/dynamictrees/horizon/block/spruce_branch.json": (
        "-",
        "content declaration: template minecraft:spruce_planks with the radius state property, no item",
    ),
    "data/dynamictrees/horizon/block/spruce_leaves.json": (
        "-",
        "content declaration: template minecraft:oak_leaves, no item",
    ),
    "data/dynamictrees/horizon/item/spruce_seed.json": (
        "-",
        "content declaration: template minecraft:stick (a plain 64-stack item, no use)",
    ),
    "data/dynamictrees/loot_table/blocks/spruce_sapling.json": (
        "data/dynamictrees/loot_table/blocks/spruce_leaves.json",
        "upstream drops the species' seed (DynamicSaplingBlock.getDrops); 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/spruce_branch.json": (
        "data/dynamictrees/loot_table/trees/branches/spruce.json",
        "upstream's multiply_logs_count/multiply_sticks_count are its own code; one spruce log "
        "plus 1-2 sticks, 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/spruce_leaves.json": (
        "data/dynamictrees/loot_table/blocks/spruce_leaves.json",
        "upstream's seed_item entry type and seasonal_seed_drop_chance condition are its own "
        "code; spruce_seed at the same table_bonus chances, sticks as upstream",
    ),
    "assets/dynamictrees/blockstates/dark_oak_sapling.json": (
        "assets/dynamictrees/blockstates/dark_oak_sapling.json",
        "same single-variant shape; the model path is this port's dark oak sapling model",
    ),
    "assets/dynamictrees/blockstates/dark_oak_branch.json": (
        "assets/dynamictrees/blockstates/dark_oak_branch.json",
        "same shape; the model is this port's log-shaped branch model, one variant per radius value",
    ),
    "assets/dynamictrees/blockstates/dark_oak_leaves.json": (
        "assets/dynamictrees/blockstates/dark_oak_leaves.json",
        "same shape; the model is vanilla's dark oak leaves model",
    ),
    "assets/dynamictrees/models/block/saplings/dark_oak.json": (
        "assets/dynamictrees/models/block/saplings/dark_oak.json",
        "upstream's dynamictrees:smartmodel/sapling is not portable; a vanilla cross model "
        "with the dark oak sapling texture",
    ),
    "assets/dynamictrees/models/block/dark_oak_branch.json": (
        "assets/dynamictrees/models/block/dark_oak_branch.json",
        "upstream's dynamictrees:branch model loader is not portable; vanilla's dark oak log "
        "model",
    ),
    "assets/dynamictrees/items/dark_oak_seed.json": (
        "-",
        "26.3 item definition (assets/<ns>/items/) naming this port's item model",
    ),
    "assets/dynamictrees/models/item/dark_oak_seed.json": (
        "assets/dynamictrees/models/item/dark_oak_seed.json",
        "upstream parents dynamictrees:item/standard_seed, which is item/generated; inlined",
    ),
    "data/dynamictrees/horizon/block/dark_oak_sapling.json": (
        "-",
        "content declaration: template minecraft:poppy, random_ticks true, no item",
    ),
    "data/dynamictrees/horizon/block/dark_oak_branch.json": (
        "-",
        "content declaration: template minecraft:dark_oak_planks with the radius state property, no item",
    ),
    "data/dynamictrees/horizon/block/dark_oak_leaves.json": (
        "-",
        "content declaration: template minecraft:oak_leaves, no item",
    ),
    "data/dynamictrees/horizon/item/dark_oak_seed.json": (
        "-",
        "content declaration: template minecraft:stick (a plain 64-stack item, no use)",
    ),
    "data/dynamictrees/loot_table/blocks/dark_oak_sapling.json": (
        "data/dynamictrees/loot_table/blocks/dark_oak_leaves.json",
        "upstream drops the species' seed (DynamicSaplingBlock.getDrops); 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/dark_oak_branch.json": (
        "data/dynamictrees/loot_table/trees/branches/dark_oak.json",
        "upstream's multiply_logs_count/multiply_sticks_count are its own code; one dark oak "
        "log plus 1-2 sticks, 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/dark_oak_leaves.json": (
        "data/dynamictrees/loot_table/blocks/dark_oak_leaves.json",
        "upstream's seed_item entry type and seasonal_seed_drop_chance condition are its own "
        "code; dark_oak_seed at the same table_bonus chances, sticks as upstream",
    ),
    "assets/dynamictrees/blockstates/jungle_sapling.json": (
        "assets/dynamictrees/blockstates/jungle_sapling.json",
        "same single-variant shape; the model path is this port's jungle sapling model",
    ),
    "assets/dynamictrees/blockstates/jungle_branch.json": (
        "assets/dynamictrees/blockstates/jungle_branch.json",
        "same shape; the model is this port's log-shaped branch model, one variant per radius value",
    ),
    "assets/dynamictrees/blockstates/jungle_leaves.json": (
        "assets/dynamictrees/blockstates/jungle_leaves.json",
        "same shape; the model is vanilla's jungle leaves model",
    ),
    "assets/dynamictrees/models/block/saplings/jungle.json": (
        "assets/dynamictrees/models/block/saplings/jungle.json",
        "upstream's dynamictrees:smartmodel/sapling is not portable; a vanilla cross model "
        "with the jungle sapling texture",
    ),
    "assets/dynamictrees/models/block/jungle_branch.json": (
        "assets/dynamictrees/models/block/jungle_branch.json",
        "upstream's dynamictrees:branch model loader is not portable; vanilla's jungle log model",
    ),
    "assets/dynamictrees/items/jungle_seed.json": (
        "-",
        "26.3 item definition (assets/<ns>/items/) naming this port's item model",
    ),
    "assets/dynamictrees/models/item/jungle_seed.json": (
        "assets/dynamictrees/models/item/jungle_seed.json",
        "upstream parents dynamictrees:item/standard_seed, which is item/generated; inlined",
    ),
    "data/dynamictrees/horizon/block/jungle_sapling.json": (
        "-",
        "content declaration: template minecraft:poppy, random_ticks true, no item",
    ),
    "data/dynamictrees/horizon/block/jungle_branch.json": (
        "-",
        "content declaration: template minecraft:jungle_planks with the radius state property, no item",
    ),
    "data/dynamictrees/horizon/block/jungle_leaves.json": (
        "-",
        "content declaration: template minecraft:oak_leaves, no item",
    ),
    "data/dynamictrees/horizon/item/jungle_seed.json": (
        "-",
        "content declaration: template minecraft:stick (a plain 64-stack item, no use)",
    ),
    "data/dynamictrees/loot_table/blocks/jungle_sapling.json": (
        "data/dynamictrees/loot_table/blocks/jungle_leaves.json",
        "upstream drops the species' seed (DynamicSaplingBlock.getDrops); 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/jungle_branch.json": (
        "data/dynamictrees/loot_table/trees/branches/jungle.json",
        "upstream's multiply_logs_count/multiply_sticks_count are its own code; one jungle log "
        "plus 1-2 sticks, 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/jungle_leaves.json": (
        "data/dynamictrees/loot_table/blocks/jungle_leaves.json",
        "upstream's seed_item entry type and seasonal_seed_drop_chance condition are its own "
        "code; jungle_seed at the same table_bonus chances, sticks as upstream",
    ),
    "assets/dynamictrees/blockstates/mangrove_sapling.json": (
        "assets/dynamictrees/blockstates/mangrove_sapling.json",
        "same single-variant shape; the model path is this port's mangrove sapling model",
    ),
    "assets/dynamictrees/blockstates/mangrove_branch.json": (
        "assets/dynamictrees/blockstates/mangrove_branch.json",
        "same shape; the model is this port's log-shaped branch model, one variant per radius value",
    ),
    "assets/dynamictrees/blockstates/mangrove_leaves.json": (
        "assets/dynamictrees/blockstates/mangrove_leaves.json",
        "same shape; the model is vanilla's mangrove leaves model",
    ),
    "assets/dynamictrees/models/block/saplings/mangrove.json": (
        "assets/dynamictrees/models/block/saplings/mangrove.json",
        "upstream's dynamictrees:smartmodel/water_sapling_thin is not portable; a vanilla "
        "cross model with the propagule texture",
    ),
    "assets/dynamictrees/models/block/mangrove_branch.json": (
        "assets/dynamictrees/models/block/mangrove_branch.json",
        "upstream's dynamictrees:branch model loader is not portable; vanilla's mangrove log model",
    ),
    "assets/dynamictrees/items/mangrove_seed.json": (
        "-",
        "26.3 item definition (assets/<ns>/items/) naming this port's item model",
    ),
    "assets/dynamictrees/models/item/mangrove_seed.json": (
        "assets/dynamictrees/models/item/mangrove_seed.json",
        "upstream parents dynamictrees:item/standard_seed, which is item/generated; inlined",
    ),
    "data/dynamictrees/horizon/block/mangrove_sapling.json": (
        "-",
        "content declaration: template minecraft:poppy, random_ticks true, no item",
    ),
    "data/dynamictrees/horizon/block/mangrove_branch.json": (
        "-",
        "content declaration: template minecraft:mangrove_planks with the radius state property, no item",
    ),
    "data/dynamictrees/horizon/block/mangrove_leaves.json": (
        "-",
        "content declaration: template minecraft:oak_leaves, no item",
    ),
    "data/dynamictrees/horizon/item/mangrove_seed.json": (
        "-",
        "content declaration: template minecraft:stick (a plain 64-stack item, no use)",
    ),
    "data/dynamictrees/loot_table/blocks/mangrove_sapling.json": (
        "data/dynamictrees/loot_table/blocks/mangrove_leaves.json",
        "upstream drops the species' seed (DynamicSaplingBlock.getDrops); 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/mangrove_branch.json": (
        "data/dynamictrees/loot_table/trees/branches/mangrove.json",
        "upstream's multiply_logs_count/multiply_sticks_count are its own code; one mangrove "
        "log plus 1-2 sticks, 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/mangrove_leaves.json": (
        "data/dynamictrees/loot_table/blocks/mangrove_leaves.json",
        "upstream's seed_item entry type and seasonal_seed_drop_chance condition are its own "
        "code; mangrove_seed at the same table_bonus chances, sticks as upstream",
    ),
    "assets/dynamictrees/blockstates/crimson_sapling.json": (
        "assets/dynamictrees/blockstates/crimson_sapling.json",
        "same single-variant shape; the model path is this port's crimson sapling model",
    ),
    "assets/dynamictrees/blockstates/crimson_branch.json": (
        "assets/dynamictrees/blockstates/crimson_branch.json",
        "same shape; the model is this port's log-shaped branch model, one variant per radius value",
    ),
    "assets/dynamictrees/blockstates/crimson_leaves.json": (
        "assets/dynamictrees/blockstates/crimson_wart.json",
        "upstream's leaves family block is crimson_wart, a nether-wart block; this port's "
        "canopy is crimson_leaves and the model is vanilla's nether wart block",
    ),
    "assets/dynamictrees/models/block/saplings/crimson.json": (
        "assets/dynamictrees/models/block/saplings/crimson.json",
        "upstream's dynamictrees:smartmodel/mushroom_round is not portable; a vanilla cross "
        "model with the crimson fungus texture",
    ),
    "assets/dynamictrees/models/block/crimson_branch.json": (
        "assets/dynamictrees/models/block/crimson_branch.json",
        "upstream's dynamictrees:branch model loader is not portable; vanilla's crimson stem "
        "model",
    ),
    "assets/dynamictrees/items/crimson_seed.json": (
        "-",
        "26.3 item definition (assets/<ns>/items/) naming this port's item model",
    ),
    "assets/dynamictrees/models/item/crimson_seed.json": (
        "assets/dynamictrees/models/item/crimson_seed.json",
        "upstream parents dynamictrees:item/standard_seed, which is item/generated; inlined",
    ),
    "data/dynamictrees/horizon/block/crimson_sapling.json": (
        "-",
        "content declaration: template minecraft:poppy, random_ticks true, no item",
    ),
    "data/dynamictrees/horizon/block/crimson_branch.json": (
        "-",
        "content declaration: template minecraft:crimson_planks with the radius state property, no item",
    ),
    "data/dynamictrees/horizon/block/crimson_leaves.json": (
        "-",
        "content declaration: template minecraft:oak_leaves, no item",
    ),
    "data/dynamictrees/horizon/item/crimson_seed.json": (
        "-",
        "content declaration: template minecraft:stick (a plain 64-stack item, no use)",
    ),
    "data/dynamictrees/loot_table/blocks/crimson_sapling.json": (
        "data/dynamictrees/loot_table/trees/leaves/crimson.json",
        "upstream drops the species' seed (DynamicSaplingBlock.getDrops); 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/crimson_branch.json": (
        "data/dynamictrees/loot_table/trees/branches/crimson.json",
        "upstream's multiply_logs_count/multiply_sticks_count are its own code; one crimson "
        "stem plus 1-2 sticks, 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/crimson_leaves.json": (
        "data/dynamictrees/loot_table/trees/leaves/crimson.json",
        "upstream's seed_item entry type and seasonal_seed_drop_chance condition are its own "
        "code; crimson_seed at the same table_bonus chances, sticks as upstream",
    ),
    "assets/dynamictrees/blockstates/warped_sapling.json": (
        "assets/dynamictrees/blockstates/warped_sapling.json",
        "same single-variant shape; the model path is this port's warped sapling model",
    ),
    "assets/dynamictrees/blockstates/warped_branch.json": (
        "assets/dynamictrees/blockstates/warped_branch.json",
        "same shape; the model is this port's log-shaped branch model, one variant per radius value",
    ),
    "assets/dynamictrees/blockstates/warped_leaves.json": (
        "assets/dynamictrees/blockstates/warped_wart.json",
        "upstream's leaves family block is warped_wart, a warped-wart block; this port's "
        "canopy is warped_leaves and the model is vanilla's warped wart block",
    ),
    "assets/dynamictrees/models/block/saplings/warped.json": (
        "assets/dynamictrees/models/block/saplings/warped.json",
        "upstream's dynamictrees:smartmodel/mushroom_flat is not portable; a vanilla cross "
        "model with the warped fungus texture",
    ),
    "assets/dynamictrees/models/block/warped_branch.json": (
        "assets/dynamictrees/models/block/warped_branch.json",
        "upstream's dynamictrees:branch model loader is not portable; vanilla's warped stem "
        "model",
    ),
    "assets/dynamictrees/items/warped_seed.json": (
        "-",
        "26.3 item definition (assets/<ns>/items/) naming this port's item model",
    ),
    "assets/dynamictrees/models/item/warped_seed.json": (
        "assets/dynamictrees/models/item/warped_seed.json",
        "upstream parents dynamictrees:item/standard_seed, which is item/generated; inlined",
    ),
    "data/dynamictrees/horizon/block/warped_sapling.json": (
        "-",
        "content declaration: template minecraft:poppy, random_ticks true, no item",
    ),
    "data/dynamictrees/horizon/block/warped_branch.json": (
        "-",
        "content declaration: template minecraft:warped_planks with the radius state property, no item",
    ),
    "data/dynamictrees/horizon/block/warped_leaves.json": (
        "-",
        "content declaration: template minecraft:oak_leaves, no item",
    ),
    "data/dynamictrees/horizon/item/warped_seed.json": (
        "-",
        "content declaration: template minecraft:stick (a plain 64-stack item, no use)",
    ),
    "data/dynamictrees/loot_table/blocks/warped_sapling.json": (
        "data/dynamictrees/loot_table/trees/leaves/warped.json",
        "upstream drops the species' seed (DynamicSaplingBlock.getDrops); 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/warped_branch.json": (
        "data/dynamictrees/loot_table/trees/branches/warped.json",
        "upstream's multiply_logs_count/multiply_sticks_count are its own code; one warped "
        "stem plus 1-2 sticks, 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/warped_leaves.json": (
        "data/dynamictrees/loot_table/trees/leaves/warped.json",
        "upstream's seed_item entry type and seasonal_seed_drop_chance condition are its own "
        "code; warped_seed at the same table_bonus chances, sticks as upstream",
    ),
    "assets/dynamictrees/blockstates/azalea_sapling.json": (
        "assets/dynamictrees/blockstates/azalea_sapling.json",
        "same single-variant shape; the model path is this port's azalea sapling model",
    ),
    "assets/dynamictrees/blockstates/azalea_branch.json": (
        "assets/dynamictrees/blockstates/oak_branch.json",
        "the azalea shares the oak family (the jar has no azalea_branch blockstate); same "
        "shape, this port's branch model",
    ),
    "assets/dynamictrees/blockstates/azalea_leaves.json": (
        "assets/dynamictrees/blockstates/azalea_leaves.json",
        "same shape; the model is vanilla's azalea leaves model",
    ),
    "assets/dynamictrees/models/block/saplings/azalea.json": (
        "assets/dynamictrees/models/block/saplings/azalea.json",
        "upstream's dynamictrees:smartmodel/sapling is not portable; a vanilla cross model "
        "with the azalea plant texture",
    ),
    "assets/dynamictrees/models/block/azalea_branch.json": (
        "assets/dynamictrees/models/block/oak_branch.json",
        "the azalea shares the oak family (no azalea branch model in the jar); upstream's "
        "dynamictrees:branch model loader is not portable, so vanilla's oak log model",
    ),
    "assets/dynamictrees/items/azalea_seed.json": (
        "-",
        "26.3 item definition (assets/<ns>/items/) naming this port's item model",
    ),
    "assets/dynamictrees/models/item/azalea_seed.json": (
        "assets/dynamictrees/models/item/azalea_seed.json",
        "upstream parents dynamictrees:item/standard_seed, which is item/generated; inlined",
    ),
    "data/dynamictrees/horizon/block/azalea_sapling.json": (
        "-",
        "content declaration: template minecraft:poppy, random_ticks true, no item",
    ),
    "data/dynamictrees/horizon/block/azalea_branch.json": (
        "-",
        "content declaration: template minecraft:oak_planks (stateless solid, the oak "
        "family's log), no item",
    ),
    "data/dynamictrees/horizon/block/azalea_leaves.json": (
        "-",
        "content declaration: template minecraft:oak_leaves, no item",
    ),
    "data/dynamictrees/horizon/item/azalea_seed.json": (
        "-",
        "content declaration: template minecraft:stick (a plain 64-stack item, no use)",
    ),
    "data/dynamictrees/loot_table/blocks/azalea_sapling.json": (
        "data/dynamictrees/loot_table/blocks/azalea_leaves.json",
        "upstream drops the species' seed (DynamicSaplingBlock.getDrops); 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/azalea_branch.json": (
        "data/dynamictrees/loot_table/trees/branches/oak.json",
        "upstream's azalea branch is the oak family's; multiply_logs_count/"
        "multiply_sticks_count are its own code; one oak log plus 1-2 sticks, 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/azalea_leaves.json": (
        "data/dynamictrees/loot_table/blocks/azalea_leaves.json",
        "upstream's seed_item entry type and seasonal_seed_drop_chance condition are its own "
        "code; azalea_seed at the same table_bonus chances, sticks as upstream",
    ),
    "assets/dynamictrees/blockstates/apple_oak_sapling.json": (
        "assets/dynamictrees/blockstates/apple_oak_sapling.json",
        "same single-variant shape; the model path is this port's apple oak sapling model",
    ),
    "assets/dynamictrees/blockstates/apple_oak_branch.json": (
        "assets/dynamictrees/blockstates/oak_branch.json",
        "the apple oak shares the oak family (the jar has no apple_oak_branch blockstate); same "
        "shape, this port's branch model",
    ),
    "assets/dynamictrees/blockstates/apple_oak_leaves.json": (
        "assets/dynamictrees/blockstates/oak_leaves.json",
        "the apple oak shares the oak leaves properties (the jar has no apple_oak_leaves "
        "blockstate); same shape, the model is vanilla's oak leaves model",
    ),
    "assets/dynamictrees/models/block/saplings/apple_oak.json": (
        "assets/dynamictrees/models/block/saplings/apple_oak.json",
        "upstream's dynamictrees:smartmodel/sapling is not portable; a vanilla cross model "
        "with the oak sapling texture",
    ),
    "assets/dynamictrees/models/block/apple_oak_branch.json": (
        "assets/dynamictrees/models/block/oak_branch.json",
        "the apple oak shares the oak family (no apple oak branch model in the jar); upstream's "
        "dynamictrees:branch model loader is not portable, so vanilla's oak log model",
    ),
    "assets/dynamictrees/items/apple_oak_seed.json": (
        "-",
        "26.3 item definition (assets/<ns>/items/) naming this port's item model",
    ),
    "assets/dynamictrees/models/item/apple_oak_seed.json": (
        "assets/dynamictrees/models/item/apple_oak_seed.json",
        "upstream parents dynamictrees:item/standard_seed, which is item/generated; inlined",
    ),
    "data/dynamictrees/horizon/block/apple_oak_sapling.json": (
        "-",
        "content declaration: template minecraft:poppy, random_ticks true, no item",
    ),
    "data/dynamictrees/horizon/block/apple_oak_branch.json": (
        "-",
        "content declaration: template minecraft:oak_planks (stateless solid, the oak "
        "family's log), no item",
    ),
    "data/dynamictrees/horizon/block/apple_oak_leaves.json": (
        "-",
        "content declaration: template minecraft:oak_leaves, no item",
    ),
    "data/dynamictrees/horizon/item/apple_oak_seed.json": (
        "-",
        "content declaration: template minecraft:stick (a plain 64-stack item, no use)",
    ),
    "data/dynamictrees/loot_table/blocks/apple_oak_sapling.json": (
        "data/dynamictrees/loot_table/trees/voluntary/apple_oak.json",
        "upstream drops the species' seed (DynamicSaplingBlock.getDrops); 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/apple_oak_branch.json": (
        "data/dynamictrees/loot_table/trees/branches/oak.json",
        "upstream's apple oak branch is the oak family's; multiply_logs_count/"
        "multiply_sticks_count are its own code; one oak log plus 1-2 sticks, 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/apple_oak_leaves.json": (
        "data/dynamictrees/loot_table/blocks/oak_leaves.json",
        "upstream's seed_item entry type and seasonal_seed_drop_chance condition are its own "
        "code; apple_oak_seed at the same table_bonus chances, sticks as upstream",
    ),
    "assets/dynamictrees/blockstates/cocoa_sapling.json": (
        "assets/dynamictrees/blockstates/cocoa_sapling.json",
        "same single-variant shape; the model path is this port's cocoa sapling model",
    ),
    "assets/dynamictrees/blockstates/cocoa_branch.json": (
        "assets/dynamictrees/blockstates/jungle_branch.json",
        "the cocoa shares the jungle family (the jar has no cocoa_branch blockstate); same "
        "shape, this port's branch model",
    ),
    "assets/dynamictrees/blockstates/cocoa_leaves.json": (
        "assets/dynamictrees/blockstates/jungle_leaves.json",
        "the cocoa shares the jungle leaves properties (the jar has no cocoa_leaves "
        "blockstate); same shape, the model is vanilla's jungle leaves model",
    ),
    "assets/dynamictrees/models/block/saplings/cocoa.json": (
        "assets/dynamictrees/models/block/saplings/cocoa.json",
        "upstream's dynamictrees:smartmodel/sapling is not portable; a vanilla cross model "
        "with the jungle sapling texture",
    ),
    "assets/dynamictrees/models/block/cocoa_branch.json": (
        "assets/dynamictrees/models/block/jungle_branch.json",
        "the cocoa shares the jungle family (no cocoa branch model in the jar); upstream's "
        "dynamictrees:branch model loader is not portable, so vanilla's jungle log model",
    ),
    "assets/dynamictrees/items/cocoa_seed.json": (
        "-",
        "26.3 item definition (assets/<ns>/items/) naming this port's item model",
    ),
    "assets/dynamictrees/models/item/cocoa_seed.json": (
        "assets/dynamictrees/models/item/cocoa_seed.json",
        "upstream parents dynamictrees:item/standard_seed, which is item/generated; inlined",
    ),
    "data/dynamictrees/horizon/block/cocoa_sapling.json": (
        "-",
        "content declaration: template minecraft:poppy, random_ticks true, no item",
    ),
    "data/dynamictrees/horizon/block/cocoa_branch.json": (
        "-",
        "content declaration: template minecraft:jungle_planks (stateless solid, the jungle "
        "family's log), no item",
    ),
    "data/dynamictrees/horizon/block/cocoa_leaves.json": (
        "-",
        "content declaration: template minecraft:jungle_leaves, no item",
    ),
    "data/dynamictrees/horizon/item/cocoa_seed.json": (
        "-",
        "content declaration: template minecraft:stick (a plain 64-stack item, no use)",
    ),
    "data/dynamictrees/loot_table/blocks/cocoa_sapling.json": (
        "data/dynamictrees/loot_table/trees/voluntary/cocoa.json",
        "upstream drops the species' seed (DynamicSaplingBlock.getDrops); 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/cocoa_branch.json": (
        "data/dynamictrees/loot_table/trees/branches/jungle.json",
        "upstream's cocoa branch is the jungle family's; multiply_logs_count/"
        "multiply_sticks_count are its own code; one jungle log plus 1-2 sticks, 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/cocoa_leaves.json": (
        "data/dynamictrees/loot_table/blocks/jungle_leaves.json",
        "upstream's seed_item entry type and seasonal_seed_drop_chance condition are its own "
        "code; cocoa_seed at the same table_bonus chances, sticks as upstream",
    ),
    "assets/dynamictrees/blockstates/swamp_oak_branch.json": (
        "assets/dynamictrees/blockstates/oak_branch.json",
        "the swamp oak shares the oak family (the jar has no swamp_oak_branch blockstate); same "
        "shape, this port's branch model",
    ),
    "assets/dynamictrees/blockstates/swamp_oak_leaves.json": (
        "assets/dynamictrees/blockstates/oak_leaves.json",
        "the swamp oak shares the oak leaves properties (the jar has no swamp_oak_leaves "
        "blockstate); same shape, the model is vanilla's oak leaves model",
    ),
    "assets/dynamictrees/models/block/saplings/swamp_oak.json": (
        "assets/dynamictrees/models/block/saplings/swamp_oak.json",
        "upstream's dynamictrees:smartmodel/water_sapling is not portable; a vanilla cross model "
        "with the oak sapling texture",
    ),
    "assets/dynamictrees/models/block/swamp_oak_branch.json": (
        "assets/dynamictrees/models/block/oak_branch.json",
        "the swamp oak shares the oak family (no swamp oak branch model in the jar); upstream's "
        "dynamictrees:branch model loader is not portable, so vanilla's oak log model",
    ),
    "assets/dynamictrees/items/swamp_oak_seed.json": (
        "-",
        "26.3 item definition (assets/<ns>/items/) naming this port's item model",
    ),
    "assets/dynamictrees/models/item/swamp_oak_seed.json": (
        "-",
        "the jar ships no swamp_oak_seed model or texture; the oak family's seed texture "
        "(dynamictrees:item/oak_seed) is reused, item/generated inlined",
    ),
    "data/dynamictrees/horizon/block/swamp_oak_sapling.json": (
        "-",
        "content declaration: template minecraft:poppy, random_ticks true, no item",
    ),
    "data/dynamictrees/horizon/block/swamp_oak_branch.json": (
        "-",
        "content declaration: template minecraft:oak_planks (stateless solid, the oak family's "
        "log), no item",
    ),
    "data/dynamictrees/horizon/block/swamp_oak_leaves.json": (
        "-",
        "content declaration: template minecraft:oak_leaves, no item",
    ),
    "data/dynamictrees/horizon/item/swamp_oak_seed.json": (
        "-",
        "content declaration: template minecraft:stick (a plain 64-stack item, no use)",
    ),
    "data/dynamictrees/loot_table/blocks/swamp_oak_sapling.json": (
        "data/dynamictrees/loot_table/trees/voluntary/oak.json",
        "upstream drops the species' seed (DynamicSaplingBlock.getDrops); the swamp oak shares "
        "the oak family (no voluntary/swamp_oak table); 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/swamp_oak_branch.json": (
        "data/dynamictrees/loot_table/trees/branches/oak.json",
        "upstream's swamp oak branch is the oak family's; multiply_logs_count/"
        "multiply_sticks_count are its own code; one oak log plus 1-2 sticks, 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/swamp_oak_leaves.json": (
        "data/dynamictrees/loot_table/blocks/oak_leaves.json",
        "upstream's seed_item entry type and seasonal_seed_drop_chance condition are its own "
        "code; swamp_oak_seed at the same table_bonus chances, sticks as upstream",
    ),
    "assets/dynamictrees/blockstates/tall_birch_branch.json": (
        "assets/dynamictrees/blockstates/birch_branch.json",
        "the tall birch shares the birch family (the jar has no tall_birch_branch blockstate); "
        "same shape, this port's branch model",
    ),
    "assets/dynamictrees/blockstates/tall_birch_leaves.json": (
        "assets/dynamictrees/blockstates/birch_leaves.json",
        "the tall birch shares the birch leaves properties (the jar has no tall_birch_leaves "
        "blockstate); same shape, the model is vanilla's birch leaves model",
    ),
    "assets/dynamictrees/models/block/saplings/tall_birch.json": (
        "assets/dynamictrees/models/block/saplings/tall_birch.json",
        "upstream's dynamictrees:smartmodel/sapling is not portable; a vanilla cross model with "
        "the birch sapling texture",
    ),
    "assets/dynamictrees/models/block/tall_birch_branch.json": (
        "assets/dynamictrees/models/block/birch_branch.json",
        "the tall birch shares the birch family (no tall birch branch model in the jar); "
        "upstream's dynamictrees:branch model loader is not portable, so vanilla's birch log model",
    ),
    "assets/dynamictrees/items/tall_birch_seed.json": (
        "-",
        "26.3 item definition (assets/<ns>/items/) naming this port's item model",
    ),
    "assets/dynamictrees/models/item/tall_birch_seed.json": (
        "-",
        "the jar ships no tall_birch_seed model or texture; the birch family's seed texture "
        "(dynamictrees:item/birch_seed) is reused, item/generated inlined",
    ),
    "data/dynamictrees/horizon/block/tall_birch_sapling.json": (
        "-",
        "content declaration: template minecraft:poppy, random_ticks true, no item",
    ),
    "data/dynamictrees/horizon/block/tall_birch_branch.json": (
        "-",
        "content declaration: template minecraft:birch_planks (stateless solid, the birch "
        "family's log), no item",
    ),
    "data/dynamictrees/horizon/block/tall_birch_leaves.json": (
        "-",
        "content declaration: template minecraft:oak_leaves, no item",
    ),
    "data/dynamictrees/horizon/item/tall_birch_seed.json": (
        "-",
        "content declaration: template minecraft:stick (a plain 64-stack item, no use)",
    ),
    "data/dynamictrees/loot_table/blocks/tall_birch_sapling.json": (
        "data/dynamictrees/loot_table/trees/voluntary/birch.json",
        "upstream drops the species' seed (DynamicSaplingBlock.getDrops); 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/tall_birch_branch.json": (
        "data/dynamictrees/loot_table/trees/branches/birch.json",
        "upstream's tall birch branch is the birch family's; multiply_logs_count/"
        "multiply_sticks_count are its own code; one birch log plus 1-2 sticks, 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/tall_birch_leaves.json": (
        "data/dynamictrees/loot_table/blocks/birch_leaves.json",
        "upstream's seed_item entry type and seasonal_seed_drop_chance condition are its own "
        "code; tall_birch_seed at the same table_bonus chances, sticks as upstream",
    ),
    "assets/dynamictrees/blockstates/mega_spruce_branch.json": (
        "assets/dynamictrees/blockstates/spruce_branch.json",
        "the mega spruce shares the spruce family (the jar has no mega_spruce_branch blockstate); "
        "same shape, this port's branch model",
    ),
    "assets/dynamictrees/blockstates/mega_spruce_leaves.json": (
        "assets/dynamictrees/blockstates/spruce_leaves.json",
        "the mega spruce shares the spruce leaves properties (the jar has no mega_spruce_leaves "
        "blockstate); same shape, the model is vanilla's spruce leaves model",
    ),
    "assets/dynamictrees/models/block/saplings/mega_spruce.json": (
        "assets/dynamictrees/models/block/saplings/mega_spruce.json",
        "upstream's dynamictrees:smartmodel/large_sapling is not portable; a vanilla cross model "
        "with the spruce sapling texture",
    ),
    "assets/dynamictrees/models/block/mega_spruce_branch.json": (
        "assets/dynamictrees/models/block/spruce_branch.json",
        "the mega spruce shares the spruce family (no mega spruce branch model in the jar); "
        "upstream's dynamictrees:branch model loader is not portable, so vanilla's spruce log model",
    ),
    "assets/dynamictrees/items/mega_spruce_seed.json": (
        "-",
        "26.3 item definition (assets/<ns>/items/) naming this port's item model",
    ),
    "assets/dynamictrees/models/item/mega_spruce_seed.json": (
        "assets/dynamictrees/models/item/mega_spruce_seed.json",
        "upstream parents dynamictrees:item/standard_seed, which is item/generated; inlined "
        "(the jar's own mega_spruce_seed texture is carried)",
    ),
    "data/dynamictrees/horizon/block/mega_spruce_sapling.json": (
        "-",
        "content declaration: template minecraft:poppy, random_ticks true, no item",
    ),
    "data/dynamictrees/horizon/block/mega_spruce_branch.json": (
        "-",
        "content declaration: template minecraft:spruce_planks (stateless solid, the spruce "
        "family's log), no item",
    ),
    "data/dynamictrees/horizon/block/mega_spruce_leaves.json": (
        "-",
        "content declaration: template minecraft:oak_leaves, no item",
    ),
    "data/dynamictrees/horizon/item/mega_spruce_seed.json": (
        "-",
        "content declaration: template minecraft:stick (a plain 64-stack item, no use)",
    ),
    "data/dynamictrees/loot_table/blocks/mega_spruce_sapling.json": (
        "data/dynamictrees/loot_table/trees/voluntary/mega_spruce.json",
        "upstream drops the species' seed (DynamicSaplingBlock.getDrops); 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/mega_spruce_branch.json": (
        "data/dynamictrees/loot_table/trees/branches/spruce.json",
        "upstream's mega spruce branch is the spruce family's; multiply_logs_count/"
        "multiply_sticks_count are its own code; one spruce log plus 1-2 sticks, 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/mega_spruce_leaves.json": (
        "data/dynamictrees/loot_table/blocks/spruce_leaves.json",
        "upstream's seed_item entry type and seasonal_seed_drop_chance condition are its own "
        "code; mega_spruce_seed at the same table_bonus chances, sticks as upstream",
    ),
    "assets/dynamictrees/blockstates/mega_jungle_branch.json": (
        "assets/dynamictrees/blockstates/jungle_branch.json",
        "the mega jungle shares the jungle family (the jar has no mega_jungle_branch blockstate); "
        "same shape, this port's branch model",
    ),
    "assets/dynamictrees/blockstates/mega_jungle_leaves.json": (
        "assets/dynamictrees/blockstates/jungle_leaves.json",
        "the mega jungle shares the jungle leaves properties (the jar has no "
        "mega_jungle_leaves blockstate); same shape, the model is vanilla's jungle leaves model",
    ),
    "assets/dynamictrees/models/block/saplings/mega_jungle.json": (
        "assets/dynamictrees/models/block/saplings/mega_jungle.json",
        "upstream's dynamictrees:smartmodel/large_sapling is not portable; a vanilla cross model "
        "with the jungle sapling texture",
    ),
    "assets/dynamictrees/models/block/mega_jungle_branch.json": (
        "assets/dynamictrees/models/block/jungle_branch.json",
        "the mega jungle shares the jungle family (no mega jungle branch model in the jar); "
        "upstream's dynamictrees:branch model loader is not portable, so vanilla's jungle log model",
    ),
    "assets/dynamictrees/items/mega_jungle_seed.json": (
        "-",
        "26.3 item definition (assets/<ns>/items/) naming this port's item model",
    ),
    "assets/dynamictrees/models/item/mega_jungle_seed.json": (
        "assets/dynamictrees/models/item/mega_jungle_seed.json",
        "upstream parents dynamictrees:item/standard_seed, which is item/generated; inlined "
        "(the jar's own mega_jungle_seed texture is carried)",
    ),
    "data/dynamictrees/horizon/block/mega_jungle_sapling.json": (
        "-",
        "content declaration: template minecraft:poppy, random_ticks true, no item",
    ),
    "data/dynamictrees/horizon/block/mega_jungle_branch.json": (
        "-",
        "content declaration: template minecraft:jungle_planks (stateless solid, the jungle "
        "family's log), no item",
    ),
    "data/dynamictrees/horizon/block/mega_jungle_leaves.json": (
        "-",
        "content declaration: template minecraft:oak_leaves, no item",
    ),
    "data/dynamictrees/horizon/item/mega_jungle_seed.json": (
        "-",
        "content declaration: template minecraft:stick (a plain 64-stack item, no use)",
    ),
    "data/dynamictrees/loot_table/blocks/mega_jungle_sapling.json": (
        "data/dynamictrees/loot_table/trees/voluntary/mega_jungle.json",
        "upstream drops the species' seed (DynamicSaplingBlock.getDrops); 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/mega_jungle_branch.json": (
        "data/dynamictrees/loot_table/trees/branches/jungle.json",
        "upstream's mega jungle branch is the jungle family's; multiply_logs_count/"
        "multiply_sticks_count are its own code; one jungle log plus 1-2 sticks, 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/mega_jungle_leaves.json": (
        "data/dynamictrees/loot_table/blocks/jungle_leaves.json",
        "upstream's seed_item entry type and seasonal_seed_drop_chance condition are its own "
        "code; mega_jungle_seed at the same table_bonus chances, sticks as upstream",
    ),
    "assets/dynamictrees/blockstates/mega_crimson_branch.json": (
        "assets/dynamictrees/blockstates/crimson_branch.json",
        "the mega crimson shares the crimson family (the jar has no mega_crimson_branch blockstate); "
        "same shape, this port's branch model",
    ),
    "assets/dynamictrees/blockstates/mega_crimson_leaves.json": (
        "assets/dynamictrees/blockstates/crimson_wart.json",
        "the mega crimson shares the crimson leaves properties (the jar has no "
        "mega_crimson_leaves blockstate); same shape, the model is vanilla's nether wart block",
    ),
    "assets/dynamictrees/models/block/saplings/mega_crimson.json": (
        "assets/dynamictrees/models/block/saplings/mega_crimson.json",
        "upstream's dynamictrees:smartmodel/large_mushroom_round is not portable; a vanilla cross "
        "model with the crimson fungus texture",
    ),
    "assets/dynamictrees/models/block/mega_crimson_branch.json": (
        "assets/dynamictrees/models/block/crimson_branch.json",
        "the mega crimson shares the crimson family (no mega crimson branch model in the jar); "
        "upstream's dynamictrees:branch model loader is not portable, so vanilla's crimson stem",
    ),
    "assets/dynamictrees/items/mega_crimson_seed.json": (
        "-",
        "26.3 item definition (assets/<ns>/items/) naming this port's item model",
    ),
    "assets/dynamictrees/models/item/mega_crimson_seed.json": (
        "assets/dynamictrees/models/item/mega_crimson_seed.json",
        "upstream parents dynamictrees:item/standard_seed, which is item/generated; inlined "
        "(the jar's own mega_crimson_seed texture is carried)",
    ),
    "data/dynamictrees/horizon/block/mega_crimson_sapling.json": (
        "-",
        "content declaration: template minecraft:poppy, random_ticks true, no item",
    ),
    "data/dynamictrees/horizon/block/mega_crimson_branch.json": (
        "-",
        "content declaration: template minecraft:crimson_planks (stateless solid, the crimson "
        "family's stem), no item",
    ),
    "data/dynamictrees/horizon/block/mega_crimson_leaves.json": (
        "-",
        "content declaration: template minecraft:oak_leaves, no item",
    ),
    "data/dynamictrees/horizon/item/mega_crimson_seed.json": (
        "-",
        "content declaration: template minecraft:stick (a plain 64-stack item, no use)",
    ),
    "data/dynamictrees/loot_table/blocks/mega_crimson_sapling.json": (
        "data/dynamictrees/loot_table/trees/voluntary/mega_crimson.json",
        "upstream drops the species' seed (DynamicSaplingBlock.getDrops); 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/mega_crimson_branch.json": (
        "data/dynamictrees/loot_table/trees/branches/crimson.json",
        "upstream's mega crimson branch is the crimson family's; multiply_logs_count/"
        "multiply_sticks_count are its own code; one crimson stem plus 1-2 sticks, 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/mega_crimson_leaves.json": (
        "data/dynamictrees/loot_table/trees/leaves/crimson.json",
        "upstream's seed_item entry type and seasonal_seed_drop_chance condition are its own "
        "code; mega_crimson_seed at the same table_bonus chances, sticks as upstream",
    ),
    "assets/dynamictrees/blockstates/mega_warped_branch.json": (
        "assets/dynamictrees/blockstates/warped_branch.json",
        "the mega warped shares the warped family (the jar has no mega_warped_branch blockstate); "
        "same shape, this port's branch model",
    ),
    "assets/dynamictrees/blockstates/mega_warped_leaves.json": (
        "assets/dynamictrees/blockstates/warped_wart.json",
        "the mega warped shares the warped leaves properties (the jar has no "
        "mega_warped_leaves blockstate); same shape, the model is vanilla's warped wart block",
    ),
    "assets/dynamictrees/models/block/saplings/mega_warped.json": (
        "assets/dynamictrees/models/block/saplings/mega_warped.json",
        "upstream's dynamictrees:smartmodel/large_mushroom_flat is not portable; a vanilla cross "
        "model with the warped fungus texture",
    ),
    "assets/dynamictrees/models/block/mega_warped_branch.json": (
        "assets/dynamictrees/models/block/warped_branch.json",
        "the mega warped shares the warped family (no mega warped branch model in the jar); "
        "upstream's dynamictrees:branch model loader is not portable, so vanilla's warped stem",
    ),
    "assets/dynamictrees/items/mega_warped_seed.json": (
        "-",
        "26.3 item definition (assets/<ns>/items/) naming this port's item model",
    ),
    "assets/dynamictrees/models/item/mega_warped_seed.json": (
        "assets/dynamictrees/models/item/mega_warped_seed.json",
        "upstream parents dynamictrees:item/standard_seed, which is item/generated; inlined "
        "(the jar's own mega_warped_seed texture is carried)",
    ),
    "data/dynamictrees/horizon/block/mega_warped_sapling.json": (
        "-",
        "content declaration: template minecraft:poppy, random_ticks true, no item",
    ),
    "data/dynamictrees/horizon/block/mega_warped_branch.json": (
        "-",
        "content declaration: template minecraft:warped_planks (stateless solid, the warped "
        "family's stem), no item",
    ),
    "data/dynamictrees/horizon/block/mega_warped_leaves.json": (
        "-",
        "content declaration: template minecraft:oak_leaves, no item",
    ),
    "data/dynamictrees/horizon/item/mega_warped_seed.json": (
        "-",
        "content declaration: template minecraft:stick (a plain 64-stack item, no use)",
    ),
    "data/dynamictrees/loot_table/blocks/mega_warped_sapling.json": (
        "data/dynamictrees/loot_table/trees/voluntary/mega_warped.json",
        "upstream drops the species' seed (DynamicSaplingBlock.getDrops); 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/mega_warped_branch.json": (
        "data/dynamictrees/loot_table/trees/branches/warped.json",
        "upstream's mega warped branch is the warped family's; multiply_logs_count/"
        "multiply_sticks_count are its own code; one warped stem plus 1-2 sticks, 26.3 shape",
    ),
    "data/dynamictrees/loot_table/blocks/mega_warped_leaves.json": (
        "data/dynamictrees/loot_table/trees/leaves/warped.json",
        "upstream's seed_item entry type and seasonal_seed_drop_chance condition are its own "
        "code; mega_warped_seed at the same table_bonus chances, sticks as upstream",
    ),
    "assets/dynamictrees/items/dirt_bucket.json": (
        "-",
        "26.3 item definition (assets/<ns>/items/) naming this port's item model",
    ),
    "assets/dynamictrees/models/item/dirt_bucket.json": (
        "assets/dynamictrees/models/item/dirt_bucket.json",
        "upstream parents item/generated; qualified to minecraft:item/generated",
    ),
    "data/dynamictrees/horizon/item/dirt_bucket.json": (
        "-",
        "content declaration: template minecraft:bucket, max stack 1, its own crafting "
        "remainder (upstream DirtBucket sets craftingRemainingItem = this)",
    ),
    "data/dynamictrees/recipe/dirt_bucket.json": (
        "data/dynamictrees/recipe/dirt_bucket.json",
        "the jar's pattern and result; 26.3 ingredient shape (a key entry is the item id)",
    ),
    "data/dynamictrees/recipe/seed_conversion.json": (
        "data/dynamictrees/recipe/seed_conversion.json",
        "the type only: the rule is code (the seed_conversion recipe kind)",
    ),
    "assets/dynamictrees/items/staff.json": (
        "-",
        "26.3 item definition (assets/<ns>/items/) naming this port's item model",
    ),
    "assets/dynamictrees/models/item/staff.json": (
        "assets/dynamictrees/models/item/staff.json",
        "upstream's handheld model with its three layers (handle, overlay, glimmer); the "
        "parent item/handheld is qualified to minecraft:item/handheld",
    ),
    "data/dynamictrees/horizon/item/staff.json": (
        "-",
        "content declaration: template minecraft:stick, max stack 1, rarity rare (upstream "
        "Staff's own properties)",
    ),
    "assets/dynamictrees/items/dendro_potion.json": (
        "-",
        "26.3 item definition (assets/<ns>/items/) naming this port's item model",
    ),
    "assets/dynamictrees/models/item/dendro_potion.json": (
        "assets/dynamictrees/models/item/dendro_potion.json",
        "upstream's generated model with its two layers (the overlay, then the potion); the "
        "parent item/generated is qualified to minecraft:item/generated",
    ),
    "data/dynamictrees/horizon/item/dendro_potion.json": (
        "-",
        "content declaration: template minecraft:glass_bottle, max stack 1 (upstream "
        "DendroPotion's own properties)",
    ),
    "data/dynamictrees/recipe/brewing/biochar.json": (
        "-",
        "the jar's brewing recipe as data: a thick potion and charcoal brew the biochar base "
        "(DendroPotionRecipeHandler; DendroPotionType.BIOCHAR)",
    ),
    "data/dynamictrees/recipe/brewing/depletion.json": (
        "-",
        "the jar's brewing recipe as data: the biochar base and a slime ball brew the "
        "depletion agent (DendroPotionRecipeHandler; DendroPotionType.DEPLETION)",
    ),
    "data/dynamictrees/recipe/brewing/mega.json": (
        "-",
        "the jar's brewing recipe as data: the biochar base and a brown mushroom brew the "
        "mega agent (DendroPotionRecipeHandler; DendroPotionType.MEGA)",
    ),
    "data/dynamictrees/recipe/brewing/burgeoning.json": (
        "-",
        "the jar's brewing recipe as data: the biochar base and a bone block brew the "
        "burgeoning agent (DendroPotionRecipeHandler; DendroPotionType.BURGEONING)",
    ),
    "data/dynamictrees/worldgen/feature/huge_mushroom_undergrowth.json": (
        "-",
        "the huge mushroom feature type's configured feature (the port's own type)",
    ),
    "data/dynamictrees/worldgen/placed_feature/huge_mushroom_undergrowth.json": (
        "-",
        "the feature with no placement modifiers, so /place feature runs at the given position",
    ),
    "data/dynamictrees/horizon/block/apple.json": (
        "-",
        "content declaration: template minecraft:nether_wart (its vanilla AGE_3 is the fruit's "
        "age), random_ticks true (the fruit's own random tick), no item (the jar's fruit has "
        "none; pick-block is vanilla's apple)",
    ),
    "data/dynamictrees/loot_table/blocks/apple.json": (
        "data/dynamictrees/loot_table/blocks/apple.json",
        "the jar's 1.21.1 plural condition list becomes 26.3's singular typed condition; the "
        "apple at age 3 only, with upstream's explosion_decay",
    ),
}


# The jar's rooty soil family: (rooty block, the vanilla block its blockstate overlays the
# roots model on). The mangrove one is the exception - its jar shape is a non-portable
# smartmodel - and is declared as vanilla's mangrove roots.
ROOTY = [
    ("rooty_brown_terracotta", "brown_terracotta"),
    ("rooty_clay", "clay"),
    ("rooty_coarse_dirt", "coarse_dirt"),
    ("rooty_crimson_nylium", "crimson_nylium"),
    ("rooty_deepslate", "deepslate"),
    ("rooty_dirt", "dirt"),
    ("rooty_end_stone", "end_stone"),
    ("rooty_grass_block", "grass_block"),
    ("rooty_gravel", "gravel"),
    ("rooty_light_gray_terracotta", "light_gray_terracotta"),
    ("rooty_mangrove_aerial_roots", "mangrove_roots"),
    ("rooty_moss", "moss_block"),
    ("rooty_moss_block", "moss_block"),
    ("rooty_mud", "mud"),
    ("rooty_mycelium", "mycelium"),
    ("rooty_netherrack", "netherrack"),
    ("rooty_orange_terracotta", "orange_terracotta"),
    ("rooty_podzol", "podzol"),
    ("rooty_red_sand", "red_sand"),
    ("rooty_red_terracotta", "red_terracotta"),
    ("rooty_rooted_dirt", "rooted_dirt"),
    ("rooty_sand", "sand"),
    ("rooty_soul_sand", "soul_sand"),
    ("rooty_soul_soil", "soul_soil"),
    ("rooty_stone", "stone"),
    ("rooty_terracotta", "terracotta"),
    ("rooty_white_terracotta", "white_terracotta"),
    ("rooty_yellow_terracotta", "yellow_terracotta"),
    ("rooty_warped_nylium", "warped_nylium"),
]


def rooty_derived() -> dict[str, tuple[str, str]]:
    """The rooty files written for this port (declarations, loot, one blockstate)."""
    entries: dict[str, tuple[str, str]] = {
        "assets/dynamictrees/blockstates/rooty_mangrove_aerial_roots.json": (
            "assets/dynamictrees/blockstates/rooty_mangrove_aerial_roots.json",
            "same multipart idea; the jar's radius smartmodels are not portable, so "
            "vanilla's mangrove roots model plus the roots overlay",
        ),
        "data/dynamictrees/tags/block/rooty_soil.json": (
            "data/dynamictrees/tags/block/rooty_soil.json",
            "the jar's tag with its repeated entries collapsed",
        ),
    }
    for name, template in ROOTY:
        entries[f"data/dynamictrees/horizon/block/{name}.json"] = (
            "-",
            f"content declaration: template minecraft:{template}, random_ticks true (the "
            "soil decayer's random tick), no item (the jar's rooty soil has none)",
        )
        entries[f"data/dynamictrees/loot_table/blocks/{name}.json"] = (
            f"assets/dynamictrees/blockstates/{name}.json",
            f"the jar ships no loot table for rooty soil; it drops vanilla's {template}",
        )
    entries["data/dynamictrees/horizon/block/rooty_water.json"] = (
        "-",
        "content declaration: template minecraft:seagrass (the pin's water cross plant; the "
        "jar's primitive soil is water, a fluid with no block model of its own), "
        "random_ticks true, no item",
    )
    entries["data/dynamictrees/loot_table/blocks/rooty_water.json"] = (
        "assets/dynamictrees/blockstates/rooty_water.json",
        "the jar ships no loot table for rooty soil; water has no item, so it drops nothing",
    )
    return entries


DERIVED.update(rooty_derived())


# The undergrowth family: the two leaves blocks and the feature that places their tiny
# trees. The leaves blockstates are the jar's own (byte-identical, so no note needed).
def undergrowth_derived() -> dict[str, tuple[str, str]]:
    """The undergrowth files written for this port (declarations, loot, features)."""
    entries: dict[str, tuple[str, str]] = {}
    for name, primitive in (("oak", "oak"), ("jungle", "jungle")):
        entries[f"data/dynamictrees/horizon/block/{name}_undergrowth_leaves.json"] = (
            "-",
            f"content declaration: template minecraft:{primitive}_leaves, no item (the jar's "
            "undergrowth leaves have none)",
        )
        entries[f"data/dynamictrees/loot_table/blocks/{name}_undergrowth_leaves.json"] = (
            f"data/dynamictrees/loot_table/blocks/{name}_undergrowth_leaves.json",
            "upstream's seed_item entry type and seasonal_seed_drop_chance condition are its "
            f"own code and an undergrowth species has no seed; the primitive {primitive} "
            "leaves on shears/silk touch and the sticks are kept, 26.3 shape",
        )
        entries[f"data/dynamictrees/worldgen/feature/{name}_undergrowth.json"] = (
            "-",
            "the port's own configured feature: type dynamictrees:undergrowth (registered by "
            f"src/glue.rs), species {name}_undergrowth",
        )
        entries[f"data/dynamictrees/worldgen/placed_feature/{name}_undergrowth.json"] = (
            "-",
            "the placed feature with no placement modifiers: `/place feature` runs it exactly "
            "at the position it is given",
        )
    return entries


DERIVED.update(undergrowth_derived())


# The stripped branch family: an axe strips a branch into its species' stripped block
# (upstream's `BranchBlock.stripBranch` writes the family's stripped branch; this port's
# branches are per species, so each species has its own). (species, jar family, template).
STRIPPED = [
    ("oak", "oak", "oak"),
    ("birch", "birch", "birch"),
    ("acacia", "acacia", "acacia"),
    ("cherry", "cherry", "cherry"),
    ("spruce", "spruce", "spruce"),
    ("dark_oak", "dark_oak", "dark_oak"),
    ("jungle", "jungle", "jungle"),
    ("mangrove", "mangrove", "mangrove"),
    ("crimson", "crimson", "crimson"),
    ("warped", "warped", "warped"),
    ("azalea", "oak", "oak"),
    ("apple_oak", "oak", "oak"),
    ("cocoa", "jungle", "jungle"),
    ("swamp_oak", "oak", "oak"),
    ("tall_birch", "birch", "birch"),
    ("mega_spruce", "spruce", "spruce"),
    ("mega_jungle", "jungle", "jungle"),
    ("mega_crimson", "crimson", "crimson"),
    ("mega_warped", "warped", "warped"),
]

# The species whose stripped blockstate the jar itself ships (carried byte-identically).
JAR_STRIPPED_BLOCKSTATES = {
    "oak",
    "birch",
    "acacia",
    "cherry",
    "spruce",
    "dark_oak",
    "jungle",
    "mangrove",
    "crimson",
    "warped",
}


def stripped_derived() -> dict[str, tuple[str, str]]:
    """The stripped-branch files written for this port (declarations, models, loot, tags)."""
    entries: dict[str, tuple[str, str]] = {
        "data/dynamictrees/tags/block/stripped_branches.json": (
            "data/dynamictrees/tags/block/stripped_branches.json",
            "the jar's tag: the burning stripped branches plus the fungus ones",
        ),
        "data/dynamictrees/tags/block/stripped_branches_that_burn.json": (
            "data/dynamictrees/tags/block/stripped_branches_that_burn.json",
            "the jar's members, one stripped branch per species instead of per family",
        ),
        "data/dynamictrees/tags/block/stripped_fungus_branches.json": (
            "data/dynamictrees/tags/block/stripped_fungus_branches.json",
            "the jar's members, one per fungus species (crimson, warped and the two megas)",
        ),
    }
    for species, family, wood in STRIPPED:
        entries[f"data/dynamictrees/horizon/block/stripped_{species}_branch.json"] = (
            "-",
            f"content declaration: template minecraft:{wood}_planks (stateless solid, the "
            "branch's own), no item",
        )
        if species not in JAR_STRIPPED_BLOCKSTATES:
            entries[f"assets/dynamictrees/blockstates/stripped_{species}_branch.json"] = (
                f"assets/dynamictrees/blockstates/{family}_branch.json",
                f"the jar has no stripped_{species} blockstate; the {family} family's shape, "
                "this port's stripped branch model",
            )
        entries[f"assets/dynamictrees/models/block/stripped_{species}_branch.json"] = (
            f"assets/dynamictrees/models/block/{family}_branch.json",
            "upstream's dynamictrees:branch model loader is not portable; vanilla's stripped "
            "log model",
        )
        entries[f"data/dynamictrees/loot_table/blocks/stripped_{species}_branch.json"] = (
            f"data/dynamictrees/loot_table/trees/branches/{family}.json",
            "upstream's multiply_logs_count/multiply_sticks_count are its own code; one "
            "stripped log plus 1-2 sticks, 26.3 shape",
        )
    return entries


DERIVED.update(stripped_derived())


def sha(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def jar_entries(jar: zipfile.ZipFile) -> dict[str, bytes]:
    return {name: jar.read(name) for name in jar.namelist() if not name.endswith("/")}


def carried_files() -> list[str]:
    files = []
    for root in CARRIED_ROOTS:
        for path in sorted((PORT / root).rglob("*")):
            if path.is_file():
                files.append(path.relative_to(PORT).as_posix())
    return files


def provenance(path: str, jar: dict[str, bytes]) -> tuple[str, str]:
    """(source, note) for one packaged file."""
    data = (PORT / path).read_bytes()
    if path in jar and jar[path] == data:
        return f"jar:{path}", "carried byte-identical"
    if path in DERIVED:
        source, note = DERIVED[path]
        return f"derived:{source}", note
    return "unprovenanced:-", ""


def write_manifest() -> int:
    with zipfile.ZipFile(JAR) as jar_file:
        jar = jar_entries(jar_file)
    rows = ["path\tsource\tnote"]
    bad = 0
    for path in carried_files():
        source, note = provenance(path, jar)
        if source.startswith("unprovenanced"):
            print(f"FAIL: {path} has no provenance; add it to DERIVED", file=sys.stderr)
            bad += 1
        rows.append(f"{path}\t{source}\t{note}")
    MANIFEST.parent.mkdir(parents=True, exist_ok=True)
    MANIFEST.write_text("\n".join(rows) + "\n")
    print(f"wrote {MANIFEST.relative_to(PORT)}: {len(rows) - 1} files")
    return 1 if bad else 0


def check() -> int:
    if not JAR.is_file():
        print(f"FAIL: missing jar {JAR}", file=sys.stderr)
        return 1
    if not MANIFEST.is_file():
        print(f"FAIL: missing {MANIFEST.relative_to(PORT)}; run --write", file=sys.stderr)
        return 1
    with zipfile.ZipFile(JAR) as jar_file:
        jar = jar_entries(jar_file)

    failures = 0

    def say(good: bool, label: str, detail: str = "") -> None:
        nonlocal failures
        if not good:
            failures += 1
        print(f"  {'ok  ' if good else 'FAIL'} {label}{('  ' + detail) if detail else ''}")

    # The licence the notice claims is still the jar's own.
    toml = jar.get("META-INF/neoforge.mods.toml", b"").decode("utf-8", "replace")
    say('license = "MIT"' in toml, "licence", "META-INF/neoforge.mods.toml says MIT")

    rows = [line for line in MANIFEST.read_text().splitlines() if line.strip()]
    say(rows and rows[0] == "path\tsource\tnote", "manifest header")
    listed: set[str] = set()
    for row in rows[1:]:
        path, source, _note = row.split("\t")
        listed.add(path)
        packaged = PORT / path
        if not packaged.is_file():
            say(False, path, "listed but missing")
            continue
        data = packaged.read_bytes()
        if source.startswith("jar:"):
            entry = source.removeprefix("jar:")
            say(jar.get(entry) == data, path, f"byte-identical to {entry}")
        elif source.startswith("vanilla:"):
            reference = RES / source.removeprefix("vanilla:")
            say(reference.is_file() and reference.read_bytes() == data, path, source)
        elif source.startswith("derived:"):
            origin = source.removeprefix("derived:")
            exists = origin == "-" or origin in jar
            say(exists, path, f"derived from {origin}")
            if path.endswith(".json"):
                try:
                    json.loads(data)
                except json.JSONDecodeError as error:
                    say(False, path, f"invalid JSON: {error}")
        else:
            say(False, path, f"unknown provenance {source!r}")

    for path in carried_files():
        say(path in listed, path, "in the manifest")
    for path in sorted(DERIVED):
        say((PORT / path).is_file(), path, "derived file present")

    print(f"\n{'PASS' if failures == 0 else 'FAIL'}: carry check, {len(listed)} files, {failures} failure(s)")
    return 0 if failures == 0 else 1


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--write", action="store_true", help="regenerate the manifest")
    group.add_argument("--check", action="store_true", help="verify the tree")
    args = parser.parse_args()
    return write_manifest() if args.write else check()


if __name__ == "__main__":
    raise SystemExit(main())
