//! Pure logic for the Dynamic Trees species this port grows (the oak, the birch, the acacia, the
//! cherry, the spruce, the dark oak, the jungle, the mangrove, the crimson, the warped, the
//! azalea, the apple oak, the cocoa, the swamp oak, the tall birch, the mega spruce, the mega
//! jungle, the mega crimson and the mega warped): where a sapling may stand, the plan a tree
//! grows by, its named stages, and the world record that keeps a tree across a relaunch.
//!
//! The numbers are each species' own, read from `trees/dynamictrees/species/<id>.json` and the
//! class defaults beside it (`FINDINGS.md`): `signal_energy`, `growth_rate`, `tapering` and
//! `lowest_branch_height`. Upstream turns the energy into geometry with its cell-kit solver;
//! this port replaces the solver with a deterministic seeded plan that spends the same budget
//! (one energy per block walked), which is the one deviation this slice's notes record.
//!
//! The rooted soils are here too: a sapling that sprouts roots the soil under it into the
//! matching `rooty_*` block (upstream's `transitionToTree`), and a rooty soil is the soil it
//! covers. A rooty soil whose tree is gone returns to the primitive block it covers
//! ([`decayed_soil`], upstream's `SoilBlockDecayer`), and one with no tree on it at all is
//! abandoned by its own random tick ([`abandoned_soil`], upstream's `SoilBlock.updateTree`).
//!
//! The undergrowth species are here as well: they have no seed or sapling, so they are not
//! [`Species`] - [`UNDERGROWTH`] carries their branch and leaves ids and the tiny tree's
//! cells, which the glue places through the `dynamictrees:undergrowth` feature type. The
//! huge mushroom undergrowth's cap voxmaps and height rule are here too
//! ([`huge_mushroom`]), carried by the `dynamictrees:huge_mushroom_undergrowth` feature type.
//!
//! The apple oak's fruit is here as well: [`APPLE_FRUIT`] is the jar's `apple`, a
//! `FruitBlock` that hangs under a leaf, ages through vanilla's `AGE_3` on its own random
//! tick and drops an apple at its last age ([`fruit_tick`], [`harvestable`]).
//!
//! The dendro potions are here too: [`Agent`] is the jar's `DendroPotionType` (the
//! biochar base, depletion, mega, burgeoning and the inactive harvest), and the rooty soil
//! under a tree carries its [`Tree::fertility`] - the jar's `SoilBlock.FERTILITY` value, 0
//! depleted to [`FERTILITY_MAX`] full - which a growing pulse draws from at the jar's
//! `soil_longevity` rate. [`Tree::deplete`] empties it, [`Tree::burgeon`] fills it and
//! forces pulses until it is dry, and [`Tree::mega`] re-speciates a tree that has a mega
//! variant.
//!
//! The leaves' seed drop is here too: a broken leaves block rolls the jar's seed entry
//! (its fortune table chance) and its seasonal chance condition ([`seed_drop_passes`]),
//! and a species drops no seeds when its `drop_seeds` says so or its seed is in a fruit
//! ([`should_drop_seeds`]). The voluntary seed drops are the other half: on a natural
//! pulse a tree rolls the jar's `VoluntarySeedDropChance` ([`voluntary_seed_drop_passes`])
//! and drops its seed above a branch end ([`Tree::voluntary_drop`]).
//!
//! Nothing here knows about the game: the glue reads blocks, calls these functions and writes
//! the result back.

/// How many blocks one branch walks outward (`FINDINGS.md`: the solver's branches are short).
pub const BRANCH_LENGTH: u32 = 2;
/// The jar's `BranchBlock.MAX_RADIUS`: the radius domain of a basic branch block.
pub const BASIC_BRANCH_MAX_RADIUS: u32 = 8;
/// The jar's `ThickBranchBlock.MAX_RADIUS_THICK`: the radius domain of a thick branch.
pub const THICK_BRANCH_MAX_RADIUS: u32 = 24;
/// The branch block's radius state property (`BranchBlock.RADIUS`).
pub const BRANCH_RADIUS: &str = "radius";
/// The family's primary thickness: a twig (`Family.getPrimaryThickness`).
pub const PRIMARY_THICKNESS: u32 = 1;
/// The family's secondary thickness: the first cell off a twig (`Family.getSecondaryThickness`).
pub const SECONDARY_THICKNESS: u32 = 2;
/// How many server ticks one growth pulse waits.
pub const PULSE_TICKS: u64 = 20;
/// The jar's `SoilBlock.FERTILITY` range: 0 is depleted, 15 is full.
pub const FERTILITY_MAX: u32 = 15;
/// The jar's default `Species.soilLongevity`: one fertility point is drawn per this many
/// successful growths, and 16 times as many on a pulse that grows nothing.
pub const SOIL_LONGEVITY: u32 = 8;

/// The empty cell a sapling is planted into.
pub const AIR: &str = "minecraft:air";

/// One tree species: the ids it registers and the numbers its plan spends, read from the jar's
/// `trees/dynamictrees/species/<id>.json` plus the family and leaves-properties files beside it.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Species {
    /// The species name (`oak`, `birch`, `acacia`, `cherry`, `spruce`, `dark_oak`, `jungle`,
    /// `mangrove`, `crimson`, `warped`, `azalea`, `apple_oak`, `cocoa`, `swamp_oak`,
    /// `tall_birch`, `mega_spruce`, `mega_jungle`, `mega_crimson`, `mega_warped`): the record
    /// row's species column.
    pub id: &'static str,
    /// The seed item a sapling is planted from.
    pub seed: &'static str,
    /// The sapling block.
    pub sapling: &'static str,
    /// The trunk and branch block.
    pub branch: &'static str,
    /// The block an axe turns a branch into (upstream's family `stripped_<family>_branch`,
    /// carried per species because this port's branches are per species).
    pub stripped_branch: &'static str,
    /// The canopy block.
    pub leaves: &'static str,
    /// `signal_energy`: the growth signal walks this many blocks before it dies.
    pub signal_energy: u32,
    /// `growth_rate`: the chance one pulse grows the tree (a rate above 1 always grows).
    pub growth_rate: f32,
    /// `lowest_branch_height`: no branch in the first blocks of the trunk.
    pub lowest_branch_height: u32,
    /// `tapering`. Recorded, not modelled: every branch cell is one log block.
    pub tapering: f32,
    /// Its family's `max_branch_radius`: the thickest a branch of this species grows.
    pub max_branch_radius: u32,
    /// The fruit it bears (`fruits`), if any: only the apple oak's.
    pub fruit: Option<&'static Fruit>,
}

/// The oak: `signal_energy 12.0`, `growth_rate 0.8`, `tapering 0.3`, the class default
/// `lowest_branch_height 3`.
pub const OAK: Species = Species {
    id: "oak",
    seed: "dynamictrees:oak_seed",
    sapling: "dynamictrees:oak_sapling",
    branch: "dynamictrees:oak_branch",
    stripped_branch: "dynamictrees:stripped_oak_branch",
    leaves: "dynamictrees:oak_leaves",
    signal_energy: 12,
    growth_rate: 0.8,
    lowest_branch_height: 3,
    tapering: 0.3,
    max_branch_radius: 8,
    fruit: None,
};

/// The birch: `signal_energy 14.0`, `growth_rate 1.25`, `tapering 0.1` and its own
/// `lowest_branch_height 4`.
pub const BIRCH: Species = Species {
    id: "birch",
    seed: "dynamictrees:birch_seed",
    sapling: "dynamictrees:birch_sapling",
    branch: "dynamictrees:birch_branch",
    stripped_branch: "dynamictrees:stripped_birch_branch",
    leaves: "dynamictrees:birch_leaves",
    signal_energy: 14,
    growth_rate: 1.25,
    lowest_branch_height: 4,
    tapering: 0.1,
    max_branch_radius: 8,
    fruit: None,
};

/// The acacia: `signal_energy 12.0`, `growth_rate 0.7`, `tapering 0.15`, its own
/// `lowest_branch_height 3` and `up_probability 0` (a savanna species, `preferred_climate
/// arid`; the upward probability is recorded, not modelled, like the tapering).
pub const ACACIA: Species = Species {
    id: "acacia",
    seed: "dynamictrees:acacia_seed",
    sapling: "dynamictrees:acacia_sapling",
    branch: "dynamictrees:acacia_branch",
    stripped_branch: "dynamictrees:stripped_acacia_branch",
    leaves: "dynamictrees:acacia_leaves",
    signal_energy: 12,
    growth_rate: 0.7,
    lowest_branch_height: 3,
    tapering: 0.15,
    max_branch_radius: 8,
    fruit: None,
};

/// The cherry: `signal_energy 12.0`, `growth_rate 0.8`, `tapering 0.3`, its own
/// `lowest_branch_height 4` (a temperate species with a `bee_nest` feature, recorded, not
/// modelled).
pub const CHERRY: Species = Species {
    id: "cherry",
    seed: "dynamictrees:cherry_seed",
    sapling: "dynamictrees:cherry_sapling",
    branch: "dynamictrees:cherry_branch",
    stripped_branch: "dynamictrees:stripped_cherry_branch",
    leaves: "dynamictrees:cherry_leaves",
    signal_energy: 12,
    growth_rate: 0.8,
    lowest_branch_height: 4,
    tapering: 0.3,
    max_branch_radius: 8,
    fruit: None,
};

/// The spruce: `signal_energy 16.0`, `growth_rate 0.9`, `tapering 0.25` and its own
/// `lowest_branch_height 3` (a conifer, `preferred_climate cold`; the climate and the
/// `conifer_topper` feature are recorded, not modelled, like the tapering).
pub const SPRUCE: Species = Species {
    id: "spruce",
    seed: "dynamictrees:spruce_seed",
    sapling: "dynamictrees:spruce_sapling",
    branch: "dynamictrees:spruce_branch",
    stripped_branch: "dynamictrees:stripped_spruce_branch",
    leaves: "dynamictrees:spruce_leaves",
    signal_energy: 16,
    growth_rate: 0.9,
    lowest_branch_height: 3,
    tapering: 0.25,
    max_branch_radius: 24,
    fruit: None,
};

/// The dark oak: `signal_energy 18.0`, `growth_rate 0.8`, `tapering 0.3` and its own
/// `lowest_branch_height 6` (a temperate giant, `up_probability 4`; the up probability, the
/// clearing volume, the mushroom features and the roots are recorded, not modelled).
pub const DARK_OAK: Species = Species {
    id: "dark_oak",
    seed: "dynamictrees:dark_oak_seed",
    sapling: "dynamictrees:dark_oak_sapling",
    branch: "dynamictrees:dark_oak_branch",
    stripped_branch: "dynamictrees:stripped_dark_oak_branch",
    leaves: "dynamictrees:dark_oak_leaves",
    signal_energy: 18,
    growth_rate: 0.8,
    lowest_branch_height: 6,
    tapering: 0.3,
    max_branch_radius: 24,
    fruit: None,
};

/// The jungle: `signal_energy 24.0`, `growth_rate 1.0`, `tapering 0.2` and its own
/// `lowest_branch_height 2` (a tropical species, `up_probability 3`; the up probability, the
/// vines and the undergrowth features are recorded, not modelled, like the tapering).
pub const JUNGLE: Species = Species {
    id: "jungle",
    seed: "dynamictrees:jungle_seed",
    sapling: "dynamictrees:jungle_sapling",
    branch: "dynamictrees:jungle_branch",
    stripped_branch: "dynamictrees:stripped_jungle_branch",
    leaves: "dynamictrees:jungle_leaves",
    signal_energy: 24,
    growth_rate: 1.0,
    lowest_branch_height: 2,
    tapering: 0.2,
    max_branch_radius: 24,
    fruit: None,
};

/// The mangrove: `signal_energy 20.0`, `growth_rate 0.6`, `tapering 0.25` and its own
/// `lowest_branch_height 2` (a tropical species, `up_probability 8`; it also accepts mud and
/// water and is plantable on fluid. Those soil classes, the aerial roots, the vines and the
/// bee nest are recorded, not modelled, like the tapering).
pub const MANGROVE: Species = Species {
    id: "mangrove",
    seed: "dynamictrees:mangrove_seed",
    sapling: "dynamictrees:mangrove_sapling",
    branch: "dynamictrees:mangrove_branch",
    stripped_branch: "dynamictrees:stripped_mangrove_branch",
    leaves: "dynamictrees:mangrove_leaves",
    signal_energy: 20,
    growth_rate: 0.6,
    lowest_branch_height: 2,
    tapering: 0.25,
    max_branch_radius: 8,
    fruit: None,
};

/// The crimson: `signal_energy 18.0`, `growth_rate 1`, `tapering 0` and its own
/// `lowest_branch_height 3` (a nether fungus, `up_probability 6`, `preferred_climate arid`; its
/// family log is the crimson stem and its leaves family is upstream's crimson wart, a nether-wart
/// block). The climate, the nylium soils, the shroomlight and the weeping-vines features are
/// recorded, not modelled, like the tapering.
pub const CRIMSON: Species = Species {
    id: "crimson",
    seed: "dynamictrees:crimson_seed",
    sapling: "dynamictrees:crimson_sapling",
    branch: "dynamictrees:crimson_branch",
    stripped_branch: "dynamictrees:stripped_crimson_branch",
    leaves: "dynamictrees:crimson_leaves",
    signal_energy: 18,
    growth_rate: 1.0,
    lowest_branch_height: 3,
    tapering: 0.0,
    max_branch_radius: 24,
    fruit: None,
};

/// The warped: `signal_energy 18.0`, `growth_rate 1`, `tapering 0` and its own
/// `lowest_branch_height 3` (a nether fungus, `up_probability 4`, `preferred_climate arid`; its
/// family log is the warped stem and its leaves family is upstream's warped wart, a warped-wart
/// block). The climate, the nylium soils, the shroomlight and the bottom flare are recorded,
/// not modelled, like the tapering.
pub const WARPED: Species = Species {
    id: "warped",
    seed: "dynamictrees:warped_seed",
    sapling: "dynamictrees:warped_sapling",
    branch: "dynamictrees:warped_branch",
    stripped_branch: "dynamictrees:stripped_warped_branch",
    leaves: "dynamictrees:warped_leaves",
    signal_energy: 18,
    growth_rate: 1.0,
    lowest_branch_height: 3,
    tapering: 0.0,
    max_branch_radius: 24,
    fruit: None,
};

/// The azalea: `signal_energy 8.0`, `growth_rate 0.7`, `tapering 0` and its own
/// `lowest_branch_height 0` (an oak-family shrub: the jar has no azalea family, so its log
/// is the oak's; its leaves family is upstream's azalea leaves, `minecraft:azalea_leaves`.
/// The temperate climate, the flowering-azalea alt leaves, the rooted-dirt forced soil and
/// the root system are recorded, not modelled, like the tapering).
pub const AZALEA: Species = Species {
    id: "azalea",
    seed: "dynamictrees:azalea_seed",
    sapling: "dynamictrees:azalea_sapling",
    branch: "dynamictrees:azalea_branch",
    stripped_branch: "dynamictrees:stripped_azalea_branch",
    leaves: "dynamictrees:azalea_leaves",
    signal_energy: 8,
    growth_rate: 0.7,
    lowest_branch_height: 0,
    tapering: 0.0,
    max_branch_radius: 8,
    fruit: None,
};

/// The apple oak: `signal_energy 10.0`, `growth_rate 0.7`, `tapering 0.4` and its own
/// `lowest_branch_height 4` (an oak-family tree: the jar has no apple oak family or leaves
/// file, so its log is the oak's and its canopy is the oak's leaves; the temperate climate is
/// recorded, not modelled). It is the roster's one fruiting species: its plan ends with an
/// [`APPLE_FRUIT`] step at the last branch tip.
pub const APPLE_OAK: Species = Species {
    id: "apple_oak",
    seed: "dynamictrees:apple_oak_seed",
    sapling: "dynamictrees:apple_oak_sapling",
    branch: "dynamictrees:apple_oak_branch",
    stripped_branch: "dynamictrees:stripped_apple_oak_branch",
    leaves: "dynamictrees:apple_oak_leaves",
    signal_energy: 10,
    growth_rate: 0.7,
    lowest_branch_height: 4,
    tapering: 0.4,
    max_branch_radius: 8,
    fruit: Some(&APPLE_FRUIT),
};

/// The cocoa: `signal_energy 10.0`, `growth_rate 1.5` (the highest in the roster), `tapering
/// 0.2` and its own `lowest_branch_height 3` (a tropical jungle-family species:
/// `leaves_properties jungle`, so its canopy is the jungle's leaves and its log the jungle's;
/// the cocoa pods, the pod feature and the light requirement are recorded, not modelled).
pub const COCOA: Species = Species {
    id: "cocoa",
    seed: "dynamictrees:cocoa_seed",
    sapling: "dynamictrees:cocoa_sapling",
    branch: "dynamictrees:cocoa_branch",
    stripped_branch: "dynamictrees:stripped_cocoa_branch",
    leaves: "dynamictrees:cocoa_leaves",
    signal_energy: 10,
    growth_rate: 1.5,
    lowest_branch_height: 3,
    tapering: 0.2,
    max_branch_radius: 24,
    fruit: None,
};

/// The swamp oak: `signal_energy 12.0`, `growth_rate 0.8`, `tapering 0.3`, the class default
/// `lowest_branch_height 3` (a swamp species: `type swamp`, the oak family and oak leaves, so
/// its log is the oak's and its canopy the oak's leaves; it accepts water and is plantable on
/// fluid. Those soils, the vines, the rot soil and the mushroom rot are recorded, not modelled).
pub const SWAMP_OAK: Species = Species {
    id: "swamp_oak",
    seed: "dynamictrees:swamp_oak_seed",
    sapling: "dynamictrees:swamp_oak_sapling",
    branch: "dynamictrees:swamp_oak_branch",
    stripped_branch: "dynamictrees:stripped_swamp_oak_branch",
    leaves: "dynamictrees:swamp_oak_leaves",
    signal_energy: 12,
    growth_rate: 0.8,
    lowest_branch_height: 3,
    tapering: 0.3,
    max_branch_radius: 8,
    fruit: None,
};

/// The tall birch: `signal_energy 24`, `growth_rate 1.3`, `tapering 0.05` and its own
/// `lowest_branch_height 7` (a birch-family giant: `family birch` and `leaves_properties
/// birch`, so its log is the birch's and its canopy the birch's leaves). The temperate
/// climate, `soil_longevity 12`, the old-growth-birch common override, the mushroom rot, the
/// rot soil and the bee nest are recorded, not modelled, like the tapering.
pub const TALL_BIRCH: Species = Species {
    id: "tall_birch",
    seed: "dynamictrees:tall_birch_seed",
    sapling: "dynamictrees:tall_birch_sapling",
    branch: "dynamictrees:tall_birch_branch",
    stripped_branch: "dynamictrees:stripped_tall_birch_branch",
    leaves: "dynamictrees:tall_birch_leaves",
    signal_energy: 24,
    growth_rate: 1.3,
    lowest_branch_height: 7,
    tapering: 0.05,
    max_branch_radius: 8,
    fruit: None,
};

/// The mega spruce: `signal_energy 24`, `growth_rate 0.9` (its base species the spruce's own
/// rate), `tapering 0.25` and its own `lowest_branch_height 5`. Its jar family is the spruce's
/// (the branch and leaves files), and the base species `spruce.json` names it as its
/// `mega_species` - recorded, not modelled.
pub const MEGA_SPRUCE: Species = Species {
    id: "mega_spruce",
    seed: "dynamictrees:mega_spruce_seed",
    sapling: "dynamictrees:mega_spruce_sapling",
    branch: "dynamictrees:mega_spruce_branch",
    stripped_branch: "dynamictrees:stripped_mega_spruce_branch",
    leaves: "dynamictrees:mega_spruce_leaves",
    signal_energy: 24,
    growth_rate: 0.9,
    lowest_branch_height: 5,
    tapering: 0.25,
    max_branch_radius: 24,
    fruit: None,
};

/// The mega jungle: `signal_energy 35` (the roster's highest), `growth_rate 1.2`,
/// `tapering 0.17` and its own `lowest_branch_height 8` (the roster's highest bound). Its
/// jar family is the jungle's (the branch and leaves files), and the base species
/// `jungle.json` names it as its `mega_species` - recorded, not modelled.
pub const MEGA_JUNGLE: Species = Species {
    id: "mega_jungle",
    seed: "dynamictrees:mega_jungle_seed",
    sapling: "dynamictrees:mega_jungle_sapling",
    branch: "dynamictrees:mega_jungle_branch",
    stripped_branch: "dynamictrees:stripped_mega_jungle_branch",
    leaves: "dynamictrees:mega_jungle_leaves",
    signal_energy: 35,
    growth_rate: 1.2,
    lowest_branch_height: 8,
    tapering: 0.17,
    max_branch_radius: 24,
    fruit: None,
};

/// The mega crimson: `signal_energy 30`, `growth_rate 0.9` (the spruce's rate, not its base
/// species the crimson's 1.0 - both numbers are the jar's), `tapering 0` and its own
/// `lowest_branch_height 10` (the roster's highest bound). Its jar family is the crimson's
/// (the branch and leaves files), and the base species `crimson.json` names it as its
/// `mega_species` - recorded, not modelled.
pub const MEGA_CRIMSON: Species = Species {
    id: "mega_crimson",
    seed: "dynamictrees:mega_crimson_seed",
    sapling: "dynamictrees:mega_crimson_sapling",
    branch: "dynamictrees:mega_crimson_branch",
    stripped_branch: "dynamictrees:stripped_mega_crimson_branch",
    leaves: "dynamictrees:mega_crimson_leaves",
    signal_energy: 30,
    growth_rate: 0.9,
    lowest_branch_height: 10,
    tapering: 0.0,
    max_branch_radius: 24,
    fruit: None,
};

/// The mega warped: `signal_energy 30`, `growth_rate 0.9` (the spruce's and the mega crimson's
/// rate, not its base species the warped's 1.0 - both numbers are the jar's), `tapering 0` and
/// its own `lowest_branch_height 10` (the roster's highest bound, shared with the mega crimson).
/// Its jar family is the warped's (the branch and leaves files), and the base species
/// `warped.json` names it as its `mega_species` - recorded, not modelled.
pub const MEGA_WARPED: Species = Species {
    id: "mega_warped",
    seed: "dynamictrees:mega_warped_seed",
    sapling: "dynamictrees:mega_warped_sapling",
    branch: "dynamictrees:mega_warped_branch",
    stripped_branch: "dynamictrees:stripped_mega_warped_branch",
    leaves: "dynamictrees:mega_warped_leaves",
    signal_energy: 30,
    growth_rate: 0.9,
    lowest_branch_height: 10,
    tapering: 0.0,
    max_branch_radius: 24,
    fruit: None,
};

/// Every species this port grows, in the order it registers them.
pub const SPECIES: [&Species; 19] = [
    &OAK,
    &BIRCH,
    &ACACIA,
    &CHERRY,
    &SPRUCE,
    &DARK_OAK,
    &JUNGLE,
    &MANGROVE,
    &CRIMSON,
    &WARPED,
    &AZALEA,
    &APPLE_OAK,
    &COCOA,
    &SWAMP_OAK,
    &TALL_BIRCH,
    &MEGA_SPRUCE,
    &MEGA_JUNGLE,
    &MEGA_CRIMSON,
    &MEGA_WARPED,
];

/// The species registered for `block` (one of its ids), if any.
#[must_use]
pub fn species_of_block(block: &str) -> Option<&'static Species> {
    SPECIES.iter().copied().find(|s| {
        block == s.sapling || is_species_branch(s, block) || block == s.leaves || block == s.seed
    })
}

/// The species named `id`, as a record row stores it.
#[must_use]
pub fn species_by_id(id: &str) -> Option<&'static Species> {
    SPECIES.iter().copied().find(|s| s.id == id)
}

/// Whether `block` is any species' sapling or branch (stripped or not): what a sapling
/// refuses beside it (upstream's `TreeHelper.isBranch` answers for a stripped branch too).
#[must_use]
pub fn is_tree_part(block: &str) -> bool {
    SPECIES
        .iter()
        .copied()
        .any(|s| block == s.sapling || is_species_branch(s, block))
}

/// Whether `block` is `species`' branch in either form, unstripped or stripped: the record's
/// tree keeps its base, and a player breaking either fells it (upstream's `family.isSameTree`,
/// which the stripped branch answers because it is the family's own branch block).
#[must_use]
pub fn is_species_branch(species: &Species, block: &str) -> bool {
    block == species.branch || block == species.stripped_branch
}

/// What an axe strips `block` into: the species' stripped branch when `block` is one of the
/// port's branches and the held tool is an axe (`is_axe`, the game's `#minecraft:axes` tag).
/// A stripped branch strips no further (upstream's `canBeStripped` is false on it), and any
/// other item leaves the branch alone.
#[must_use]
pub fn strip_branch(block: &str, is_axe: bool) -> Option<&'static str> {
    if !is_axe {
        return None;
    }
    SPECIES
        .iter()
        .copied()
        .find(|s| s.branch == block)
        .map(|s| s.stripped_branch)
}

// ---------------------------------------------------------------------------
// The branch radius
// ---------------------------------------------------------------------------

/// The radius domain a branch block of `species` declares: the jar's basic branch block has
/// 1..=8 (`BranchBlock.MAX_RADIUS`), a thick one 1..=24 (`ThickBranchBlock.MAX_RADIUS_THICK`),
/// chosen by whether its family's `max_branch_radius` is above 8.
#[must_use]
pub fn branch_radius_domain(species: &Species) -> u32 {
    if species.max_branch_radius > BASIC_BRANCH_MAX_RADIUS {
        THICK_BRANCH_MAX_RADIUS
    } else {
        BASIC_BRANCH_MAX_RADIUS
    }
}

/// The jar's branch radius accumulation (`BasicBranchBlock.growSignal`):
/// `floor(clamp(sqrt(area) + tapering, current, max))`, where `area` is the summed squared
/// radius of the branches feeding the cell.
#[must_use]
pub fn branch_radius(area: u32, tapering: f32, current: u32, max: u32) -> u32 {
    let floor = current.max(PRIMARY_THICKNESS);
    let ceiling = max.max(floor);
    let grown = (area as f32).sqrt() + tapering;
    (grown as u32).clamp(floor, ceiling)
}

/// The block state name of a branch cell at `radius` (`BranchBlock.RADIUS`).
/// The jar writes the property on every branch state, including the primary
/// thickness, so a plain block id never stands in for a branch state.
#[must_use]
pub fn branch_state_name(id: &str, radius: u32) -> String {
    format!("{id}[{}={radius}]", BRANCH_RADIUS)
}

// ---------------------------------------------------------------------------
// The fruits
// ---------------------------------------------------------------------------

/// The `age` state property of a fruit block: vanilla's `AGE_3`, 0 to 3.
pub const FRUIT_AGE: &str = "age";

/// One fruit a species bears (the jar's `Fruit`): the block it hangs as, the item a ripe one
/// drops and how many ages it has.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Fruit {
    /// The fruit's name (`apple`): its block is `dynamictrees:<name>`.
    pub id: &'static str,
    /// The block a fruit hangs as (`dynamictrees:apple`).
    pub block: &'static str,
    /// The item a ripe fruit drops (its block loot table's item).
    pub item: &'static str,
    /// The last age: `Fruit.maxAge` is 3, vanilla's `AGE_3`.
    pub max_age: u8,
}

/// The apple the apple oak bears: `trees/dynamictrees/fruits/apple.json` names
/// `item_stack apple`, and `Fruit`'s defaults are `maxAge 3` and `AGE_3`.
pub const APPLE_FRUIT: Fruit = Fruit {
    id: "apple",
    block: "dynamictrees:apple",
    item: "minecraft:apple",
    max_age: 3,
};

/// What one random tick of a fruit does (upstream's `FruitBlock.doTick`).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum FruitTick {
    /// Its support is gone: the fruit is dropped.
    Drop,
    /// It ages to this age.
    Grow(u8),
    /// It is at its last age: the mature action does nothing.
    Stay,
}

/// The jar's `Fruit.growthChance` default: a young fruit grows on a random tick only when
/// the draw from the level's random is below it (`tryGrow`: `random.nextFloat() < 0.2`).
pub const FRUIT_GROWTH_CHANCE: f32 = 0.2;

/// One random tick of a fruit at `age`, with one float drawn from the level's random
/// stream: an unsupported one is dropped, a young one grows when `roll <
/// FRUIT_GROWTH_CHANCE`, and a ripe one stays (upstream's `FruitBlock.doTick` ->
/// `tryGrow`).
#[must_use]
pub fn fruit_tick(age: u8, supported: bool, max_age: u8, roll: f32) -> FruitTick {
    if !supported {
        return FruitTick::Drop;
    }
    if age < max_age && roll < FRUIT_GROWTH_CHANCE {
        FruitTick::Grow(age + 1)
    } else {
        FruitTick::Stay
    }
}

/// The harvest agent's effect clock: upstream's `HarvestSubstance` is a lingering
/// effector lasting `duration` ticks, forcing a fruit growth pulse every `growth_pulse`
/// ticks and a fruit-feature spawn attempt every `spawn_pulse`.
pub const HARVEST_DURATION: u32 = 1600;
/// Ticks between two forced fruit growth pulses.
pub const HARVEST_GROWTH_PULSE: u32 = 12;
/// Ticks between two forced fruit-feature spawn attempts.
pub const HARVEST_SPAWN_PULSE: u32 = 16;

/// The forced growth pulses one harvest effector runs: `1600 / 12` = 133.
#[must_use]
pub fn harvest_growth_pulses() -> u32 {
    HARVEST_DURATION / HARVEST_GROWTH_PULSE
}

/// What the harvest agent leaves at one fruit site.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Harvest {
    /// Write this age to the fruit there.
    Age(u8),
    /// Destroy the fruit there with its drops.
    Drop,
    /// Put a fresh fruit on the empty site: the forced spawn attempt.
    Place,
    /// Nothing to do.
    Stay,
}

/// The harvest agent's effect at one fruit site: upstream's `HarvestSubstance` force-ticks
/// every fruit on each growth pulse (with the level's random, so the growth chance applies
/// per pulse) and forces the fruit feature's spawn attempt. `present` is a fruit at the
/// site, `supported` a leaves block above it, `age` its age; `draw` one float from the
/// level's stream. The spawn attempt's radius/season/chance gates are not modelled: the
/// port's plan names one site.
#[must_use]
pub fn harvest(
    present: bool,
    supported: bool,
    age: u8,
    max_age: u8,
    mut draw: impl FnMut() -> f32,
) -> Harvest {
    if !present {
        return Harvest::Place;
    }
    if !supported {
        return Harvest::Drop;
    }
    if age >= max_age {
        return Harvest::Stay;
    }
    let mut current = age;
    for _ in 0..harvest_growth_pulses() {
        match fruit_tick(current, supported, max_age, draw()) {
            FruitTick::Grow(next) => current = next,
            FruitTick::Drop => return Harvest::Drop,
            // A failed roll costs one pulse, not the effector: the next pulse draws again.
            FruitTick::Stay => {}
        }
        if current >= max_age {
            break;
        }
    }
    if current > age {
        Harvest::Age(current)
    } else {
        Harvest::Stay
    }
}

/// Whether a fruit may stay where it hangs: upstream's `FruitBlock.isSupported` asks whether
/// the block above it is a leaves block. Every vanilla and roster leaves block is named
/// `*_leaves`; the id shape is the class test a string can carry at the pin.
#[must_use]
pub fn fruit_supported(above: &str) -> bool {
    above.ends_with("_leaves")
}

/// Whether a fruit at `age` is ripe for harvest: upstream's `FruitBlock.harvest` drops only at
/// the maximum age.
#[must_use]
pub fn harvestable(age: u8, max_age: u8) -> bool {
    age >= max_age
}

/// The jar's `FruitGenFeature` default: how many fruits one post-grow places
/// (`QUANTITY`, 4; the apple oak overrides nothing).
pub const FRUIT_QUANTITY: usize = 4;

/// The jar's `FruitGenFeature` default: the chance that a candidate fruit position is kept
/// (`PLACE_CHANCE`, 1.0; the apple oak overrides nothing).
pub const FRUIT_PLACE_CHANCE: f32 = 1.0;

/// The branch radius a fruiting tree needs before it bears fruit (the jar's
/// `FRUITING_RADIUS`, 8) and the seasonal production factor it must beat
/// (`Fruit.requiredProductionFactor`, 0.3). The plan has no branch radius and no seasons, so
/// both are recorded and not modelled.
pub const FRUITING_RADIUS: u32 = 8;

/// The seasonal production factor a placing fruit must beat.
pub const REQUIRED_PRODUCTION_FACTOR: f32 = 0.3;

/// The jar's `CoordUtils.coordHashMap`: the prime factors of its four ready-made coordinate
/// hashes.
pub const COORD_HASH_FACTORS: [[i32; 3]; 4] = [
    [4111, 271, 3067],
    [7933711, 6144389, 9538033],
    [9973, 8287, 9721],
    [7211, 5437, 9613],
];

/// Upstream's `CoordUtils.coordHashCode(pos, readyMade)`: the position's 0..=0xFFFF hash from
/// the ready-made factor triple (`ready_made & 3` selects it). Its low two bits are the fruit
/// feature's placement gate (`& 3 == 0`). Upstream's `coordXor` is a developer switch whose
/// default is 0, which is what this models.
#[must_use]
pub fn coord_hash_code(pos: [i32; 3], ready_made: usize) -> i32 {
    let [a, b, c] = COORD_HASH_FACTORS[ready_made & 3];
    let hash = (pos[0].wrapping_mul(a) ^ pos[1].wrapping_mul(b) ^ pos[2].wrapping_mul(c)) >> 1;
    hash & 0xFFFF
}

/// Upstream's `level.getRandom().nextFloat() <= configuration.get(PLACE_CHANCE)`: a draw
/// passes when it is at or below the chance.
#[must_use]
pub fn place_chance_passes(roll: f32, chance: f32) -> bool {
    roll <= chance
}

/// Whether a fruit may be placed at `pos`: upstream's `FruitGenFeature.shouldPlace`, the
/// coordinate-hash gate and the place chance.
#[must_use]
pub fn should_place_fruit(pos: [i32; 3], roll: f32) -> bool {
    (coord_hash_code(pos, 0) & 3) == 0 && place_chance_passes(roll, FRUIT_PLACE_CHANCE)
}

/// The plan's fruit sites: each branch tip, in plan order, whose coordinate hash passes the
/// jar's gate and whose place-chance draw passes, at most [`FRUIT_QUANTITY`]. The jar's
/// post-grow draws `QUANTITY` random ends with replacement; the plan walks its ends once,
/// deterministically, because it is seeded, not random.
#[must_use]
pub fn gated_fruit_sites(tips: &[[i32; 3]], seed: u64) -> Vec<[i32; 3]> {
    let mut sites = Vec::new();
    for (index, tip) in tips.iter().enumerate() {
        if sites.len() >= FRUIT_QUANTITY {
            break;
        }
        let roll = (mix(seed, 100_u64 + index as u64) % 10_000) as f32 / 10_000.0;
        if should_place_fruit(*tip, roll) {
            sites.push(*tip);
        }
    }
    sites
}

// ---------------------------------------------------------------------------
// Seed drops from leaves
// ---------------------------------------------------------------------------

/// The jar's `table_bonus` chances of the leaves' seed entry, fortune 0 to 3
/// (`data/dynamictrees/loot_table/blocks/*_leaves.json`).
pub const SEED_DROP_CHANCES: [f32; 4] = [0.015625, 0.03125, 0.046875, 0.0625];

/// The jar's `leavesSeedDropRate` server config default: the seed entry's rate.
pub const LEAVES_SEED_DROP_RATE: f32 = 1.0;

/// The jar's `minSeasonalLeavesSeedDropRate` server config default: the floor the
/// seasonal factor is raised by before the cap.
pub const MIN_SEASONAL_LEAVES_SEED_DROP_RATE: f32 = 0.15;

/// The jar's `drop_seeds` species overrides: only the cocoa sets it false
/// (`trees/dynamictrees/species/cocoa.json`).
pub const DROP_SEEDS_OVERRIDES: [(&str, bool); 1] = [("cocoa", false)];

/// Upstream's `Species.shouldDropSeeds`: the species' `drop_seeds` override, else false
/// for a species with fruits (its seed is in the fruit).
#[must_use]
pub fn should_drop_seeds(species: &Species) -> bool {
    match DROP_SEEDS_OVERRIDES
        .iter()
        .find(|(id, _)| *id == species.id)
    {
        Some((_, drop)) => *drop,
        None => species.fruit.is_none(),
    }
}

/// The seed entry's `table_bonus` chance for a tool of `fortune` level: the jar's four
/// chances, the last kept above them.
#[must_use]
pub fn seed_drop_chance(fortune: u32) -> f32 {
    let last = SEED_DROP_CHANCES.len() - 1;
    SEED_DROP_CHANCES[(fortune as usize).min(last)]
}

/// The seasonal seed-drop factor. This port has no seasons system, which is upstream's
/// `NullSeasonProvider`: the factor is 1.0 (full).
#[must_use]
pub fn seasonal_seed_drop_factor() -> f32 {
    1.0
}

/// Upstream's `SeasonalSeedDropChance.test`: the factor plus the config minimum, capped at
/// one, times the config rate, is what the roll must be under.
#[must_use]
pub fn seasonal_seed_drop_passes(roll: f32) -> bool {
    let adjusted = (seasonal_seed_drop_factor() + MIN_SEASONAL_LEAVES_SEED_DROP_RATE).min(1.0);
    LEAVES_SEED_DROP_RATE * adjusted > roll
}

/// The salt of the seed entry's roll: one hash domain per rule so the two conditions of
/// one cell never share a draw.
const SEED_ROLL_SALT: u64 = 0x5EED_0001;

/// The salt of the seasonal condition's roll.
const SEASON_ROLL_SALT: u64 = 0x5EA5_0002;

/// One roll of a leaves cell in `[0, 1)`: the tree's seed and the cell hashed into a
/// uniform f32 from the top 24 bits (exact in an f32, so the same on every platform).
fn leaves_roll(pos: [i32; 3], seed: u64, salt: u64) -> f32 {
    let mut hash = mix(seed, salt);
    for value in pos {
        hash = mix(hash, u64::from(value as u32));
    }
    (hash >> 40) as f32 / 16_777_216.0
}

/// The seed entry's roll for one leaves cell: deterministic from the tree's seed and the
/// cell, in `[0, 1)`, so a relaunch repeats it and the readout can name it before the break.
#[must_use]
pub fn seed_drop_roll(pos: [i32; 3], seed: u64) -> f32 {
    leaves_roll(pos, seed, SEED_ROLL_SALT)
}

/// The seasonal condition's roll for one leaves cell: a second, independent draw.
fn seasonal_seed_drop_roll(pos: [i32; 3], seed: u64) -> f32 {
    leaves_roll(pos, seed, SEASON_ROLL_SALT)
}

/// Whether a leaves break drops its species' seed, given the two rolls: upstream's
/// `shouldDropSeeds`, the fortune table chance and the seasonal chance.
#[must_use]
pub fn seed_drop_with_roll(species: &Species, roll: f32, season_roll: f32, fortune: u32) -> bool {
    should_drop_seeds(species)
        && roll < seed_drop_chance(fortune)
        && seasonal_seed_drop_passes(season_roll)
}

/// [`seed_drop_with_roll`] with the rolls drawn from the tree's seed and the cell.
#[must_use]
pub fn seed_drop_passes(species: &Species, pos: [i32; 3], seed: u64, fortune: u32) -> bool {
    seed_drop_with_roll(
        species,
        seed_drop_roll(pos, seed),
        seasonal_seed_drop_roll(pos, seed),
        fortune,
    )
}

// ---------------------------------------------------------------------------
// Voluntary seed drops
// ---------------------------------------------------------------------------

/// The jar's `voluntarySeedDropRate` server config default: the chance a natural pulse
/// drops a seed from a tree's branches (`config/DTConfigs.java`).
pub const VOLUNTARY_SEED_DROP_RATE: f32 = 0.01;

/// The jar's `minSeasonalVoluntarySeedDropRate` server config default: the floor added
/// to the seasonal factor before the cap.
pub const MIN_SEASONAL_VOLUNTARY_SEED_DROP_RATE: f32 = 0.0;

/// The jar's `VoluntarySeedDropChance.test` chance: the entry's rarity (1.0 in every
/// carried voluntary table) times the config rate times the capped seasonal factor.
#[must_use]
pub fn voluntary_seed_drop_chance() -> f32 {
    let adjusted = (seasonal_seed_drop_factor() + MIN_SEASONAL_VOLUNTARY_SEED_DROP_RATE).min(1.0);
    VOLUNTARY_SEED_DROP_RATE * adjusted
}

/// The salt of the voluntary drop's roll: its own hash domain.
const VOLUNTARY_ROLL_SALT: u64 = 0x5EED_0003;

/// The voluntary drop's roll for pulse `pulse` of a tree grown from `seed`, in `[0, 1)`:
/// deterministic from the seed and the pulse, so a relaunch repeats it and the readout
/// can name it before the pulse runs.
#[must_use]
pub fn voluntary_seed_drop_roll(seed: u64, pulse: u32) -> f32 {
    let hash = mix(seed, VOLUNTARY_ROLL_SALT ^ u64::from(pulse));
    (hash >> 40) as f32 / 16_777_216.0
}

/// Whether `roll` passes the voluntary chance: upstream's `chance > random.nextFloat()`.
#[must_use]
pub fn voluntary_seed_drop_with_roll(roll: f32) -> bool {
    voluntary_seed_drop_chance() > roll
}

/// [`voluntary_seed_drop_with_roll`] with the roll drawn from the tree's seed and the pulse.
#[must_use]
pub fn voluntary_seed_drop_passes(seed: u64, pulse: u32) -> bool {
    voluntary_seed_drop_with_roll(voluntary_seed_drop_roll(seed, pulse))
}

// ---------------------------------------------------------------------------
// Leaves age-decay
// ---------------------------------------------------------------------------

/// The jar's `LeavesProperties.maxHydro`: the leaves `DISTANCE` property's top value,
/// reused as the hydration level (0 is air, 7 the fullest).
pub const LEAF_HYDRO_MAX: u8 = 7;

/// The jar's `treeGrowthMultiplier` server config default: half of a leaves block's random
/// ticks get past its gate (`DTConfigs.java` defines it 0.5, range 0 to 16).
pub const TREE_GROWTH_MULTIPLIER: f32 = 0.5;

/// The jar's "every once in a blue moon" age chance on a random tick
/// (`DynamicLeavesBlock.randomTick`: `rand.nextFloat() < 0.01`).
pub const LEAF_AGE_CHANCE: f32 = 0.01;

/// How many sides a cell answers.
pub const SIDES: usize = 6;

/// The side indices in the game's direction order (`Direction.values()`: down, up, north,
/// south, west, east), the order the jar's cell maps are written in.
pub const DOWN: usize = 0;
/// See [`DOWN`].
pub const UP: usize = 1;
/// See [`DOWN`].
pub const NORTH: usize = 2;
/// See [`DOWN`].
pub const SOUTH: usize = 3;
/// See [`DOWN`].
pub const WEST: usize = 4;
/// See [`DOWN`].
pub const EAST: usize = 5;

/// The opposite side: what a neighbour cell is asked when a cell looks at it
/// (`Direction.getOpposite`).
#[must_use]
pub fn opposite(side: usize) -> usize {
    side ^ 1
}

/// What one cell answers on each of its six sides (`Cell.getValueFromSide`).
pub type Cell = [u8; SIDES];

/// The empty cell: no hydration (`CellNull.NULL_CELL`).
pub const NULL_CELL: Cell = [0; SIDES];

/// One leaves cell kit: the jar's cellular automaton for a species' leaves
/// (`CellKits.DECIDUOUS`, `CONIFER`, `ACACIA`, `DARK_OAK`, `AZALEA`, `NETHER_FUNGUS`).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum CellKit {
    /// The default kit (`dynamictrees:deciduous`): the oak, the birch, the jungle...
    Deciduous,
    /// `dynamictrees:conifer`: the spruce and the mega spruce.
    Conifer,
    /// `dynamictrees:acacia`: the acacia.
    Acacia,
    /// `dynamictrees:dark_oak`: the dark oak.
    DarkOak,
    /// `dynamictrees:azalea`: the azalea.
    Azalea,
    /// `dynamictrees:nether_fungus`: the crimson and the warped (and their megas).
    NetherFungus,
}

impl CellKit {
    /// The jar's registry name of the kit (`dynamictrees:<name>` without the namespace).
    #[must_use]
    pub fn name(self) -> &'static str {
        match self {
            Self::Deciduous => "deciduous",
            Self::Conifer => "conifer",
            Self::Acacia => "acacia",
            Self::DarkOak => "dark_oak",
            Self::Azalea => "azalea",
            Self::NetherFungus => "nether_fungus",
        }
    }

    /// The jar's solver codes (`BasicSolver`), tried in this order.
    #[must_use]
    pub fn solver(self) -> &'static [u16] {
        match self {
            Self::Deciduous => &[0x0514, 0x0423, 0x0322, 0x0411, 0x0311, 0x0211],
            Self::Conifer => &[0x0514, 0x0413, 0x0312, 0x0211],
            Self::Acacia | Self::DarkOak => &[0x0514, 0x0423, 0x0412, 0x0312, 0x0211],
            Self::Azalea => &[0x0513, 0x0322, 0x0311, 0x0211],
            Self::NetherFungus => &[0x0817, 0x0726, 0x0635, 0x0513, 0x0312, 0x0211],
        }
    }

    /// What a branch of `radius` answers on each side: the jar's
    /// `CellKit.getCellForBranch(radius, meta)`. A basic kit answers only from a twig
    /// (radius 1); the nether fungus trunk is 3 and its thinner wart 1 to 5. The jar's
    /// `meta` (a top branch above another branch) is not modelled.
    #[must_use]
    pub fn branch_cell(self, radius: u32) -> Cell {
        match self {
            Self::Deciduous | Self::DarkOak | Self::Azalea => {
                if radius == PRIMARY_THICKNESS {
                    [5; SIDES]
                } else {
                    NULL_CELL
                }
            }
            Self::Conifer => {
                if radius == PRIMARY_THICKNESS {
                    [2, 2, 3, 3, 3, 3]
                } else {
                    NULL_CELL
                }
            }
            Self::Acacia => {
                if radius == PRIMARY_THICKNESS {
                    [0, 3, 5, 5, 5, 5]
                } else {
                    NULL_CELL
                }
            }
            // `CellKits.NETHER_FUNGUS.getCellForBranch`: the trunk answers 8, a thinner
            // branch 2 (extra wart blocks cover the exposed cap), thicker than 5 nothing.
            Self::NetherFungus => match radius {
                3 => [8; SIDES],
                1..=5 => [2; SIDES],
                _ => NULL_CELL,
            },
        }
    }

    /// What a leaves block of this kit at hydration `hydro` answers on each side
    /// (`getCellForLeaves(hydro).getValueFromSide`).
    #[must_use]
    pub fn leaves_cell(self, hydro: u8) -> Cell {
        let h = hydro.min(LEAF_HYDRO_MAX);
        match self {
            Self::Deciduous | Self::Azalea => [h; SIDES],
            Self::Conifer => {
                // `ConiferLeafCell`: nothing below, the top keeps more than the sides.
                let up = match h {
                    1 => 1,
                    2 => 2,
                    3 => 2,
                    4 => 4,
                    _ => 0,
                };
                let side = match h {
                    1 => 1,
                    2 => 2,
                    4 => 2,
                    _ => 0,
                };
                [0, up, side, side, side, side]
            }
            Self::Acacia => {
                // `AcaciaLeafCell`: the top maps 3 and 4 to 3.
                let up = if h == 3 || h == 4 { 3 } else { 0 };
                let side = if (1..=4).contains(&h) { h } else { 0 };
                [0, up, side, side, side, side]
            }
            Self::DarkOak => {
                // `DarkOakLeafCell`: the top and bottom cap at 3.
                let vertical = match h {
                    1 => 1,
                    2 => 2,
                    3 => 3,
                    4 => 3,
                    _ => 0,
                };
                let side = if (1..=4).contains(&h) { h } else { 0 };
                [vertical, vertical, side, side, side, side]
            }
            Self::NetherFungus => {
                // `NetherFungusLeafCell`: only 6 and 7 reach the sides (the droopy wart).
                let side = match h {
                    6 => 6,
                    7 => 7,
                    _ => 0,
                };
                [h, side, side, side, side, side]
            }
        }
    }
}

/// Each species' leaves kit: the jar's `leaves_properties/<name>.json` `cell_kit`, the
/// deciduous default when the file names none. The species that share another species'
/// leaves properties follow it (the apple oak and the swamp oak the oak's, the cocoa and
/// the mega jungle the jungle's, the tall birch the birch's, the mega spruce the
/// spruce's, the mega crimson/warped the crimson/warped's).
#[must_use]
pub fn cell_kit_of(species: &Species) -> CellKit {
    match species.id {
        "spruce" | "mega_spruce" => CellKit::Conifer,
        "acacia" => CellKit::Acacia,
        "dark_oak" => CellKit::DarkOak,
        "azalea" => CellKit::Azalea,
        "crimson" | "mega_crimson" | "warped" | "mega_warped" => CellKit::NetherFungus,
        _ => CellKit::Deciduous,
    }
}

/// The jar's `CellKits.solveCell`: counts the neighbours' answers per hydration value,
/// then returns the first solver code whose selected value has enough neighbours.
#[must_use]
pub fn solve_hydro(kit: CellKit, neighbours: [Cell; SIDES]) -> u8 {
    let mut counts = [0u8; 16];
    for (side, cell) in neighbours.iter().enumerate() {
        counts[usize::from(cell[opposite(side)])] += 1;
    }
    for &code in kit.solver() {
        let selected = usize::from(((code >> 8) & 15) as u8);
        let needed = ((code >> 4) & 15) as u8;
        if counts[selected] >= needed {
            return (code & 15) as u8;
        }
    }
    0
}

/// The hydration of a leaves cell `distance` steps from a branch of `radius` along one axis:
/// the solver applied along the chain (distance 1 is beside the branch; 0 is the branch).
#[must_use]
pub fn leaf_hydro(kit: CellKit, radius: u32, distance: u32) -> u8 {
    let mut hydro = 0;
    for step in 1..=distance {
        let mut neighbours = [NULL_CELL; SIDES];
        neighbours[WEST] = if step == 1 {
            kit.branch_cell(radius)
        } else {
            kit.leaves_cell(hydro)
        };
        hydro = solve_hydro(kit, neighbours);
        if hydro == 0 {
            return 0;
        }
    }
    hydro
}

/// How many leaves steps a branch sustains: the last distance with a non-zero hydration.
#[must_use]
pub fn leaf_reach(kit: CellKit) -> u32 {
    let mut reach = 0;
    for distance in 1..=u32::from(LEAF_HYDRO_MAX) + 8 {
        if leaf_hydro(kit, PRIMARY_THICKNESS, distance) == 0 {
            break;
        }
        reach = distance;
    }
    reach
}

/// The nearest branch a leaves cell reached: how far it is and how thick.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct NearestBranch {
    /// Steps through the canopy to the branch (1 is beside it).
    pub distance: u32,
    /// The branch block's radius.
    pub radius: u32,
}

/// Whether a leaves cell with its nearest branch at `nearest` (none when the canopy has no
/// branch) decays: the jar's hydration is 0, which is its AIR state
/// (`LeavesProperties.getDynamicLeavesState(0)`).
#[must_use]
pub fn leaf_decays(kit: CellKit, nearest: Option<NearestBranch>) -> bool {
    nearest.is_none_or(|branch| leaf_hydro(kit, branch.radius, branch.distance) == 0)
}

/// Whether one random tick ages a leaves block: the jar's growth-multiplier gate, then
/// its 1-in-100 age chance, on two draws in that order (`DynamicLeavesBlock.randomTick`).
#[must_use]
pub fn leaf_random_tick(growth_roll: f32, age_roll: f32) -> bool {
    growth_roll <= TREE_GROWTH_MULTIPLIER && age_roll < LEAF_AGE_CHANCE
}

// ---------------------------------------------------------------------------
// The undergrowth species
// ---------------------------------------------------------------------------

/// One undergrowth species: the tiny tree the jar's `UndergrowthGenFeature` scatters
/// under a generated Dynamic Tree. It has no seed and no sapling - its only entry is
/// that feature - so it is not a [`Species`]: it carries its family's branch block, its
/// own leaves block and the vanilla leaves its leaves properties name.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Undergrowth {
    /// The species name (`oak_undergrowth`, `jungle_undergrowth`): the feature config.
    pub id: &'static str,
    /// Its family's trunk/branch block (`dynamictrees:oak_branch`).
    pub branch: &'static str,
    /// Its own leaves block (`dynamictrees:oak_undergrowth_leaves`).
    pub leaves: &'static str,
    /// The vanilla leaves its `leaves_properties` name (`primitive_leaves`).
    pub primitive_leaves: &'static str,
    /// `signal_energy`: 1.2 - one trunk block; the tiny tree is a bush, not a tree.
    pub signal_energy: f32,
}

/// Every undergrowth species this port carries, in the order it registers them.
pub const UNDERGROWTH: [&Undergrowth; 2] = [&OAK_UNDERGROWTH, &JUNGLE_UNDERGROWTH];

/// The oak undergrowth: the oak family's branch and its own leaves, from
/// `trees/dynamictrees/species/oak_undergrowth.json` and its leaves properties
/// (`signal_energy 1.2`, `lowest_branch_height 0`, `up_probability 0`, `soil_longevity 1`).
pub const OAK_UNDERGROWTH: Undergrowth = Undergrowth {
    id: "oak_undergrowth",
    branch: "dynamictrees:oak_branch",
    leaves: "dynamictrees:oak_undergrowth_leaves",
    primitive_leaves: "minecraft:oak_leaves",
    signal_energy: 1.2,
};

/// The jungle undergrowth: the jungle family's branch and its own leaves, from
/// `trees/dynamictrees/species/jungle_undergrowth.json` and its leaves properties.
pub const JUNGLE_UNDERGROWTH: Undergrowth = Undergrowth {
    id: "jungle_undergrowth",
    branch: "dynamictrees:jungle_branch",
    leaves: "dynamictrees:jungle_undergrowth_leaves",
    primitive_leaves: "minecraft:jungle_leaves",
    signal_energy: 1.2,
};

/// The undergrowth species named `id`, as the `dynamictrees:undergrowth` feature's
/// config names it.
#[must_use]
pub fn undergrowth_by_id(id: &str) -> Option<&'static Undergrowth> {
    UNDERGROWTH.iter().copied().find(|species| species.id == id)
}

/// The config field the `dynamictrees:undergrowth` feature reads: the species id.
pub const UNDERGROWTH_CONFIG: &str = "species";

/// The tiny tree's cells relative to its origin (the first air block above the soil):
/// one trunk cell and a five-leaf cap around it. Upstream solves the shape with its
/// cell kit; this port spends `signal_energy 1.2` as one trunk block, as its plans do.
pub const UNDERGROWTH_CELLS: [(StepKind, [i32; 3]); 6] = [
    (StepKind::Branch, [0, 0, 0]),
    (StepKind::Leaf, [0, 1, 0]),
    (StepKind::Leaf, [1, 0, 0]),
    (StepKind::Leaf, [-1, 0, 0]),
    (StepKind::Leaf, [0, 0, 1]),
    (StepKind::Leaf, [0, 0, -1]),
];

// ---------------------------------------------------------------------------
// The huge mushroom undergrowth
// ---------------------------------------------------------------------------

/// Which huge mushroom a placement builds: upstream's `HugeMushroomGenFeature` takes a
/// `mushroom` block (air means one of these at random) and a `stem` block.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum MushroomKind {
    /// `minecraft:brown_mushroom_block`: a flat cap one block tall.
    Brown,
    /// `minecraft:red_mushroom_block`: a domed cap four blocks tall with a stem cell at its
    /// centre.
    Red,
}

/// The six face properties of a huge-mushroom cap cell (`HugeMushroomBlock`).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct MushroomFaces {
    /// `up`.
    pub up: bool,
    /// `down`.
    pub down: bool,
    /// `north`.
    pub north: bool,
    /// `south`.
    pub south: bool,
    /// `west`.
    pub west: bool,
    /// `east`.
    pub east: bool,
}

/// What one huge-mushroom cell is: the stem, or a cap cell with its face properties.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum MushroomBlock {
    /// `minecraft:mushroom_stem`.
    Stem,
    /// The cap block (brown or red, from the placement's kind) with these faces.
    Cap(MushroomFaces),
}

/// One cell of a huge mushroom: its offset from the origin (the first stem cell, the first air
/// block above the soil) and what goes there.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct MushroomCell {
    /// The offset from the origin.
    pub offset: [i32; 3],
    /// The block the cell holds.
    pub block: MushroomBlock,
}

/// The shortest height upstream draws (`maxHeightBase`).
pub const MUSHROOM_MIN_HEIGHT: i32 = 5;
/// The heights above the shortest one upstream draws (`maxHeightVar`).
pub const MUSHROOM_HEIGHT_VARIANCE: i32 = 6;

/// The config field the `dynamictrees:huge_mushroom_undergrowth` feature reads: a forced
/// height of 2 or more (upstream's `setHeight`), anything below 2 for a random one.
pub const MUSHROOM_HEIGHT_CONFIG: &str = "height";

/// Upstream's `getMushroomHeight` without a forced height: `random.nextInt(6) + 5`, so a
/// draw in `0..6` names a height in `5..=10`.
#[must_use]
pub fn mushroom_height(draw: i32) -> i32 {
    MUSHROOM_MIN_HEIGHT + draw
}

/// The face properties a cap value names at `cap_y` (its y relative to the cap's centre), or
/// `None` for the stem value (10): upstream's `getMushroomStateForValue`.
#[must_use]
pub fn mushroom_faces(value: u8, cap_y: i32) -> Option<MushroomFaces> {
    if value == 10 {
        return None;
    }
    Some(MushroomFaces {
        up: cap_y >= -1,
        down: false,
        north: (1..=3).contains(&value),
        south: (7..=9).contains(&value),
        west: matches!(value, 1 | 4 | 7),
        east: value.is_multiple_of(3),
    })
}

/// The cells of one huge mushroom, as upstream's `HugeMushroomGenFeature.generateMushrooms`
/// places them: a stem column and a cap centred on the origin's column, the cap's top cell at
/// `height - 1` above the origin.
#[must_use]
pub fn huge_mushroom(kind: MushroomKind, height: i32) -> Vec<MushroomCell> {
    let cap = cap_for(kind, height);
    let mut cells = Vec::new();
    for y in 0..height - cap.len_y {
        cells.push(MushroomCell {
            offset: [0, y, 0],
            block: MushroomBlock::Stem,
        });
    }
    for (value, offset) in cap.cells() {
        let block = match mushroom_faces(value, offset[1]) {
            Some(faces) => MushroomBlock::Cap(faces),
            None => MushroomBlock::Stem,
        };
        cells.push(MushroomCell {
            offset: [offset[0], height - 1 + offset[1], offset[2]],
            block,
        });
    }
    cells
}

/// One of upstream's cap voxmaps: a flattened `len_x * len_y * len_z` byte grid whose values
/// are read relative to `center`. The data below is transcribed entry for entry from
/// `HugeMushroomGenFeature`'s static voxmaps; the layout is kept as the source writes it.
struct CapVoxmap {
    len_x: i32,
    len_y: i32,
    len_z: i32,
    center: [i32; 3],
    data: &'static [u8],
}

impl CapVoxmap {
    /// Every non-zero cell as `(value, offset from the centre)`, in upstream's iteration
    /// order (x fastest, then z, then y).
    fn cells(&self) -> impl Iterator<Item = (u8, [i32; 3])> + '_ {
        self.data
            .iter()
            .enumerate()
            .filter(|(_, value)| **value != 0)
            .map(|(index, value)| {
                let index = index as i32;
                let x = index % self.len_x;
                let z = (index / self.len_x) % self.len_z;
                let y = index / (self.len_x * self.len_z);
                (
                    *value,
                    [x - self.center[0], y - self.center[1], z - self.center[2]],
                )
            })
    }
}

/// The cap upstream's `getCapForHeight` picks for `kind` at `height`.
fn cap_for(kind: MushroomKind, height: i32) -> &'static CapVoxmap {
    match kind {
        MushroomKind::Brown => match height {
            2 | 3 => &BROWN_CAP_SMALL,
            4 | 5 => &BROWN_CAP_MEDIUM,
            _ => &BROWN_CAP,
        },
        MushroomKind::Red => match height {
            2 => &BROWN_CAP_SMALL,
            3 => &RED_CAP_SMALL,
            4 => &RED_CAP_SHORT,
            _ => &RED_CAP,
        },
    }
}

#[rustfmt::skip]
const BROWN_CAP: CapVoxmap = CapVoxmap {
    len_x: 7,
    len_y: 1,
    len_z: 7,
    center: [3, 0, 3],
    data: &[
        0, 1, 2, 2, 2, 3, 0,
        1, 5, 5, 5, 5, 5, 3,
        4, 5, 5, 5, 5, 5, 6,
        4, 5, 5, 5, 5, 5, 6,
        4, 5, 5, 5, 5, 5, 6,
        7, 5, 5, 5, 5, 5, 9,
        0, 7, 8, 8, 8, 9, 0,
    ],
};

#[rustfmt::skip]
const BROWN_CAP_MEDIUM: CapVoxmap = CapVoxmap {
    len_x: 5,
    len_y: 1,
    len_z: 5,
    center: [2, 0, 2],
    data: &[
        0, 1, 2, 3, 0,
        1, 5, 5, 5, 3,
        4, 5, 5, 5, 6,
        7, 5, 5, 5, 9,
        0, 7, 8, 9, 0,
    ],
};

#[rustfmt::skip]
const BROWN_CAP_SMALL: CapVoxmap = CapVoxmap {
    len_x: 3,
    len_y: 1,
    len_z: 3,
    center: [1, 0, 1],
    data: &[
        1, 2, 3,
        4, 5, 6,
        7, 8, 9,
    ],
};

#[rustfmt::skip]
const RED_CAP: CapVoxmap = CapVoxmap {
    len_x: 5,
    len_y: 4,
    len_z: 5,
    center: [2, 3, 2],
    data: &[
        0, 1, 2, 3, 0,
        1, 0, 0, 0, 3,
        4, 0, 10, 0, 6,
        7, 0, 0, 0, 9,
        0, 7, 8, 9, 0,

        0, 1, 2, 3, 0,
        1, 0, 0, 0, 3,
        4, 0, 10, 0, 6,
        7, 0, 0, 0, 9,
        0, 7, 8, 9, 0,

        0, 1, 2, 3, 0,
        1, 0, 0, 0, 3,
        4, 0, 10, 0, 6,
        7, 0, 0, 0, 9,
        0, 7, 8, 9, 0,

        0, 0, 0, 0, 0,
        0, 1, 2, 3, 0,
        0, 4, 5, 6, 0,
        0, 7, 8, 9, 0,
        0, 0, 0, 0, 0,
    ],
};

#[rustfmt::skip]
const RED_CAP_SHORT: CapVoxmap = CapVoxmap {
    len_x: 5,
    len_y: 3,
    len_z: 5,
    center: [2, 2, 2],
    data: &[
        0, 1, 2, 3, 0,
        1, 0, 0, 0, 3,
        4, 0, 10, 0, 6,
        7, 0, 0, 0, 9,
        0, 7, 8, 9, 0,

        0, 1, 2, 3, 0,
        1, 0, 0, 0, 3,
        4, 0, 10, 0, 6,
        7, 0, 0, 0, 9,
        0, 7, 8, 9, 0,

        0, 0, 0, 0, 0,
        0, 1, 2, 3, 0,
        0, 4, 5, 6, 0,
        0, 7, 8, 9, 0,
        0, 0, 0, 0, 0,
    ],
};

#[rustfmt::skip]
const RED_CAP_SMALL: CapVoxmap = CapVoxmap {
    len_x: 3,
    len_y: 2,
    len_z: 3,
    center: [1, 1, 1],
    data: &[
        1, 2, 3,
        4, 10, 6,
        7, 8, 9,

        1, 2, 3,
        4, 5, 6,
        7, 8, 9,
    ],
};

// ---------------------------------------------------------------------------
// The mega seed recipe
// ---------------------------------------------------------------------------

/// The seed pairs the jar's `MegaSeedRecipe` (`dynamictrees:mega_seed`) crafts: four seeds
/// of the species on the left make one seed of the mega species on the right. Upstream finds
/// a pair through each species' `mega_species` link (`trees/dynamictrees/species/<id>.json`),
/// so only a species that has a mega variant is a candidate.
pub const MEGA_SEED_PAIRS: [(&str, &str); 4] = [
    ("dynamictrees:spruce_seed", "dynamictrees:mega_spruce_seed"),
    ("dynamictrees:jungle_seed", "dynamictrees:mega_jungle_seed"),
    (
        "dynamictrees:crimson_seed",
        "dynamictrees:mega_crimson_seed",
    ),
    ("dynamictrees:warped_seed", "dynamictrees:mega_warped_seed"),
];

/// The mega seed `seed` crafts into, if its species has a mega variant.
#[must_use]
pub fn mega_seed_for(seed: &str) -> Option<&'static str> {
    MEGA_SEED_PAIRS
        .iter()
        .find(|(base, _)| *base == seed)
        .map(|(_, mega)| *mega)
}

/// Upstream's grid rule, without the seed table: exactly four non-empty cells, all holding
/// the same item (`nonEmptyStacksStream(input).count() == 4` and `allMatch`). The count
/// inside a cell does not matter - only which cells are filled.
#[must_use]
pub fn four_of_one<T: PartialEq + Copy>(cells: &[Option<T>]) -> Option<T> {
    let first = *cells.iter().flatten().next()?;
    if cells.iter().flatten().count() != 4 {
        return None;
    }
    cells
        .iter()
        .flatten()
        .all(|cell| *cell == first)
        .then_some(first)
}

/// Upstream's `MegaSeedRecipe.matches`/`assemble` for the decoded grid: the mega seed that
/// four of one pre-mega seed craft, if any.
#[must_use]
pub fn mega_seed_result(cells: &[Option<&str>]) -> Option<&'static str> {
    mega_seed_for(four_of_one(cells)?)
}

/// The fields the `dynamictrees:mega_seed` recipe's JSON may carry after its type: none (the
/// jar's file is only `{"type": "dynamictrees:mega_seed"}`), or vanilla's optional
/// `category` string.
///
/// # Errors
/// An undeclared field, or a category that is not a string, is refused.
pub fn mega_seed_recipe_fields(json: &str) -> Result<(), String> {
    custom_recipe_fields("mega seed", json)
}

// ---------------------------------------------------------------------------
// The dirt bucket and the seed conversion
// ---------------------------------------------------------------------------

/// The dirt bucket (the jar's `DirtBucket` item): the tool a seed conversion spends, and its
/// own crafting remainder, so a conversion leaves it in the grid.
pub const DIRT_BUCKET: &str = "dynamictrees:dirt_bucket";

/// One dirt-bucket conversion (the jar's `primitive_sapling` recipe, `SeedSaplingRecipe`):
/// a species' seed and the item that stands for its primitive sapling, with either
/// direction switchable.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct SeedConversion<K> {
    /// The species' seed item.
    pub seed: K,
    /// The primitive item the seed converts with: the jar's sapling item.
    pub item: K,
    /// The seed and the dirt bucket make `item` (`can_craft_seed_to_sapling`).
    pub seed_to_sapling: bool,
    /// `item` and the dirt bucket make the seed (`can_craft_sapling_to_seed`).
    pub sapling_to_seed: bool,
}

/// The jar's `primitive_sapling` recipes for the species this port grows, exactly as
/// `trees/dynamictrees/species/<id>.json` declare them: 12 species have one, the other seven
/// none. A bare item name in the jar's file is vanilla's, as its codec reads it.
pub const SEED_CONVERSIONS: [SeedConversion<&str>; 12] = [
    SeedConversion {
        seed: "dynamictrees:oak_seed",
        item: "minecraft:oak_sapling",
        seed_to_sapling: true,
        sapling_to_seed: true,
    },
    SeedConversion {
        seed: "dynamictrees:birch_seed",
        item: "minecraft:birch_sapling",
        seed_to_sapling: true,
        sapling_to_seed: true,
    },
    SeedConversion {
        seed: "dynamictrees:acacia_seed",
        item: "minecraft:acacia_sapling",
        seed_to_sapling: true,
        sapling_to_seed: true,
    },
    SeedConversion {
        seed: "dynamictrees:cherry_seed",
        item: "minecraft:cherry_sapling",
        seed_to_sapling: true,
        sapling_to_seed: true,
    },
    SeedConversion {
        seed: "dynamictrees:spruce_seed",
        item: "minecraft:spruce_sapling",
        seed_to_sapling: true,
        sapling_to_seed: true,
    },
    SeedConversion {
        seed: "dynamictrees:dark_oak_seed",
        item: "minecraft:dark_oak_sapling",
        seed_to_sapling: true,
        sapling_to_seed: true,
    },
    SeedConversion {
        seed: "dynamictrees:jungle_seed",
        item: "minecraft:jungle_sapling",
        seed_to_sapling: true,
        sapling_to_seed: true,
    },
    SeedConversion {
        seed: "dynamictrees:mangrove_seed",
        item: "minecraft:mangrove_propagule",
        seed_to_sapling: true,
        sapling_to_seed: true,
    },
    SeedConversion {
        seed: "dynamictrees:crimson_seed",
        item: "minecraft:crimson_fungus",
        seed_to_sapling: true,
        sapling_to_seed: true,
    },
    SeedConversion {
        seed: "dynamictrees:warped_seed",
        item: "minecraft:warped_fungus",
        seed_to_sapling: true,
        sapling_to_seed: true,
    },
    SeedConversion {
        seed: "dynamictrees:azalea_seed",
        item: "minecraft:azalea",
        seed_to_sapling: true,
        sapling_to_seed: true,
    },
    // The apple oak's primitive sapling is the apple, and its seed cannot become one.
    SeedConversion {
        seed: "dynamictrees:apple_oak_seed",
        item: "minecraft:apple",
        seed_to_sapling: false,
        sapling_to_seed: true,
    },
];

/// Upstream's `SeedConversionRecipe` rule over a decoded grid: exactly two filled cells, one
/// the dirt bucket, and the other a convertible seed or primitive item. Returns what the
/// craft makes - the primitive item for a seed, the seed for a primitive item - if anything.
#[must_use]
pub fn seed_conversion_result<K: PartialEq + Copy>(
    cells: &[Option<K>],
    bucket: K,
    conversions: &[SeedConversion<K>],
) -> Option<K> {
    let mut filled = cells.iter().flatten().copied();
    let first = filled.next()?;
    let second = filled.next()?;
    if filled.next().is_some() {
        return None;
    }
    let other = match (first == bucket, second == bucket) {
        (true, false) => second,
        (false, true) => first,
        // No bucket, or two of them.
        _ => return None,
    };
    for conversion in conversions {
        if conversion.seed == other && conversion.seed_to_sapling {
            return Some(conversion.item);
        }
        if conversion.item == other && conversion.sapling_to_seed {
            return Some(conversion.seed);
        }
    }
    None
}

/// [`seed_conversion_result`] over this port's own table and the dirt bucket, for item ids.
#[must_use]
pub fn seed_conversion(cells: &[Option<&'static str>]) -> Option<&'static str> {
    seed_conversion_result(cells, DIRT_BUCKET, &SEED_CONVERSIONS)
}

/// Where the dirt bucket writes its dirt (upstream's `DirtBucket.use`): the clicked block
/// itself when it is replaceable and the click was on its top face, else the neighbour the
/// clicked face points into.
#[must_use]
pub fn dirt_bucket_target(pos: [i32; 3], face: [i32; 3], clicked_replaceable: bool) -> [i32; 3] {
    if clicked_replaceable && face == [0, 1, 0] {
        pos
    } else {
        [pos[0] + face[0], pos[1] + face[1], pos[2] + face[2]]
    }
}

/// The fields a custom crafting recipe's JSON may carry after its type: none, or vanilla's
/// optional `category` string. `recipe` names the kind in the errors.
fn custom_recipe_fields(recipe: &str, json: &str) -> Result<(), String> {
    let text = json.trim();
    let object = text.strip_prefix('{').and_then(|t| t.strip_suffix('}'));
    let Some(inner) = object.map(str::trim) else {
        return Err(format!("the {recipe} recipe is not a JSON object: {json}"));
    };
    if inner.is_empty() {
        return Ok(());
    }
    // Vanilla's SimpleCraftingRecipeSerializer reads one optional field: the category.
    let Some(rest) = inner.strip_prefix("\"category\"") else {
        return Err(format!(
            "the {recipe} recipe has an undeclared field: {json}"
        ));
    };
    let Some(rest) = rest.trim_start().strip_prefix(':') else {
        return Err(format!(
            "the {recipe} recipe's category is not a value: {json}"
        ));
    };
    let rest = rest.trim_start();
    let quoted = rest.strip_prefix('"').and_then(|v| v.strip_suffix('"'));
    match quoted {
        Some(value) if !value.contains('"') => Ok(()),
        _ => Err(format!(
            "the {recipe} recipe's category is not a string: {json}"
        )),
    }
}

/// The fields the `dynamictrees:seed_conversion` recipe's JSON may carry after its type: none
/// (the jar's file is only `{"type": "dynamictrees:seed_conversion"}`), or vanilla's optional
/// `category` string.
///
/// # Errors
/// An undeclared field, or a category that is not a string, is refused.
pub fn seed_conversion_recipe_fields(json: &str) -> Result<(), String> {
    custom_recipe_fields("seed conversion", json)
}

/// The soils whose `acceptable_soils` include `dirt_like` (the oak's standard soils), as the
/// jar's `trees/dynamictrees/soil_properties/*.json` declare them.
pub const DIRT_LIKE: [&str; 9] = [
    "minecraft:dirt",
    "minecraft:grass_block",
    "minecraft:podzol",
    "minecraft:coarse_dirt",
    "minecraft:rooted_dirt",
    "minecraft:mycelium",
    "minecraft:moss_block",
    "minecraft:farmland",
    "minecraft:mud",
];

/// Whether `block` is a soil the oak accepts (upstream `Species.setStandardSoils` →
/// `dirt_like`, matched through the soil properties' `acceptable_soils`). A rooty soil is
/// the soil it covers, so it accepts exactly what its primitive does.
#[must_use]
pub fn is_acceptable_soil(block: &str) -> bool {
    DIRT_LIKE.contains(&block) || primitive_of_rooty(block).is_some_and(is_acceptable_soil)
}

/// Every rooty soil block the jar ships (`assets/dynamictrees/blockstates/rooty_*.json`,
/// 30 of them): a vanilla soil's rooted form, named `rooty_<primitive soil>`.
pub const ROOTY_BLOCKS: [&str; 30] = [
    "dynamictrees:rooty_brown_terracotta",
    "dynamictrees:rooty_clay",
    "dynamictrees:rooty_coarse_dirt",
    "dynamictrees:rooty_crimson_nylium",
    "dynamictrees:rooty_deepslate",
    "dynamictrees:rooty_dirt",
    "dynamictrees:rooty_end_stone",
    "dynamictrees:rooty_grass_block",
    "dynamictrees:rooty_gravel",
    "dynamictrees:rooty_light_gray_terracotta",
    "dynamictrees:rooty_mangrove_aerial_roots",
    "dynamictrees:rooty_moss",
    "dynamictrees:rooty_moss_block",
    "dynamictrees:rooty_mud",
    "dynamictrees:rooty_mycelium",
    "dynamictrees:rooty_netherrack",
    "dynamictrees:rooty_orange_terracotta",
    "dynamictrees:rooty_podzol",
    "dynamictrees:rooty_red_sand",
    "dynamictrees:rooty_red_terracotta",
    "dynamictrees:rooty_rooted_dirt",
    "dynamictrees:rooty_sand",
    "dynamictrees:rooty_soul_sand",
    "dynamictrees:rooty_soul_soil",
    "dynamictrees:rooty_stone",
    "dynamictrees:rooty_terracotta",
    "dynamictrees:rooty_water",
    "dynamictrees:rooty_white_terracotta",
    "dynamictrees:rooty_yellow_terracotta",
    "dynamictrees:rooty_warped_nylium",
];

/// Every soil the jar gives a rooty block, with that block: `(primitive, rooty)`, read from
/// `trees/dynamictrees/soil_properties/*.json` (its `primitive_soil`, or its
/// `substitute_soil dirt` when the soil ships no rooty block of its own) and the jar's
/// `rooty_*` blockstates. `rooty_dirt` is shared by dirt, farmland, powder snow and snow
/// block; `rooty_moss` and `rooty_moss_block` both cover moss.
const ROOTY: [(&str, &str); 33] = [
    (
        "minecraft:brown_terracotta",
        "dynamictrees:rooty_brown_terracotta",
    ),
    ("minecraft:clay", "dynamictrees:rooty_clay"),
    ("minecraft:coarse_dirt", "dynamictrees:rooty_coarse_dirt"),
    (
        "minecraft:crimson_nylium",
        "dynamictrees:rooty_crimson_nylium",
    ),
    ("minecraft:deepslate", "dynamictrees:rooty_deepslate"),
    ("minecraft:dirt", "dynamictrees:rooty_dirt"),
    ("minecraft:end_stone", "dynamictrees:rooty_end_stone"),
    ("minecraft:farmland", "dynamictrees:rooty_dirt"),
    ("minecraft:grass_block", "dynamictrees:rooty_grass_block"),
    ("minecraft:gravel", "dynamictrees:rooty_gravel"),
    (
        "minecraft:light_gray_terracotta",
        "dynamictrees:rooty_light_gray_terracotta",
    ),
    (
        "minecraft:mangrove_log",
        "dynamictrees:rooty_mangrove_aerial_roots",
    ),
    ("minecraft:moss_block", "dynamictrees:rooty_moss"),
    ("minecraft:moss_block", "dynamictrees:rooty_moss_block"),
    ("minecraft:mud", "dynamictrees:rooty_mud"),
    ("minecraft:mycelium", "dynamictrees:rooty_mycelium"),
    ("minecraft:netherrack", "dynamictrees:rooty_netherrack"),
    (
        "minecraft:orange_terracotta",
        "dynamictrees:rooty_orange_terracotta",
    ),
    ("minecraft:podzol", "dynamictrees:rooty_podzol"),
    ("minecraft:powder_snow", "dynamictrees:rooty_dirt"),
    ("minecraft:red_sand", "dynamictrees:rooty_red_sand"),
    (
        "minecraft:red_terracotta",
        "dynamictrees:rooty_red_terracotta",
    ),
    ("minecraft:rooted_dirt", "dynamictrees:rooty_rooted_dirt"),
    ("minecraft:sand", "dynamictrees:rooty_sand"),
    ("minecraft:snow_block", "dynamictrees:rooty_dirt"),
    ("minecraft:soul_sand", "dynamictrees:rooty_soul_sand"),
    ("minecraft:soul_soil", "dynamictrees:rooty_soul_soil"),
    ("minecraft:stone", "dynamictrees:rooty_stone"),
    ("minecraft:terracotta", "dynamictrees:rooty_terracotta"),
    (
        "minecraft:warped_nylium",
        "dynamictrees:rooty_warped_nylium",
    ),
    ("minecraft:water", "dynamictrees:rooty_water"),
    (
        "minecraft:white_terracotta",
        "dynamictrees:rooty_white_terracotta",
    ),
    (
        "minecraft:yellow_terracotta",
        "dynamictrees:rooty_yellow_terracotta",
    ),
];

/// The rooty block a soil becomes when a sapling on it sprouts (upstream's
/// `transitionToTree` roots the soil below), if the jar has one for it. A soil that is
/// already rooty roots to itself.
#[must_use]
pub fn rooty_soil(soil: &str) -> Option<&'static str> {
    if let Some(rooty) = ROOTY_BLOCKS.iter().copied().find(|rooty| *rooty == soil) {
        return Some(rooty);
    }
    ROOTY
        .iter()
        .find(|(primitive, _)| *primitive == soil)
        .map(|(_, rooty)| *rooty)
}

/// The vanilla soil a rooty block covers, if `block` is one of [`ROOTY_BLOCKS`].
#[must_use]
pub fn primitive_of_rooty(block: &str) -> Option<&'static str> {
    ROOTY
        .iter()
        .find(|(_, rooty)| *rooty == block)
        .map(|(primitive, _)| *primitive)
}

/// The block a pruned tree's soil becomes, upstream's `SoilBlock.doDecay`: a rooty soil
/// returns to the primitive soil it covers, and a cell that is not rooty is left alone.
#[must_use]
pub fn decayed_soil(soil: &str) -> Option<&'static str> {
    primitive_of_rooty(soil)
}

/// The block a rooty soil with no tree on it becomes, upstream's `SoilBlock.updateTree`:
/// when no tree part stands above the soil (a sapling or a branch), the soil is abandoned
/// and decays to its primitive. `None` while a tree is there or the cell is not rooty.
#[must_use]
pub fn abandoned_soil(soil: &str, above: &str) -> Option<&'static str> {
    if is_tree_part(above) {
        return None;
    }
    decayed_soil(soil)
}

/// Whether a sapling may be planted: an acceptable soil below, an empty cell for it and air
/// above it, and no branch or sapling beside it (upstream `DynamicSaplingBlock.canSaplingStay`,
/// which the sapling's own `canSurvive` repeats).
#[must_use]
pub fn can_plant(soil: &str, target: &str, above: &str, neighbours: &[&str]) -> bool {
    target == AIR && can_stay(soil, above, neighbours)
}

/// Whether a sapling already at its cell stays there: upstream's `canSaplingStay` without the
/// planting cell's own check (the sapling is in it).
#[must_use]
pub fn can_stay(soil: &str, above: &str, neighbours: &[&str]) -> bool {
    is_acceptable_soil(soil) && above == AIR && !neighbours.iter().any(|block| is_tree_part(block))
}

/// Whether a sapling may grow into its tree: upstream's `shouldTransitionToTree` (air above,
/// an acceptable soil below).
#[must_use]
pub fn can_sprout(soil: &str, above: &str) -> bool {
    is_acceptable_soil(soil) && above == AIR
}

/// The named stages a tree passes through, in order.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub enum Stage {
    /// The sapling on the soil: nothing of the tree exists yet.
    Sapling,
    /// Upstream's `transitionToTree`: the trunk base and one leaf above it.
    Sprout,
    /// The trunk is still running up.
    Trunk,
    /// The trunk is done and the branches are growing out.
    Branches,
    /// The branches are done and the canopy is filling in.
    Canopy,
    /// Every step of the plan is placed.
    Mature,
}

impl Stage {
    /// The stage's name, as `/dynamictrees info` and the e2e read it.
    #[must_use]
    pub fn name(self) -> &'static str {
        match self {
            Self::Sapling => "sapling",
            Self::Sprout => "sprout",
            Self::Trunk => "trunk",
            Self::Branches => "branches",
            Self::Canopy => "canopy",
            Self::Mature => "mature",
        }
    }
}

/// What one step places.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum StepKind {
    /// Trunk or branch cells: the species' branch block.
    Branch,
    /// Canopy cells: [`OAK_LEAVES`].
    Leaf,
    /// The species' fruit, hanging under its canopy.
    Fruit,
}

/// One growth step: the blocks a single pulse writes. A trunk step is one block so the height
/// visibly rises; a canopy step is one leaf layer.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Step {
    /// What the step places.
    pub kind: StepKind,
    /// The cells it writes, in order.
    pub blocks: Vec<[i32; 3]>,
    /// The radius of the branch blocks it writes (1 for a twig, and for leaves and fruit).
    pub radius: u32,
}

/// The plan a tree of one seed grows by: its trunk height and its steps, in order.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Plan {
    /// The sapling position: the trunk's base cell.
    pub base: [i32; 3],
    /// How many blocks the trunk rises above the base (the base counts as one).
    pub trunk_height: u32,
    /// How many branches leave the trunk.
    pub branch_count: u32,
    /// The last cell of every branch, in plan order: where a fruit may hang.
    pub tips: Vec<[i32; 3]>,
    /// Every step, trunk first, then branches, then the canopy.
    pub steps: Vec<Step>,
}

impl Plan {
    /// The plan for a tree of `species` at `base` grown from `seed`. Deterministic: the same
    /// triple always gives the same plan, and different seeds give different trees.
    #[must_use]
    pub fn new(species: &Species, base: [i32; 3], seed: u64) -> Self {
        let branch_count = 2 + u32::from(mix(seed, 1) & 1 == 0);
        // The signal spends one energy per block. The trunk runs until the first branch takes
        // the rest: the branches cost `BRANCH_LENGTH` energy each, and the base cell costs one.
        let trunk_height = species
            .signal_energy
            .saturating_sub(branch_count * BRANCH_LENGTH + 1)
            .max(species.lowest_branch_height + 1);
        let heights = branch_heights(trunk_height, branch_count, species.lowest_branch_height);
        let directions = branch_directions(seed, branch_count);
        // The squared radius an arm feeds the trunk: its first cell is the family's
        // secondary thickness.
        let arm_area = SECONDARY_THICKNESS * SECONDARY_THICKNESS;

        let mut steps = Vec::new();
        // Trunk: the base cell first (it replaces the sapling), then up. A cell's radius is the
        // jar's accumulation of the arms fed at or above it, tapered and capped.
        for up in 0..trunk_height {
            let arms_above = heights.iter().filter(|height| **height > up).count() as u32;
            let radius = branch_radius(
                1 + arms_above * arm_area,
                species.tapering,
                PRIMARY_THICKNESS,
                species.max_branch_radius,
            );
            steps.push(Step {
                kind: StepKind::Branch,
                blocks: vec![[base[0], base[1] + up as i32, base[2]]],
                radius,
            });
        }
        // Branches: outward from the trunk at their own height, one cell per step. An arm
        // leaves the trunk at the secondary thickness and tapers to a twig.
        let mut tips = Vec::new();
        for (height, direction) in heights.iter().zip(directions) {
            let y = base[1] + *height as i32;
            for out in 1..=BRANCH_LENGTH {
                let cell = [
                    base[0] + direction[0] * out as i32,
                    y,
                    base[2] + direction[2] * out as i32,
                ];
                steps.push(Step {
                    kind: StepKind::Branch,
                    blocks: vec![cell],
                    radius: if out == 1 {
                        SECONDARY_THICKNESS
                    } else {
                        PRIMARY_THICKNESS
                    },
                });
            }
            tips.push([
                base[0] + direction[0] * BRANCH_LENGTH as i32,
                y,
                base[2] + direction[2] * BRANCH_LENGTH as i32,
            ]);
        }
        // Canopy: two rings around and above the trunk top, plus a leaf over each branch tip.
        // A fruiting species hangs a fruit at every branch tip whose coordinate hash passes
        // (the jar's FruitGenFeature gate, capped at QUANTITY), under the ring above it: the
        // fruit takes that tip's ring cell, so each fruit's cell is written once.
        let fruit_sites = if species.fruit.is_some() {
            gated_fruit_sites(&tips, seed)
        } else {
            Vec::new()
        };
        for layer in [trunk_height - 1, trunk_height] {
            let y = base[1] + layer as i32;
            let mut blocks = Vec::new();
            for dx in -2_i32..=2 {
                for dz in -2_i32..=2 {
                    if dx == 0 && dz == 0 {
                        continue;
                    }
                    if dx.abs() + dz.abs() > 3 {
                        continue;
                    }
                    let cell = [base[0] + dx, y, base[2] + dz];
                    if fruit_sites.contains(&cell) {
                        continue;
                    }
                    blocks.push(cell);
                }
            }
            if layer == trunk_height {
                for tip in &tips {
                    blocks.push([tip[0], tip[1] + 1, tip[2]]);
                }
            }
            steps.push(Step {
                kind: StepKind::Leaf,
                blocks,
                radius: PRIMARY_THICKNESS,
            });
        }
        if !fruit_sites.is_empty() {
            steps.push(Step {
                kind: StepKind::Fruit,
                blocks: fruit_sites,
                radius: PRIMARY_THICKNESS,
            });
        }

        Self {
            base,
            trunk_height,
            branch_count,
            tips,
            steps,
        }
    }

    /// The cells this plan's fruit step places: every gated branch tip, once the plan is
    /// grown. Empty before that step and for a species without a fruit.
    #[must_use]
    pub fn fruit_sites(&self) -> Vec<[i32; 3]> {
        self.steps
            .iter()
            .filter(|step| step.kind == StepKind::Fruit)
            .flat_map(|step| step.blocks.clone())
            .collect()
    }

    /// The stage `steps_done` steps into the plan.
    #[must_use]
    pub fn stage(&self, steps_done: u32) -> Stage {
        let trunk = self.trunk_height;
        let branches = trunk + self.branch_count * BRANCH_LENGTH;
        let total = self.steps.len() as u32;
        match steps_done {
            0 => Stage::Sapling,
            1 => Stage::Sprout,
            n if n <= trunk => Stage::Trunk,
            n if n <= branches => Stage::Branches,
            n if n < total => Stage::Canopy,
            _ => Stage::Mature,
        }
    }

    /// How many steps the whole plan has.
    #[must_use]
    pub fn len(&self) -> u32 {
        self.steps.len() as u32
    }

    /// Whether the plan places nothing (never true for a real plan).
    #[must_use]
    pub fn is_empty(&self) -> bool {
        self.steps.is_empty()
    }
}

/// The trunk heights the branches leave from, lowest first: from `lowest` up to the block
/// under the trunk top.
fn branch_heights(trunk_height: u32, branch_count: u32, lowest: u32) -> Vec<u32> {
    let top = trunk_height.saturating_sub(1).max(lowest);
    match branch_count {
        0 => Vec::new(),
        1 => vec![top],
        2 => vec![lowest, top],
        _ => vec![lowest, (lowest + top) / 2, top],
    }
}

/// Distinct cardinal directions, rotated by the seed so two trees of one shape do not line up.
fn branch_directions(seed: u64, count: u32) -> Vec<[i32; 3]> {
    const CARDINALS: [[i32; 3]; 4] = [[1, 0, 0], [0, 0, 1], [-1, 0, 0], [0, 0, -1]];
    let start = (mix(seed, 2) % 4) as usize;
    (0..count as usize)
        .map(|index| CARDINALS[(start + index) % 4])
        .collect()
}

/// The record row's format tag: the last field of a row that carries the fertility. A row
/// without it was written by an older format and is read by its field count.
pub const ROW_VERSION: &str = "v2";

/// A row's growth flag: `1` or `0`, `None` for anything else.
fn parse_flag(field: &str) -> Option<bool> {
    match field {
        "1" => Some(true),
        "0" => Some(false),
        _ => None,
    }
}

/// A growing tree: the record's fields, and the plan they imply.
#[derive(Clone, Debug, PartialEq)]
pub struct Tree {
    /// The species this tree is (a `&'static` entry of [`SPECIES`]).
    pub species: &'static Species,
    /// The level's dimension id, so a relaunch finds the level again.
    pub dimension: String,
    /// The sapling position: the trunk's base cell.
    pub base: [i32; 3],
    /// The seed the plan was drawn from.
    pub seed: u64,
    /// Pulses spent so far (grown or not).
    pub pulses: u32,
    /// Steps placed so far.
    pub steps_done: u32,
    /// The rooty soil's fertility, 0 (depleted: no pulse grows) to [`FERTILITY_MAX`]. The
    /// jar keeps it in the soil's blockstate; this port keeps it in the tree's record.
    pub fertility: u32,
    /// Whether the growth agent is active: every pulse grows until the soil is dry.
    pub burgeoning: bool,
}

impl Tree {
    /// A tree of `species` planted at `base`: the sapling stage, nothing placed yet. Its soil
    /// is not rooty yet, so it carries no fertility until it sprouts (the jar's soil
    /// blockstate default is 0).
    #[must_use]
    pub fn planted(
        species: &'static Species,
        dimension: impl Into<String>,
        base: [i32; 3],
        seed: u64,
    ) -> Self {
        Self {
            species,
            dimension: dimension.into(),
            base,
            seed,
            pulses: 0,
            steps_done: 0,
            fertility: 0,
            burgeoning: false,
        }
    }

    /// The plan this tree grows by.
    #[must_use]
    pub fn plan(&self) -> Plan {
        Plan::new(self.species, self.base, self.seed)
    }

    /// The stage the tree is at.
    #[must_use]
    pub fn stage(&self) -> Stage {
        self.plan().stage(self.steps_done)
    }

    /// Upstream's `transitionToTree`: the first step, the trunk base that replaces the
    /// sapling, and the soil rooted at full fertility (`placeRootyDirtBlock(…, 15)`). `None`
    /// once the tree has left the sapling stage.
    pub fn sprout(&mut self) -> Option<Step> {
        if self.steps_done != 0 {
            return None;
        }
        let plan = self.plan();
        let step = plan.steps.first().cloned()?;
        self.steps_done = 1;
        self.fertility = FERTILITY_MAX;
        Some(step)
    }

    /// One growth pulse: upstream's `growth_rate` gate, then the next step, drawing from the
    /// soil as it grows. `None` when the soil is dry, the gate refused this pulse, or the
    /// plan is finished.
    pub fn pulse(&mut self) -> Option<Step> {
        if self.fertility == 0 {
            // The jar's grow loop does nothing at fertility 0, and a growth agent's
            // effector stops when the soil cannot feed it.
            self.burgeoning = false;
            self.pulses = self.pulses.saturating_add(1);
            return None;
        }
        let advance = self.burgeoning || grows(self.species, self.seed, self.pulses);
        self.pulses = self.pulses.saturating_add(1);
        if advance {
            if self.steps_done.is_multiple_of(SOIL_LONGEVITY) {
                self.draw_fertility();
            }
        } else if self.failures().is_multiple_of(SOIL_LONGEVITY * 16) {
            // A failed pulse still costs the soil a draw, 16 times as rare (the jar
            // multiplies the longevity by 16 when the growth signal fails).
            self.draw_fertility();
        }
        if !advance {
            return None;
        }
        let plan = self.plan();
        let Some(step) = plan.steps.get(self.steps_done as usize).cloned() else {
            // The plan is finished: nothing is left for a growth agent to force.
            self.burgeoning = false;
            return None;
        };
        self.steps_done = self.steps_done.saturating_add(1);
        Some(step)
    }

    /// The pulses that grew nothing so far (the sprout's first step is not a pulse).
    fn failures(&self) -> u32 {
        self.pulses
            .saturating_sub(self.steps_done.saturating_sub(1))
    }

    /// One draw from the soil: the jar's `setFertility(fertility - 1)`. A growth agent ends
    /// when the soil is dry.
    fn draw_fertility(&mut self) {
        self.fertility = self.fertility.saturating_sub(1);
        if self.fertility == 0 {
            self.burgeoning = false;
        }
    }

    /// Upstream's `DepleteSubstance`: the soil's fertility drops by `amount`. The jar's
    /// `SoilBlock.fertilize` refuses a depletion on an already dry soil, and the potion is
    /// then not consumed; `true` when it applied.
    pub fn deplete(&mut self, amount: u32) -> bool {
        if self.fertility == 0 {
            return false;
        }
        self.fertility = self.fertility.saturating_sub(amount);
        true
    }

    /// Upstream's `GrowthSubstance`: it fills the soil (`FertilizeSubstance` with 15) and
    /// forces a pulse every pulse until the soil is dry. Always applies: the jar creates its
    /// effector even when the soil was already full.
    pub fn burgeon(&mut self) {
        self.fertility = FERTILITY_MAX;
        self.burgeoning = true;
    }

    /// Upstream's `MegaSubstance`: the tree becomes its mega species, when it has one.
    pub fn mega(&mut self) -> Option<&'static Species> {
        let mega = mega_species(self.species)?;
        self.species = mega;
        Some(mega)
    }

    /// How many blocks the tree has placed so far.
    #[must_use]
    pub fn blocks_placed(&self) -> u32 {
        let plan = self.plan();
        plan.steps
            .iter()
            .take(self.steps_done as usize)
            .map(|step| step.blocks.len() as u32)
            .sum()
    }

    /// Whether `pos` is one of the blocks this tree has already placed: the tree a staff
    /// copies when it is clicked there (upstream finds the root node from any tree part).
    #[must_use]
    pub fn has_block(&self, pos: [i32; 3]) -> bool {
        let plan = self.plan();
        plan.steps
            .iter()
            .take(self.steps_done as usize)
            .flat_map(|step| &step.blocks)
            .any(|cell| *cell == pos)
    }

    /// Every cell this tree's fruits hang in, once its plan has placed them: the fruit
    /// step's blocks. Empty before that step, and for a species without a fruit.
    #[must_use]
    pub fn fruit_sites(&self) -> Vec<[i32; 3]> {
        self.plan()
            .steps
            .iter()
            .take(self.steps_done as usize)
            .find(|step| step.kind == StepKind::Fruit)
            .map(|step| step.blocks.clone())
            .unwrap_or_default()
    }

    /// The first of [`Self::fruit_sites`]: the site the harvest agent works.
    #[must_use]
    pub fn fruit_site(&self) -> Option<[i32; 3]> {
        self.fruit_sites().first().copied()
    }

    /// Every block this tree has placed so far, in plan order: what a fall carries.
    #[must_use]
    pub fn placed_blocks(&self) -> Vec<[i32; 3]> {
        let plan = self.plan();
        plan.steps
            .iter()
            .take(self.steps_done as usize)
            .flat_map(|step| &step.blocks)
            .copied()
            .collect()
    }

    /// Every leaves cell this tree has placed so far, in plan order.
    #[must_use]
    pub fn leaves_cells(&self) -> Vec<[i32; 3]> {
        self.plan()
            .steps
            .iter()
            .take(self.steps_done as usize)
            .filter(|step| step.kind == StepKind::Leaf)
            .flat_map(|step| &step.blocks)
            .copied()
            .collect()
    }

    /// The first leaves cell whose seed drop passes and the first whose roll refuses: what
    /// the readout names so the harness can break one of each.
    #[must_use]
    pub fn seed_drop_cells(&self) -> (Option<[i32; 3]>, Option<[i32; 3]>) {
        let mut pass = None;
        let mut refuse = None;
        for cell in self.leaves_cells() {
            if seed_drop_passes(self.species, cell, self.seed, 0) {
                pass.get_or_insert(cell);
            } else {
                refuse.get_or_insert(cell);
            }
            if pass.is_some() && refuse.is_some() {
                break;
            }
        }
        (pass, refuse)
    }

    /// Every branch cell this tree has placed so far, in plan order.
    #[must_use]
    pub fn branch_cells(&self) -> Vec<[i32; 3]> {
        self.plan()
            .steps
            .iter()
            .take(self.steps_done as usize)
            .filter(|step| step.kind == StepKind::Branch)
            .flat_map(|step| &step.blocks)
            .copied()
            .collect()
    }

    /// The branch ends: the placed branch cells with no placed branch directly above
    /// them (the jar's `FindEndsNode` ends, which the voluntary drops aim over).
    #[must_use]
    pub fn branch_ends(&self) -> Vec<[i32; 3]> {
        let cells = self.branch_cells();
        cells
            .iter()
            .copied()
            .filter(|cell| !cells.contains(&[cell[0], cell[1] + 1, cell[2]]))
            .collect()
    }

    /// Where a voluntary seed spawns: one block above the first branch end (the jar aims
    /// at the block above an end branch). `None` before the first step.
    #[must_use]
    pub fn voluntary_drop_at(&self) -> Option<[i32; 3]> {
        let end = self.branch_ends().into_iter().next()?;
        Some([end[0], end[1] + 1, end[2]])
    }

    /// The next pulse at or after the current one whose voluntary roll passes, and the
    /// next that refuses: what the readout names so the harness can wait for one of each.
    #[must_use]
    pub fn voluntary_pulses(&self) -> (Option<u32>, Option<u32>) {
        let mut pass = None;
        let mut refuse = None;
        // The chance is 1 %, so both events appear quickly; the bound keeps a
        // pathological seed from searching forever.
        for pulse in self.pulses..self.pulses.saturating_add(4096) {
            if voluntary_seed_drop_passes(self.seed, pulse) {
                pass.get_or_insert(pulse);
            } else {
                refuse.get_or_insert(pulse);
            }
            if pass.is_some() && refuse.is_some() {
                break;
            }
        }
        (pass, refuse)
    }

    /// The voluntary seed of pulse `pulse`, if it drops: the spawn cell above a branch
    /// end when the roll passes. `None` on a refusal or with no branch end.
    #[must_use]
    pub fn voluntary_drop(&self, pulse: u32) -> Option<[i32; 3]> {
        if !voluntary_seed_drop_passes(self.seed, pulse) {
            return None;
        }
        self.voluntary_drop_at()
    }

    /// How tall the trunk standing now is: the placed cells in the base column (a branch
    /// leaves the column), what a fall's reach is drawn from.
    #[must_use]
    pub fn trunk_height(&self) -> u32 {
        let [x, _, z] = self.base;
        self.placed_blocks()
            .iter()
            .filter(|cell| cell[0] == x && cell[2] == z)
            .count() as u32
    }

    /// The wood blocks placed so far: the branch cells of the plan in progress, the
    /// port's log-equivalent of the jar's `woodVolume` (leaf cells are not wood).
    #[must_use]
    pub fn wood_blocks(&self) -> u32 {
        self.plan()
            .steps
            .iter()
            .take(self.steps_done as usize)
            .filter(|step| step.kind == StepKind::Branch)
            .map(|step| step.blocks.len() as u32)
            .sum()
    }

    /// The tree as one record row:
    /// `dimension\tx\ty\tz\tseed\tpulses\tsteps_done\tspecies\tburgeoning\tfertility\tv2`.
    #[must_use]
    pub fn to_row(&self) -> String {
        format!(
            "{}\t{}\t{}\t{}\t{}\t{}\t{}\t{}\t{}\t{}\t{}",
            self.dimension,
            self.base[0],
            self.base[1],
            self.base[2],
            self.seed,
            self.pulses,
            self.steps_done,
            self.species.id,
            u8::from(self.burgeoning),
            self.fertility,
            ROW_VERSION
        )
    }

    /// A tree read back from a row, `None` for a row that is not one. A seven-field row was
    /// written before the species column existed and is the oak; an eight-field row was
    /// written before the potion columns existed; a ten-field row carries the retired
    /// potion counters and is converted (its depletion points become lost fertility, its
    /// burgeoning points become the growth flag); an eleven-field row ends in
    /// [`ROW_VERSION`] and carries the fertility itself. An unknown species is refused.
    #[must_use]
    pub fn from_row(row: &str) -> Option<Self> {
        let fields: Vec<&str> = row.trim().split('\t').collect();
        let (dimension, x, y, z, seed, pulses, steps, species, burgeoning, fertility) =
            match fields.as_slice() {
                [dimension, x, y, z, seed, pulses, steps] => (
                    *dimension,
                    *x,
                    *y,
                    *z,
                    *seed,
                    *pulses,
                    *steps,
                    &OAK,
                    false,
                    FERTILITY_MAX,
                ),
                [dimension, x, y, z, seed, pulses, steps, species] => (
                    *dimension,
                    *x,
                    *y,
                    *z,
                    *seed,
                    *pulses,
                    *steps,
                    species_by_id(species)?,
                    false,
                    FERTILITY_MAX,
                ),
                [
                    dimension,
                    x,
                    y,
                    z,
                    seed,
                    pulses,
                    steps,
                    species,
                    depleted,
                    burgeoning,
                ] => (
                    *dimension,
                    *x,
                    *y,
                    *z,
                    *seed,
                    *pulses,
                    *steps,
                    species_by_id(species)?,
                    burgeoning.parse::<u32>().ok()? > 0,
                    FERTILITY_MAX.saturating_sub(depleted.parse::<u32>().ok()?),
                ),
                [
                    dimension,
                    x,
                    y,
                    z,
                    seed,
                    pulses,
                    steps,
                    species,
                    burgeoning,
                    fertility,
                    version,
                ] => {
                    if *version != ROW_VERSION {
                        return None;
                    }
                    (
                        *dimension,
                        *x,
                        *y,
                        *z,
                        *seed,
                        *pulses,
                        *steps,
                        species_by_id(species)?,
                        parse_flag(burgeoning)?,
                        fertility.parse().ok()?,
                    )
                }
                _ => return None,
            };
        if dimension.is_empty() || !dimension.contains(':') {
            return None;
        }
        Some(Self {
            species,
            dimension: dimension.to_owned(),
            base: [x.parse().ok()?, y.parse().ok()?, z.parse().ok()?],
            seed: seed.parse().ok()?,
            pulses: pulses.parse().ok()?,
            steps_done: steps.parse().ok()?,
            fertility,
            burgeoning,
        })
    }
}

// ---------------------------------------------------------------------------
// The Woodland Staff
// ---------------------------------------------------------------------------

/// The staff item (`dynamictrees:staff`).
pub const STAFF: &str = "dynamictrees:staff";

/// The `minecraft:custom_data` key a staff keeps its copied code under: upstream keeps the
/// species and the JoCode in components of its own, this port keeps one row.
pub const STAFF_CODE: &str = "dynamictrees:staff_code";

/// What a staff copies off a tree: upstream's species plus JoCode, as this port's own growth
/// state (the species, the seed its plan was drawn from, and how far it had grown).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct StaffCode {
    /// The species the code names.
    pub species: &'static Species,
    /// The seed the copied plan was drawn from.
    pub seed: u64,
    /// How many steps of the plan the copied tree had placed.
    pub steps: u32,
}

impl StaffCode {
    /// A sapling code of `species`: what a fresh staff carries (upstream's default code is a
    /// sapling and its default species is the oak).
    #[must_use]
    pub const fn sapling(species: &'static Species) -> Self {
        Self {
            species,
            seed: 0,
            steps: 0,
        }
    }

    /// The code a growing `tree` copies: its species, its seed and its progress.
    #[must_use]
    pub fn of(tree: &Tree) -> Self {
        Self {
            species: tree.species,
            seed: tree.seed,
            steps: tree.steps_done,
        }
    }

    /// The same code naming another species, its seed and progress kept (upstream's
    /// shift-click sets the species without touching the JoCode).
    #[must_use]
    pub fn with_species(self, species: &'static Species) -> Self {
        Self { species, ..self }
    }

    /// The code as the one row stored in the staff's custom data: `species;seed;steps`.
    #[must_use]
    pub fn row(self) -> String {
        format!("{};{};{}", self.species.id, self.seed, self.steps)
    }

    /// A code read back from [`row`](Self::row); `None` for a malformed row or a species this
    /// port does not have.
    #[must_use]
    pub fn parse(row: &str) -> Option<Self> {
        let fields: Vec<&str> = row.split(';').collect();
        let [species, seed, steps] = fields.as_slice() else {
            return None;
        };
        Some(Self {
            species: species_by_id(species)?,
            seed: seed.parse().ok()?,
            steps: steps.parse().ok()?,
        })
    }

    /// Whether pasting this code plants a sapling instead of generating a tree.
    #[must_use]
    pub fn pastes_sapling(self) -> bool {
        self.steps == 0
    }

    /// The tree this code makes at `base`: the copied plan, that many steps in, on freshly
    /// rooted soil.
    #[must_use]
    pub fn pasted(self, dimension: impl Into<String>, base: [i32; 3]) -> Tree {
        Tree {
            species: self.species,
            dimension: dimension.into(),
            base,
            seed: self.seed,
            pulses: 0,
            steps_done: self.steps,
            fertility: FERTILITY_MAX,
            burgeoning: false,
        }
    }
}

// ---------------------------------------------------------------------------
// The dendro potions
// ---------------------------------------------------------------------------

/// The dendro potion item (`dynamictrees:dendro_potion`).
pub const DENDRO_POTION: &str = "dynamictrees:dendro_potion";

/// The `minecraft:custom_data` key a dendro potion keeps its agent index under:
/// upstream's `dynamictrees:potion_index` data component, kept as custom data here.
pub const POTION_INDEX: &str = "dynamictrees:potion_index";

/// Upstream's `DendroPotion$DendroPotionType`, in its index order.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Agent {
    /// 0: the base agent, brewed from a thick potion and charcoal; no tree effect.
    Biochar,
    /// 1: stops a tree growing.
    Depletion,
    /// 2: makes a tree its mega species.
    Mega,
    /// 3: forces a tree's growth pulses.
    Burgeoning,
    /// 4: the harvest agent (inactive: the jar registers no brewing recipe for it).
    Harvest,
}

impl Agent {
    /// Every agent, in the jar's index order.
    pub const ALL: [Agent; 5] = [
        Self::Biochar,
        Self::Depletion,
        Self::Mega,
        Self::Burgeoning,
        Self::Harvest,
    ];

    /// The agent's index, as its potion item stores it.
    #[must_use]
    pub fn index(self) -> u8 {
        self as u8
    }

    /// The agent's name, as its lang key and the jar's enum name it.
    #[must_use]
    pub fn name(self) -> &'static str {
        match self {
            Self::Biochar => "biochar",
            Self::Depletion => "depletion",
            Self::Mega => "mega",
            Self::Burgeoning => "burgeoning",
            Self::Harvest => "harvest",
        }
    }

    /// The agent at `index`, clamped to the table: upstream's `getPotionType` clamps.
    #[must_use]
    pub fn from_index(index: i64) -> Self {
        match index.clamp(0, Self::ALL.len() as i64 - 1) {
            1 => Self::Depletion,
            2 => Self::Mega,
            3 => Self::Burgeoning,
            4 => Self::Harvest,
            _ => Self::Biochar,
        }
    }
}

/// The agent a brewing ingredient makes, if any: the jar's own reagent table.
#[must_use]
pub fn agent_from_ingredient(ingredient: &str) -> Option<Agent> {
    match ingredient {
        "minecraft:charcoal" => Some(Agent::Biochar),
        "minecraft:slime_ball" => Some(Agent::Depletion),
        "minecraft:brown_mushroom" => Some(Agent::Mega),
        "minecraft:bone_block" => Some(Agent::Burgeoning),
        _ => None,
    }
}

/// The mega species of `species`, if it has one (the jar's `mega_species`).
#[must_use]
pub fn mega_species(species: &'static Species) -> Option<&'static Species> {
    let mega = MEGA_SEED_PAIRS
        .iter()
        .find(|(base, _)| *base == species.seed)
        .map(|(_, mega)| *mega)?;
    SPECIES.iter().copied().find(|entry| entry.seed == mega)
}

/// Whether pulse `pulse` of a tree of `species` grown from `seed` grows it: upstream's
/// `growthRate > random.nextFloat()`, drawn deterministically so a relaunch repeats the same
/// sequence.
#[must_use]
pub fn grows(species: &Species, seed: u64, pulse: u32) -> bool {
    mix(seed, u64::from(pulse) + 3) % 1000 < (species.growth_rate * 1000.0) as u64
}

/// SplitMix64: a small, well-mixed hash. `salt` separates the draws one plan makes.
#[must_use]
pub fn mix(seed: u64, salt: u64) -> u64 {
    let mut z = seed.wrapping_add(salt.wrapping_mul(0x9E37_79B9_7F4A_7C15));
    z = (z ^ (z >> 30)).wrapping_mul(0xBF58_476D_1CE4_E5B9);
    z = (z ^ (z >> 27)).wrapping_mul(0x94D0_49BB_1331_11EB);
    z ^ (z >> 31)
}

// ---------------------------------------------------------------------------
// The falling tree
// ---------------------------------------------------------------------------

/// The falling tree's entity id: the jar's `FallingTreeEntity`, declared by this port as a
/// general entity.
pub const FALLING_TREE: &str = "dynamictrees:falling_tree";

/// The ticks a fall lasts before its payload drops. Upstream's fallover ends when the tree has
/// landed, never before `tickCount > 20` and at the latest at `120 + trunkHeight`
/// (`FalloverAnimationHandler.shouldDie`); the port has no rotation to observe, so it uses one
/// fixed window inside that bound, long enough to see the entity in game.
pub const FALL_TICKS: u32 = 60;

/// Whether a fall that started `tick` ticks ago has landed: the payload drops now.
#[must_use]
pub fn landed(tick: u32) -> bool {
    tick >= FALL_TICKS
}

/// The damage type a falling tree hurts what it lands on with: the jar's own
/// `dynamictrees:falling_tree` (`data/dynamictrees/damage_type/falling_tree.json`, carried
/// by this package: exhaustion 0.1, message_id falling_tree, scaling
/// when_caused_by_living_non_player).
pub const FALL_DAMAGE_TYPE: &str = "dynamictrees:falling_tree";

/// The living kinds the jar's `falling_tree_damage_immune` entity tag keeps unhurt
/// (`data/dynamictrees/tags/entity_type/falling_tree_damage_immune.json`: the bee, the
/// turtle and the allay). The tag is carried, but the pin exposes no entity-type tag
/// query (only the biome one), so its values are read here.
pub const FALL_DAMAGE_IMMUNE: &[&str] = &["minecraft:allay", "minecraft:bee", "minecraft:turtle"];

/// Whether a living entity of `kind` (its entity type id) is immune to a falling tree.
#[must_use]
pub fn fall_immune(kind: &str) -> bool {
    FALL_DAMAGE_IMMUNE.contains(&kind)
}

/// The horizontal reach of a falling tree whose trunk is `trunk_height` blocks tall: the
/// trunk lies down inside that distance (upstream sweeps `trunkHeight` segments from the
/// base), plus half a block for the entity's own width.
#[must_use]
pub fn fall_reach(trunk_height: u32) -> f64 {
    f64::from(trunk_height) + 0.5
}

/// The box a fall sweeps, around its base: as far as [`fall_reach`] in every horizontal
/// direction (the port has no tool direction to sweep one way, so it sweeps all ways),
/// from the base to the trunk's top. Entities whose boxes intersect it are what the fall
/// lands on.
#[must_use]
pub fn fall_box(base: [i32; 3], trunk_height: u32) -> ([f64; 3], [f64; 3]) {
    let reach = fall_reach(trunk_height);
    let x = f64::from(base[0]) + 0.5;
    let y = f64::from(base[1]);
    let z = f64::from(base[2]) + 0.5;
    let min = [x - reach, y, z - reach];
    let max = [x + reach, y + f64::from(trunk_height), z + reach];
    (min, max)
}

/// The crush damage one wood block of a falling tree deals: the jar's
/// `woodVolume * |fallSpeed| * 3` (`FalloverAnimationHandler`) at a unit fall speed and the
/// default `fallingTreeDamageMultiplier` 1.0. The port has no rotation to measure a speed
/// from, so each wood block is one log-equivalent and the speed is 1.
const CRUSH_DAMAGE_PER_WOOD: f32 = 3.0;

/// The least crush damage that hurts anything: upstream hurts only when the damage is
/// over 2 (`FalloverAnimationHandler`).
pub const MIN_CRUSH_DAMAGE: f32 = 2.0;

/// The crush damage a fall of `wood` wood blocks deals (upstream's formula, see
/// [`CRUSH_DAMAGE_PER_WOOD`]).
#[must_use]
pub fn crush_damage(wood: u32) -> f32 {
    wood as f32 * CRUSH_DAMAGE_PER_WOOD
}

/// Whether a fall of `wood` wood blocks hurts anything: upstream's `damage > 2` gate.
#[must_use]
pub fn crushes(wood: u32) -> bool {
    crush_damage(wood) > MIN_CRUSH_DAMAGE
}

/// Every sound event the jar's `sounds.json` registers (`assets/dynamictrees/sounds.json`,
/// carried byte-identical by this package): the eleven falling-tree events, no others.
pub const FALL_SOUNDS: &[&str] = &[
    "dynamictrees:falling_tree_big_start",
    "dynamictrees:falling_tree_medium_start",
    "dynamictrees:falling_tree_big_end",
    "dynamictrees:falling_tree_medium_end",
    "dynamictrees:falling_tree_small_end",
    "dynamictrees:falling_tree_small_end_bare",
    "dynamictrees:falling_tree_hit_water",
    "dynamictrees:falling_tree_small_hit_water",
    "dynamictrees:falling_tree_fungus_start",
    "dynamictrees:falling_tree_fungus_end",
    "dynamictrees:falling_tree_fungus_small_end",
];

/// The splash a falling trunk makes passing through water (upstream's
/// `getFallingTreeHitWaterSound` for a whole tree).
pub const FALL_WATER_SOUND: &str = "dynamictrees:falling_tree_hit_water";

/// Upstream's `Species.bigTreeSoundThreshold`: a fall whose volume is over it plays the big
/// set, one at or under it the medium set.
pub const BIG_TREE_SOUND_THRESHOLD: u32 = 20;

/// The sound a fall of `volume` log-equivalents of `species` plays when it starts
/// (upstream's `Species.getFallingTreeStartSound`, overridden by `NetherFungusSpecies`).
#[must_use]
pub fn fall_start_sound(species: &Species, volume: u32) -> &'static str {
    if nether_fungus(species) {
        "dynamictrees:falling_tree_fungus_start"
    } else if volume > BIG_TREE_SOUND_THRESHOLD {
        "dynamictrees:falling_tree_big_start"
    } else {
        "dynamictrees:falling_tree_medium_start"
    }
}

/// The sound a fall of `volume` log-equivalents of `species` plays when it lands
/// (upstream's `Species.getFallingTreeEndSound`, overridden by `NetherFungusSpecies`).
#[must_use]
pub fn fall_end_sound(species: &Species, volume: u32) -> &'static str {
    if nether_fungus(species) {
        "dynamictrees:falling_tree_fungus_end"
    } else if volume > BIG_TREE_SOUND_THRESHOLD {
        "dynamictrees:falling_tree_big_end"
    } else {
        "dynamictrees:falling_tree_medium_end"
    }
}

/// The pitch of a fall's sound (upstream's `Species.getFallingTreePitch`, overridden by
/// `NetherFungusSpecies`): the bigger the fall, the lower the big set's pitch, and the fungus
/// set has its own.
#[must_use]
pub fn fall_pitch(species: &Species, volume: u32) -> f32 {
    let volume = volume as f32;
    if nether_fungus(species) {
        1.5 / (1.0 + volume * 0.04)
    } else if volume > BIG_TREE_SOUND_THRESHOLD as f32 {
        25.0 / volume
    } else {
        10.0 / (5.0 + volume * 0.6)
    }
}

/// Whether `species` is one of the nether fungus species, whose fall sounds are its own
/// (upstream's `NetherFungusSpecies` overrides them): the crimson and the warped, and their
/// mega forms.
fn nether_fungus(species: &Species) -> bool {
    matches!(
        species.id,
        "crimson" | "warped" | "mega_crimson" | "mega_warped"
    )
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn dirt_is_soil_and_stone_is_not() {
        assert!(is_acceptable_soil("minecraft:grass_block"));
        assert!(is_acceptable_soil("minecraft:podzol"));
        assert!(is_acceptable_soil("minecraft:mud"));
        assert!(!is_acceptable_soil("minecraft:stone"));
        assert!(!is_acceptable_soil("minecraft:sand"));
        assert!(!is_acceptable_soil("minecraft:air"));
    }

    #[test]
    fn a_rooty_soil_is_named_for_its_primitive() {
        // trees/dynamictrees/soil_properties/grass_block.json: primitive_soil grass_block,
        // and the jar ships rooty_grass_block. Upstream's transitionToTree roots the soil.
        assert_eq!(
            rooty_soil("minecraft:grass_block"),
            Some("dynamictrees:rooty_grass_block")
        );
        assert_eq!(
            rooty_soil("minecraft:dirt"),
            Some("dynamictrees:rooty_dirt")
        );
        assert_eq!(
            rooty_soil("minecraft:podzol"),
            Some("dynamictrees:rooty_podzol")
        );
        assert_eq!(rooty_soil("minecraft:mud"), Some("dynamictrees:rooty_mud"));
        // Farmland, powder snow and snow block ship no rooty block of their own: their soil
        // file says substitute_soil dirt, so they root to rooty_dirt.
        assert_eq!(
            rooty_soil("minecraft:farmland"),
            Some("dynamictrees:rooty_dirt")
        );
        assert_eq!(
            rooty_soil("minecraft:snow_block"),
            Some("dynamictrees:rooty_dirt")
        );
        assert_eq!(
            rooty_soil("minecraft:powder_snow"),
            Some("dynamictrees:rooty_dirt")
        );
        assert_eq!(
            rooty_soil("minecraft:stone"),
            Some("dynamictrees:rooty_stone")
        );
        assert_eq!(rooty_soil("minecraft:not_a_block"), None);
        // A soil already rooted roots to itself: a sapling grown on one leaves it rooted.
        assert_eq!(
            rooty_soil("dynamictrees:rooty_grass_block"),
            Some("dynamictrees:rooty_grass_block")
        );
    }

    #[test]
    fn every_rooty_block_is_its_primitive_s_soil() {
        assert_eq!(ROOTY_BLOCKS.len(), 30);
        for rooty in ROOTY_BLOCKS {
            let primitive = primitive_of_rooty(rooty)
                .unwrap_or_else(|| panic!("{rooty} has no primitive soil"));
            assert!(
                primitive.starts_with("minecraft:"),
                "{rooty} roots a non-vanilla soil {primitive}"
            );
            assert!(rooty_soil(primitive).is_some(), "{rooty} does not root");
        }
        // The shared rooty_dirt: dirt is its primitive, and the substitutes all map to it.
        assert_eq!(
            primitive_of_rooty("dynamictrees:rooty_dirt"),
            Some("minecraft:dirt")
        );
        assert_eq!(
            primitive_of_rooty("dynamictrees:rooty_stone"),
            Some("minecraft:stone")
        );
        assert_eq!(primitive_of_rooty("minecraft:dirt"), None);
    }

    #[test]
    fn a_pruned_tree_s_rooty_soil_decays_to_its_primitive() {
        // Upstream's SoilBlockDecayer: the soil under a fallen tree returns to primitive.
        assert_eq!(
            decayed_soil("dynamictrees:rooty_grass_block"),
            Some("minecraft:grass_block")
        );
        assert_eq!(
            decayed_soil("dynamictrees:rooty_dirt"),
            Some("minecraft:dirt")
        );
        // A cell that is not a rooty soil is left alone: there is nothing of ours to decay.
        assert_eq!(decayed_soil("minecraft:grass_block"), None);
        assert_eq!(decayed_soil("minecraft:air"), None);
    }

    #[test]
    fn a_rooty_soil_with_no_tree_above_it_is_abandoned() {
        // Upstream's SoilBlock.updateTree: no tree part above the soil -> doDecay.
        assert_eq!(
            abandoned_soil("dynamictrees:rooty_grass_block", AIR),
            Some("minecraft:grass_block")
        );
        // A living tree keeps its soil: the trunk base is a branch, and a sapling counts too.
        assert_eq!(
            abandoned_soil("dynamictrees:rooty_grass_block", OAK.branch),
            None
        );
        assert_eq!(
            abandoned_soil("dynamictrees:rooty_grass_block", OAK.sapling),
            None
        );
        // A cell that is not a rooty soil is not ours to decay, whatever is above it.
        assert_eq!(abandoned_soil("minecraft:grass_block", AIR), None);
    }

    #[test]
    fn a_rooty_soil_accepts_what_its_primitive_does() {
        // Rooty soil is soil: upstream's RootyBlock extends the primitive's soil properties.
        assert!(is_acceptable_soil("dynamictrees:rooty_grass_block"));
        assert!(is_acceptable_soil("dynamictrees:rooty_dirt"));
        assert!(is_acceptable_soil("dynamictrees:rooty_moss_block"));
        // The primitive decides: stone is not the oak's soil, nor is water.
        assert!(!is_acceptable_soil("dynamictrees:rooty_stone"));
        assert!(!is_acceptable_soil("dynamictrees:rooty_water"));
        assert!(can_sprout("dynamictrees:rooty_grass_block", AIR));
    }

    #[test]
    fn a_sapling_needs_air_above_and_an_empty_cell() {
        assert!(can_plant("minecraft:dirt", AIR, AIR, &[]));
        assert!(!can_plant("minecraft:stone", AIR, AIR, &[]));
        assert!(!can_plant("minecraft:dirt", "minecraft:stone", AIR, &[]));
        assert!(!can_plant("minecraft:dirt", AIR, "minecraft:stone", &[]));
    }

    #[test]
    fn birch_has_the_jar_s_own_numbers() {
        // trees/dynamictrees/species/birch.json: signal_energy 14.0, growth_rate 1.25,
        // lowest_branch_height 4, tapering 0.1.
        assert_eq!(BIRCH.id, "birch");
        assert_eq!(BIRCH.signal_energy, 14);
        assert_eq!(BIRCH.lowest_branch_height, 4);
        assert!((BIRCH.growth_rate - 1.25).abs() < f32::EPSILON);
        assert!((BIRCH.tapering - 0.1).abs() < f32::EPSILON);
    }

    #[test]
    fn acacia_has_the_jar_s_own_numbers() {
        // trees/dynamictrees/species/acacia.json: signal_energy 12.0, growth_rate 0.7,
        // lowest_branch_height 3, tapering 0.15; families/acacia.json: primitive_log acacia_log;
        // leaves_properties/acacia.json: primitive_leaves minecraft:acacia_leaves.
        let acacia = species_by_id("acacia").expect("the acacia species is registered");
        assert_eq!(acacia.signal_energy, 12);
        assert_eq!(acacia.lowest_branch_height, 3);
        assert!((acacia.growth_rate - 0.7).abs() < f32::EPSILON);
        assert!((acacia.tapering - 0.15).abs() < f32::EPSILON);
        assert_eq!(acacia.seed, "dynamictrees:acacia_seed");
        assert_eq!(acacia.sapling, "dynamictrees:acacia_sapling");
        assert_eq!(acacia.branch, "dynamictrees:acacia_branch");
        assert_eq!(acacia.leaves, "dynamictrees:acacia_leaves");
    }

    #[test]
    fn cherry_has_the_jar_s_own_numbers() {
        // trees/dynamictrees/species/cherry.json: signal_energy 12.0, growth_rate 0.8,
        // lowest_branch_height 4, tapering 0.3; families/cherry.json: primitive_log cherry_log;
        // leaves_properties/cherry.json: primitive_leaves minecraft:cherry_leaves.
        let cherry = species_by_id("cherry").expect("the cherry species is registered");
        assert_eq!(cherry.signal_energy, 12);
        assert_eq!(cherry.lowest_branch_height, 4);
        assert!((cherry.growth_rate - 0.8).abs() < f32::EPSILON);
        assert!((cherry.tapering - 0.3).abs() < f32::EPSILON);
        assert_eq!(cherry.seed, "dynamictrees:cherry_seed");
        assert_eq!(cherry.sapling, "dynamictrees:cherry_sapling");
        assert_eq!(cherry.branch, "dynamictrees:cherry_branch");
        assert_eq!(cherry.leaves, "dynamictrees:cherry_leaves");
    }

    #[test]
    fn spruce_has_the_jar_s_own_numbers() {
        // trees/dynamictrees/species/spruce.json: signal_energy 16.0, growth_rate 0.9,
        // lowest_branch_height 3, tapering 0.25; families/spruce.json: primitive_log
        // spruce_log; leaves_properties/spruce.json: primitive_leaves minecraft:spruce_leaves.
        let spruce = species_by_id("spruce").expect("the spruce species is registered");
        assert_eq!(spruce.signal_energy, 16);
        assert_eq!(spruce.lowest_branch_height, 3);
        assert!((spruce.growth_rate - 0.9).abs() < f32::EPSILON);
        assert!((spruce.tapering - 0.25).abs() < f32::EPSILON);
        assert_eq!(spruce.seed, "dynamictrees:spruce_seed");
        assert_eq!(spruce.sapling, "dynamictrees:spruce_sapling");
        assert_eq!(spruce.branch, "dynamictrees:spruce_branch");
        assert_eq!(spruce.leaves, "dynamictrees:spruce_leaves");
    }

    #[test]
    fn the_spruce_gate_is_about_ninety_percent() {
        // growth_rate 0.9: about 900 of 1000 pulses grow, and it is not the oak's gate.
        let spruce = species_by_id("spruce").expect("the spruce species is registered");
        let grown = (0..1000).filter(|pulse| grows(spruce, 42, *pulse)).count();
        assert!(
            (800..=980).contains(&grown),
            "the spruce gate grew {grown} of 1000 pulses, expected about 900"
        );
        let spruce_gate: Vec<bool> = (0..64).map(|p| grows(spruce, 1, p)).collect();
        let oak: Vec<bool> = (0..64).map(|p| grows(&OAK, 1, p)).collect();
        assert_ne!(spruce_gate, oak, "the spruce and the oak share one gate");
        // signal_energy 16 vs the oak's 12: for one seed the spruce's trunk is four taller.
        for seed in 0..8 {
            assert_eq!(
                Plan::new(spruce, [0, 70, 0], seed).trunk_height,
                Plan::new(&OAK, [0, 70, 0], seed).trunk_height + 4,
                "the spruce's trunk does not spend its own signal energy"
            );
        }
        // The spruce's plan honours its own trunk bound (signal 16, lowest 3).
        for seed in 0..32 {
            let plan = Plan::new(spruce, [0, 70, 0], seed);
            assert!(
                (spruce.lowest_branch_height + 1..=spruce.signal_energy)
                    .contains(&plan.trunk_height),
                "spruce trunk height {} is outside its signal energy {}",
                plan.trunk_height,
                spruce.signal_energy
            );
        }
    }

    #[test]
    fn dark_oak_has_the_jar_s_own_numbers() {
        // trees/dynamictrees/species/dark_oak.json: signal_energy 18.0, growth_rate 0.8,
        // lowest_branch_height 6, tapering 0.3; families/dark_oak.json: primitive_log
        // dark_oak_log; leaves_properties/dark_oak.json: primitive_leaves
        // minecraft:dark_oak_leaves.
        let dark_oak = species_by_id("dark_oak").expect("the dark oak species is registered");
        assert_eq!(dark_oak.signal_energy, 18);
        assert_eq!(dark_oak.lowest_branch_height, 6);
        assert!((dark_oak.growth_rate - 0.8).abs() < f32::EPSILON);
        assert!((dark_oak.tapering - 0.3).abs() < f32::EPSILON);
        assert_eq!(dark_oak.seed, "dynamictrees:dark_oak_seed");
        assert_eq!(dark_oak.sapling, "dynamictrees:dark_oak_sapling");
        assert_eq!(dark_oak.branch, "dynamictrees:dark_oak_branch");
        assert_eq!(dark_oak.leaves, "dynamictrees:dark_oak_leaves");
    }

    #[test]
    fn jungle_has_the_jar_s_own_numbers() {
        // trees/dynamictrees/species/jungle.json: signal_energy 24.0, growth_rate 1.0,
        // lowest_branch_height 2, tapering 0.2; families/jungle.json: primitive_log
        // jungle_log; leaves_properties/jungle.json: primitive_leaves
        // minecraft:jungle_leaves; lang_overrides.seed "Jungle Pod".
        let jungle = species_by_id("jungle").expect("the jungle species is registered");
        assert_eq!(jungle.signal_energy, 24);
        assert_eq!(jungle.lowest_branch_height, 2);
        assert!((jungle.growth_rate - 1.0).abs() < f32::EPSILON);
        assert!((jungle.tapering - 0.2).abs() < f32::EPSILON);
        assert_eq!(jungle.seed, "dynamictrees:jungle_seed");
        assert_eq!(jungle.sapling, "dynamictrees:jungle_sapling");
        assert_eq!(jungle.branch, "dynamictrees:jungle_branch");
        assert_eq!(jungle.leaves, "dynamictrees:jungle_leaves");
    }

    #[test]
    fn the_jungle_gate_always_grows() {
        // growth_rate 1.0 opens upstream's gate on every pulse, like the birch.
        let jungle = species_by_id("jungle").expect("the jungle species is registered");
        let grown = (0..1000).filter(|pulse| grows(jungle, 42, *pulse)).count();
        assert_eq!(grown, 1000);
    }

    #[test]
    fn the_jungle_trunk_is_twelve_taller_than_the_oak_s() {
        // signal_energy 24 vs the oak's 12: for one seed the jungle's trunk is exactly twelve
        // blocks taller, and its branches leave no lower than its own lowest height 2.
        let jungle = species_by_id("jungle").expect("the jungle species is registered");
        for seed in 0..8 {
            assert_eq!(
                Plan::new(jungle, [0, 70, 0], seed).trunk_height,
                Plan::new(&OAK, [0, 70, 0], seed).trunk_height + 12,
                "the jungle's trunk does not spend its own signal energy"
            );
        }
        for seed in 0..32 {
            let plan = Plan::new(jungle, [0, 70, 0], seed);
            assert!(
                (jungle.lowest_branch_height + 1..=jungle.signal_energy)
                    .contains(&plan.trunk_height),
                "jungle trunk height {} is outside its signal energy {}",
                plan.trunk_height,
                jungle.signal_energy
            );
        }
    }

    #[test]
    fn mangrove_has_the_jar_s_own_numbers() {
        // trees/dynamictrees/species/mangrove.json: signal_energy 20.0, growth_rate 0.6,
        // lowest_branch_height 2, tapering 0.25; families/mangrove.json: primitive_log
        // mangrove_log; leaves_properties/mangrove.json: primitive_leaves mangrove_leaves;
        // lang_overrides.seed "Mangrove Propagule".
        let mangrove = species_by_id("mangrove").expect("the mangrove species is registered");
        assert_eq!(mangrove.signal_energy, 20);
        assert_eq!(mangrove.lowest_branch_height, 2);
        assert!((mangrove.growth_rate - 0.6).abs() < f32::EPSILON);
        assert!((mangrove.tapering - 0.25).abs() < f32::EPSILON);
        assert_eq!(mangrove.seed, "dynamictrees:mangrove_seed");
        assert_eq!(mangrove.sapling, "dynamictrees:mangrove_sapling");
        assert_eq!(mangrove.branch, "dynamictrees:mangrove_branch");
        assert_eq!(mangrove.leaves, "dynamictrees:mangrove_leaves");
    }

    #[test]
    fn the_mangrove_gate_is_about_sixty_percent() {
        // growth_rate 0.6: about 600 of 1000 pulses grow, and it is not the oak's gate.
        let mangrove = species_by_id("mangrove").expect("the mangrove species is registered");
        let grown = (0..1000)
            .filter(|pulse| grows(mangrove, 42, *pulse))
            .count();
        assert!(
            (500..=700).contains(&grown),
            "the mangrove gate grew {grown} of 1000 pulses, expected about 600"
        );
        let mangrove_gate: Vec<bool> = (0..64).map(|p| grows(mangrove, 1, p)).collect();
        let oak: Vec<bool> = (0..64).map(|p| grows(&OAK, 1, p)).collect();
        assert_ne!(
            mangrove_gate, oak,
            "the mangrove and the oak share one gate"
        );
    }

    #[test]
    fn the_mangrove_trunk_is_eight_taller_than_the_oak_s() {
        // signal_energy 20 vs the oak's 12: for one seed the mangrove's trunk is exactly eight
        // blocks taller, and its branches leave no lower than its own lowest height 2.
        let mangrove = species_by_id("mangrove").expect("the mangrove species is registered");
        for seed in 0..8 {
            assert_eq!(
                Plan::new(mangrove, [0, 70, 0], seed).trunk_height,
                Plan::new(&OAK, [0, 70, 0], seed).trunk_height + 8,
                "the mangrove's trunk does not spend its own signal energy"
            );
        }
        for seed in 0..32 {
            let plan = Plan::new(mangrove, [0, 70, 0], seed);
            assert!(
                (mangrove.lowest_branch_height + 1..=mangrove.signal_energy)
                    .contains(&plan.trunk_height),
                "mangrove trunk height {} is outside its signal energy {}",
                plan.trunk_height,
                mangrove.signal_energy
            );
        }
    }

    #[test]
    fn crimson_has_the_jar_s_own_numbers() {
        // trees/dynamictrees/species/crimson.json: signal_energy 18.0, growth_rate 1,
        // tapering 0, lowest_branch_height 3; families/crimson.json: primitive_log
        // crimson_stem; leaves_properties/crimson.json: primitive_leaves
        // minecraft:nether_wart_block; lang_overrides.seed "Crimson Cap".
        let crimson = species_by_id("crimson").expect("the crimson species is registered");
        assert_eq!(crimson.signal_energy, 18);
        assert_eq!(crimson.lowest_branch_height, 3);
        assert!((crimson.growth_rate - 1.0).abs() < f32::EPSILON);
        assert!(crimson.tapering.abs() < f32::EPSILON);
        assert_eq!(crimson.seed, "dynamictrees:crimson_seed");
        assert_eq!(crimson.sapling, "dynamictrees:crimson_sapling");
        assert_eq!(crimson.branch, "dynamictrees:crimson_branch");
        assert_eq!(crimson.leaves, "dynamictrees:crimson_leaves");
    }

    #[test]
    fn the_crimson_gate_always_grows() {
        // growth_rate 1.0 opens upstream's gate on every pulse, like the jungle and the
        // birch; the dark oak shares its signal energy (18) but not its gate (0.8).
        let crimson = species_by_id("crimson").expect("the crimson species is registered");
        let grown = (0..1000).filter(|pulse| grows(crimson, 42, *pulse)).count();
        assert_eq!(grown, 1000);
        let crimson_gate: Vec<bool> = (0..64).map(|p| grows(crimson, 1, p)).collect();
        let dark_oak: Vec<bool> = (0..64).map(|p| grows(&DARK_OAK, 1, p)).collect();
        assert_ne!(
            crimson_gate, dark_oak,
            "the crimson and the dark oak share one gate"
        );
    }

    #[test]
    fn the_crimson_trunk_is_six_taller_than_the_oak_s() {
        // signal_energy 18 vs the oak's 12: for one seed the crimson's trunk is exactly six
        // blocks taller, and its branches leave no lower than its own lowest height 3.
        let crimson = species_by_id("crimson").expect("the crimson species is registered");
        for seed in 0..8 {
            assert_eq!(
                Plan::new(crimson, [0, 70, 0], seed).trunk_height,
                Plan::new(&OAK, [0, 70, 0], seed).trunk_height + 6,
                "the crimson's trunk does not spend its own signal energy"
            );
        }
        for seed in 0..32 {
            let plan = Plan::new(crimson, [0, 70, 0], seed);
            assert!(
                (crimson.lowest_branch_height + 1..=crimson.signal_energy)
                    .contains(&plan.trunk_height),
                "crimson trunk height {} is outside its signal energy {}",
                plan.trunk_height,
                crimson.signal_energy
            );
        }
    }

    #[test]
    fn warped_has_the_jar_s_own_numbers() {
        // trees/dynamictrees/species/warped.json: signal_energy 18.0, growth_rate 1,
        // tapering 0, lowest_branch_height 3; families/warped.json: primitive_log
        // warped_stem; leaves_properties/warped.json: primitive_leaves
        // minecraft:warped_wart_block; lang_overrides.seed "Warped Cap".
        let warped = species_by_id("warped").expect("the warped species is registered");
        assert_eq!(warped.signal_energy, 18);
        assert_eq!(warped.lowest_branch_height, 3);
        assert!((warped.growth_rate - 1.0).abs() < f32::EPSILON);
        assert!(warped.tapering.abs() < f32::EPSILON);
        assert_eq!(warped.seed, "dynamictrees:warped_seed");
        assert_eq!(warped.sapling, "dynamictrees:warped_sapling");
        assert_eq!(warped.branch, "dynamictrees:warped_branch");
        assert_eq!(warped.leaves, "dynamictrees:warped_leaves");
    }

    #[test]
    fn the_warped_gate_always_grows() {
        // growth_rate 1.0 opens upstream's gate on every pulse, like the crimson's; the
        // dark oak shares its signal energy (18) but not its gate (0.8).
        let warped = species_by_id("warped").expect("the warped species is registered");
        let grown = (0..1000).filter(|pulse| grows(warped, 42, *pulse)).count();
        assert_eq!(grown, 1000);
        let warped_gate: Vec<bool> = (0..64).map(|p| grows(warped, 1, p)).collect();
        let dark_oak: Vec<bool> = (0..64).map(|p| grows(&DARK_OAK, 1, p)).collect();
        assert_ne!(
            warped_gate, dark_oak,
            "the warped and the dark oak share one gate"
        );
    }

    #[test]
    fn the_warped_trunk_is_six_taller_than_the_oak_s() {
        // signal_energy 18 vs the oak's 12: for one seed the warped's trunk is exactly six
        // blocks taller, and its branches leave no lower than its own lowest height 3.
        let warped = species_by_id("warped").expect("the warped species is registered");
        for seed in 0..8 {
            assert_eq!(
                Plan::new(warped, [0, 70, 0], seed).trunk_height,
                Plan::new(&OAK, [0, 70, 0], seed).trunk_height + 6,
                "the warped's trunk does not spend its own signal energy"
            );
        }
        for seed in 0..32 {
            let plan = Plan::new(warped, [0, 70, 0], seed);
            assert!(
                (warped.lowest_branch_height + 1..=warped.signal_energy)
                    .contains(&plan.trunk_height),
                "warped trunk height {} is outside its signal energy {}",
                plan.trunk_height,
                warped.signal_energy
            );
        }
    }

    #[test]
    fn azalea_has_the_jar_s_own_numbers() {
        // trees/dynamictrees/species/azalea.json: family oak, signal_energy 8.0, growth_rate 0.7,
        // lowest_branch_height 0, tapering 0; leaves_properties/azalea.json: primitive_leaves
        // minecraft:azalea_leaves. No lang_overrides: the seed is "Azalea Seed".
        let azalea = species_by_id("azalea").expect("the azalea species is registered");
        assert_eq!(azalea.signal_energy, 8);
        assert_eq!(azalea.lowest_branch_height, 0);
        assert!((azalea.growth_rate - 0.7).abs() < f32::EPSILON);
        assert!(azalea.tapering.abs() < f32::EPSILON);
        assert_eq!(azalea.seed, "dynamictrees:azalea_seed");
        assert_eq!(azalea.sapling, "dynamictrees:azalea_sapling");
        assert_eq!(azalea.branch, "dynamictrees:azalea_branch");
        assert_eq!(azalea.leaves, "dynamictrees:azalea_leaves");
    }

    #[test]
    fn the_azalea_gate_is_about_seventy_percent() {
        // growth_rate 0.7: about 700 of 1000 pulses grow, and it is not the oak's gate.
        let azalea = species_by_id("azalea").expect("the azalea species is registered");
        let grown = (0..1000).filter(|pulse| grows(azalea, 42, *pulse)).count();
        assert!(
            (600..=800).contains(&grown),
            "the azalea gate grew {grown} of 1000 pulses, expected about 700"
        );
        let azalea_gate: Vec<bool> = (0..64).map(|p| grows(azalea, 1, p)).collect();
        let oak: Vec<bool> = (0..64).map(|p| grows(&OAK, 1, p)).collect();
        assert_ne!(azalea_gate, oak, "the azalea and the oak share one gate");
        // The acacia's growth rate is the azalea's too (both 0.7): the shared number is
        // recorded, and their plans still differ (lowest branch height 3 vs 0).
        let acacia = species_by_id("acacia").expect("the acacia species is registered");
        let acacia_gate: Vec<bool> = (0..64).map(|p| grows(acacia, 1, p)).collect();
        assert_eq!(azalea_gate, acacia_gate);
    }

    #[test]
    fn the_azalea_trunk_is_four_shorter_than_the_oak_s() {
        // signal_energy 8 vs the oak's 12: for one seed the azalea's trunk is exactly four
        // blocks shorter, and its branches leave no lower than its own lowest height 0.
        let azalea = species_by_id("azalea").expect("the azalea species is registered");
        for seed in 0..8 {
            assert_eq!(
                Plan::new(azalea, [0, 70, 0], seed).trunk_height + 4,
                Plan::new(&OAK, [0, 70, 0], seed).trunk_height,
                "the azalea's trunk does not spend its own signal energy"
            );
        }
        for seed in 0..32 {
            let plan = Plan::new(azalea, [0, 70, 0], seed);
            assert!(
                (azalea.lowest_branch_height + 1..=azalea.signal_energy)
                    .contains(&plan.trunk_height),
                "azalea trunk height {} is outside its signal energy {}",
                plan.trunk_height,
                azalea.signal_energy
            );
        }
    }

    #[test]
    fn apple_oak_has_the_jar_s_own_numbers() {
        // trees/dynamictrees/species/apple_oak.json: family oak, signal_energy 10.0,
        // growth_rate 0.7, lowest_branch_height 4, tapering 0.4, leaves_properties oak;
        // lang_overrides.seed "Apple Pip".
        let apple_oak = species_by_id("apple_oak").expect("the apple oak species is registered");
        assert_eq!(apple_oak.signal_energy, 10);
        assert_eq!(apple_oak.lowest_branch_height, 4);
        assert!((apple_oak.growth_rate - 0.7).abs() < f32::EPSILON);
        assert!((apple_oak.tapering - 0.4).abs() < f32::EPSILON);
        assert_eq!(apple_oak.seed, "dynamictrees:apple_oak_seed");
        assert_eq!(apple_oak.sapling, "dynamictrees:apple_oak_sapling");
        assert_eq!(apple_oak.branch, "dynamictrees:apple_oak_branch");
        assert_eq!(apple_oak.leaves, "dynamictrees:apple_oak_leaves");
    }

    #[test]
    fn the_apple_oak_gate_is_about_seventy_percent() {
        // growth_rate 0.7: about 700 of 1000 pulses grow, and it is not the oak's gate.
        let apple_oak = species_by_id("apple_oak").expect("the apple oak species is registered");
        let grown = (0..1000)
            .filter(|pulse| grows(apple_oak, 42, *pulse))
            .count();
        assert!(
            (600..=800).contains(&grown),
            "the apple oak gate grew {grown} of 1000 pulses, expected about 700"
        );
        let apple_oak_gate: Vec<bool> = (0..64).map(|p| grows(apple_oak, 1, p)).collect();
        let oak: Vec<bool> = (0..64).map(|p| grows(&OAK, 1, p)).collect();
        assert_ne!(
            apple_oak_gate, oak,
            "the apple oak and the oak share one gate"
        );
        // The azalea's growth rate is the apple oak's too (both 0.7): the shared number is
        // recorded, and their plans still differ (signal 8 vs 10, lowest 0 vs 4).
        let azalea = species_by_id("azalea").expect("the azalea species is registered");
        let azalea_gate: Vec<bool> = (0..64).map(|p| grows(azalea, 1, p)).collect();
        assert_eq!(apple_oak_gate, azalea_gate);
    }

    #[test]
    fn the_apple_oak_trunk_is_bounded_by_its_own_energy() {
        // signal_energy 10, lowest_branch_height 4: the trunk stays inside 5..=10 and, because
        // the signal is small, is exactly lowest+1 for every seed.
        let apple_oak = species_by_id("apple_oak").expect("the apple oak species is registered");
        for seed in 0..32 {
            let plan = Plan::new(apple_oak, [0, 70, 0], seed);
            assert!(
                (apple_oak.lowest_branch_height + 1..=apple_oak.signal_energy)
                    .contains(&plan.trunk_height),
                "apple oak trunk height {} is outside its signal energy {}",
                plan.trunk_height,
                apple_oak.signal_energy
            );
            assert_eq!(
                plan.trunk_height,
                apple_oak.lowest_branch_height + 1,
                "the apple oak's small signal should clamp its trunk to its lowest bound"
            );
        }
        // Same gate as the azalea, different plan: the signal and the lowest height are read.
        assert!(
            (0..8).any(|seed| Plan::new(apple_oak, [0, 70, 0], seed)
                != Plan::new(&AZALEA, [0, 70, 0], seed)),
            "the apple oak and the azalea grow one identical tree"
        );
    }

    #[test]
    fn cocoa_has_the_jar_s_own_numbers() {
        // trees/dynamictrees/species/cocoa.json: family jungle, signal_energy 10.0,
        // growth_rate 1.5, lowest_branch_height 3, tapering 0.2, leaves_properties jungle;
        // lang_overrides.seed "Cocoa Pod".
        let cocoa = species_by_id("cocoa").expect("the cocoa species is registered");
        assert_eq!(cocoa.signal_energy, 10);
        assert_eq!(cocoa.lowest_branch_height, 3);
        assert!((cocoa.growth_rate - 1.5).abs() < f32::EPSILON);
        assert!((cocoa.tapering - 0.2).abs() < f32::EPSILON);
        assert_eq!(cocoa.seed, "dynamictrees:cocoa_seed");
        assert_eq!(cocoa.sapling, "dynamictrees:cocoa_sapling");
        assert_eq!(cocoa.branch, "dynamictrees:cocoa_branch");
        assert_eq!(cocoa.leaves, "dynamictrees:cocoa_leaves");
    }

    #[test]
    fn the_cocoa_gate_always_grows() {
        // growth_rate 1.5 > every random.nextFloat(): the highest rate in the roster, so the
        // gate always opens (like the birch's 1.25), and it is not the oak's gate.
        let cocoa = species_by_id("cocoa").expect("the cocoa species is registered");
        let grown = (0..1000).filter(|pulse| grows(cocoa, 42, *pulse)).count();
        assert_eq!(grown, 1000);
        assert!(
            SPECIES.iter().all(|s| s.growth_rate <= cocoa.growth_rate),
            "a species grows faster than the cocoa"
        );
        let cocoa_gate: Vec<bool> = (0..64).map(|p| grows(cocoa, 1, p)).collect();
        let oak: Vec<bool> = (0..64).map(|p| grows(&OAK, 1, p)).collect();
        assert_ne!(cocoa_gate, oak, "the cocoa and the oak share one gate");
    }

    #[test]
    fn the_cocoa_trunk_is_bounded_by_its_own_energy() {
        // signal_energy 10, lowest_branch_height 3: the trunk stays inside 4..=10.
        let cocoa = species_by_id("cocoa").expect("the cocoa species is registered");
        for seed in 0..32 {
            let plan = Plan::new(cocoa, [0, 70, 0], seed);
            assert!(
                (cocoa.lowest_branch_height + 1..=cocoa.signal_energy).contains(&plan.trunk_height),
                "cocoa trunk height {} is outside its signal energy {}",
                plan.trunk_height,
                cocoa.signal_energy
            );
        }
        // The jungle is the cocoa's family and leaves, but not its plan (energy 24 vs 10).
        assert!(
            (0..8)
                .any(|seed| Plan::new(cocoa, [0, 70, 0], seed)
                    != Plan::new(&JUNGLE, [0, 70, 0], seed)),
            "the cocoa and the jungle grow one identical tree"
        );
    }

    #[test]
    fn swamp_oak_has_the_jar_s_own_numbers() {
        // trees/dynamictrees/species/swamp_oak.json: family oak, signal_energy 12.0,
        // growth_rate 0.8, tapering 0.3, no lowest_branch_height (the class default 3),
        // leaves_properties oak; the species is a swamp type (water soils, plantable on fluid).
        let swamp_oak = species_by_id("swamp_oak").expect("the swamp oak species is registered");
        assert_eq!(swamp_oak.signal_energy, 12);
        assert_eq!(swamp_oak.lowest_branch_height, 3);
        assert!((swamp_oak.growth_rate - 0.8).abs() < f32::EPSILON);
        assert!((swamp_oak.tapering - 0.3).abs() < f32::EPSILON);
        assert_eq!(swamp_oak.seed, "dynamictrees:swamp_oak_seed");
        assert_eq!(swamp_oak.sapling, "dynamictrees:swamp_oak_sapling");
        assert_eq!(swamp_oak.branch, "dynamictrees:swamp_oak_branch");
        assert_eq!(swamp_oak.leaves, "dynamictrees:swamp_oak_leaves");
    }

    #[test]
    fn the_swamp_oak_plan_is_the_oak_s() {
        // Its json sets no lowest_branch_height (the class default 3) and its energy and rate
        // are the oak's (12, 0.8), so its plan and gate are the oak's shape; what makes it its
        // own tree is its ids.
        let swamp_oak = species_by_id("swamp_oak").expect("the swamp oak species is registered");
        for seed in 0..8 {
            assert_eq!(
                Plan::new(swamp_oak, [0, 70, 0], seed),
                Plan::new(&OAK, [0, 70, 0], seed),
                "the swamp oak's plan differs from the oak's though its numbers are the same"
            );
        }
        let swamp_gate: Vec<bool> = (0..64).map(|p| grows(swamp_oak, 1, p)).collect();
        let oak_gate: Vec<bool> = (0..64).map(|p| grows(&OAK, 1, p)).collect();
        assert_eq!(
            swamp_gate, oak_gate,
            "the swamp oak's 0.8 gate is not the oak's"
        );
        let birch_gate: Vec<bool> = (0..64).map(|p| grows(&BIRCH, 1, p)).collect();
        assert_ne!(
            swamp_gate, birch_gate,
            "a different rate gives a different gate"
        );
        for seed in 0..32 {
            let plan = Plan::new(swamp_oak, [0, 70, 0], seed);
            assert!(
                (swamp_oak.lowest_branch_height + 1..=swamp_oak.signal_energy)
                    .contains(&plan.trunk_height),
                "swamp oak trunk height {} is outside its signal energy {}",
                plan.trunk_height,
                swamp_oak.signal_energy
            );
        }
    }

    #[test]
    fn tall_birch_has_the_jar_s_own_numbers() {
        // trees/dynamictrees/species/tall_birch.json: family birch, signal_energy 24,
        // growth_rate 1.3, tapering 0.05, lowest_branch_height 7; leaves_properties birch:
        // primitive_leaves minecraft:birch_leaves; no lang_overrides: the seed is "Tall Birch
        // Seed".
        let tall_birch = species_by_id("tall_birch").expect("the tall birch species is registered");
        assert_eq!(tall_birch.signal_energy, 24);
        assert_eq!(tall_birch.lowest_branch_height, 7);
        assert!((tall_birch.growth_rate - 1.3).abs() < f32::EPSILON);
        assert!((tall_birch.tapering - 0.05).abs() < f32::EPSILON);
        assert_eq!(tall_birch.seed, "dynamictrees:tall_birch_seed");
        assert_eq!(tall_birch.sapling, "dynamictrees:tall_birch_sapling");
        assert_eq!(tall_birch.branch, "dynamictrees:tall_birch_branch");
        assert_eq!(tall_birch.leaves, "dynamictrees:tall_birch_leaves");
    }

    #[test]
    fn the_tall_birch_gate_always_grows() {
        // growth_rate 1.3 > every random.nextFloat(): the gate always opens, like the
        // birch's 1.25 and the cocoa's 1.5, and it is not the oak's 0.8 gate.
        let tall_birch = species_by_id("tall_birch").expect("the tall birch species is registered");
        let grown = (0..1000)
            .filter(|pulse| grows(tall_birch, 42, *pulse))
            .count();
        assert_eq!(grown, 1000);
        let tall_gate: Vec<bool> = (0..64).map(|p| grows(tall_birch, 1, p)).collect();
        let oak: Vec<bool> = (0..64).map(|p| grows(&OAK, 1, p)).collect();
        assert_ne!(tall_gate, oak, "the tall birch and the oak share one gate");
    }

    #[test]
    fn the_tall_birch_trunk_is_twelve_taller_than_the_oak_s() {
        // signal_energy 24 vs the oak's 12: for one seed its trunk is exactly twelve blocks
        // taller (the jungle's energy too), and its branches leave no lower than its own
        // lowest height 7.
        let tall_birch = species_by_id("tall_birch").expect("the tall birch species is registered");
        for seed in 0..8 {
            assert_eq!(
                Plan::new(tall_birch, [0, 70, 0], seed).trunk_height,
                Plan::new(&OAK, [0, 70, 0], seed).trunk_height + 12,
                "the tall birch's trunk does not spend its own signal energy"
            );
        }
        for seed in 0..32 {
            let plan = Plan::new(tall_birch, [0, 70, 0], seed);
            assert!(
                (tall_birch.lowest_branch_height + 1..=tall_birch.signal_energy)
                    .contains(&plan.trunk_height),
                "tall birch trunk height {} is outside its signal energy {}",
                plan.trunk_height,
                tall_birch.signal_energy
            );
            let branches: Vec<[i32; 3]> = plan.steps[plan.trunk_height as usize..]
                .iter()
                .filter(|step| step.kind == StepKind::Branch)
                .flat_map(|step| step.blocks.clone())
                .collect();
            assert!(!branches.is_empty());
            for cell in branches {
                assert!(
                    (cell[1] - 70) as u32 >= tall_birch.lowest_branch_height,
                    "a tall birch branch leaves below {}",
                    tall_birch.lowest_branch_height
                );
            }
        }
    }

    #[test]
    fn mega_spruce_has_the_jar_s_own_numbers() {
        // trees/dynamictrees/species/mega_spruce.json: family spruce, signal_energy 24,
        // growth_rate 0.9, tapering 0.25, lowest_branch_height 5; leaves_properties spruce:
        // primitive_leaves minecraft:spruce_leaves; lang_overrides.seed "Mega Spruce Cone".
        let mega_spruce =
            species_by_id("mega_spruce").expect("the mega spruce species is registered");
        assert_eq!(mega_spruce.signal_energy, 24);
        assert_eq!(mega_spruce.lowest_branch_height, 5);
        assert!((mega_spruce.growth_rate - 0.9).abs() < f32::EPSILON);
        assert!((mega_spruce.tapering - 0.25).abs() < f32::EPSILON);
        assert_eq!(mega_spruce.seed, "dynamictrees:mega_spruce_seed");
        assert_eq!(mega_spruce.sapling, "dynamictrees:mega_spruce_sapling");
        assert_eq!(mega_spruce.branch, "dynamictrees:mega_spruce_branch");
        assert_eq!(mega_spruce.leaves, "dynamictrees:mega_spruce_leaves");
    }

    #[test]
    fn the_mega_spruce_gate_is_the_spruce_s() {
        // growth_rate 0.9 is its base species' own rate: the same 64-pulse gate as the spruce,
        // and not the oak's 0.8 gate.
        let mega_spruce =
            species_by_id("mega_spruce").expect("the mega spruce species is registered");
        let mega_gate: Vec<bool> = (0..64).map(|p| grows(mega_spruce, 1, p)).collect();
        let spruce: Vec<bool> = (0..64).map(|p| grows(&SPRUCE, 1, p)).collect();
        let oak: Vec<bool> = (0..64).map(|p| grows(&OAK, 1, p)).collect();
        assert_eq!(
            mega_gate, spruce,
            "the mega spruce does not share its base species' gate"
        );
        assert_ne!(mega_gate, oak, "the mega spruce and the oak share one gate");
    }

    #[test]
    fn the_mega_spruce_trunk_is_twelve_taller_than_the_oak_s() {
        // signal_energy 24 vs the oak's 12: for one seed its trunk is exactly twelve blocks
        // taller (the jungle's and the tall birch's energy too), and eight above its base
        // species the spruce (24 - 16).
        let mega_spruce =
            species_by_id("mega_spruce").expect("the mega spruce species is registered");
        for seed in 0..8 {
            assert_eq!(
                Plan::new(mega_spruce, [0, 70, 0], seed).trunk_height,
                Plan::new(&OAK, [0, 70, 0], seed).trunk_height + 12,
                "the mega spruce's trunk does not spend its own signal energy"
            );
            assert_eq!(
                Plan::new(mega_spruce, [0, 70, 0], seed).trunk_height,
                Plan::new(&SPRUCE, [0, 70, 0], seed).trunk_height + 8,
                "the mega spruce is not eight above its base species the spruce"
            );
        }
        for seed in 0..32 {
            let plan = Plan::new(mega_spruce, [0, 70, 0], seed);
            assert!(
                (mega_spruce.lowest_branch_height + 1..=mega_spruce.signal_energy)
                    .contains(&plan.trunk_height),
                "mega spruce trunk height {} is outside its signal energy {}",
                plan.trunk_height,
                mega_spruce.signal_energy
            );
            let branches: Vec<[i32; 3]> = plan.steps[plan.trunk_height as usize..]
                .iter()
                .filter(|step| step.kind == StepKind::Branch)
                .flat_map(|step| step.blocks.clone())
                .collect();
            assert!(!branches.is_empty());
            for cell in branches {
                assert!(
                    (cell[1] - 70) as u32 >= mega_spruce.lowest_branch_height,
                    "a mega spruce branch leaves below {}",
                    mega_spruce.lowest_branch_height
                );
            }
        }
    }

    #[test]
    fn mega_jungle_has_the_jar_s_own_numbers() {
        // trees/dynamictrees/species/mega_jungle.json: family jungle, signal_energy 35,
        // growth_rate 1.2, tapering 0.17, lowest_branch_height 8; leaves_properties jungle:
        // primitive_leaves minecraft:jungle_leaves; lang_overrides.seed "Mega Jungle Pod".
        let mega_jungle =
            species_by_id("mega_jungle").expect("the mega jungle species is registered");
        assert_eq!(mega_jungle.signal_energy, 35);
        assert_eq!(mega_jungle.lowest_branch_height, 8);
        assert!((mega_jungle.growth_rate - 1.2).abs() < f32::EPSILON);
        assert!((mega_jungle.tapering - 0.17).abs() < f32::EPSILON);
        assert_eq!(mega_jungle.seed, "dynamictrees:mega_jungle_seed");
        assert_eq!(mega_jungle.sapling, "dynamictrees:mega_jungle_sapling");
        assert_eq!(mega_jungle.branch, "dynamictrees:mega_jungle_branch");
        assert_eq!(mega_jungle.leaves, "dynamictrees:mega_jungle_leaves");
    }

    #[test]
    fn the_mega_jungle_gate_always_grows() {
        // growth_rate 1.2 > every random.nextFloat(): the gate always opens, like the
        // birch's 1.25, the tall birch's 1.3 and the cocoa's 1.5, and it is not the
        // oak's 0.8 gate.
        let mega_jungle =
            species_by_id("mega_jungle").expect("the mega jungle species is registered");
        let grown = (0..1000)
            .filter(|pulse| grows(mega_jungle, 42, *pulse))
            .count();
        assert_eq!(grown, 1000);
        let mega_gate: Vec<bool> = (0..64).map(|p| grows(mega_jungle, 1, p)).collect();
        let oak: Vec<bool> = (0..64).map(|p| grows(&OAK, 1, p)).collect();
        assert_ne!(mega_gate, oak, "the mega jungle and the oak share one gate");
    }

    #[test]
    fn the_mega_jungle_trunk_is_twenty_three_taller_than_the_oak_s() {
        // signal_energy 35 vs the oak's 12: for one seed its trunk is exactly twenty-three
        // blocks taller, and eleven above its base species the jungle (35 - 24). Signal 35
        // is the roster's highest, and lowest_branch_height 8 the highest bound.
        let mega_jungle =
            species_by_id("mega_jungle").expect("the mega jungle species is registered");
        for seed in 0..8 {
            assert_eq!(
                Plan::new(mega_jungle, [0, 70, 0], seed).trunk_height,
                Plan::new(&OAK, [0, 70, 0], seed).trunk_height + 23,
                "the mega jungle's trunk does not spend its own signal energy"
            );
            assert_eq!(
                Plan::new(mega_jungle, [0, 70, 0], seed).trunk_height,
                Plan::new(&JUNGLE, [0, 70, 0], seed).trunk_height + 11,
                "the mega jungle is not eleven above its base species the jungle"
            );
        }
        for seed in 0..32 {
            let plan = Plan::new(mega_jungle, [0, 70, 0], seed);
            assert!(
                (mega_jungle.lowest_branch_height + 1..=mega_jungle.signal_energy)
                    .contains(&plan.trunk_height),
                "mega jungle trunk height {} is outside its signal energy {}",
                plan.trunk_height,
                mega_jungle.signal_energy
            );
            let branches: Vec<[i32; 3]> = plan.steps[plan.trunk_height as usize..]
                .iter()
                .filter(|step| step.kind == StepKind::Branch)
                .flat_map(|step| step.blocks.clone())
                .collect();
            assert!(!branches.is_empty());
            for cell in branches {
                assert!(
                    (cell[1] - 70) as u32 >= mega_jungle.lowest_branch_height,
                    "a mega jungle branch leaves below {}",
                    mega_jungle.lowest_branch_height
                );
            }
        }
        // 35 is the roster's highest signal energy.
        assert!(
            SPECIES
                .iter()
                .all(|s| s.signal_energy <= mega_jungle.signal_energy),
            "a species spends more signal energy than the mega jungle"
        );
        // The highest lowest-branch bound moved to the mega crimson (10); its own test
        // asserts it.
    }

    #[test]
    fn mega_crimson_has_the_jar_s_own_numbers() {
        // trees/dynamictrees/species/mega_crimson.json: family crimson, signal_energy 30,
        // growth_rate 0.9, tapering 0, lowest_branch_height 10; leaves_properties crimson:
        // primitive_leaves minecraft:nether_wart_block; lang_overrides.seed "Mega Crimson Cap".
        let mega_crimson =
            species_by_id("mega_crimson").expect("the mega crimson species is registered");
        assert_eq!(mega_crimson.signal_energy, 30);
        assert_eq!(mega_crimson.lowest_branch_height, 10);
        assert!((mega_crimson.growth_rate - 0.9).abs() < f32::EPSILON);
        assert!(mega_crimson.tapering.abs() < f32::EPSILON);
        assert_eq!(mega_crimson.seed, "dynamictrees:mega_crimson_seed");
        assert_eq!(mega_crimson.sapling, "dynamictrees:mega_crimson_sapling");
        assert_eq!(mega_crimson.branch, "dynamictrees:mega_crimson_branch");
        assert_eq!(mega_crimson.leaves, "dynamictrees:mega_crimson_leaves");
    }

    #[test]
    fn the_mega_crimson_gate_is_the_spruce_s() {
        // growth_rate 0.9 is the spruce's (and the mega spruce's) own rate: the same
        // 64-pulse gate, and not the oak's 0.8 gate.
        let mega_crimson =
            species_by_id("mega_crimson").expect("the mega crimson species is registered");
        let grown = (0..1000)
            .filter(|pulse| grows(mega_crimson, 42, *pulse))
            .count();
        assert!(
            (800..=980).contains(&grown),
            "the mega crimson gate grew {grown} of 1000 pulses, expected about 900"
        );
        let mega_gate: Vec<bool> = (0..64).map(|p| grows(mega_crimson, 1, p)).collect();
        let spruce: Vec<bool> = (0..64).map(|p| grows(&SPRUCE, 1, p)).collect();
        let oak: Vec<bool> = (0..64).map(|p| grows(&OAK, 1, p)).collect();
        assert_eq!(
            mega_gate, spruce,
            "the mega crimson does not share its base species' gate"
        );
        assert_ne!(
            mega_gate, oak,
            "the mega crimson and the oak share one gate"
        );
    }

    #[test]
    fn the_mega_crimson_trunk_is_eighteen_taller_than_the_oak_s() {
        // signal_energy 30 vs the oak's 12: for one seed its trunk is exactly eighteen
        // blocks taller, and twelve above its base species the crimson (30 - 18). Its
        // lowest_branch_height 10 is the roster's highest bound.
        let mega_crimson =
            species_by_id("mega_crimson").expect("the mega crimson species is registered");
        for seed in 0..8 {
            assert_eq!(
                Plan::new(mega_crimson, [0, 70, 0], seed).trunk_height,
                Plan::new(&OAK, [0, 70, 0], seed).trunk_height + 18,
                "the mega crimson's trunk does not spend its own signal energy"
            );
            assert_eq!(
                Plan::new(mega_crimson, [0, 70, 0], seed).trunk_height,
                Plan::new(&CRIMSON, [0, 70, 0], seed).trunk_height + 12,
                "the mega crimson is not twelve above its base species the crimson"
            );
        }
        for seed in 0..32 {
            let plan = Plan::new(mega_crimson, [0, 70, 0], seed);
            assert!(
                (mega_crimson.lowest_branch_height + 1..=mega_crimson.signal_energy)
                    .contains(&plan.trunk_height),
                "mega crimson trunk height {} is outside its signal energy {}",
                plan.trunk_height,
                mega_crimson.signal_energy
            );
            let branches: Vec<[i32; 3]> = plan.steps[plan.trunk_height as usize..]
                .iter()
                .filter(|step| step.kind == StepKind::Branch)
                .flat_map(|step| step.blocks.clone())
                .collect();
            assert!(!branches.is_empty());
            for cell in branches {
                assert!(
                    (cell[1] - 70) as u32 >= mega_crimson.lowest_branch_height,
                    "a mega crimson branch leaves below {}",
                    mega_crimson.lowest_branch_height
                );
            }
        }
        // 10 is the roster's highest lowest-branch bound.
        assert!(
            SPECIES
                .iter()
                .all(|s| s.lowest_branch_height <= mega_crimson.lowest_branch_height),
            "a species branches higher than the mega crimson"
        );
    }

    #[test]
    fn mega_warped_has_the_jar_s_own_numbers() {
        // trees/dynamictrees/species/mega_warped.json: family warped, signal_energy 30,
        // growth_rate 0.9, tapering 0, lowest_branch_height 10; leaves_properties warped:
        // primitive_leaves minecraft:warped_wart_block; lang_overrides.seed "Mega Warped Cap".
        let mega_warped =
            species_by_id("mega_warped").expect("the mega warped species is registered");
        assert_eq!(mega_warped.signal_energy, 30);
        assert_eq!(mega_warped.lowest_branch_height, 10);
        assert!((mega_warped.growth_rate - 0.9).abs() < f32::EPSILON);
        assert!(mega_warped.tapering.abs() < f32::EPSILON);
        assert_eq!(mega_warped.seed, "dynamictrees:mega_warped_seed");
        assert_eq!(mega_warped.sapling, "dynamictrees:mega_warped_sapling");
        assert_eq!(mega_warped.branch, "dynamictrees:mega_warped_branch");
        assert_eq!(mega_warped.leaves, "dynamictrees:mega_warped_leaves");
    }

    #[test]
    fn the_mega_warped_gate_is_the_mega_crimson_s() {
        // growth_rate 0.9 is the spruce's, the mega spruce's and the mega crimson's own rate:
        // the same 64-pulse gate, and neither the oak's 0.8 nor its base species' 1.0.
        let mega_warped =
            species_by_id("mega_warped").expect("the mega warped species is registered");
        let grown = (0..1000)
            .filter(|pulse| grows(mega_warped, 42, *pulse))
            .count();
        assert!(
            (800..=980).contains(&grown),
            "the mega warped gate grew {grown} of 1000 pulses, expected about 900"
        );
        let mega_gate: Vec<bool> = (0..64).map(|p| grows(mega_warped, 1, p)).collect();
        let mega_crimson: Vec<bool> = (0..64).map(|p| grows(&MEGA_CRIMSON, 1, p)).collect();
        let warped: Vec<bool> = (0..64).map(|p| grows(&WARPED, 1, p)).collect();
        assert_eq!(
            mega_gate, mega_crimson,
            "the mega warped does not share the mega crimson's gate"
        );
        assert_ne!(
            mega_gate, warped,
            "the mega warped and its base species the warped share one gate"
        );
    }

    #[test]
    fn the_mega_warped_trunk_is_eighteen_taller_than_the_oak_s() {
        // signal_energy 30 vs the oak's 12: for one seed its trunk is exactly eighteen blocks
        // taller, and twelve above its base species the warped (30 - 18). Its
        // lowest_branch_height 10 shares the roster's highest bound with the mega crimson.
        let mega_warped =
            species_by_id("mega_warped").expect("the mega warped species is registered");
        for seed in 0..8 {
            assert_eq!(
                Plan::new(mega_warped, [0, 70, 0], seed).trunk_height,
                Plan::new(&OAK, [0, 70, 0], seed).trunk_height + 18,
                "the mega warped's trunk does not spend its own signal energy"
            );
            assert_eq!(
                Plan::new(mega_warped, [0, 70, 0], seed).trunk_height,
                Plan::new(&WARPED, [0, 70, 0], seed).trunk_height + 12,
                "the mega warped is not twelve above its base species the warped"
            );
        }
        for seed in 0..32 {
            let plan = Plan::new(mega_warped, [0, 70, 0], seed);
            assert!(
                (mega_warped.lowest_branch_height + 1..=mega_warped.signal_energy)
                    .contains(&plan.trunk_height),
                "mega warped trunk height {} is outside its signal energy {}",
                plan.trunk_height,
                mega_warped.signal_energy
            );
            let branches: Vec<[i32; 3]> = plan.steps[plan.trunk_height as usize..]
                .iter()
                .filter(|step| step.kind == StepKind::Branch)
                .flat_map(|step| step.blocks.clone())
                .collect();
            assert!(!branches.is_empty());
            for cell in branches {
                assert!(
                    (cell[1] - 70) as u32 >= mega_warped.lowest_branch_height,
                    "a mega warped branch leaves below {}",
                    mega_warped.lowest_branch_height
                );
            }
        }
        // 10 shares the roster's highest lowest-branch bound with the mega crimson.
        assert!(
            SPECIES
                .iter()
                .all(|s| s.lowest_branch_height <= mega_warped.lowest_branch_height),
            "a species branches higher than the mega warped"
        );
        // The two mega fungi share their numbers; their ids still differ.
        assert_eq!(mega_warped.signal_energy, MEGA_CRIMSON.signal_energy);
        assert_ne!(mega_warped.branch, MEGA_CRIMSON.branch);
    }

    #[test]
    fn the_dark_oak_trunk_is_six_taller_than_the_oak_s() {
        // signal_energy 18 vs the oak's 12: for one seed the dark oak's trunk is exactly six
        // blocks taller, and its branches leave no lower than its own lowest height 6.
        let dark_oak = species_by_id("dark_oak").expect("the dark oak species is registered");
        for seed in 0..8 {
            assert_eq!(
                Plan::new(dark_oak, [0, 70, 0], seed).trunk_height,
                Plan::new(&OAK, [0, 70, 0], seed).trunk_height + 6,
                "the dark oak's trunk does not spend its own signal energy"
            );
        }
        for seed in 0..32 {
            let plan = Plan::new(dark_oak, [0, 70, 0], seed);
            assert!(
                (dark_oak.lowest_branch_height + 1..=dark_oak.signal_energy)
                    .contains(&plan.trunk_height),
                "dark oak trunk height {} is outside its signal energy {}",
                plan.trunk_height,
                dark_oak.signal_energy
            );
        }
    }

    #[test]
    fn the_cherry_branches_start_above_the_oak_s() {
        // cherry lowest_branch_height 4 vs the oak's 3: the same seed's lowest branch is one
        // block higher, so the species' own bound is read, not the oak's.
        let lowest = |species: &Species, seed: u64| {
            let plan = Plan::new(species, [0, 70, 0], seed);
            plan.steps[plan.trunk_height as usize..]
                .iter()
                .filter(|step| step.kind == StepKind::Branch)
                .flat_map(|step| step.blocks.clone())
                .map(|cell| (cell[1] - 70) as u32)
                .min()
                .expect("a tree has branches")
        };
        for seed in 0..32 {
            let plan = Plan::new(&CHERRY, [0, 70, 0], seed);
            assert!(
                (CHERRY.lowest_branch_height + 1..=CHERRY.signal_energy)
                    .contains(&plan.trunk_height),
                "cherry trunk height {} is outside its signal energy {}",
                plan.trunk_height,
                CHERRY.signal_energy
            );
            assert!(
                lowest(&CHERRY, seed) >= CHERRY.lowest_branch_height,
                "a cherry branch leaves below {}",
                CHERRY.lowest_branch_height
            );
        }
        assert_eq!(lowest(&OAK, 3), OAK.lowest_branch_height);
        assert_eq!(lowest(&CHERRY, 3), CHERRY.lowest_branch_height);
        assert!((CHERRY.growth_rate - OAK.growth_rate).abs() < f32::EPSILON);
    }

    #[test]
    fn every_species_has_its_own_ids_and_lookup() {
        assert_eq!(species_of_block(OAK.sapling), Some(&OAK));
        assert_eq!(species_of_block(OAK.branch), Some(&OAK));
        assert_eq!(species_of_block(BIRCH.sapling), Some(&BIRCH));
        assert_eq!(species_of_block(BIRCH.branch), Some(&BIRCH));
        assert_eq!(species_of_block(ACACIA.sapling), Some(&ACACIA));
        assert_eq!(species_of_block(ACACIA.branch), Some(&ACACIA));
        assert_eq!(species_of_block(CHERRY.sapling), Some(&CHERRY));
        assert_eq!(species_of_block(CHERRY.branch), Some(&CHERRY));
        assert_eq!(species_of_block(SPRUCE.sapling), Some(&SPRUCE));
        assert_eq!(species_of_block(SPRUCE.branch), Some(&SPRUCE));
        assert_eq!(species_of_block(DARK_OAK.sapling), Some(&DARK_OAK));
        assert_eq!(species_of_block(DARK_OAK.branch), Some(&DARK_OAK));
        assert_eq!(species_by_id("birch"), Some(&BIRCH));
        assert_eq!(species_by_id("acacia"), Some(&ACACIA));
        assert_eq!(species_by_id("cherry"), Some(&CHERRY));
        assert_eq!(species_by_id("spruce"), Some(&SPRUCE));
        assert_eq!(species_by_id("dark_oak"), Some(&DARK_OAK));
        assert_eq!(species_by_id("willow"), None);
        assert_eq!(species_of_block("minecraft:oak_sapling"), None);
        assert_ne!(OAK.sapling, BIRCH.sapling);
        assert_ne!(OAK.seed, BIRCH.seed);
        assert_ne!(BIRCH.sapling, ACACIA.sapling);
        assert_ne!(BIRCH.seed, ACACIA.seed);
        assert_ne!(ACACIA.sapling, CHERRY.sapling);
        assert_ne!(ACACIA.seed, CHERRY.seed);
        assert_ne!(CHERRY.sapling, SPRUCE.sapling);
        assert_ne!(CHERRY.seed, SPRUCE.seed);
        assert_ne!(SPRUCE.sapling, DARK_OAK.sapling);
        assert_ne!(SPRUCE.seed, DARK_OAK.seed);
        assert_eq!(
            species_of_block("dynamictrees:jungle_sapling").map(|s| s.id),
            Some("jungle")
        );
        assert_eq!(
            species_of_block("dynamictrees:jungle_branch").map(|s| s.id),
            Some("jungle")
        );
        assert_eq!(species_by_id("jungle").map(|s| s.id), Some("jungle"));
        assert_eq!(
            species_of_block("dynamictrees:mangrove_sapling").map(|s| s.id),
            Some("mangrove")
        );
        assert_eq!(
            species_of_block("dynamictrees:mangrove_branch").map(|s| s.id),
            Some("mangrove")
        );
        assert_eq!(species_by_id("mangrove").map(|s| s.id), Some("mangrove"));
        assert_eq!(
            species_of_block("dynamictrees:crimson_sapling").map(|s| s.id),
            Some("crimson")
        );
        assert_eq!(
            species_of_block("dynamictrees:crimson_branch").map(|s| s.id),
            Some("crimson")
        );
        assert_eq!(species_by_id("crimson").map(|s| s.id), Some("crimson"));
        assert_eq!(
            species_of_block("dynamictrees:warped_sapling").map(|s| s.id),
            Some("warped")
        );
        assert_eq!(
            species_of_block("dynamictrees:warped_branch").map(|s| s.id),
            Some("warped")
        );
        assert_eq!(species_by_id("warped").map(|s| s.id), Some("warped"));
        assert_eq!(
            species_of_block("dynamictrees:azalea_sapling").map(|s| s.id),
            Some("azalea")
        );
        assert_eq!(
            species_of_block("dynamictrees:azalea_branch").map(|s| s.id),
            Some("azalea")
        );
        assert_eq!(species_by_id("azalea").map(|s| s.id), Some("azalea"));
        assert_eq!(
            species_of_block("dynamictrees:apple_oak_sapling").map(|s| s.id),
            Some("apple_oak")
        );
        assert_eq!(
            species_of_block("dynamictrees:apple_oak_branch").map(|s| s.id),
            Some("apple_oak")
        );
        assert_eq!(species_by_id("apple_oak").map(|s| s.id), Some("apple_oak"));
        assert_eq!(
            species_of_block("dynamictrees:cocoa_sapling").map(|s| s.id),
            Some("cocoa")
        );
        assert_eq!(
            species_of_block("dynamictrees:cocoa_branch").map(|s| s.id),
            Some("cocoa")
        );
        assert_eq!(species_by_id("cocoa").map(|s| s.id), Some("cocoa"));
        assert_eq!(
            species_of_block("dynamictrees:swamp_oak_sapling").map(|s| s.id),
            Some("swamp_oak")
        );
        assert_eq!(
            species_of_block("dynamictrees:swamp_oak_branch").map(|s| s.id),
            Some("swamp_oak")
        );
        assert_eq!(species_by_id("swamp_oak").map(|s| s.id), Some("swamp_oak"));
        assert_eq!(
            species_of_block("dynamictrees:tall_birch_sapling").map(|s| s.id),
            Some("tall_birch")
        );
        assert_eq!(
            species_of_block("dynamictrees:tall_birch_branch").map(|s| s.id),
            Some("tall_birch")
        );
        assert_eq!(
            species_by_id("tall_birch").map(|s| s.id),
            Some("tall_birch")
        );
        assert_eq!(
            species_of_block("dynamictrees:mega_spruce_sapling").map(|s| s.id),
            Some("mega_spruce")
        );
        assert_eq!(
            species_of_block("dynamictrees:mega_spruce_branch").map(|s| s.id),
            Some("mega_spruce")
        );
        assert_eq!(
            species_by_id("mega_spruce").map(|s| s.id),
            Some("mega_spruce")
        );
        assert_eq!(
            species_of_block("dynamictrees:mega_jungle_sapling").map(|s| s.id),
            Some("mega_jungle")
        );
        assert_eq!(
            species_of_block("dynamictrees:mega_jungle_branch").map(|s| s.id),
            Some("mega_jungle")
        );
        assert_eq!(
            species_by_id("mega_jungle").map(|s| s.id),
            Some("mega_jungle")
        );
        assert_eq!(
            species_of_block("dynamictrees:mega_crimson_sapling").map(|s| s.id),
            Some("mega_crimson")
        );
        assert_eq!(
            species_of_block("dynamictrees:mega_crimson_branch").map(|s| s.id),
            Some("mega_crimson")
        );
        assert_eq!(
            species_by_id("mega_crimson").map(|s| s.id),
            Some("mega_crimson")
        );
        assert_eq!(
            species_of_block("dynamictrees:mega_warped_sapling").map(|s| s.id),
            Some("mega_warped")
        );
        assert_eq!(
            species_of_block("dynamictrees:mega_warped_branch").map(|s| s.id),
            Some("mega_warped")
        );
        assert_eq!(
            species_by_id("mega_warped").map(|s| s.id),
            Some("mega_warped")
        );
        assert_eq!(SPECIES.len(), 19);
        assert!(is_tree_part("dynamictrees:azalea_branch"));
        assert!(is_tree_part(BIRCH.sapling));
        assert!(is_tree_part(ACACIA.branch));
        assert!(is_tree_part(CHERRY.branch));
        assert!(is_tree_part(SPRUCE.branch));
        assert!(is_tree_part(DARK_OAK.branch));
        assert!(is_tree_part("dynamictrees:jungle_branch"));
        assert!(is_tree_part(OAK.branch));
        assert!(!is_tree_part("minecraft:oak_log"));
    }

    #[test]
    fn an_axe_strips_a_branch_into_its_species_stripped_branch() {
        // The jar's family stripped branch, carried per species: the oak's is the jar's own
        // stripped_oak_branch blockstate.
        assert_eq!(
            strip_branch(OAK.branch, true),
            Some("dynamictrees:stripped_oak_branch")
        );
        assert_eq!(
            strip_branch(BIRCH.branch, true),
            Some("dynamictrees:stripped_birch_branch")
        );
        // Every species has one, named after itself, and no two share it (one block per
        // species, unlike the jar's one per family).
        let mut seen = Vec::new();
        for species in SPECIES {
            let stripped = strip_branch(species.branch, true)
                .unwrap_or_else(|| panic!("{} has no stripped branch", species.id));
            assert_eq!(stripped, species.stripped_branch);
            assert!(
                stripped.starts_with("dynamictrees:stripped_") && stripped.ends_with("_branch"),
                "{}'s stripped branch is {stripped}",
                species.id
            );
            assert!(!seen.contains(&stripped), "{stripped} is two species'");
            seen.push(stripped);
        }
        assert_eq!(seen.len(), SPECIES.len());
    }

    #[test]
    fn only_an_axe_strips_and_a_stripped_branch_strips_no_further() {
        // The premise: an axe does strip (the red run lacks this).
        assert!(strip_branch(OAK.branch, true).is_some());
        // Without an axe (an empty hand or any other item) the branch is left alone.
        assert_eq!(strip_branch(OAK.branch, false), None);
        // An already-stripped branch is not a branch to strip again (upstream's
        // canBeStripped is false on the family's stripped branch).
        for species in SPECIES {
            assert_eq!(strip_branch(species.stripped_branch, true), None);
        }
        // A block that is no branch is never stripped.
        assert_eq!(strip_branch("minecraft:oak_log", true), None);
        assert_eq!(strip_branch("dynamictrees:oak_leaves", true), None);
    }

    #[test]
    fn a_stripped_branch_is_still_the_tree_s_branch() {
        // Upstream's family.isSameTree: the stripped branch is the family's own branch block,
        // so a tree's base and a chop accept it like the branch.
        assert!(is_species_branch(&OAK, OAK.branch));
        assert!(is_species_branch(&OAK, OAK.stripped_branch));
        assert!(is_tree_part(OAK.stripped_branch));
        assert!(species_of_block(OAK.stripped_branch).is_some_and(|s| s.id == OAK.id));
        // Not another species' branch.
        assert!(!is_species_branch(&OAK, BIRCH.stripped_branch));
        assert!(!is_species_branch(&BIRCH, OAK.branch));
        assert!(!is_species_branch(&OAK, "minecraft:oak_log"));
    }

    #[test]
    fn the_birch_trunk_respects_its_own_energy() {
        for seed in 0..32 {
            let plan = Plan::new(&BIRCH, [0, 70, 0], seed);
            assert!(
                (BIRCH.lowest_branch_height + 1..=BIRCH.signal_energy).contains(&plan.trunk_height),
                "birch trunk height {} is outside its signal energy {}",
                plan.trunk_height,
                BIRCH.signal_energy
            );
        }
        // Oak's and birch's plans differ: the species' numbers are really read.
        let oak: Vec<u32> = (0..8)
            .map(|s| Plan::new(&OAK, [0, 70, 0], s).trunk_height)
            .collect();
        let birch: Vec<u32> = (0..8)
            .map(|s| Plan::new(&BIRCH, [0, 70, 0], s).trunk_height)
            .collect();
        assert_ne!(oak, birch);
    }

    #[test]
    fn the_birch_gate_always_grows() {
        // growth_rate 1.25 > every random.nextFloat(), so upstream's gate always opens.
        let grown = (0..1000).filter(|pulse| grows(&BIRCH, 42, *pulse)).count();
        assert_eq!(grown, 1000);
    }

    #[test]
    fn the_acacia_gate_is_about_seventy_percent() {
        // growth_rate 0.7: about 700 of 1000 pulses grow, and it is not the oak's gate.
        let grown = (0..1000).filter(|pulse| grows(&ACACIA, 42, *pulse)).count();
        assert!(
            (600..=800).contains(&grown),
            "the acacia gate grew {grown} of 1000 pulses, expected about 700"
        );
        let acacia: Vec<bool> = (0..64).map(|p| grows(&ACACIA, 1, p)).collect();
        let oak: Vec<bool> = (0..64).map(|p| grows(&OAK, 1, p)).collect();
        assert_ne!(acacia, oak, "the acacia and the oak share one gate");
        // The acacia's plan honours its own trunk bound (signal 12, lowest 3).
        for seed in 0..32 {
            let plan = Plan::new(&ACACIA, [0, 70, 0], seed);
            assert!(
                (ACACIA.lowest_branch_height + 1..=ACACIA.signal_energy)
                    .contains(&plan.trunk_height),
                "acacia trunk height {} is outside its signal energy {}",
                plan.trunk_height,
                ACACIA.signal_energy
            );
        }
    }

    #[test]
    fn a_species_row_round_trips_and_an_old_row_is_the_oak() {
        let mut tree = Tree::planted(&BIRCH, "minecraft:overworld", [1, 2, 3], 9);
        tree.pulses = 2;
        tree.steps_done = 3;
        let row = tree.to_row();
        assert_eq!(row.split('\t').count(), 11);
        assert_eq!(Tree::from_row(&row), Some(tree));
        // A row written before the species column existed is the oak.
        let old = Tree::from_row("minecraft:overworld\t1\t2\t3\t9\t0\t0").expect("an old row");
        assert_eq!(old.species, &OAK);
        assert_eq!(old.fertility, FERTILITY_MAX);
        assert_eq!(
            Tree::from_row("minecraft:overworld\t1\t2\t3\t9\t0\t0\twillow"),
            None
        );
    }

    #[test]
    fn a_sapling_stays_only_on_soil_with_air_above() {
        assert!(can_stay("minecraft:grass_block", AIR, &[]));
        assert!(!can_stay("minecraft:stone", AIR, &[]));
        assert!(!can_stay(
            "minecraft:grass_block",
            "minecraft:oak_leaves",
            &[]
        ));
        assert!(!can_stay("minecraft:grass_block", AIR, &[OAK.sapling]));
        // A planted sapling's own cell holds the sapling, not air, so `can_plant` is stricter.
        assert!(can_stay("minecraft:dirt", AIR, &["minecraft:stone"]));
        assert!(!can_plant("minecraft:dirt", OAK.sapling, AIR, &[]));
    }

    #[test]
    fn a_sapling_sprouts_only_with_room_above_its_soil() {
        assert!(can_sprout("minecraft:dirt", AIR));
        assert!(!can_sprout("minecraft:dirt", "minecraft:stone"));
        assert!(!can_sprout("minecraft:stone", AIR));
    }

    #[test]
    fn an_adjacent_sapling_or_branch_refuses_the_spot() {
        assert!(!can_plant(
            "minecraft:dirt",
            AIR,
            AIR,
            &["minecraft:stone", OAK.sapling]
        ));
        assert!(!can_plant(
            "minecraft:dirt",
            AIR,
            AIR,
            &[OAK.branch, "minecraft:air"]
        ));
        assert!(can_plant(
            "minecraft:dirt",
            AIR,
            AIR,
            &["minecraft:stone", "minecraft:air"]
        ));
    }

    #[test]
    fn the_plan_is_the_same_for_one_seed_and_differs_across_seeds() {
        let base = [10, 64, -3];
        assert_eq!(Plan::new(&OAK, base, 7), Plan::new(&OAK, base, 7));
        let plans: Vec<Plan> = (0..8).map(|seed| Plan::new(&OAK, base, seed)).collect();
        assert!(
            plans.windows(2).any(|pair| pair[0] != pair[1]),
            "eight seeds produced one tree: {plans:?}"
        );
    }

    #[test]
    fn the_trunk_runs_up_from_the_base_and_stops_below_the_energy() {
        let base = [0, 70, 0];
        for seed in 0..32 {
            let plan = Plan::new(&OAK, base, seed);
            assert!(
                (OAK.lowest_branch_height + 1..=OAK.signal_energy).contains(&plan.trunk_height),
                "trunk height {} is outside the signal energy {}",
                plan.trunk_height,
                OAK.signal_energy
            );
            let trunk: Vec<[i32; 3]> = plan.steps[..plan.trunk_height as usize]
                .iter()
                .flat_map(|step| step.blocks.clone())
                .collect();
            assert_eq!(trunk.len(), plan.trunk_height as usize);
            for (up, cell) in trunk.iter().enumerate() {
                assert_eq!(*cell, [base[0], base[1] + up as i32, base[2]]);
            }
        }
    }

    #[test]
    fn no_branch_starts_below_the_lowest_branch_height() {
        let base = [0, 70, 0];
        for seed in 0..32 {
            let plan = Plan::new(&OAK, base, seed);
            let branch_cells: Vec<[i32; 3]> = plan.steps[plan.trunk_height as usize..]
                .iter()
                .filter(|step| step.kind == StepKind::Branch)
                .flat_map(|step| step.blocks.clone())
                .collect();
            assert!(
                plan.branch_count >= 2,
                "a tree of seed {seed} has {} branches",
                plan.branch_count
            );
            assert_eq!(
                branch_cells.len(),
                (plan.branch_count * BRANCH_LENGTH) as usize
            );
            for cell in branch_cells {
                let height = (cell[1] - base[1]) as u32;
                assert!(
                    height >= OAK.lowest_branch_height,
                    "a branch leaves at height {height}, below {}",
                    OAK.lowest_branch_height
                );
            }
        }
    }

    #[test]
    fn branches_leave_the_trunk_column() {
        let base = [5, 64, 5];
        let plan = Plan::new(&OAK, base, 11);
        let branch_cells: Vec<[i32; 3]> = plan.steps[plan.trunk_height as usize..]
            .iter()
            .filter(|step| step.kind == StepKind::Branch)
            .flat_map(|step| step.blocks.clone())
            .collect();
        assert!(!branch_cells.is_empty());
        for cell in branch_cells {
            assert!(
                cell[0] != base[0] || cell[2] != base[2],
                "branch cell {cell:?} is inside the trunk column"
            );
        }
    }

    #[test]
    fn the_canopy_sits_above_the_trunk() {
        let base = [0, 64, 0];
        let plan = Plan::new(&OAK, base, 3);
        let leaves: Vec<[i32; 3]> = plan
            .steps
            .iter()
            .filter(|step| step.kind == StepKind::Leaf)
            .flat_map(|step| step.blocks.clone())
            .collect();
        assert!(leaves.len() >= 20, "only {} leaves", leaves.len());
        for cell in leaves {
            assert!(
                cell[1] > base[1] + 2,
                "a leaf sits at {cell:?}, inside the trunk"
            );
            assert!((cell[0] - base[0]).abs() <= 2 && (cell[2] - base[2]).abs() <= 2);
        }
    }

    #[test]
    fn the_stages_advance_in_order() {
        let plan = Plan::new(&OAK, [0, 64, 0], 5);
        let stages: Vec<Stage> = (0..=plan.len()).map(|done| plan.stage(done)).collect();
        assert_eq!(stages[0], Stage::Sapling);
        assert_eq!(stages[1], Stage::Sprout);
        assert_eq!(stages[plan.len() as usize], Stage::Mature);
        assert!(
            stages.windows(2).all(|pair| pair[0] <= pair[1]),
            "the stages went backwards: {stages:?}"
        );
        assert_eq!(
            stages
                .iter()
                .filter(|stage| **stage == Stage::Trunk)
                .count() as u32,
            plan.trunk_height - 1
        );
        assert!(stages.contains(&Stage::Branches));
        assert!(stages.contains(&Stage::Canopy));
    }

    #[test]
    fn the_growth_gate_is_seeded_and_about_eighty_percent() {
        let grown = (0..1000).filter(|pulse| grows(&OAK, 42, *pulse)).count();
        assert!(
            (700..=900).contains(&grown),
            "the gate grew {grown} of 1000 pulses, expected about 800"
        );
        assert_eq!(grows(&OAK, 42, 7), grows(&OAK, 42, 7));
        assert_ne!(
            (0..64).map(|p| grows(&OAK, 1, p)).collect::<Vec<_>>(),
            (0..64).map(|p| grows(&OAK, 2, p)).collect::<Vec<_>>()
        );
    }

    #[test]
    fn a_pulse_places_one_step_and_never_past_the_last() {
        let mut tree = Tree::planted(&OAK, "minecraft:overworld", [0, 64, 0], 9);
        let first = tree.sprout().expect("a sapling sprouts");
        assert_eq!(first.kind, StepKind::Branch);
        assert_eq!(tree.stage(), Stage::Sprout);
        assert!(tree.sprout().is_none(), "a sprouted tree sprouts twice");

        let total = tree.plan().len();
        let mut placed = 1;
        for _ in 0..2000 {
            if tree.pulse().is_some() {
                placed += 1;
            }
        }
        assert_eq!(
            tree.steps_done, total,
            "the tree stopped before its plan ended"
        );
        assert_eq!(placed, total);
        assert_eq!(tree.stage(), Stage::Mature);
        assert!(tree.pulse().is_none(), "a mature tree keeps growing");
        assert_eq!(
            tree.blocks_placed(),
            tree.plan()
                .steps
                .iter()
                .map(|s| s.blocks.len() as u32)
                .sum::<u32>()
        );
    }

    #[test]
    fn a_row_round_trips() {
        let mut tree = Tree::planted(&OAK, "minecraft:the_nether", [-12, 40, 300], 123456789);
        tree.pulses = 17;
        tree.steps_done = 4;
        let row = tree.to_row();
        assert_eq!(Tree::from_row(&row), Some(tree));
        assert_eq!(row.split('\t').count(), 11);
    }

    #[test]
    fn a_bad_row_is_refused() {
        assert_eq!(Tree::from_row(""), None);
        assert_eq!(Tree::from_row("minecraft:overworld\t1\t2\t3\t4\t5"), None);
        assert_eq!(
            Tree::from_row("minecraft:overworld\tx\t2\t3\t4\t5\t6"),
            None
        );
        assert_eq!(Tree::from_row("overworld\t1\t2\t3\t4\t5\t6"), None);
        assert_eq!(Tree::from_row("\t1\t2\t3\t4\t5\t6"), None);
    }

    #[test]
    fn four_seeds_of_a_mega_species_craft_its_mega_seed() {
        // species/<base>.json names its `mega_species`; the jar's MegaSeedRecipe turns four
        // seeds of the base species into one seed of the mega species.
        assert_eq!(
            mega_seed_for("dynamictrees:spruce_seed"),
            Some("dynamictrees:mega_spruce_seed")
        );
        assert_eq!(
            mega_seed_for("dynamictrees:jungle_seed"),
            Some("dynamictrees:mega_jungle_seed")
        );
        assert_eq!(
            mega_seed_for("dynamictrees:crimson_seed"),
            Some("dynamictrees:mega_crimson_seed")
        );
        assert_eq!(
            mega_seed_for("dynamictrees:warped_seed"),
            Some("dynamictrees:mega_warped_seed")
        );
        assert_eq!(MEGA_SEED_PAIRS.len(), 4);
        for (base, mega) in MEGA_SEED_PAIRS {
            let base_species = species_of_block(base)
                .unwrap_or_else(|| panic!("the base seed {base} is not a roster seed"));
            let mega_species = species_of_block(mega)
                .unwrap_or_else(|| panic!("the mega seed {mega} is not a roster seed"));
            assert_eq!(mega_species.id, format!("mega_{}", base_species.id));
        }
    }

    #[test]
    fn the_mega_seed_recipe_needs_exactly_four_of_one_seed() {
        let spruce = Some("dynamictrees:spruce_seed");
        assert_eq!(
            mega_seed_result(&[spruce, spruce, spruce, spruce]),
            Some("dynamictrees:mega_spruce_seed")
        );
        // The arrangement does not matter: four filled cells in a 2x3 grid match too.
        assert_eq!(
            mega_seed_result(&[spruce, None, spruce, spruce, None, spruce]),
            Some("dynamictrees:mega_spruce_seed")
        );
        // Three seeds, six cells of one seed, an empty grid: no match.
        assert_eq!(mega_seed_result(&[spruce, spruce, spruce]), None);
        assert_eq!(mega_seed_result(&[spruce; 6]), None);
        assert_eq!(mega_seed_result(&[None, None, None, None]), None);
        assert_eq!(mega_seed_result(&[]), None);
        // Mixed seeds are not one species' four.
        assert_eq!(
            mega_seed_result(&[spruce, spruce, Some("dynamictrees:jungle_seed"), spruce]),
            None
        );
    }

    #[test]
    fn a_seed_without_a_mega_variant_crafts_nothing() {
        // The oak has no mega variant, and a mega seed is an output, never an input.
        assert_eq!(mega_seed_for("dynamictrees:oak_seed"), None);
        assert_eq!(mega_seed_result(&[Some("dynamictrees:oak_seed"); 4]), None);
        assert_eq!(mega_seed_for("dynamictrees:mega_spruce_seed"), None);
        assert_eq!(mega_seed_for("minecraft:stick"), None);
    }

    #[test]
    fn the_mega_seed_recipe_reads_only_a_type() {
        // The jar's own file, after its type is removed: an empty object.
        assert_eq!(mega_seed_recipe_fields("{}"), Ok(()));
        assert_eq!(mega_seed_recipe_fields(" { } "), Ok(()));
        // Vanilla's optional category is the one other field the recipe allows.
        assert_eq!(mega_seed_recipe_fields("{\"category\": \"misc\"}"), Ok(()));
        // Anything else is refused, as vanilla refuses an unknown recipe key.
        assert!(mega_seed_recipe_fields("{\"count\": 4}").is_err());
        assert!(mega_seed_recipe_fields("{\"category\": 4}").is_err());
        assert!(mega_seed_recipe_fields("[]").is_err());
        assert!(mega_seed_recipe_fields("").is_err());
    }

    #[test]
    fn the_undergrowth_species_are_registered() {
        assert_eq!(UNDERGROWTH.len(), 2);
        let oak = undergrowth_by_id("oak_undergrowth")
            .expect("the oak undergrowth species is registered");
        assert_eq!(oak.branch, "dynamictrees:oak_branch");
        assert_eq!(oak.leaves, "dynamictrees:oak_undergrowth_leaves");
        assert_eq!(oak.primitive_leaves, "minecraft:oak_leaves");
        assert_eq!(oak.signal_energy, 1.2);
        let jungle = undergrowth_by_id("jungle_undergrowth")
            .expect("the jungle undergrowth species is registered");
        assert_eq!(jungle.branch, "dynamictrees:jungle_branch");
        assert_eq!(jungle.leaves, "dynamictrees:jungle_undergrowth_leaves");
        assert_eq!(jungle.primitive_leaves, "minecraft:jungle_leaves");
        assert_ne!(oak.leaves, jungle.leaves);
        // A plain species is not an undergrowth one: the two rosters stay apart.
        assert!(undergrowth_by_id("oak").is_none());
        assert!(undergrowth_by_id("").is_none());
    }

    #[test]
    fn the_undergrowth_shares_its_family_s_branch() {
        let oak = undergrowth_by_id("oak_undergrowth")
            .expect("the oak undergrowth species is registered");
        let jungle = undergrowth_by_id("jungle_undergrowth")
            .expect("the jungle undergrowth species is registered");
        assert_eq!(oak.branch, OAK.branch);
        assert_eq!(jungle.branch, JUNGLE.branch);
    }

    #[test]
    fn an_undergrowth_tree_is_one_trunk_and_five_leaves() {
        let trunks = UNDERGROWTH_CELLS
            .iter()
            .filter(|(kind, _)| *kind == StepKind::Branch)
            .count();
        let leaves = UNDERGROWTH_CELLS
            .iter()
            .filter(|(kind, _)| *kind == StepKind::Leaf)
            .count();
        assert_eq!((trunks, leaves), (1, 5));
        // The trunk is the origin itself; the five leaves are the cap and the sides.
        assert_eq!(
            UNDERGROWTH_CELLS.first(),
            Some(&(StepKind::Branch, [0, 0, 0]))
        );
        let mut cells: Vec<[i32; 3]> = UNDERGROWTH_CELLS.iter().map(|(_, cell)| *cell).collect();
        cells.sort();
        cells.dedup();
        assert_eq!(
            cells.len(),
            UNDERGROWTH_CELLS.len(),
            "a cell is placed twice"
        );
    }

    /// How many cap cells a huge mushroom has.
    fn cap_cells(cells: &[MushroomCell]) -> usize {
        cells
            .iter()
            .filter(|cell| matches!(cell.block, MushroomBlock::Cap(_)))
            .count()
    }

    /// How many stem cells a huge mushroom has.
    fn stem_cells(cells: &[MushroomCell]) -> usize {
        cells
            .iter()
            .filter(|cell| cell.block == MushroomBlock::Stem)
            .count()
    }

    #[test]
    fn the_mushroom_height_is_the_jar_s_five_to_ten() {
        let heights: Vec<i32> = (0..MUSHROOM_HEIGHT_VARIANCE).map(mushroom_height).collect();
        assert_eq!(heights, vec![5, 6, 7, 8, 9, 10]);
    }

    #[test]
    fn every_cap_value_names_its_faces() {
        // HugeMushroomBlock's rule: north 1..=3, south 7..=9, west 1|4|7, east value % 3 == 0.
        let expected = [
            (1, true, false, true, false),
            (2, true, false, false, false),
            (3, true, false, false, true),
            (4, false, false, true, false),
            (5, false, false, false, false),
            (6, false, false, false, true),
            (7, false, true, true, false),
            (8, false, true, false, false),
            (9, false, true, false, true),
        ];
        for (value, north, south, west, east) in expected {
            let faces = mushroom_faces(value, 0).expect("a rim value is a cap cell");
            assert_eq!(
                (faces.north, faces.south, faces.west, faces.east),
                (north, south, west, east),
                "value {value}"
            );
            assert!(faces.up && !faces.down, "value {value}");
        }
        assert_eq!(mushroom_faces(10, 0), None);
        assert_eq!(mushroom_faces(5, -3).map(|faces| faces.up), Some(false));
    }

    #[test]
    fn the_brown_cap_is_the_jar_s_three_sizes() {
        assert_eq!(cap_cells(&huge_mushroom(MushroomKind::Brown, 3)), 9);
        assert_eq!(cap_cells(&huge_mushroom(MushroomKind::Brown, 5)), 21);
        assert_eq!(cap_cells(&huge_mushroom(MushroomKind::Brown, 6)), 45);
    }

    #[test]
    fn the_red_cap_is_a_hollow_shell_with_a_stem_cell() {
        // Height 6: the default 5x4x5 cap, 48 non-zero cells, three of them the cap's stem.
        let cells = huge_mushroom(MushroomKind::Red, 6);
        assert_eq!(cap_cells(&cells), 45);
        assert_eq!(stem_cells(&cells), 5);
        // Height 2 is upstream's odd case: the red mushroom takes the brown small cap.
        let small = huge_mushroom(MushroomKind::Red, 2);
        assert_eq!(cap_cells(&small), 9);
        assert_eq!(stem_cells(&small), 1);
    }

    #[test]
    fn a_huge_mushroom_is_a_stem_column_and_a_cap() {
        let cells = huge_mushroom(MushroomKind::Brown, 6);
        assert_eq!(cells.first().map(|cell| cell.offset), Some([0, 0, 0]));
        assert_eq!(
            cells.first().map(|cell| cell.block),
            Some(MushroomBlock::Stem)
        );
        for y in 0..5 {
            assert!(
                cells
                    .iter()
                    .any(|cell| cell.offset == [0, y, 0] && cell.block == MushroomBlock::Stem),
                "the stem is missing a cell at y {y}"
            );
        }
        let mut offsets: Vec<[i32; 3]> = cells.iter().map(|cell| cell.offset).collect();
        offsets.sort();
        offsets.dedup();
        assert_eq!(offsets.len(), cells.len(), "a cell is placed twice");
        assert_eq!(cells.iter().map(|cell| cell.offset[1]).max(), Some(5));
    }

    #[test]
    fn a_dirt_bucket_converts_a_seed_to_its_primitive_and_back() {
        // The jar's primitive_sapling recipes name vanilla items: the oak's is the vanilla
        // oak sapling, the crimson's the crimson fungus, the mangrove's the propagule.
        let bucket = Some(DIRT_BUCKET);
        let oak = Some("dynamictrees:oak_seed");
        assert_eq!(
            seed_conversion(&[bucket, oak]),
            Some("minecraft:oak_sapling")
        );
        assert_eq!(
            seed_conversion(&[Some("minecraft:oak_sapling"), bucket]),
            Some("dynamictrees:oak_seed")
        );
        assert_eq!(
            seed_conversion(&[bucket, Some("dynamictrees:crimson_seed")]),
            Some("minecraft:crimson_fungus")
        );
        assert_eq!(
            seed_conversion(&[bucket, Some("dynamictrees:mangrove_seed")]),
            Some("minecraft:mangrove_propagule")
        );
    }

    #[test]
    fn the_apple_oak_converts_only_from_its_fruit() {
        // Its primitive sapling is the apple, and can_craft_seed_to_sapling is false.
        let bucket = Some(DIRT_BUCKET);
        assert_eq!(
            seed_conversion(&[bucket, Some("minecraft:apple")]),
            Some("dynamictrees:apple_oak_seed")
        );
        assert_eq!(
            seed_conversion(&[bucket, Some("dynamictrees:apple_oak_seed")]),
            None
        );
    }

    #[test]
    fn the_seed_conversion_needs_one_bucket_and_one_item() {
        let bucket = Some(DIRT_BUCKET);
        let oak = Some("dynamictrees:oak_seed");
        // The count rule: exactly two filled cells, one of them a bucket.
        assert_eq!(seed_conversion(&[bucket, bucket]), None);
        assert_eq!(seed_conversion(&[bucket]), None);
        assert_eq!(seed_conversion(&[bucket, oak, oak]), None);
        assert_eq!(seed_conversion(&[oak]), None);
        assert_eq!(seed_conversion(&[]), None);
        // A species with no primitive sapling recipe converts nothing.
        assert_eq!(
            seed_conversion(&[bucket, Some("dynamictrees:cocoa_seed")]),
            None
        );
        // A non-convertible item converts nothing.
        assert_eq!(seed_conversion(&[bucket, Some("minecraft:stick")]), None);
        // The arrangement does not matter, only the two items.
        assert_eq!(
            seed_conversion(&[None, oak, None, bucket, None]),
            Some("minecraft:oak_sapling")
        );
    }

    #[test]
    fn every_seed_conversion_names_a_roster_seed() {
        // Twelve of the nineteen species have a primitive sapling recipe in the jar.
        assert_eq!(SEED_CONVERSIONS.len(), 12);
        for conversion in SEED_CONVERSIONS {
            species_of_block(conversion.seed)
                .unwrap_or_else(|| panic!("{} is not a roster seed", conversion.seed));
        }
        // The seventh species with none (the cocoa) is absent from the table.
        assert!(
            !SEED_CONVERSIONS
                .iter()
                .any(|conversion| conversion.seed == "dynamictrees:cocoa_seed")
        );
    }

    #[test]
    fn the_seed_conversion_recipe_reads_only_a_type() {
        // The jar's own file, after its type is removed: an empty object.
        assert_eq!(seed_conversion_recipe_fields("{}"), Ok(()));
        assert_eq!(seed_conversion_recipe_fields(" { } "), Ok(()));
        // Vanilla's optional category is the one other field the recipe allows.
        assert_eq!(
            seed_conversion_recipe_fields("{\"category\": \"misc\"}"),
            Ok(())
        );
        // Anything else is refused, as vanilla refuses an unknown recipe key.
        assert!(seed_conversion_recipe_fields("{\"count\": 4}").is_err());
        assert!(seed_conversion_recipe_fields("{\"category\": 4}").is_err());
        assert!(seed_conversion_recipe_fields("[]").is_err());
        assert!(seed_conversion_recipe_fields("").is_err());
    }

    #[test]
    fn the_dirt_bucket_fills_the_clicked_top_or_the_face() {
        // A replaceable block clicked on its top face is the target itself.
        assert_eq!(dirt_bucket_target([1, 2, 3], [0, 1, 0], true), [1, 2, 3]);
        // A solid one is not replaced: the neighbour above it is.
        assert_eq!(dirt_bucket_target([1, 2, 3], [0, 1, 0], false), [1, 3, 3]);
        // Any other face always writes the neighbour, replaceable or not.
        assert_eq!(dirt_bucket_target([1, 2, 3], [0, -1, 0], true), [1, 1, 3]);
        assert_eq!(dirt_bucket_target([1, 2, 3], [1, 0, 0], false), [2, 2, 3]);
        assert_eq!(dirt_bucket_target([1, 2, 3], [0, 0, -1], true), [1, 2, 2]);
    }

    #[test]
    fn a_staff_code_round_trips_through_its_row() {
        let mut tree = Tree::planted(&BIRCH, "minecraft:overworld", [1, 2, 3], 42);
        tree.steps_done = 9;
        let code = StaffCode::of(&tree);
        assert_eq!(code.row(), "birch;42;9");
        assert_eq!(StaffCode::parse(&code.row()), Some(code));
        // The default sapling row is the oak, no seed spent, nothing placed.
        assert_eq!(StaffCode::parse("oak;0;0"), Some(StaffCode::sapling(&OAK)));
        assert_eq!(StaffCode::sapling(&OAK).row(), "oak;0;0");
        // Every species round-trips.
        for species in SPECIES {
            let code = StaffCode::sapling(species);
            assert_eq!(StaffCode::parse(&code.row()), Some(code), "{}", species.id);
        }
    }

    #[test]
    fn a_staff_code_refuses_a_malformed_row_or_an_unknown_species() {
        assert_eq!(StaffCode::parse(""), None);
        assert_eq!(StaffCode::parse("oak;0"), None);
        assert_eq!(StaffCode::parse("oak;0;0;0"), None);
        assert_eq!(StaffCode::parse("nope;0;0"), None);
        assert_eq!(StaffCode::parse("oak;x;2"), None);
        assert_eq!(StaffCode::parse("oak;1;x"), None);
        // The species id is exact: another case is another id.
        assert_eq!(StaffCode::parse("OAK;1;2"), None);
        // Trailing text after the third field is not a row.
        assert_eq!(StaffCode::parse("oak;1;2 "), None);
    }

    #[test]
    fn a_copied_code_pastes_the_same_plan_at_another_base() {
        let mut source = Tree::planted(&SPRUCE, "minecraft:overworld", [10, 20, 30], 7);
        source.steps_done = 6;
        let code = StaffCode::of(&source);
        let pasted = code.pasted("minecraft:overworld", [100, 40, -5]);
        assert_eq!(pasted.species, &SPRUCE);
        assert_eq!(pasted.seed, 7);
        assert_eq!(pasted.steps_done, 6);
        // A pasted tree starts its own pulse count: the code is a shape, not an age.
        assert_eq!(pasted.pulses, 0);
        assert_eq!(pasted.base, [100, 40, -5]);
        // The plan is the source's, moved by the base delta.
        let source_plan = source.plan();
        let pasted_plan = pasted.plan();
        assert_eq!(pasted_plan.trunk_height, source_plan.trunk_height);
        assert_eq!(pasted_plan.branch_count, source_plan.branch_count);
        assert_eq!(pasted_plan.len(), source_plan.len());
        let delta = [90, 20, -35];
        for (from, to) in source_plan.steps.iter().zip(&pasted_plan.steps) {
            assert_eq!(from.kind, to.kind);
            for (a, b) in from.blocks.iter().zip(&to.blocks) {
                assert_eq!([a[0] + delta[0], a[1] + delta[1], a[2] + delta[2]], *b);
            }
        }
        assert_eq!(pasted.blocks_placed(), source.blocks_placed());
    }

    #[test]
    fn a_tree_knows_the_blocks_it_placed() {
        let mut tree = Tree::planted(&OAK, "minecraft:overworld", [0, 64, 0], 3);
        // A fresh tree has placed nothing.
        assert!(!tree.has_block([0, 64, 0]));
        tree.steps_done = 3;
        let plan = tree.plan();
        assert!(tree.has_block(plan.steps[0].blocks[0]));
        assert!(tree.has_block(plan.steps[2].blocks[0]));
        // A step it has not reached is not one of its blocks.
        assert!(!tree.has_block(plan.steps[3].blocks[0]));
        // Nor is a cell somewhere else.
        assert!(!tree.has_block([100, 64, 100]));
        // A leaf of a placed canopy step is one of its blocks too.
        tree.steps_done = plan.len();
        let canopy = plan
            .steps
            .iter()
            .find(|step| step.kind == StepKind::Leaf)
            .expect("a plan has a canopy");
        assert!(tree.has_block(canopy.blocks[0]));
    }

    #[test]
    fn a_sapling_code_pastes_a_sapling_and_a_grown_code_does_not() {
        assert!(StaffCode::sapling(&OAK).pastes_sapling());
        let mut tree = Tree::planted(&OAK, "minecraft:overworld", [0, 64, 0], 3);
        tree.steps_done = 1;
        assert!(!StaffCode::of(&tree).pastes_sapling());
    }

    #[test]
    fn a_code_keeps_its_progress_when_only_the_species_changes() {
        let code = StaffCode {
            species: &OAK,
            seed: 5,
            steps: 4,
        };
        assert_eq!(
            code.with_species(&BIRCH),
            StaffCode {
                species: &BIRCH,
                seed: 5,
                steps: 4,
            }
        );
    }

    #[test]
    fn an_agent_reads_its_index_and_the_jar_clamps_a_bad_one() {
        for agent in Agent::ALL {
            assert_eq!(Agent::from_index(i64::from(agent.index())), agent);
        }
        assert_eq!(
            Agent::ALL.map(Agent::name),
            ["biochar", "depletion", "mega", "burgeoning", "harvest"]
        );
        // DendroPotion.getPotionType: Math.clamp(index, 0, values().length - 1).
        assert_eq!(Agent::from_index(-1), Agent::Biochar);
        assert_eq!(Agent::from_index(5), Agent::Harvest);
        assert_eq!(Agent::from_index(255), Agent::Harvest);
    }

    #[test]
    fn an_ingredient_brews_the_agent_the_jar_names() {
        // DendroPotionType's own ingredient field, and the recipe handler that skips
        // an inactive type.
        assert_eq!(
            agent_from_ingredient("minecraft:charcoal"),
            Some(Agent::Biochar)
        );
        assert_eq!(
            agent_from_ingredient("minecraft:slime_ball"),
            Some(Agent::Depletion)
        );
        assert_eq!(
            agent_from_ingredient("minecraft:brown_mushroom"),
            Some(Agent::Mega)
        );
        assert_eq!(
            agent_from_ingredient("minecraft:bone_block"),
            Some(Agent::Burgeoning)
        );
        // HARVEST(4, false, ...): inactive, so the handler registers no recipe.
        assert_eq!(
            agent_from_ingredient("minecraft:glistering_melon_slice"),
            None
        );
        assert_eq!(agent_from_ingredient("minecraft:sugar"), None);
        assert_eq!(agent_from_ingredient(""), None);
    }

    #[test]
    fn a_sprouted_tree_starts_with_full_fertility() {
        // transitionToTree: placeRootyDirtBlock(…, 15). A sapling's soil is not rooty yet.
        let mut tree = Tree::planted(&OAK, "minecraft:overworld", [0, 64, 0], 7);
        assert_eq!(tree.fertility, 0);
        tree.sprout().expect("a sapling sprouts");
        assert_eq!(tree.fertility, FERTILITY_MAX);
        assert!(!tree.burgeoning);
    }

    #[test]
    fn one_fertility_point_is_drawn_per_eight_growths() {
        // Species.grow draws 1 in `soilLongevity` (the jar's default 8) on a growth; this
        // port draws it on every eighth growth, so the one sequence is the same.
        let mut tree = Tree::planted(&OAK, "minecraft:overworld", [0, 64, 0], 7);
        tree.sprout().expect("a sapling sprouts");
        tree.burgeon();
        for _ in 0..7 {
            assert!(tree.pulse().is_some(), "a forced pulse grows");
        }
        assert_eq!(tree.steps_done, 8);
        assert_eq!(tree.fertility, FERTILITY_MAX, "seven growths drew nothing");
        // The eighth growth is where the soil is drawn from.
        assert!(tree.pulse().is_some());
        assert_eq!(tree.steps_done, 9);
        assert_eq!(tree.fertility, FERTILITY_MAX - 1);
    }

    #[test]
    fn a_dry_soil_grows_nothing() {
        let mut tree = Tree::planted(&OAK, "minecraft:overworld", [0, 64, 0], 7);
        tree.sprout().expect("a sapling sprouts");
        tree.burgeon();
        assert!(tree.deplete(FERTILITY_MAX), "a full soil can be emptied");
        let steps = tree.steps_done;
        for _ in 0..20 {
            assert_eq!(tree.pulse(), None);
        }
        assert_eq!(tree.steps_done, steps);
        // A dry soil cannot feed a growth agent.
        assert!(!tree.burgeoning);
    }

    #[test]
    fn a_depletion_agent_empties_the_soil_and_refuses_a_dry_one() {
        // DepleteSubstance(15): SoilBlock.fertilize(-15) clamps to 0, and refuses at 0.
        let mut tree = Tree::planted(&OAK, "minecraft:overworld", [0, 64, 0], 7);
        tree.sprout().expect("a sapling sprouts");
        assert!(tree.deplete(15));
        assert_eq!(tree.fertility, 0);
        assert!(!tree.deplete(15), "a dry soil has nothing to deplete");
        // A partial soil is emptied too, never below 0.
        let mut tree = Tree::planted(&OAK, "minecraft:overworld", [0, 64, 0], 7);
        tree.sprout().expect("a sapling sprouts");
        tree.fertility = 5;
        assert!(tree.deplete(15));
        assert_eq!(tree.fertility, 0);
    }

    #[test]
    fn a_burgeoning_tree_forces_the_pulses_the_gate_would_refuse() {
        // A seed whose next three pulses the growth gate refuses: only a forced pulse can
        // grow them, so the assertion cannot pass by luck.
        let seed = (0..10_000_u64)
            .find(|seed| (0..3).all(|pulse| !grows(&OAK, *seed, pulse)))
            .expect("some seed refuses three pulses in a row");
        let mut plain = Tree::planted(&OAK, "minecraft:overworld", [0, 64, 0], seed);
        plain.sprout().expect("a sapling sprouts");
        let mut forced = plain.clone();
        assert!(forced.deplete(FERTILITY_MAX));
        forced.burgeon();
        // The agent fills the soil again, and its pulse forces the gate's refusals.
        assert_eq!(forced.fertility, FERTILITY_MAX);
        for _ in 0..3 {
            assert_eq!(plain.pulse(), None, "the gate refused this pulse");
            assert!(forced.pulse().is_some(), "a burgeoning pulse was refused");
        }
        assert_eq!(forced.steps_done, 4);
        assert_eq!(plain.steps_done, 1);
        assert!(forced.burgeoning, "the agent is still active");
    }

    #[test]
    fn a_mega_agent_respecies_a_tree_that_has_a_mega_variant() {
        // MegaSubstance: the soil's species becomes its mega species, and only when the
        // species has one.
        let mut spruce = Tree::planted(&SPRUCE, "minecraft:overworld", [0, 64, 0], 3);
        spruce.sprout().expect("a sapling sprouts");
        assert_eq!(spruce.mega(), Some(&MEGA_SPRUCE));
        assert_eq!(spruce.species.id, "mega_spruce");
        assert_eq!(
            spruce.mega(),
            None,
            "an already mega tree has no mega of its own"
        );
        let mut oak = Tree::planted(&OAK, "minecraft:overworld", [0, 64, 0], 3);
        assert_eq!(oak.mega(), None);
        assert_eq!(oak.species.id, "oak");
    }

    #[test]
    fn a_fertility_row_round_trips_and_an_old_row_still_loads() {
        let mut tree = Tree::planted(&BIRCH, "minecraft:overworld", [1, 2, 3], 9);
        tree.fertility = 6;
        tree.burgeoning = true;
        let row = tree.to_row();
        assert_eq!(row.split('\t').count(), 11);
        assert!(row.ends_with(ROW_VERSION));
        assert_eq!(Tree::from_row(&row), Some(tree));
        // A row written before the fertility column existed keeps its potion state: its
        // depletion points are lost fertility, its burgeoning points the growth flag.
        let old_row = "minecraft:overworld\t1\t2\t3\t9\t5\t4\tbirch\t7\t3";
        let old = Tree::from_row(old_row).expect("a potion-era row");
        assert_eq!(old.fertility, FERTILITY_MAX - 7);
        assert!(old.burgeoning);
        assert_eq!(old.species, &BIRCH);
        // A row written before the potion columns has a full soil and no agent.
        let staff_row = "minecraft:overworld\t1\t2\t3\t9\t5\t4\tbirch";
        let staff = Tree::from_row(staff_row).expect("a staff-era row");
        assert_eq!((staff.fertility, staff.burgeoning), (FERTILITY_MAX, false));
        // A row of the current format with a bad flag or a bad version is not a row.
        let bad_flag = "minecraft:overworld\t1\t2\t3\t9\t5\t4\tbirch\t2\t15\tv2";
        assert_eq!(Tree::from_row(bad_flag), None);
        assert_eq!(Tree::from_row(&format!("{old_row}\t7\tv3")), None);
    }

    #[test]
    fn a_fall_lands_after_its_window() {
        // Upstream's shouldDie needs tickCount > 20 at the earliest: the port's window is
        // inside the jar's bound and the boundary is exact, so the glue drops once.
        assert!(!landed(0));
        assert!(!landed(FALL_TICKS - 1));
        assert!(landed(FALL_TICKS));
        assert!(landed(FALL_TICKS + 1));
    }

    #[test]
    fn a_tree_names_every_block_it_placed() {
        let mut tree = Tree::planted(&OAK, "minecraft:overworld", [10, 100, 10], 42);
        assert!(tree.placed_blocks().is_empty(), "a sapling placed nothing");
        let first = tree.sprout().expect("the oak sprouts");
        assert_eq!(tree.placed_blocks(), first.blocks);
        // A tree at step N carries exactly the plan's first N steps, in order.
        let plan = tree.plan();
        tree.steps_done = 5;
        let expected: Vec<[i32; 3]> = plan
            .steps
            .iter()
            .take(5)
            .flat_map(|step| step.blocks.clone())
            .collect();
        assert_eq!(tree.placed_blocks(), expected);
        // The base cell is the first block placed, and no cell repeats before the canopy.
        assert_eq!(tree.placed_blocks()[0], [10, 100, 10]);
        let mut unique = tree.placed_blocks();
        unique.sort();
        unique.dedup();
        assert_eq!(unique.len(), tree.placed_blocks().len());
    }

    #[test]
    fn a_finished_tree_places_every_planned_block() {
        let mut tree = Tree::planted(&BIRCH, "minecraft:overworld", [0, 64, 0], 7);
        tree.sprout().expect("the birch sprouts");
        let plan = tree.plan();
        tree.steps_done = plan.len();
        let planned: usize = plan.steps.iter().map(|step| step.blocks.len()).sum();
        assert_eq!(tree.placed_blocks().len(), planned);
        assert_eq!(tree.stage(), Stage::Mature);
    }

    #[test]
    fn a_fall_reaches_as_far_as_its_trunk_is_tall() {
        // The trunk lies down inside its own height: an oak of trunk 5 sweeps 5.5 blocks.
        assert_eq!(fall_reach(5), 5.5);
        assert_eq!(
            fall_box([10, 100, 10], 5),
            ([5.0, 100.0, 5.0], [16.0, 105.0, 16.0])
        );
        // The box holds a cow standing beside the trunk and not one eight blocks away:
        // the e2e geometry (one beside the felled oak, the control outside its reach).
        let (min, max) = fall_box([10, 100, 10], 5);
        assert!(
            min[0] <= 11.5 && 11.5 <= max[0],
            "a cow at the trunk's side"
        );
        assert!(18.5 > max[0], "a cow eight blocks away");
        // A taller trunk reaches further.
        assert!(fall_reach(6) > fall_reach(5));
    }

    #[test]
    fn the_jars_immune_entities_are_not_crushed() {
        // falling_tree_damage_immune lists the bee, the turtle and the allay.
        assert!(fall_immune("minecraft:bee"));
        assert!(fall_immune("minecraft:turtle"));
        assert!(fall_immune("minecraft:allay"));
        assert!(!fall_immune("minecraft:cow"));
    }

    #[test]
    fn a_bigger_fall_crushes_harder() {
        // woodVolume * fallSpeed * 3: no wood, no damage; every wood block adds the same.
        assert_eq!(crush_damage(0), 0.0);
        assert_eq!(crush_damage(1), 3.0);
        assert_eq!(crush_damage(5), 15.0);
        assert!(crush_damage(6) > crush_damage(5));
        // Upstream's `damage > 2` gate: one wood block hurts, none does not.
        assert!(!crushes(0));
        assert!(crushes(1));
    }

    #[test]
    fn a_chopped_tree_names_its_trunk_and_wood() {
        let mut tree = Tree::planted(&OAK, "minecraft:overworld", [10, 100, 10], 42);
        // A sapling has placed nothing: no trunk, no wood.
        assert_eq!(tree.trunk_height(), 0);
        assert_eq!(tree.wood_blocks(), 0);
        tree.sprout().expect("the oak sprouts");
        assert_eq!(
            tree.trunk_height(),
            1,
            "the sprout is the trunk's base cell"
        );
        assert_eq!(tree.wood_blocks(), 1);
        let plan = tree.plan();
        tree.steps_done = plan.len();
        assert_eq!(tree.trunk_height(), plan.trunk_height, "the trunk");
        // The wood is the branch cells, not the canopy: each branch step's blocks.
        let branch: u32 = plan
            .steps
            .iter()
            .filter(|step| step.kind == StepKind::Branch)
            .map(|step| step.blocks.len() as u32)
            .sum();
        assert_eq!(tree.wood_blocks(), branch);
        assert!(
            tree.wood_blocks() < tree.blocks_placed(),
            "the leaves are not wood"
        );
    }

    #[test]
    fn a_fall_plays_the_jars_own_sounds() {
        // Species.getFallingTreeStartSound/EndSound: over `bigTreeSoundThreshold` 20 the
        // big sounds, at or under it the medium ones (20 is medium, 21 big).
        assert_eq!(
            fall_start_sound(&OAK, 5),
            "dynamictrees:falling_tree_medium_start"
        );
        assert_eq!(
            fall_end_sound(&OAK, 5),
            "dynamictrees:falling_tree_medium_end"
        );
        assert_eq!(
            fall_start_sound(&OAK, 20),
            "dynamictrees:falling_tree_medium_start"
        );
        assert_eq!(
            fall_end_sound(&OAK, 20),
            "dynamictrees:falling_tree_medium_end"
        );
        assert_eq!(
            fall_start_sound(&OAK, 21),
            "dynamictrees:falling_tree_big_start"
        );
        assert_eq!(
            fall_end_sound(&OAK, 21),
            "dynamictrees:falling_tree_big_end"
        );
    }

    #[test]
    fn a_fungus_fall_has_its_own_sounds() {
        // NetherFungusSpecies overrides the sound choices: the crimson and the warped (and
        // their mega forms) always play the fungus set, whatever their volume.
        for species in [&CRIMSON, &WARPED, &MEGA_CRIMSON, &MEGA_WARPED] {
            assert_eq!(
                fall_start_sound(species, 5),
                "dynamictrees:falling_tree_fungus_start"
            );
            assert_eq!(
                fall_start_sound(species, 21),
                "dynamictrees:falling_tree_fungus_start"
            );
            assert_eq!(
                fall_end_sound(species, 5),
                "dynamictrees:falling_tree_fungus_end"
            );
        }
        // A woody species at the same volume plays the woody set.
        assert_ne!(fall_start_sound(&OAK, 21), fall_start_sound(&CRIMSON, 21));
    }

    #[test]
    fn a_falls_pitch_follows_its_volume() {
        // Species.getFallingTreePitch: big 25/volume, medium 10/(5 + 0.6*volume);
        // NetherFungusSpecies 1.5/(1 + 0.04*volume).
        assert!((fall_pitch(&OAK, 5) - 10.0 / 8.0).abs() < 1e-6);
        assert!((fall_pitch(&OAK, 21) - 25.0 / 21.0).abs() < 1e-6);
        assert!((fall_pitch(&CRIMSON, 5) - 1.5 / 1.2).abs() < 1e-6);
        // Every pitch is positive and finite: the play helper refuses a NaN or a negative.
        for volume in [0, 1, 5, 20, 21, 100] {
            for species in [&OAK, &CRIMSON] {
                let pitch = fall_pitch(species, volume);
                assert!(
                    pitch.is_finite() && pitch > 0.0,
                    "{} at {volume}: {pitch}",
                    species.id
                );
            }
        }
    }

    #[test]
    fn the_fall_sounds_are_the_jars_carried_events() {
        // assets/dynamictrees/sounds.json has exactly these eleven events, all falling-tree
        // ones; the package carries the file and its samples, so every id must resolve.
        assert_eq!(FALL_SOUNDS.len(), 11);
        for id in FALL_SOUNDS {
            assert!(id.starts_with("dynamictrees:falling_tree"), "{id}");
        }
        // The start and the end of every species at any volume are one of them.
        for species in SPECIES {
            for volume in [0, 5, 21] {
                assert!(FALL_SOUNDS.contains(&fall_start_sound(species, volume)));
                assert!(FALL_SOUNDS.contains(&fall_end_sound(species, volume)));
            }
        }
        assert!(FALL_SOUNDS.contains(&FALL_WATER_SOUND));
    }

    #[test]
    fn the_apple_fruit_is_the_jars_own() {
        // trees/dynamictrees/fruits/apple.json names item_stack apple; Fruit's defaults are
        // maxAge 3 on vanilla's AGE_3, and the jar's blockstate is dynamictrees:apple.
        assert_eq!(APPLE_FRUIT.block, "dynamictrees:apple");
        assert_eq!(APPLE_FRUIT.item, "minecraft:apple");
        assert_eq!(APPLE_FRUIT.max_age, 3);
        // One species bears a fruit: the apple oak (species/apple_oak.json "fruits": ["apple"]).
        let bearing: Vec<&str> = SPECIES
            .iter()
            .filter(|species| species.fruit.is_some())
            .map(|species| species.id)
            .collect();
        assert_eq!(bearing, ["apple_oak"]);
        assert_eq!(APPLE_OAK.fruit, Some(&APPLE_FRUIT));
    }

    #[test]
    fn a_fruit_ages_one_step_per_tick_and_stops_ripe() {
        // FruitBlock.doTick: under maxAge one age is added; at maxAge the mature action
        // runs (the apple's is a no-op, so it stays until it is harvested).
        assert_eq!(fruit_tick(0, true, 3, 0.0), FruitTick::Grow(1));
        assert_eq!(fruit_tick(1, true, 3, 0.0), FruitTick::Grow(2));
        assert_eq!(fruit_tick(2, true, 3, 0.0), FruitTick::Grow(3));
        assert_eq!(fruit_tick(3, true, 3, 0.0), FruitTick::Stay);
        // No tick ever names an age past the maximum.
        for age in 0..=3 {
            if let FruitTick::Grow(next) = fruit_tick(age, true, 3, 0.0) {
                assert!(next <= 3, "age {age} grew to {next}");
            }
        }
    }

    #[test]
    fn a_fruit_grows_only_when_its_roll_is_below_the_jars_chance() {
        // FruitBlock.tryGrow: random.nextFloat() < Fruit.growthChance (0.2).
        assert_eq!(FRUIT_GROWTH_CHANCE, 0.2);
        assert_eq!(fruit_tick(0, true, 3, 0.0), FruitTick::Grow(1));
        assert_eq!(fruit_tick(0, true, 3, 0.19), FruitTick::Grow(1));
        assert_eq!(fruit_tick(0, true, 3, 0.2), FruitTick::Stay);
        assert_eq!(fruit_tick(0, true, 3, 0.5), FruitTick::Stay);
        assert_eq!(fruit_tick(0, true, 3, 0.99), FruitTick::Stay);
        // A ripe fruit draws nothing: it stays whatever the roll.
        assert_eq!(fruit_tick(3, true, 3, 0.0), FruitTick::Stay);
    }

    #[test]
    fn a_fruit_with_no_support_is_dropped() {
        // FruitBlock.doTick: isSupported false -> drop, whatever the age and roll.
        for age in 0..=3 {
            assert_eq!(fruit_tick(age, false, 3, 0.0), FruitTick::Drop);
            assert_eq!(fruit_tick(age, false, 3, 0.99), FruitTick::Drop);
        }
    }

    /// A draw that counts its calls and answers `roll`.
    fn counted<'a>(draws: &'a mut u32, roll: f32) -> impl FnMut() -> f32 + 'a {
        move || {
            *draws += 1;
            roll
        }
    }

    #[test]
    fn the_harvest_agent_replaces_a_missing_fruit() {
        // HarvestSubstance forces the fruit feature's spawn attempt: an empty site gets a
        // fresh fruit, and the doTick has nothing to draw for.
        let mut draws = 0;
        assert_eq!(
            harvest(false, true, 0, 3, counted(&mut draws, 0.0)),
            Harvest::Place
        );
        assert_eq!(draws, 0, "an empty site needs no draw");
    }

    #[test]
    fn the_harvest_agent_ripens_a_fruit_with_its_forced_pulses() {
        // 133 forced doTicks: each passing roll adds one age, so a young fruit ripens.
        assert_eq!(harvest(true, true, 0, 3, || 0.0), Harvest::Age(3));
        assert_eq!(harvest(true, true, 1, 3, || 0.0), Harvest::Age(3));
        assert_eq!(harvest(true, true, 2, 3, || 0.0), Harvest::Age(3));
    }

    #[test]
    fn the_harvest_agent_drops_an_unsupported_fruit_without_drawing() {
        // doTick checks the support before tryGrow: an unsupported fruit is destroyed
        // with its drops and no random is drawn.
        let mut draws = 0;
        assert_eq!(
            harvest(true, false, 1, 3, counted(&mut draws, 0.0)),
            Harvest::Drop
        );
        assert_eq!(draws, 0, "an unsupported fruit is checked before the draw");
    }

    #[test]
    fn the_harvest_agent_leaves_a_ripe_fruit_and_draws_nothing() {
        let mut draws = 0;
        assert_eq!(
            harvest(true, true, 3, 3, counted(&mut draws, 0.0)),
            Harvest::Stay
        );
        assert_eq!(draws, 0, "a ripe fruit draws nothing");
    }

    #[test]
    fn a_harvest_burst_draws_every_pulse_until_the_fruit_is_ripe() {
        // A failed roll costs one pulse, not the effector: 133 pulses run when none passes.
        let mut draws = 0;
        assert_eq!(
            harvest(true, true, 0, 3, counted(&mut draws, 0.99)),
            Harvest::Stay
        );
        assert_eq!(draws, 133);
        // Each passing roll is one draw, and the age caps at 3 after three of them.
        let mut draws = 0;
        assert_eq!(
            harvest(true, true, 0, 3, counted(&mut draws, 0.0)),
            Harvest::Age(3)
        );
        assert_eq!(draws, 3);
        // The pulse budget is the jar's 1600-tick effector over 12-tick pulses.
        assert_eq!(harvest_growth_pulses(), 133);
        assert_eq!(HARVEST_DURATION / HARVEST_SPAWN_PULSE, 100);
    }

    #[test]
    fn a_fruit_hangs_under_leaves() {
        // isSupported: the block above a fruit is a LeavesBlock.
        assert!(fruit_supported("dynamictrees:apple_oak_leaves"));
        assert!(fruit_supported("minecraft:oak_leaves"));
        assert!(fruit_supported(JUNGLE.leaves));
        assert!(!fruit_supported(AIR));
        assert!(!fruit_supported(OAK.branch));
        assert!(!fruit_supported("minecraft:oak_log"));
    }

    #[test]
    fn a_fruit_is_harvested_only_ripe() {
        // FruitBlock.harvest drops only at the maximum age; a young fruit is left to grow.
        assert!(!harvestable(0, 3));
        assert!(!harvestable(2, 3));
        assert!(harvestable(3, 3));
    }

    #[test]
    fn the_coord_hash_is_the_jars_own() {
        // CoordUtils.coordHashCode(pos, 0) with its first factor triple (4111, 271, 3067),
        // int-wrapped and shifted: the pinned values are the Java formula's.
        assert_eq!(coord_hash_code([0, 0, 0], 0), 0);
        assert_eq!(coord_hash_code([1, 0, 0], 0), 2055);
        assert_eq!(coord_hash_code([8, 0, 0], 0), 16444);
        assert_eq!(coord_hash_code([16, 0, 0], 0), 32888);
        assert_eq!(coord_hash_code([32, 0, 0], 0), 240);
        // The gate is one position in four: (hash & 3) == 0.
        let passing = (0..1000)
            .filter(|x| (coord_hash_code([*x, 106, 21], 0) & 3) == 0)
            .count();
        assert_eq!(passing, 250);
    }

    #[test]
    fn the_place_chance_is_at_or_below() {
        // FruitGenFeature.shouldPlace: random.nextFloat() <= PLACE_CHANCE, and the default
        // chance is 1, so every draw passes it.
        assert_eq!(FRUIT_PLACE_CHANCE, 1.0);
        assert!(place_chance_passes(1.0, 1.0));
        assert!(place_chance_passes(0.25, 0.25));
        assert!(!place_chance_passes(0.5, 0.25));
        // The hash gate refuses whatever the draw; a passing hash keeps the draw's verdict.
        assert!(should_place_fruit([0, 0, 0], 0.999));
        assert!(!should_place_fruit([1, 0, 0], 0.0));
    }

    #[test]
    fn a_fruit_is_placed_only_at_a_passing_tip() {
        // [1,0,0] fails the hash gate; [0,0,0] and [8,0,0] pass it.
        assert_eq!(coord_hash_code([1, 0, 0], 0) & 3, 3);
        let sites = gated_fruit_sites(&[[0, 0, 0], [1, 0, 0], [8, 0, 0]], 7);
        assert_eq!(sites, vec![[0, 0, 0], [8, 0, 0]]);
    }

    #[test]
    fn a_fruit_plan_stops_at_the_jars_quantity() {
        // Multiples of 8 on the x axis all pass the first factor triple's gate; a plan keeps
        // only the jar's QUANTITY (4) of them.
        let tips: Vec<[i32; 3]> = (0..6).map(|k| [8 * k, 0, 0]).collect();
        assert!(tips.iter().all(|tip| (coord_hash_code(*tip, 0) & 3) == 0));
        assert_eq!(FRUIT_QUANTITY, 4);
        let sites = gated_fruit_sites(&tips, 1);
        assert_eq!(sites, vec![[0, 0, 0], [8, 0, 0], [16, 0, 0], [24, 0, 0]]);
    }

    #[test]
    fn the_apple_oak_s_plan_carries_every_passing_tip() {
        // Seed 4 at this base grows three branch tips; the jar's hash passes the first two
        // and refuses the third.
        let plan = Plan::new(&APPLE_OAK, [0, 70, 0], 4);
        assert_eq!(plan.tips, vec![[2, 74, 0], [0, 74, 2], [-2, 74, 0]]);
        let fruit = plan.fruit_sites();
        assert_eq!(fruit, vec![[2, 74, 0], [0, 74, 2]]);
        assert!(!fruit.contains(&[-2, 74, 0]));
    }

    #[test]
    fn the_apple_oak_s_plan_ends_with_its_fruit() {
        // FruitGenFeature hangs fruits in a grown tree's canopy; this port's plan places one
        // at every tip whose hash passes, after the canopy, as one step.
        let plan = Plan::new(&APPLE_OAK, [0, 70, 0], 7);
        let last = plan.steps.last().expect("a plan has steps");
        assert_eq!(last.kind, StepKind::Fruit);
        assert_eq!(last.blocks.len(), 2);
        // The fruit hangs under a leaf: the cell above it is one of the plan's leaf cells.
        let leaves: Vec<[i32; 3]> = plan
            .steps
            .iter()
            .filter(|step| step.kind == StepKind::Leaf)
            .flat_map(|step| step.blocks.clone())
            .collect();
        for site in &last.blocks {
            assert!(
                leaves.contains(&[site[0], site[1] + 1, site[2]]),
                "no leaf above the fruit at {site:?}"
            );
            // The canopy writes no leaf into a fruit's cell: the fruit takes that tip's ring
            // cell (the branch tip under it is the step's last write).
            assert!(
                leaves.iter().all(|cell| cell != site),
                "the canopy places a leaf in the fruit's cell {site:?}"
            );
        }
        // Exactly one fruit step.
        assert_eq!(
            plan.steps
                .iter()
                .filter(|step| step.kind == StepKind::Fruit)
                .count(),
            1
        );
        // A species without a fruit has no fruit step.
        assert!(
            Plan::new(&OAK, [0, 70, 0], 7)
                .steps
                .iter()
                .all(|step| step.kind != StepKind::Fruit)
        );
    }

    #[test]
    fn a_fruit_step_is_not_wood_and_not_the_trunk() {
        // The base's y matters: the jar's hash gate is y-dependent, and at some heights no
        // tip of any apple oak passes it (so there is no fruit step to read). This base is
        // one where seed 7's tips pass.
        let mut tree = Tree::planted(&APPLE_OAK, "minecraft:overworld", [0, 70, 0], 7);
        tree.sprout().expect("the apple oak sprouts");
        let plan = tree.plan();
        tree.steps_done = plan.len();
        let fruit = tree.fruit_site().expect("a mature apple oak has its fruit");
        assert!(tree.has_block(fruit));
        // The wood is the branch steps and the trunk is the base column: the fruit is neither.
        let branch: u32 = plan
            .steps
            .iter()
            .filter(|step| step.kind == StepKind::Branch)
            .map(|step| step.blocks.len() as u32)
            .sum();
        assert_eq!(tree.wood_blocks(), branch);
        assert_eq!(tree.trunk_height(), plan.trunk_height);
        // Before the fruit step is reached there is no site, and the oak never has one.
        let mut young = Tree::planted(&APPLE_OAK, "minecraft:overworld", [0, 70, 0], 7);
        assert_eq!(young.fruit_site(), None);
        young.sprout().expect("it sprouts");
        assert_eq!(young.fruit_site(), None);
        let mut oak = Tree::planted(&OAK, "minecraft:overworld", [0, 64, 0], 7);
        oak.sprout().expect("the oak sprouts");
        oak.steps_done = oak.plan().len();
        assert_eq!(oak.fruit_site(), None);
    }

    #[test]
    fn a_seed_drops_at_the_jars_fortune_table_chances() {
        // The leaves loot table's seed entry: table_bonus chances 0.015625, 0.03125,
        // 0.046875, 0.0625 for fortune 0..3.
        assert_eq!(seed_drop_chance(0), 0.015625);
        assert_eq!(seed_drop_chance(1), 0.03125);
        assert_eq!(seed_drop_chance(2), 0.046875);
        assert_eq!(seed_drop_chance(3), 0.0625);
        // Above the table the last chance stays (the jar has four entries).
        assert_eq!(seed_drop_chance(9), 0.0625);
    }

    #[test]
    fn a_fruiting_or_pod_species_drops_no_seeds_from_its_leaves() {
        assert!(should_drop_seeds(&OAK));
        assert!(should_drop_seeds(&BIRCH));
        // The apple oak's seed is in its fruit (`hasFruits` -> shouldDropSeeds false).
        assert!(!should_drop_seeds(&APPLE_OAK));
        // The jar's cocoa overrides `drop_seeds` to false (species/cocoa.json).
        assert!(!should_drop_seeds(&COCOA));
    }

    #[test]
    fn the_seasonal_condition_is_full_without_a_seasons_mod() {
        // No seasons mod is upstream's `NullSeasonProvider`: factor 1.0, so with the
        // default rate (1.0) and minimum (0.15) every roll under 1 passes.
        assert_eq!(seasonal_seed_drop_factor(), 1.0);
        assert!(seasonal_seed_drop_passes(0.0));
        assert!(seasonal_seed_drop_passes(0.999));
        assert!(!seasonal_seed_drop_passes(1.0));
    }

    #[test]
    fn a_leaves_roll_is_seeded_and_bounded() {
        let a = seed_drop_roll([10, 102, -7], 0x1234);
        assert_eq!(a, seed_drop_roll([10, 102, -7], 0x1234));
        assert!((0.0..1.0).contains(&a));
        assert_ne!(a, seed_drop_roll([10, 102, -6], 0x1234));
        assert_ne!(a, seed_drop_roll([10, 102, -7], 0x1235));
        for x in -4..=4 {
            for z in -4..=4 {
                let roll = seed_drop_roll([x, 100, z], 7);
                assert!((0.0..1.0).contains(&roll), "roll {roll} outside [0, 1)");
            }
        }
    }

    #[test]
    fn a_seed_drops_only_under_the_two_chances() {
        // The table bonus: under the fortune-0 chance passes, over it refuses.
        assert!(seed_drop_with_roll(&OAK, 0.01, 0.0, 0));
        assert!(!seed_drop_with_roll(&OAK, 0.02, 0.0, 0));
        // A fortune III tool raises the chance fourfold.
        assert!(seed_drop_with_roll(&OAK, 0.06, 0.0, 3));
        // The seasonal condition gates it too.
        assert!(!seed_drop_with_roll(&OAK, 0.01, 1.0, 0));
        // A fruiting species never drops one, whatever its rolls.
        assert!(!seed_drop_with_roll(&APPLE_OAK, 0.0, 0.0, 3));
    }

    #[test]
    fn a_tree_names_a_passing_and_a_refusing_leaves_cell() {
        // The roll is uniform, so a few seeds find an oak with one of each.
        let mut found = None;
        for seed in 0..64_u64 {
            let mut tree = Tree::planted(&OAK, "minecraft:overworld", [0, 64, 0], seed);
            tree.burgeon();
            while tree.pulse().is_some() {}
            if let (Some(pass), Some(refuse)) = tree.seed_drop_cells() {
                found = Some((tree, pass, refuse));
                break;
            }
        }
        let (tree, pass, refuse) = found.expect("one of 64 oaks has a passing leaves roll");
        let leaves = tree.leaves_cells();
        assert!(leaves.contains(&pass));
        assert!(leaves.contains(&refuse));
        assert!(seed_drop_passes(&OAK, pass, tree.seed, 0));
        assert!(!seed_drop_passes(&OAK, refuse, tree.seed, 0));
    }

    #[test]
    fn the_voluntary_seed_chance_is_the_jars_rate() {
        // rarity 1.0 * voluntarySeedDropRate 0.01 * min(seasonal 1.0 + minimum 0.0, 1.0).
        assert_eq!(voluntary_seed_drop_chance(), 0.01);
        assert!(voluntary_seed_drop_with_roll(0.0));
        assert!(voluntary_seed_drop_with_roll(0.009));
        // The test is strict: a roll exactly at the chance refuses.
        assert!(!voluntary_seed_drop_with_roll(0.01));
        assert!(!voluntary_seed_drop_with_roll(0.5));
    }

    #[test]
    fn a_voluntary_roll_is_seeded_and_bounded() {
        let a = voluntary_seed_drop_roll(0x1234, 5);
        assert_eq!(a, voluntary_seed_drop_roll(0x1234, 5));
        assert!((0.0..1.0).contains(&a));
        assert_ne!(a, voluntary_seed_drop_roll(0x1235, 5));
        assert_ne!(a, voluntary_seed_drop_roll(0x1234, 6));
        for pulse in 0..64 {
            let roll = voluntary_seed_drop_roll(7, pulse);
            assert!((0.0..1.0).contains(&roll), "roll {roll} outside [0, 1)");
        }
    }

    #[test]
    fn a_voluntary_seed_drops_only_under_its_chance() {
        // Seed 6's first pulses: 0 refuses, 3 passes (the top 24 bits of the hashed mix).
        assert_eq!(voluntary_seed_drop_roll(6, 0), 0.50170356);
        assert_eq!(voluntary_seed_drop_roll(6, 3), 0.005870998);
        assert!(!voluntary_seed_drop_passes(6, 0));
        assert!(voluntary_seed_drop_passes(6, 3));
    }

    #[test]
    fn a_voluntary_seed_lands_above_a_branch_end() {
        let mut tree = Tree::planted(&OAK, "minecraft:overworld", [0, 64, 0], 7);
        // No step placed yet: no branch end, so no drop site.
        assert_eq!(tree.voluntary_drop_at(), None);
        tree.burgeon();
        while tree.pulse().is_some() {}
        let ends = tree.branch_ends();
        assert!(!ends.is_empty(), "a grown oak has branch ends");
        let at = tree
            .voluntary_drop_at()
            .expect("a grown oak has a drop site");
        assert!(ends.contains(&[at[0], at[1] - 1, at[2]]));
        let (pass, refuse) = tree.voluntary_pulses();
        let pass = pass.expect("a pass within the search bound");
        let refuse = refuse.expect("a refusal within the search bound");
        assert!(pass >= tree.pulses && refuse >= tree.pulses);
        assert!(voluntary_seed_drop_passes(tree.seed, pass));
        assert!(!voluntary_seed_drop_passes(tree.seed, refuse));
        assert_eq!(tree.voluntary_drop(pass), Some(at));
        assert_eq!(tree.voluntary_drop(refuse), None);
    }

    #[test]
    fn a_mature_tree_names_its_next_voluntary_pulses() {
        // The e2e's voluntary oak, at the position where the harness plants it.
        let mut tree = Tree::planted(
            &OAK,
            "minecraft:overworld",
            [19, 102, -5],
            0x9daf_9f50_5557_e784,
        );
        tree.sprout().expect("the oak sprouts");
        // A refused growth gate also answers None, so the stage is the loop's state.
        for _ in 0..400 {
            if tree.stage() == Stage::Mature {
                break;
            }
            let _ = tree.pulse();
        }
        assert_eq!(tree.stage(), Stage::Mature);
        let (pass, refuse) = tree.voluntary_pulses();
        let pass = pass.expect("a pass within the search bound");
        let refuse = refuse.expect("a refusal within the search bound");
        // The harness waits for the refusal first, then the pass a few pulses later.
        assert_eq!(refuse, tree.pulses);
        assert!(pass > refuse);
        assert!(
            pass - tree.pulses <= 8,
            "the pass is {} pulses away",
            pass - tree.pulses
        );
    }

    #[test]
    fn a_branch_hydrates_the_leaves_beside_it() {
        // The jar's own documented example: 0x0514 is "5 @ 1 = 4".
        let mut neighbours = [NULL_CELL; SIDES];
        neighbours[WEST] = CellKit::Deciduous.branch_cell(PRIMARY_THICKNESS);
        assert_eq!(solve_hydro(CellKit::Deciduous, neighbours), 4);
        // Two leaves at 4 solve to 3 (0x0423 is tried before 0x0411).
        neighbours[WEST] = CellKit::Deciduous.leaves_cell(4);
        neighbours[EAST] = CellKit::Deciduous.leaves_cell(4);
        assert_eq!(solve_hydro(CellKit::Deciduous, neighbours), 3);
        // One leaves at 4 alone is 1.
        neighbours[EAST] = NULL_CELL;
        assert_eq!(solve_hydro(CellKit::Deciduous, neighbours), 1);
    }

    #[test]
    fn a_leaves_chain_loses_its_hydration_with_distance() {
        assert_eq!(leaf_hydro(CellKit::Deciduous, PRIMARY_THICKNESS, 0), 0);
        assert_eq!(leaf_hydro(CellKit::Deciduous, PRIMARY_THICKNESS, 1), 4);
        assert_eq!(leaf_hydro(CellKit::Deciduous, PRIMARY_THICKNESS, 2), 1);
        assert_eq!(leaf_hydro(CellKit::Deciduous, PRIMARY_THICKNESS, 3), 0);
        assert_eq!(leaf_hydro(CellKit::Deciduous, PRIMARY_THICKNESS, 9), 0);
    }

    #[test]
    fn each_kit_reaches_as_far_as_its_solver() {
        assert_eq!(leaf_reach(CellKit::Deciduous), 2);
        assert_eq!(leaf_reach(CellKit::Conifer), 2);
        assert_eq!(leaf_reach(CellKit::Acacia), 3);
        assert_eq!(leaf_reach(CellKit::DarkOak), 3);
        assert_eq!(leaf_reach(CellKit::Azalea), 2);
        // The fungus solver needs two neighbours at 7: a lone branch sustains one step.
        assert_eq!(leaf_reach(CellKit::NetherFungus), 1);
    }

    #[test]
    fn the_kit_is_each_species_leaves_properties() {
        // The oak's leaves properties name no kit: the deciduous default.
        assert_eq!(cell_kit_of(&OAK), CellKit::Deciduous);
        assert_eq!(cell_kit_of(&APPLE_OAK), CellKit::Deciduous);
        assert_eq!(cell_kit_of(&BIRCH), CellKit::Deciduous);
        assert_eq!(cell_kit_of(&SPRUCE), CellKit::Conifer);
        assert_eq!(cell_kit_of(&MEGA_SPRUCE), CellKit::Conifer);
        assert_eq!(cell_kit_of(&ACACIA), CellKit::Acacia);
        assert_eq!(cell_kit_of(&DARK_OAK), CellKit::DarkOak);
        assert_eq!(cell_kit_of(&AZALEA), CellKit::Azalea);
        assert_eq!(cell_kit_of(&CRIMSON), CellKit::NetherFungus);
        assert_eq!(cell_kit_of(&WARPED), CellKit::NetherFungus);
        assert_eq!(cell_kit_of(&MEGA_WARPED), CellKit::NetherFungus);
        // The readout's kit names are the jar's registry names.
        assert_eq!(cell_kit_of(&SPRUCE).name(), "conifer");
        assert_eq!(cell_kit_of(&OAK).name(), "deciduous");
    }

    #[test]
    fn a_leaves_cell_past_its_reach_decays() {
        let twig = |distance| {
            Some(NearestBranch {
                distance,
                radius: PRIMARY_THICKNESS,
            })
        };
        assert!(leaf_decays(CellKit::Deciduous, None));
        assert!(!leaf_decays(CellKit::Deciduous, twig(1)));
        assert!(!leaf_decays(CellKit::Deciduous, twig(2)));
        assert!(leaf_decays(CellKit::Deciduous, twig(3)));
        assert!(!leaf_decays(CellKit::Acacia, twig(3)));
        assert!(leaf_decays(CellKit::Acacia, twig(4)));
    }

    #[test]
    fn a_random_tick_ages_one_in_a_hundred_half_the_time() {
        // The growth gate is the jar's `>`: exactly 0.5 passes.
        assert!(leaf_random_tick(0.5, 0.005));
        assert!(!leaf_random_tick(0.51, 0.005));
        // The age chance is strict: exactly 0.01 does not age.
        assert!(!leaf_random_tick(0.2, 0.01));
        assert!(leaf_random_tick(0.2, 0.009));
    }

    #[test]
    fn a_cell_answers_each_side_from_its_own_map() {
        // The conifer leaves give nothing below, and the branch is strongest upward.
        assert_eq!(CellKit::Conifer.leaves_cell(4)[DOWN], 0);
        assert_eq!(CellKit::Conifer.leaves_cell(4)[UP], 4);
        assert_eq!(CellKit::Conifer.leaves_cell(4)[NORTH], 2);
        assert_eq!(
            CellKit::Acacia.branch_cell(PRIMARY_THICKNESS),
            [0, 3, 5, 5, 5, 5]
        );
        // A leaves above an acacia branch: the branch's top answers 3, so hydro 2.
        let mut neighbours = [NULL_CELL; SIDES];
        neighbours[DOWN] = CellKit::Acacia.branch_cell(PRIMARY_THICKNESS);
        assert_eq!(solve_hydro(CellKit::Acacia, neighbours), 2);
        // The nether fungus leaves only hydrate sideways at 6 and 7.
        assert_eq!(CellKit::NetherFungus.leaves_cell(5)[EAST], 0);
        assert_eq!(CellKit::NetherFungus.leaves_cell(6)[EAST], 6);
        assert_eq!(CellKit::NetherFungus.leaves_cell(7)[DOWN], 7);
    }

    #[test]
    fn a_branch_hydrates_leaves_only_as_a_twig() {
        // BasicBranchBlock.RADIUS is 1..=8; every basic kit answers from the primary
        // thickness only (`CellKits`: `radius == 1 ? branchCell : CellNull.NULL_CELL`).
        assert_eq!(CellKit::Deciduous.branch_cell(1), [5; SIDES]);
        assert_eq!(CellKit::Deciduous.branch_cell(2), NULL_CELL);
        assert_eq!(CellKit::Deciduous.branch_cell(8), NULL_CELL);
        assert_eq!(CellKit::Conifer.branch_cell(1), [2, 2, 3, 3, 3, 3]);
        assert_eq!(CellKit::Conifer.branch_cell(2), NULL_CELL);
        assert_eq!(CellKit::Acacia.branch_cell(1), [0, 3, 5, 5, 5, 5]);
        assert_eq!(CellKit::Acacia.branch_cell(4), NULL_CELL);
        assert_eq!(CellKit::DarkOak.branch_cell(1), [5; SIDES]);
        assert_eq!(CellKit::DarkOak.branch_cell(24), NULL_CELL);
        assert_eq!(CellKit::Azalea.branch_cell(1), [5; SIDES]);
        assert_eq!(CellKit::Azalea.branch_cell(3), NULL_CELL);
    }

    #[test]
    fn the_fungus_branch_cell_follows_its_radius_map() {
        // CellKits.NETHER_FUNGUS: radius 3 is the trunk (8), 1..=5 the thinner wart (2).
        assert_eq!(CellKit::NetherFungus.branch_cell(1), [2; SIDES]);
        assert_eq!(CellKit::NetherFungus.branch_cell(2), [2; SIDES]);
        assert_eq!(CellKit::NetherFungus.branch_cell(3), [8; SIDES]);
        assert_eq!(CellKit::NetherFungus.branch_cell(4), [2; SIDES]);
        assert_eq!(CellKit::NetherFungus.branch_cell(5), [2; SIDES]);
        assert_eq!(CellKit::NetherFungus.branch_cell(6), NULL_CELL);
    }

    #[test]
    fn a_thick_branch_hydrates_nothing() {
        // A twig beside the leaves is hydro 4; the same cell beside a thick branch is 0.
        assert_eq!(leaf_hydro(CellKit::Deciduous, 1, 1), 4);
        assert_eq!(leaf_hydro(CellKit::Deciduous, 2, 1), 0);
        assert_eq!(leaf_hydro(CellKit::Deciduous, 4, 1), 0);
        // A thick branch one step away hydrates nothing: the cell decays.
        let thick = Some(NearestBranch {
            distance: 1,
            radius: 4,
        });
        assert!(leaf_decays(CellKit::Deciduous, thick));
        // The fungus trunk (3) answers 8 and hydrates one step, as its thin wart does.
        assert_eq!(leaf_hydro(CellKit::NetherFungus, 3, 1), 7);
    }

    #[test]
    fn the_trunk_tapers_from_a_thick_base_to_a_twig() {
        let plan = Plan::new(&OAK, [0, 0, 0], 42);
        let trunk: Vec<u32> = plan
            .steps
            .iter()
            .take(plan.trunk_height as usize)
            .map(|step| step.radius)
            .collect();
        assert!(trunk[0] > 1, "the base is thick: {trunk:?}");
        assert_eq!(
            *trunk.last().expect("a trunk"),
            1,
            "the top is a twig: {trunk:?}"
        );
        assert!(
            trunk.windows(2).all(|pair| pair[1] <= pair[0]),
            "never thicker upward: {trunk:?}"
        );
        // An arm leaves the trunk at the secondary thickness and ends a twig.
        let arm: Vec<u32> = plan
            .steps
            .iter()
            .skip(plan.trunk_height as usize)
            .take(BRANCH_LENGTH as usize)
            .map(|step| step.radius)
            .collect();
        assert_eq!(arm, vec![2, 1]);
        // Leaves and fruit are not branches: their step carries the twig radius.
        assert!(
            plan.steps
                .iter()
                .filter(|step| step.kind != StepKind::Branch)
                .all(|step| step.radius == 1)
        );
    }

    #[test]
    fn the_radius_is_capped_by_the_family_maximum() {
        assert_eq!(branch_radius(1, 0.3, 1, 8), 1);
        assert_eq!(branch_radius(9, 0.3, 1, 8), 3);
        assert_eq!(branch_radius(13, 0.3, 1, 8), 3);
        assert_eq!(branch_radius(100, 0.3, 1, 8), 8);
        // A cell never shrinks below its own radius.
        assert_eq!(branch_radius(4, 0.0, 5, 8), 5);
    }

    #[test]
    fn every_branch_state_names_its_radius_even_at_the_primary_thickness() {
        // BranchBlock.RADIUS is written on every branch state, including radius 1:
        // a plain block id has no radius property to read back.
        assert_eq!(
            branch_state_name("dynamictrees:oak_branch", 1),
            "dynamictrees:oak_branch[radius=1]"
        );
        assert_eq!(
            branch_state_name("dynamictrees:mega_spruce_branch", 4),
            "dynamictrees:mega_spruce_branch[radius=4]"
        );
        assert_eq!(
            branch_state_name("dynamictrees:oak_branch", 24),
            "dynamictrees:oak_branch[radius=24]"
        );
    }

    #[test]
    fn every_species_names_its_family_s_max_branch_radius() {
        // trees/dynamictrees/families/<family>.json, max_branch_radius.
        assert_eq!(OAK.max_branch_radius, 8);
        assert_eq!(APPLE_OAK.max_branch_radius, 8);
        assert_eq!(AZALEA.max_branch_radius, 8);
        assert_eq!(BIRCH.max_branch_radius, 8);
        assert_eq!(ACACIA.max_branch_radius, 8);
        assert_eq!(CHERRY.max_branch_radius, 8);
        assert_eq!(MANGROVE.max_branch_radius, 8);
        assert_eq!(SPRUCE.max_branch_radius, 24);
        assert_eq!(MEGA_SPRUCE.max_branch_radius, 24);
        assert_eq!(DARK_OAK.max_branch_radius, 24);
        assert_eq!(JUNGLE.max_branch_radius, 24);
        assert_eq!(COCOA.max_branch_radius, 24);
        assert_eq!(CRIMSON.max_branch_radius, 24);
        assert_eq!(WARPED.max_branch_radius, 24);
        // A family at or under 8 uses the basic branch block (radius 1..=8), above it the
        // thick one (1..=24).
        assert_eq!(branch_radius_domain(&OAK), 8);
        assert_eq!(branch_radius_domain(&SPRUCE), 24);
        assert_eq!(branch_radius_domain(&DARK_OAK), 24);
    }
}
