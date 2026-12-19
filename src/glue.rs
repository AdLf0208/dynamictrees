//! The game-side glue: the sapling's Part, the acorn's Part, the growth tick, the world
//! record, the `/dynamictrees` readout and the undergrowth feature type.
//!
//! Every rule is [`crate::runtime`]'s; this module reads blocks, calls it and writes the
//! result back. The record is one file in the save's mod-data folder, so a relaunch resumes a
//! growing tree exactly where it stopped.

use std::sync::{Mutex, MutexGuard};

use mod_api::{
    BlockPart, BlockPos, BlockUpdateFlags, CanSurviveEvent, CommandArgumentValue, CommandSource,
    Compound, ConfigPath, DimensionKey, Flow, Host, HostBlockStates, HostSide, HostTransaction,
    Identifier, InteractionResult, IsBonemealSuccessEvent, IsValidBonemealTargetEvent, ItemPart,
    ItemPlace, ItemResource, LevelDimension, LevelHost, LevelRef, LevelSide, LevelWriteHost,
    PerformBonemealEvent, RandomTickEvent, Registrar, RunModCommandEvent, ServerHost, Tag, Text,
    UseOnEvent, WorldPhase,
};
use mod_api::{CraftingGrid, CraftingRecipeCodec, CraftingRecipeKind, ItemKey, ItemStack};

use crate::runtime::{self, Species, Step, StepKind, Tree};

/// The record's name inside `<save>/horizon-mod-data/dynamictrees/`.
const RECORD: &str = "trees.tsv";
/// How many trees `/dynamictrees list` prints.
const LIST_LIMIT: usize = 10;
/// The answer to a `/dynamictrees` usage this mod does not have.
const USAGE: &str = "usage: /dynamictrees info <pos> | list | createstaff <species>";

/// The write flags every placement uses: tell the neighbours and send it to the clients, as
/// a player's own placement does (`Block.UPDATE_ALL` without the neighbour-shape skip).
fn place_flags() -> BlockUpdateFlags {
    BlockUpdateFlags::NEIGHBORS | BlockUpdateFlags::CLIENTS
}

/// The session state: the loaded record and the pulse clock. `Hooks: Send + Sync`, so it is a
/// `Mutex`, and the macro boxes one `Default` instance for the session.
#[derive(Default)]
struct Core {
    /// The record has been read from the save (there is no world-open hook at this pin, so it
    /// is read at the first running tick).
    loaded: bool,
    /// Ticks since the record was loaded, for the pulse cadence.
    ticks: u64,
    /// Every growing or finished tree, in the order it was planted.
    trees: Vec<Tree>,
    /// The record differs from the file.
    dirty: bool,
    /// The last record write's failure, shown by `/dynamictrees list`.
    error: Option<String>,
}

static CORE: Mutex<Option<Core>> = Mutex::new(None);

fn core() -> MutexGuard<'static, Option<Core>> {
    CORE.lock().unwrap_or_else(|poisoned| poisoned.into_inner())
}

// ---------------------------------------------------------------------------
// Declarations
// ---------------------------------------------------------------------------

/// Attach each species' sapling Part to its sapling block and its seed Part to its seed item.
pub(crate) fn register(r: &mut dyn Registrar) {
    let sapling = r.block_key(runtime::OAK.sapling);
    r.block_part(sapling, SaplingPart(&runtime::OAK));
    let seed = r.item_key(runtime::OAK.seed);
    r.item_part(seed, SeedPart(&runtime::OAK));
    let sapling = r.block_key(runtime::BIRCH.sapling);
    r.block_part(sapling, SaplingPart(&runtime::BIRCH));
    let seed = r.item_key(runtime::BIRCH.seed);
    r.item_part(seed, SeedPart(&runtime::BIRCH));
    let sapling = r.block_key(runtime::ACACIA.sapling);
    r.block_part(sapling, SaplingPart(&runtime::ACACIA));
    let seed = r.item_key(runtime::ACACIA.seed);
    r.item_part(seed, SeedPart(&runtime::ACACIA));
    let sapling = r.block_key(runtime::CHERRY.sapling);
    r.block_part(sapling, SaplingPart(&runtime::CHERRY));
    let seed = r.item_key(runtime::CHERRY.seed);
    r.item_part(seed, SeedPart(&runtime::CHERRY));
    let sapling = r.block_key(runtime::SPRUCE.sapling);
    r.block_part(sapling, SaplingPart(&runtime::SPRUCE));
    let seed = r.item_key(runtime::SPRUCE.seed);
    r.item_part(seed, SeedPart(&runtime::SPRUCE));
    let sapling = r.block_key(runtime::DARK_OAK.sapling);
    r.block_part(sapling, SaplingPart(&runtime::DARK_OAK));
    let seed = r.item_key(runtime::DARK_OAK.seed);
    r.item_part(seed, SeedPart(&runtime::DARK_OAK));
    let sapling = r.block_key(runtime::JUNGLE.sapling);
    r.block_part(sapling, SaplingPart(&runtime::JUNGLE));
    let seed = r.item_key(runtime::JUNGLE.seed);
    r.item_part(seed, SeedPart(&runtime::JUNGLE));
    let sapling = r.block_key(runtime::MANGROVE.sapling);
    r.block_part(sapling, SaplingPart(&runtime::MANGROVE));
    let seed = r.item_key(runtime::MANGROVE.seed);
    r.item_part(seed, SeedPart(&runtime::MANGROVE));
    let sapling = r.block_key(runtime::CRIMSON.sapling);
    r.block_part(sapling, SaplingPart(&runtime::CRIMSON));
    let seed = r.item_key(runtime::CRIMSON.seed);
    r.item_part(seed, SeedPart(&runtime::CRIMSON));
    let sapling = r.block_key(runtime::WARPED.sapling);
    r.block_part(sapling, SaplingPart(&runtime::WARPED));
    let seed = r.item_key(runtime::WARPED.seed);
    r.item_part(seed, SeedPart(&runtime::WARPED));
    let sapling = r.block_key(runtime::AZALEA.sapling);
    r.block_part(sapling, SaplingPart(&runtime::AZALEA));
    let seed = r.item_key(runtime::AZALEA.seed);
    r.item_part(seed, SeedPart(&runtime::AZALEA));
    let sapling = r.block_key(runtime::APPLE_OAK.sapling);
    r.block_part(sapling, SaplingPart(&runtime::APPLE_OAK));
    let seed = r.item_key(runtime::APPLE_OAK.seed);
    r.item_part(seed, SeedPart(&runtime::APPLE_OAK));
    let sapling = r.block_key(runtime::COCOA.sapling);
    r.block_part(sapling, SaplingPart(&runtime::COCOA));
    let seed = r.item_key(runtime::COCOA.seed);
    r.item_part(seed, SeedPart(&runtime::COCOA));
    let sapling = r.block_key(runtime::SWAMP_OAK.sapling);
    r.block_part(sapling, SaplingPart(&runtime::SWAMP_OAK));
    let seed = r.item_key(runtime::SWAMP_OAK.seed);
    r.item_part(seed, SeedPart(&runtime::SWAMP_OAK));
    let sapling = r.block_key(runtime::TALL_BIRCH.sapling);
    r.block_part(sapling, SaplingPart(&runtime::TALL_BIRCH));
    let seed = r.item_key(runtime::TALL_BIRCH.seed);
    r.item_part(seed, SeedPart(&runtime::TALL_BIRCH));
    let sapling = r.block_key(runtime::MEGA_SPRUCE.sapling);
    r.block_part(sapling, SaplingPart(&runtime::MEGA_SPRUCE));
    let seed = r.item_key(runtime::MEGA_SPRUCE.seed);
    r.item_part(seed, SeedPart(&runtime::MEGA_SPRUCE));
    let sapling = r.block_key(runtime::MEGA_JUNGLE.sapling);
    r.block_part(sapling, SaplingPart(&runtime::MEGA_JUNGLE));
    let seed = r.item_key(runtime::MEGA_JUNGLE.seed);
    r.item_part(seed, SeedPart(&runtime::MEGA_JUNGLE));
    let sapling = r.block_key(runtime::MEGA_CRIMSON.sapling);
    r.block_part(sapling, SaplingPart(&runtime::MEGA_CRIMSON));
    let seed = r.item_key(runtime::MEGA_CRIMSON.seed);
    r.item_part(seed, SeedPart(&runtime::MEGA_CRIMSON));
    let sapling = r.block_key(runtime::MEGA_WARPED.sapling);
    r.block_part(sapling, SaplingPart(&runtime::MEGA_WARPED));
    let seed = r.item_key(runtime::MEGA_WARPED.seed);
    r.item_part(seed, SeedPart(&runtime::MEGA_WARPED));

    // The mega seed recipe: the jar's own data/dynamictrees/recipe/mega_seed.json names this
    // serializer, and the rule is code (upstream's MegaSeedRecipe).
    let mut pairs = Vec::new();
    for (base, mega) in runtime::MEGA_SEED_PAIRS {
        pairs.push((r.item_key(base), r.item_key(mega)));
    }
    r.register_crafting_recipe_serializer("mega_seed", MegaSeedKind { pairs });

    // The seed conversion: the jar's own data/dynamictrees/recipe/seed_conversion.json names
    // this serializer, and the rule is code (upstream's SeedConversionRecipe).
    let conversions: Vec<runtime::SeedConversion<ItemKey>> = runtime::SEED_CONVERSIONS
        .iter()
        .map(|conversion| runtime::SeedConversion {
            seed: r.item_key(conversion.seed),
            item: r.item_key(conversion.item),
            seed_to_sapling: conversion.seed_to_sapling,
            sapling_to_seed: conversion.sapling_to_seed,
        })
        .collect();
    let bucket = r.item_key(runtime::DIRT_BUCKET);
    r.register_crafting_recipe_serializer(
        "seed_conversion",
        SeedConversionKind {
            bucket,
            conversions,
        },
    );

    // The dirt bucket's own right-click empties it (upstream's DirtBucket.use).
    let empty_bucket = r.item_key("minecraft:bucket");
    r.item_part(bucket, DirtBucketPart { empty_bucket });

    // The Woodland Staff: copy a tree's state, paste it on soil (upstream's Staff.useOn).
    let staff = r.item_key(runtime::STAFF);
    r.item_part(staff, StaffPart);

    // The dendro potions: one item, the agent in its custom data (upstream's
    // DendroPotion and its DendroPotionType).
    let potion = r.item_key(runtime::DENDRO_POTION);
    r.item_part(potion, DendroPotionPart);

    // The undergrowth feature: upstream's UndergrowthGenFeature is a post-generation
    // sub-feature of its tree worldgen, which this port does not have, so the tiny trees
    // are a feature type of this port instead (`dynamictrees:undergrowth`), and the jar's
    // two undergrowth species are its config values.
    let mut species = Vec::new();
    for entry in runtime::UNDERGROWTH {
        let id = entry.id;
        let branch = r.block_key(entry.branch);
        let leaves = r.block_key(entry.leaves);
        species.push(UndergrowthKeys { id, branch, leaves });
    }
    let mut soils = Vec::new();
    for soil in runtime::DIRT_LIKE
        .iter()
        .chain(runtime::ROOTY_BLOCKS.iter())
    {
        if runtime::is_acceptable_soil(soil) {
            soils.push(r.block_key(soil));
        }
    }
    let field = mod_api::DatapackField::required(
        runtime::UNDERGROWTH_CONFIG,
        mod_api::DatapackFieldKind::Text { max_len: 32 },
    );
    let feature = UndergrowthFeature {
        species,
        soils: soils.clone(),
    };
    r.register_feature_type("undergrowth", vec![field], feature);

    // The huge mushroom undergrowth: upstream's HugeMushroomUndergrowthGenFeature is the dark
    // oak's post-generation mushroom decoration, which has no worldgen host here either, so
    // one huge mushroom is a feature type of this port
    // (`dynamictrees:huge_mushroom_undergrowth`).
    let brown = r.block_key("minecraft:brown_mushroom_block");
    let red = r.block_key("minecraft:red_mushroom_block");
    let stem = r.block_key("minecraft:mushroom_stem");
    let field = mod_api::DatapackField::with_default(
        runtime::MUSHROOM_HEIGHT_CONFIG,
        mod_api::DatapackFieldKind::Int { min: 0, max: 32 },
        mod_api::DatapackValue::Int(0),
    );
    let feature = HugeMushroomFeature {
        soils,
        brown,
        red,
        stem,
    };
    r.register_feature_type("huge_mushroom_undergrowth", vec![field], feature);
}

// ---------------------------------------------------------------------------
// The saplings
// ---------------------------------------------------------------------------

/// A species' sapling behaviour: upstream's `DynamicSaplingBlock`, on the `minecraft:poppy`
/// template (a plant on soil with no growth and no bone meal of its own — see `notes.md`).
struct SaplingPart(&'static Species);

#[mod_api::horizon_part]
impl BlockPart for SaplingPart {
    /// Upstream's `randomTick`: grow into the tree when the sapling can, else leave the block
    /// to its template. `Flow::Cancel` sets the hook's `handled`, so a sprouted sapling does
    /// not also take its template's random tick.
    fn random_tick(&self, level: &mut dyn LevelWriteHost, event: &mut RandomTickEvent) -> Flow {
        if sprout(self.0, level, event.dimension, pos_of(event.pos)) {
            Flow::Cancel
        } else {
            Flow::Continue
        }
    }

    /// Upstream's `canSaplingStay`: an acceptable soil below, air above, and no branch or
    /// sapling beside it.
    fn can_survive(&self, level: &dyn LevelHost, event: &mut CanSurviveEvent) -> Option<bool> {
        let pos = pos_of(event.pos);
        let beside = neighbours(level, pos);
        let beside: Vec<&str> = beside.iter().map(String::as_str).collect();
        Some(runtime::can_stay(
            &block_id(level, [pos[0], pos[1] - 1, pos[2]]),
            &block_id(level, [pos[0], pos[1] + 1, pos[2]]),
            &beside,
        ))
    }

    /// Upstream's `isValidBonemealTarget`: a meal is only a target where the tree can actually
    /// grow, and only the server grows it (the client answers no, so it predicts nothing).
    fn is_valid_bonemeal_target(
        &self,
        level: LevelSide<'_>,
        event: &mut IsValidBonemealTargetEvent,
    ) -> Option<bool> {
        let (level, server): (&dyn LevelHost, bool) = match level {
            LevelSide::Server(level) => (level, true),
            LevelSide::Client(level) => (level, false),
        };
        let pos = pos_of(event.pos);
        let can = runtime::can_sprout(
            &block_id(level, [pos[0], pos[1] - 1, pos[2]]),
            &block_id(level, [pos[0], pos[1] + 1, pos[2]]),
        );
        Some(can && server)
    }

    /// Upstream's `isBonemealSuccess` is always true for a target sapling.
    fn is_bonemeal_success(
        &self,
        _level: &mut dyn mod_api::LevelRandomHost,
        event: &mut IsBonemealSuccessEvent,
    ) {
        event.success = true;
    }

    /// Upstream's `performBonemeal`: grow into the tree (the meal is spent either way).
    fn perform_bonemeal(&self, level: &mut dyn LevelWriteHost, event: &mut PerformBonemealEvent) {
        sprout(self.0, level, event.dimension, pos_of(event.pos));
    }
}

// ---------------------------------------------------------------------------
// The seeds
// ---------------------------------------------------------------------------

/// A species' seed behaviour: upstream's `Seed.onItemUsePlantSeed` — the top face only, the
/// cell above the clicked block, and the sapling's own placement rule.
struct SeedPart(&'static Species);

#[mod_api::horizon_part]
impl ItemPart for SeedPart {
    fn use_on(&self, host: HostSide<'_>, event: &mut UseOnEvent<'_>) -> Option<InteractionResult> {
        let HostSide::Server(host) = host else {
            return None;
        };
        // The top face only: `[0, 1, 0]` is vanilla's `Direction.UP`.
        if event.face != [0, 1, 0] {
            return None;
        }
        let level = host.player(event.player)?.level(host)?;
        let soil = block_in(host, level, event.pos);
        let target = [event.pos[0], event.pos[1] + 1, event.pos[2]];
        let target_id = block_in(host, level, target);
        let above = block_in(host, level, [target[0], target[1] + 1, target[2]]);
        let beside = neighbours_in(host, level, target);
        let beside: Vec<&str> = beside.iter().map(String::as_str).collect();
        if !runtime::can_plant(&soil, &target_id, &above, &beside) {
            return None;
        }
        let state = host.block_state_id(self.0.sapling)?;
        if !matches!(
            level.set_block(host, target, state, place_flags()),
            Ok(true)
        ) {
            return None;
        }
        spend_one(host, event);
        Some(InteractionResult::SuccessServer)
    }
}

/// Take one seed out of the clicking hand (`ItemPlace::PlayerHand` is the engine's own move,
/// so a creative hand gives it without losing it and the client is told).
fn spend_one(host: &mut dyn ServerHost, event: &UseOnEvent<'_>) {
    let resource = ItemResource::of(event.stack);
    let place = ItemPlace::PlayerHand {
        player: event.player,
        hand: event.hand,
    };
    let _ = host.transaction(|host, tx| Ok::<u32, ()>(place.extract(host, tx, &resource, 1)));
}

// ---------------------------------------------------------------------------
// The mega seed recipe
// ---------------------------------------------------------------------------

/// Upstream's `MegaSeedRecipe` (`dynamictrees:mega_seed`, a `CustomRecipe`): exactly four
/// non-empty grid cells, every one the same pre-mega species' seed, and that species has a
/// mega variant. The output is the mega species' seed, one.
struct MegaSeedKind {
    /// `(pre-mega seed, mega seed)` item keys, resolved once at registration.
    pairs: Vec<(ItemKey, ItemKey)>,
}

impl MegaSeedKind {
    /// The mega seed the grid crafts, if it is this recipe's: the port's own
    /// [`runtime::four_of_one`] rule over the filled cells, then the pair for that seed.
    fn mega_seed(&self, grid: &CraftingGrid) -> Option<ItemKey> {
        let mut cells = Vec::new();
        for cell in &grid.cells {
            cells.push(cell.as_ref().map(ItemStack::item));
        }
        let seed = runtime::four_of_one(&cells)?;
        let pair = self.pairs.iter().find(|(base, _)| *base == seed)?;
        Some(pair.1)
    }
}

impl CraftingRecipeKind for MegaSeedKind {
    /// The recipe carries no data of its own: the jar's file is only its type.
    type Value = ();

    /// A unit value still needs an explicit codec, as every mod recipe kind does.
    fn codec(&self) -> Option<CraftingRecipeCodec<()>> {
        Some(CraftingRecipeCodec::wire())
    }

    /// The JSON with its type removed: only the jar's empty object (or a category).
    fn decode(&self, json: &str) -> Result<(), String> {
        runtime::mega_seed_recipe_fields(json)
    }

    /// What the client is told: the same empty object, decoded by the same rule.
    fn write(&self, _: &()) -> Result<String, String> {
        Ok("{}".to_owned())
    }

    /// Four cells of one pre-mega seed, and that species has a mega variant.
    fn matches(&self, _: &(), grid: CraftingGrid) -> bool {
        self.mega_seed(&grid).is_some()
    }

    /// The mega species' seed, one.
    fn assemble(&self, _: &(), grid: CraftingGrid) -> Option<ItemStack> {
        Some(ItemStack::of(self.mega_seed(&grid)?))
    }
}

// ---------------------------------------------------------------------------
// The seed conversion
// ---------------------------------------------------------------------------

/// Upstream's `SeedConversionRecipe` (`dynamictrees:seed_conversion`, a `CustomRecipe`): two
/// filled cells, one the dirt bucket and the other a seed or primitive item of the table,
/// make the other's counterpart. The bucket is the dirt bucket's own crafting remainder.
struct SeedConversionKind {
    /// The dirt bucket, resolved once at registration.
    bucket: ItemKey,
    /// Each conversion's resolved keys, in `runtime::SEED_CONVERSIONS` order.
    conversions: Vec<runtime::SeedConversion<ItemKey>>,
}

impl SeedConversionKind {
    /// The grid's filled cells as the runtime rule reads them: what the craft makes, if any.
    fn result(&self, grid: &CraftingGrid) -> Option<ItemKey> {
        let mut cells = Vec::new();
        for cell in &grid.cells {
            cells.push(cell.as_ref().map(ItemStack::item));
        }
        runtime::seed_conversion_result(&cells, self.bucket, &self.conversions)
    }
}

impl CraftingRecipeKind for SeedConversionKind {
    /// The recipe carries no data of its own: the jar's file is only its type.
    type Value = ();

    /// A unit value still needs an explicit codec, as every mod recipe kind does.
    fn codec(&self) -> Option<CraftingRecipeCodec<()>> {
        Some(CraftingRecipeCodec::wire())
    }

    /// The JSON with its type removed: only the jar's empty object (or a category).
    fn decode(&self, json: &str) -> Result<(), String> {
        runtime::seed_conversion_recipe_fields(json)
    }

    /// What the client is told: the same empty object, decoded by the same rule.
    fn write(&self, _: &()) -> Result<String, String> {
        Ok("{}".to_owned())
    }

    /// One dirt bucket and one convertible item.
    fn matches(&self, _: &(), grid: CraftingGrid) -> bool {
        self.result(&grid).is_some()
    }

    /// The converted item, one.
    fn assemble(&self, _: &(), grid: CraftingGrid) -> Option<ItemStack> {
        Some(ItemStack::of(self.result(&grid)?))
    }
}

// ---------------------------------------------------------------------------
// The dirt bucket
// ---------------------------------------------------------------------------

/// The dirt bucket's right-click: upstream's `DirtBucket.use` drops its dirt into the
/// clicked block (or the neighbour its face points into) and leaves an empty bucket; a
/// creative hand keeps it instead.
struct DirtBucketPart {
    /// The empty bucket the dirt bucket becomes.
    empty_bucket: ItemKey,
}

#[mod_api::horizon_part]
impl ItemPart for DirtBucketPart {
    fn use_on(&self, host: HostSide<'_>, event: &mut UseOnEvent<'_>) -> Option<InteractionResult> {
        let HostSide::Server(host) = host else {
            return None;
        };
        let level = host.player(event.player)?.level(host)?;
        let clicked = level.block_state(host, event.pos)?;
        let replaceable = host.block_states().replaceable(clicked) == Some(true);
        let target = runtime::dirt_bucket_target(event.pos, event.face, replaceable);
        let state = level.block_state(host, target)?;
        if host.block_states().replaceable(state) != Some(true) {
            return None;
        }
        let dirt = host.block_state_id("minecraft:dirt")?;
        if !matches!(level.set_block(host, target, dirt, place_flags()), Ok(true)) {
            return None;
        }
        // A creative hand keeps the dirt bucket (upstream returns the same stack); a
        // survival hand trades it for an empty bucket, as its crafting remainder does.
        let creative = host
            .player(event.player)
            .and_then(|player| player.has_infinite_materials(host))
            == Some(true);
        if !creative {
            let place = ItemPlace::PlayerHand {
                player: event.player,
                hand: event.hand,
            };
            let bucket = ItemResource::of(&ItemStack::of(self.empty_bucket));
            let _ =
                host.transaction(|host, tx| Ok::<u32, ()>(place.exchange(host, tx, &bucket, 1)));
        }
        Some(InteractionResult::SuccessServer)
    }
}

// ---------------------------------------------------------------------------
// The Woodland Staff
// ---------------------------------------------------------------------------

/// The Woodland Staff's right-click: upstream's `Staff.useOn`. Clicked on one of a tree's
/// blocks it copies that tree's state into the staff; clicked on a soil it pastes the copied
/// state as a tree (or a sapling, for a sapling code).
struct StaffPart;

#[mod_api::horizon_part]
impl ItemPart for StaffPart {
    fn use_on(&self, host: HostSide<'_>, event: &mut UseOnEvent<'_>) -> Option<InteractionResult> {
        let HostSide::Server(host) = host else {
            return None;
        };
        let player = host.player(event.player)?;
        let level = player.level(host)?;
        let dimension = level.dimension_id().to_owned();
        // Copy: the clicked block belongs to a recorded tree.
        if let Some(tree) = tree_at(&dimension, event.pos) {
            let code = runtime::StaffCode::of(&tree);
            // Upstream's shift-click sets the species and keeps the code.
            let code = if player.entity().is_shift_key_down(host) == Some(true) {
                code.with_species(tree.species)
            } else {
                code
            };
            set_staff_code(host, event, code);
            return Some(InteractionResult::SuccessServer);
        }
        // Paste: the clicked block is a soil the code's species accepts.
        if paste(host, event) {
            return Some(InteractionResult::SuccessServer);
        }
        // Upstream answers FAIL: a staff click never falls through to the block.
        Some(InteractionResult::Fail)
    }
}

/// The recorded tree `pos` is one of the placed blocks of, in `dimension`.
fn tree_at(dimension: &str, pos: [i32; 3]) -> Option<Tree> {
    let guard = core();
    let state = guard.as_ref()?;
    // The chain, not a loop: `manual_find` is a default clippy lint.
    state
        .trees
        .iter()
        .find(|tree| tree.dimension == dimension && tree.has_block(pos))
        .cloned()
}

/// The `minecraft:custom_data` component of `stack`, if it carries one.
fn custom_data(stack: &ItemStack) -> Option<&Tag> {
    stack
        .components()
        .and_then(|components| components.as_nbt().get(&"minecraft:custom_data".into()))
}

/// The code the held staff carries: its custom-data row, else upstream's default (an oak
/// sapling).
fn staff_code(stack: &ItemStack) -> runtime::StaffCode {
    let fallback = runtime::StaffCode::sapling(&runtime::OAK);
    let Some(data) = custom_data(stack) else {
        return fallback;
    };
    let Some(Tag::String(row)) = data.get(runtime::STAFF_CODE) else {
        return fallback;
    };
    runtime::StaffCode::parse(&row.to_string_lossy()).unwrap_or(fallback)
}

/// The component patch that writes `code` into a stack's custom data, keeping any other
/// custom data it carries.
fn staff_patch(stack: &ItemStack, code: runtime::StaffCode) -> Compound {
    let mut data = match custom_data(stack) {
        Some(Tag::Compound(data)) => data.clone(),
        _ => Compound::new(),
    };
    data.insert(
        runtime::STAFF_CODE.into(),
        Tag::String(code.row().as_str().into()),
    );
    Compound::from([("minecraft:custom_data".into(), Tag::Compound(data))])
}

/// Write `code` into the held staff, in place: the same item and count, new components.
fn set_staff_code(host: &mut dyn ServerHost, event: &UseOnEvent<'_>, code: runtime::StaffCode) {
    let patch = staff_patch(event.stack, code);
    let place = ItemPlace::PlayerHand {
        player: event.player,
        hand: event.hand,
    };
    let _ = host.transaction(|host, tx| {
        Ok::<bool, ()>(place.edit(host, tx, |stack| {
            let _ = stack.apply_components(&patch);
        }))
    });
}

/// Paste the held staff's code on the clicked soil: a sapling for a sapling code, else the
/// copied plan placed up to its step and recorded. `false` when the click is not a paste.
fn paste(host: &mut dyn ServerHost, event: &UseOnEvent<'_>) -> bool {
    let Some(level) = host
        .player(event.player)
        .and_then(|player| player.level(host))
    else {
        return false;
    };
    let soil = block_in(host, level, event.pos);
    if !runtime::is_acceptable_soil(&soil) {
        return false;
    }
    let code = staff_code(event.stack);
    let base = [event.pos[0], event.pos[1] + 1, event.pos[2]];
    let dimension = level.dimension_id().to_owned();
    if code.pastes_sapling() {
        let target = block_in(host, level, base);
        let above = block_in(host, level, [base[0], base[1] + 1, base[2]]);
        let beside = neighbours_in(host, level, base);
        let beside: Vec<&str> = beside.iter().map(String::as_str).collect();
        if !runtime::can_plant(&soil, &target, &above, &beside) {
            return false;
        }
        let Some(state) = host.block_state_id(code.species.sapling) else {
            return false;
        };
        if !matches!(level.set_block(host, base, state, place_flags()), Ok(true)) {
            return false;
        }
    } else {
        // One tree per base, as a sprouted sapling is one tree.
        if tree_at(&dimension, base).is_some() {
            return false;
        }
        let tree = code.pasted(dimension, base);
        let plan = tree.plan();
        for step in plan.steps.iter().take(code.steps as usize) {
            if !place_in(host, level, code.species, step) {
                return false;
            }
        }
        // The paste roots the soil under it, as the sapling's sprout does.
        if let Some(rooty) = runtime::rooty_soil(&soil).filter(|rooty| *rooty != soil)
            && let Some(state) = host.block_state_id(rooty)
        {
            let _ = level.set_block(host, event.pos, state, place_flags());
        }
        let mut guard = core();
        let state = guard.get_or_insert_with(Core::default);
        state.trees.push(tree);
        state.dirty = true;
    }
    // Upstream shrinks the staff once (a creative hand keeps it).
    spend_one(host, event);
    true
}

// ---------------------------------------------------------------------------
// The dendro potions
// ---------------------------------------------------------------------------

/// The ingredients of the agent brewing recipes (the jar's `DendroPotionType` reagents
/// that have one: the harvest agent is inactive).
const AGENT_INGREDIENTS: [&str; 3] = [
    "minecraft:slime_ball",
    "minecraft:brown_mushroom",
    "minecraft:bone_block",
];

/// The item key of `id`, if the item is registered.
fn item_key(host: &mut dyn ServerHost, id: &str) -> Option<ItemKey> {
    Identifier::parse(id).ok().and_then(|id| host.item_key(&id))
}

/// The dendro potion's right-click: upstream's `DendroPotion` substance, applied through
/// `Species.onTreeActivated` to the tree the clicked block belongs to. Depletion empties the
/// soil (and is refused on a dry one, so the potion is not consumed), mega re-species it,
/// burgeoning fills it and forces pulses until it is dry, and the biochar base and the
/// harvest agent (no fruit model) do nothing.
struct DendroPotionPart;

#[mod_api::horizon_part]
impl ItemPart for DendroPotionPart {
    fn use_on(&self, host: HostSide<'_>, event: &mut UseOnEvent<'_>) -> Option<InteractionResult> {
        let HostSide::Server(host) = host else {
            return None;
        };
        let agent = runtime::Agent::from_index(potion_index(event.stack));
        let level = host.player(event.player)?.level(host)?;
        let dimension = level.dimension_id().to_owned();
        let applied = match agent {
            // Biochar has no substance (upstream returns null), and the harvest
            // agent only acts on fruit, which this port does not model.
            runtime::Agent::Biochar | runtime::Agent::Harvest => false,
            runtime::Agent::Depletion => {
                update_tree(&dimension, event.pos, |tree| tree.deplete(15)).unwrap_or(false)
            }
            runtime::Agent::Burgeoning => {
                update_tree(&dimension, event.pos, |tree| tree.burgeon()).is_some()
            }
            runtime::Agent::Mega => {
                let tree = tree_at(&dimension, event.pos)?;
                let species = runtime::mega_species(tree.species)?;
                let state = host.block_state_id(species.branch)?;
                if !matches!(
                    level.set_block(host, tree.base, state, place_flags()),
                    Ok(true)
                ) {
                    return None;
                }
                update_tree(&dimension, event.pos, |tree| {
                    let _ = tree.mega();
                })
                .is_some()
            }
        };
        if !applied {
            return None;
        }
        // Upstream's consumePlayerItem: a survival hand gets the Emptiable's container.
        empty_potion(host, event);
        Some(InteractionResult::SuccessServer)
    }
}

/// The agent index a dendro potion carries (upstream's `potion_index` component as this
/// port's custom data), 0 - the biochar base - when it has none or it is unreadable.
fn potion_index(stack: &ItemStack) -> i64 {
    let Some(data) = custom_data(stack) else {
        return 0;
    };
    match data.get(runtime::POTION_INDEX) {
        Some(Tag::Int(value)) => i64::from(*value),
        Some(Tag::Byte(value)) => i64::from(*value),
        Some(Tag::Short(value)) => i64::from(*value),
        Some(Tag::Long(value)) => *value,
        _ => 0,
    }
}

/// Apply `change` to the recorded tree one of whose blocks is at `pos`, returning what the
/// change returned: `None` when no tree is there. The record is marked dirty, so the next
/// tick writes it.
fn update_tree<T>(
    dimension: &str,
    pos: [i32; 3],
    change: impl FnOnce(&mut Tree) -> T,
) -> Option<T> {
    let mut guard = core();
    let state = guard.as_mut()?;
    let tree = state
        .trees
        .iter_mut()
        .find(|tree| tree.dimension == dimension && tree.has_block(pos))?;
    let result = change(tree);
    state.dirty = true;
    Some(result)
}

/// Spend the clicked potion as upstream does: a survival hand holds a glass bottle
/// afterwards (the `Emptiable` container), a creative hand keeps the potion.
fn empty_potion(host: &mut dyn ServerHost, event: &UseOnEvent<'_>) {
    let creative = host
        .player(event.player)
        .and_then(|player| player.has_infinite_materials(host))
        == Some(true);
    if creative {
        return;
    }
    let Some(bottle) = item_key(host, "minecraft:glass_bottle") else {
        return;
    };
    let place = ItemPlace::PlayerHand {
        player: event.player,
        hand: event.hand,
    };
    let bottle = ItemResource::of(&ItemStack::of(bottle));
    let _ = host.transaction(|host, tx| Ok::<u32, ()>(place.exchange(host, tx, &bottle, 1)));
}

/// The brewing stand's pre-brew hook: the jar's agent recipes take the biochar base only
/// (`DendroBrewingRecipe` compares the item and its components), while the pin's data
/// brewing recipe matches the potion item alone, so an agent brew whose dendro bottles are
/// not all the biochar base is refused: the stand keeps its slots and its ingredient.
pub(crate) fn potion_brew_pre(
    host: &mut dyn ServerHost,
    event: &mut mod_api::PotionBrewPreEvent<'_>,
) -> Flow {
    let Some(ingredient) = event.stacks[3].as_ref().map(ItemStack::item) else {
        return Flow::Continue;
    };
    let mut is_agent = false;
    for id in AGENT_INGREDIENTS {
        is_agent |= item_key(host, id) == Some(ingredient);
    }
    if !is_agent {
        return Flow::Continue;
    }
    let Some(potion) = item_key(host, runtime::DENDRO_POTION) else {
        return Flow::Continue;
    };
    let mut any = false;
    let mut wrong = false;
    for stack in event.stacks[..3].iter().flatten() {
        if stack.item() == potion {
            any = true;
            wrong |= potion_index(stack) != 0;
        }
    }
    if any && wrong {
        Flow::Cancel
    } else {
        Flow::Continue
    }
}

// ---------------------------------------------------------------------------
// The undergrowth feature
// ---------------------------------------------------------------------------

/// One undergrowth species' content keys, resolved once at registration.
struct UndergrowthKeys {
    /// The species id the feature's config names (`oak_undergrowth`).
    id: &'static str,
    /// Its family's trunk/branch block key.
    branch: mod_api::BlockKey,
    /// Its own leaves block key.
    leaves: mod_api::BlockKey,
}

/// Upstream's `UndergrowthGenFeature` has no host here: it is a post-generation
/// sub-feature of the mod's own tree worldgen, and this port replaces worldgen. The
/// tiny trees are carried as a named feature type instead, `dynamictrees:undergrowth`:
/// a feature file `{"type": "dynamictrees:undergrowth", "species": "oak_undergrowth"}`
/// places one bush on an acceptable soil, and `/place feature` or a biome step can
/// name it.
struct UndergrowthFeature {
    /// The species it can place, by config id.
    species: Vec<UndergrowthKeys>,
    /// Every soil an undergrowth tree accepts, resolved once from the port's own
    /// `dirt_like` rule (the jar's `acceptable_soils`).
    soils: Vec<mod_api::BlockKey>,
}

impl UndergrowthFeature {
    /// The branch and leaves keys of the species named `id`, if it is one of the port's.
    fn keys(&self, id: &str) -> Option<(mod_api::BlockKey, mod_api::BlockKey)> {
        for entry in &self.species {
            if entry.id == id {
                return Some((entry.branch, entry.leaves));
            }
        }
        None
    }
}

impl mod_api::FeatureType for UndergrowthFeature {
    /// Place one tiny tree at `origin` (the first air cell above the soil): one trunk
    /// and a five-leaf cap. Nothing is written unless the soil below is acceptable and
    /// every cell is air, so the placement is all-or-nothing like a generated tree.
    fn place(
        &self,
        context: &mut dyn mod_api::FeatureContext,
        origin: [i32; 3],
    ) -> Result<bool, mod_api::FeatureError> {
        let config = context.config();
        let species = config.get(runtime::UNDERGROWTH_CONFIG);
        let Some(mod_api::DatapackValue::Text(id)) = species else {
            return Ok(false);
        };
        let Some((branch, leaves)) = self.keys(id) else {
            return Ok(false);
        };
        let below = [origin[0], origin[1] - 1, origin[2]];
        let Some(ground) = context.block(below) else {
            return Ok(false);
        };
        if !self.soils.contains(&ground.block()) {
            return Ok(false);
        }
        for (_, offset) in runtime::UNDERGROWTH_CELLS {
            let pos = [
                origin[0] + offset[0],
                origin[1] + offset[1],
                origin[2] + offset[2],
            ];
            let Some(state) = context.block(pos) else {
                return Ok(false);
            };
            if !context.is_air(state) {
                return Ok(false);
            }
        }
        let trunk = context.state(branch);
        let canopy = context.state(leaves);
        let flags = BlockUpdateFlags::NEIGHBORS | BlockUpdateFlags::CLIENTS;
        let mut placed = false;
        for (kind, offset) in runtime::UNDERGROWTH_CELLS {
            let pos = [
                origin[0] + offset[0],
                origin[1] + offset[1],
                origin[2] + offset[2],
            ];
            let state = match kind {
                StepKind::Branch => trunk,
                StepKind::Leaf => canopy,
            };
            placed |= context.set_block(pos, state, flags);
        }
        Ok(placed)
    }
}

// ---------------------------------------------------------------------------
// The huge mushroom undergrowth
// ---------------------------------------------------------------------------

/// Upstream's `HugeMushroomUndergrowthGenFeature` is a post-generation sub-feature of the
/// mod's own tree worldgen (it scatters small huge mushrooms under a dark oak canopy), and
/// this port has no such host. One huge mushroom is carried as a named feature type instead,
/// `dynamictrees:huge_mushroom_undergrowth`: a feature file
/// `{"type": "dynamictrees:huge_mushroom_undergrowth"}` places one mushroom on an acceptable
/// soil, with upstream's `HugeMushroomGenFeature` cap voxmaps and height rule.
struct HugeMushroomFeature {
    /// Every soil the dark oak accepts, resolved once from the port's own `dirt_like` rule.
    soils: Vec<mod_api::BlockKey>,
    /// The brown cap block (`minecraft:brown_mushroom_block`).
    brown: mod_api::BlockKey,
    /// The red cap block (`minecraft:red_mushroom_block`).
    red: mod_api::BlockKey,
    /// The stem block (`minecraft:mushroom_stem`).
    stem: mod_api::BlockKey,
}

/// A face property's value as the block state spells it.
fn face(value: bool) -> &'static str {
    if value { "true" } else { "false" }
}

impl mod_api::FeatureType for HugeMushroomFeature {
    /// Place one huge mushroom at `origin` (the first stem cell, the first air cell above the
    /// soil): a stem column and a cap, all-or-nothing like a generated mushroom. Nothing is
    /// written unless the soil below is acceptable and every cell is air.
    fn place(
        &self,
        context: &mut dyn mod_api::FeatureContext,
        origin: [i32; 3],
    ) -> Result<bool, mod_api::FeatureError> {
        let below = [origin[0], origin[1] - 1, origin[2]];
        let Some(ground) = context.block(below) else {
            return Ok(false);
        };
        if !self.soils.contains(&ground.block()) {
            return Ok(false);
        }
        let configured = match context.config().get(runtime::MUSHROOM_HEIGHT_CONFIG) {
            Some(mod_api::DatapackValue::Int(height)) if *height >= 2 => *height as i32,
            _ => 0,
        };
        let height = if configured > 0 {
            configured
        } else {
            let draw = context
                .random()
                .next_int_bound(runtime::MUSHROOM_HEIGHT_VARIANCE);
            runtime::mushroom_height(draw)
        };
        let kind = if context.random().next_boolean() {
            runtime::MushroomKind::Brown
        } else {
            runtime::MushroomKind::Red
        };
        let plan = runtime::huge_mushroom(kind, height);
        for cell in &plan {
            let pos = [
                origin[0] + cell.offset[0],
                origin[1] + cell.offset[1],
                origin[2] + cell.offset[2],
            ];
            let Some(state) = context.block(pos) else {
                return Ok(false);
            };
            if !context.is_air(state) {
                return Ok(false);
            }
        }
        let cap = match kind {
            runtime::MushroomKind::Brown => self.brown,
            runtime::MushroomKind::Red => self.red,
        };
        let flags = BlockUpdateFlags::NEIGHBORS | BlockUpdateFlags::CLIENTS;
        let mut placed = false;
        for cell in &plan {
            let pos = [
                origin[0] + cell.offset[0],
                origin[1] + cell.offset[1],
                origin[2] + cell.offset[2],
            ];
            let state = match cell.block {
                runtime::MushroomBlock::Stem => context.state(self.stem),
                runtime::MushroomBlock::Cap(faces) => context.state_with(
                    cap,
                    &[
                        ("up", face(faces.up)),
                        ("down", face(faces.down)),
                        ("north", face(faces.north)),
                        ("south", face(faces.south)),
                        ("west", face(faces.west)),
                        ("east", face(faces.east)),
                    ],
                ),
            };
            placed |= context.set_block(pos, state, flags);
        }
        Ok(placed)
    }
}

// ---------------------------------------------------------------------------
// Growing
// ---------------------------------------------------------------------------

/// Grow a sapling into the tree's first step (upstream's `transitionToTree`): the record is
/// created, the trunk base is written over the sapling, and the growth tick takes it from
/// there. `false` when the block is not that species' sapling or the sapling cannot grow here.
fn sprout(
    species: &'static Species,
    level: &mut dyn LevelWriteHost,
    dimension: LevelDimension,
    pos: [i32; 3],
) -> bool {
    if block_id(level, pos) != species.sapling {
        return false;
    }
    let soil = block_id(level, [pos[0], pos[1] - 1, pos[2]]);
    let above = block_id(level, [pos[0], pos[1] + 1, pos[2]]);
    if !runtime::can_sprout(&soil, &above) {
        return false;
    }
    let dimension = dimension.key().id().to_owned();
    let mut guard = core();
    let state = guard.get_or_insert_with(Core::default);
    if state
        .trees
        .iter()
        .any(|tree| tree.base == pos && tree.dimension == dimension)
    {
        return false;
    }
    let mut tree = Tree::planted(species, dimension, pos, seed_for(pos));
    let Some(step) = tree.sprout() else {
        return false;
    };
    if !place(level, species, &step) {
        return false;
    }
    root_soil(level, [pos[0], pos[1] - 1, pos[2]], &soil);
    state.trees.push(tree);
    state.dirty = true;
    true
}

/// Upstream's `transitionToTree` also roots the soil under the sapling: the soil block
/// becomes its rooty form. The species is not stored in it (the record already names the
/// tree), and the fertility the jar keeps in the soil's block entity is not modelled. A
/// soil with no rooty block, and a soil already rooted, is left alone.
fn root_soil(level: &mut dyn LevelWriteHost, pos: [i32; 3], soil: &str) {
    let Some(rooty) = runtime::rooty_soil(soil).filter(|rooty| *rooty != soil) else {
        return;
    };
    let Some(state) = level.block_state_id(rooty) else {
        return;
    };
    let _ = level.set_block(pos, state, place_flags());
}

/// The seed a tree at `pos` grows from: its own coordinates mixed with the session's clock, so
/// two acorns planted at one spot in different worlds are not the same tree. Deterministic per
/// position, which is what makes a relaunch repeat the plan.
fn seed_for(pos: [i32; 3]) -> u64 {
    let mut seed = 0x5DEE_CE66_D1CE_B00D_u64;
    for value in pos {
        seed = runtime::mix(seed, u64::from(value.unsigned_abs()));
    }
    seed
}

/// Write one step's blocks. `false` when the level refused every write (an unloaded chunk).
fn place(level: &mut dyn LevelWriteHost, species: &Species, step: &Step) -> bool {
    let id = match step.kind {
        StepKind::Branch => species.branch,
        StepKind::Leaf => species.leaves,
    };
    let Some(state) = level.block_state_id(id) else {
        return false;
    };
    let mut wrote = false;
    for cell in &step.blocks {
        wrote |= level.set_block(*cell, state, place_flags());
    }
    wrote
}

/// The end of a running server tick: load the record once, then one pulse per
/// [`runtime::PULSE_TICKS`] for every tree whose chunk is loaded, and flush the record when it
/// changed.
pub(crate) fn on_server_tick(host: &mut dyn ServerHost, running: bool) {
    if !running {
        return;
    }
    let mut guard = core();
    let state = guard.get_or_insert_with(Core::default);
    if !state.loaded {
        load(host, state);
        state.loaded = true;
    }
    state.ticks = state.ticks.saturating_add(1);
    if state.ticks.is_multiple_of(runtime::PULSE_TICKS) {
        pulse(host, state);
    }
    if state.dirty {
        save(host, state);
    }
}

/// One growth pulse for every tree. A tree whose base cell is gone (chopped, or a chunk that
/// unloaded and came back empty) is dropped from the record, and its rooty soil returns to the
/// primitive soil it covers (upstream's `SoilBlockDecayer`).
fn pulse(host: &mut dyn ServerHost, state: &mut Core) {
    let mut changed = false;
    let mut removed = false;
    let mut index = 0;
    while index < state.trees.len() {
        let (dimension, base, placed, species) = {
            let tree = &state.trees[index];
            (
                tree.dimension.clone(),
                tree.base,
                tree.steps_done,
                tree.species,
            )
        };
        let Some(level) = level_named(host, &dimension) else {
            index += 1;
            continue;
        };
        let Some(base_block) = level.block(host, base) else {
            // The chunk is not loaded: leave the tree where it is.
            index += 1;
            continue;
        };
        let base_id = base_block.id(host);
        if placed > 0 && base_id != species.branch {
            // Upstream's SoilBlockDecayer: a rooty soil whose tree is gone returns to the
            // primitive block it covers. The record is this port's owner of the soil, so the
            // prune is where the decay happens.
            let soil = [base[0], base[1] - 1, base[2]];
            let soil_id = level.block(host, soil).map(|block| block.id(host));
            if let Some(primitive) = soil_id.as_deref().and_then(runtime::decayed_soil)
                && let Some(block_state) = host.block_state_id(primitive)
            {
                let _ = level.set_block(host, soil, block_state, place_flags());
            }
            state.trees.remove(index);
            removed = true;
            continue;
        }
        let step = state.trees[index].pulse();
        if let Some(step) = step
            && place_in(host, level, species, &step)
        {
            changed = true;
        }
        index += 1;
    }
    if changed || removed {
        state.dirty = true;
    }
}

/// Write one step's blocks through a `LevelRef` (the tick's own path).
fn place_in(host: &mut dyn ServerHost, level: LevelRef, species: &Species, step: &Step) -> bool {
    let id = match step.kind {
        StepKind::Branch => species.branch,
        StepKind::Leaf => species.leaves,
    };
    let Some(state) = host.block_state_id(id) else {
        return false;
    };
    let mut wrote = false;
    for cell in &step.blocks {
        wrote |= matches!(level.set_block(host, *cell, state, place_flags()), Ok(true));
    }
    wrote
}

// ---------------------------------------------------------------------------
// The record
// ---------------------------------------------------------------------------

/// Read the record from the save's mod-data folder. A missing file is an empty world.
fn load(host: &dyn ServerHost, state: &mut Core) {
    let Ok(path) = ConfigPath::new(RECORD) else {
        return;
    };
    let Ok(bytes) = host.world_data_files().read(&path) else {
        state.trees.clear();
        return;
    };
    let text = String::from_utf8_lossy(&bytes);
    state.trees = text.lines().filter_map(Tree::from_row).collect();
}

/// Write the record. A failure is kept for `/dynamictrees list` rather than swallowed.
fn save(host: &dyn ServerHost, state: &mut Core) {
    let Ok(path) = ConfigPath::new(RECORD) else {
        return;
    };
    let mut text = String::new();
    for tree in &state.trees {
        text.push_str(&tree.to_row());
        text.push('\n');
    }
    match host.world_data_files().write(&path, text.as_bytes()) {
        Ok(()) => {
            state.dirty = false;
            state.error = None;
        }
        Err(error) => state.error = Some(error.to_string()),
    }
}

/// Flush the record when the server stops (the worlds are still open there).
pub(crate) fn on_server_stopping(host: &mut dyn ServerHost) {
    let mut guard = core();
    if let Some(state) = guard.as_mut()
        && (state.dirty || state.error.is_some())
    {
        save(host, state);
    }
}

/// A world closed: write what is left, then forget it. Without this a session that closes one
/// world and opens another would carry the first world's trees into the second (the record is
/// per save, and it is read again at the new world's first running tick).
pub(crate) fn on_world_lifecycle(host: &mut dyn ServerHost, phase: WorldPhase) {
    match phase {
        WorldPhase::WorldCloseFinal | WorldPhase::WorldCloseFailed => {
            let mut guard = core();
            if let Some(state) = guard.as_mut()
                && (state.dirty || state.error.is_some())
            {
                save(host, state);
            }
            *guard = None;
        }
        // There is no open phase at this pin: the record is read at the first running tick.
        _ => {}
    }
}

// ---------------------------------------------------------------------------
// The readout
// ---------------------------------------------------------------------------

/// The `/dynamictrees` command's answer: `info <pos>` or `list`.
pub(crate) fn run_command(
    host: &mut dyn ServerHost,
    event: &mut mod_api::RunModCommandEvent<'_>,
) -> Flow {
    let literals: Vec<&str> = event.command.literals.iter().map(String::as_str).collect();
    if literals.first() != Some(&"dynamictrees") {
        return Flow::Continue;
    }
    let line = match (literals.get(1), block_pos(event.command.argument("pos"))) {
        (Some(&"info"), Some(pos)) => info_line(&*host, event.command.dimension, pos),
        (Some(&"list"), _) => list_lines(),
        (Some(&"createstaff"), _) => create_staff(host, event),
        _ => USAGE.to_owned(),
    };
    let _ = host.commands().feedback(Text::literal(line));
    Flow::Cancel
}

/// `/dynamictrees createstaff <species>`: upstream's `/dt createstaff`. The pin has no
/// item-entity spawn helper, so the staff goes to the player who ran the command instead of
/// being dropped at a position.
fn create_staff(host: &mut dyn ServerHost, event: &RunModCommandEvent<'_>) -> String {
    let Some(CommandArgumentValue::String(id)) = event.command.argument("species") else {
        return "usage: /dynamictrees createstaff <species>".to_owned();
    };
    let Some(species) = runtime::species_by_id(id) else {
        return format!("dynamictrees: unknown species '{id}'");
    };
    let Some(key) = Identifier::parse(runtime::STAFF)
        .ok()
        .and_then(|id| host.item_key(&id))
    else {
        return "dynamictrees: the staff item is not registered".to_owned();
    };
    let mut stack = ItemStack::of(key);
    let patch = staff_patch(&stack, runtime::StaffCode::sapling(species));
    let _ = stack.apply_components(&patch);
    match event.source {
        CommandSource::Player { player, .. } => match player.give_stack(host, stack) {
            Ok(()) => format!("dynamictrees: gave a Woodland Staff of {}", species.id),
            Err(_) => "dynamictrees: no room for the Woodland Staff".to_owned(),
        },
        _ => "dynamictrees: createstaff needs a player".to_owned(),
    }
}

/// One tree's readout, as the harness reads it: the record's stage when the tree has one,
/// and `sapling` for a sapling that has not sprouted yet (it has no record until it does).
fn info_line(host: &dyn ServerHost, key: DimensionKey, pos: [i32; 3]) -> String {
    let guard = core();
    if let Some(tree) = guard
        .as_ref()
        .and_then(|state| state.trees.iter().find(|tree| tree.base == pos))
    {
        let plan = tree.plan();
        return format!(
            "dynamictrees: {} {} {} {} species={} stage={} steps={}/{} blocks={} trunk={} branches={} burgeoning={} fertility={}/{}",
            tree.dimension,
            tree.base[0],
            tree.base[1],
            tree.base[2],
            tree.species.id,
            tree.stage().name(),
            tree.steps_done,
            plan.len(),
            tree.blocks_placed(),
            plan.trunk_height,
            plan.branch_count,
            tree.burgeoning,
            tree.fertility,
            runtime::FERTILITY_MAX,
        );
    }
    // No record: a sapling that has not sprouted yet is still the first stage of a tree.
    if let Some(level) = level_for_key(host, key) {
        let block = block_in(host, level, pos);
        if let Some(species) = runtime::species_of_block(&block).filter(|s| s.sapling == block) {
            let plan = runtime::Plan::new(species, pos, seed_for(pos));
            return format!(
                "dynamictrees: {} {} {} {} species={} stage=sapling steps=0/{} blocks=0 trunk={} branches={} burgeoning=false fertility={}/{}",
                level.dimension_id(),
                pos[0],
                pos[1],
                pos[2],
                species.id,
                plan.len(),
                plan.trunk_height,
                plan.branch_count,
                runtime::FERTILITY_MAX,
                runtime::FERTILITY_MAX,
            );
        }
    }
    format!("dynamictrees: no tree at {} {} {}", pos[0], pos[1], pos[2])
}

/// Every tree, one line each, then a count.
fn list_lines() -> String {
    let guard = core();
    let Some(state) = guard.as_ref() else {
        return "dynamictrees: 0 trees".to_owned();
    };
    let mut text = String::new();
    for tree in state.trees.iter().take(LIST_LIMIT) {
        text.push_str(&format!(
            "dynamictrees: {} {} {} {} stage={}\n",
            tree.dimension,
            tree.base[0],
            tree.base[1],
            tree.base[2],
            tree.stage().name()
        ));
    }
    text.push_str(&format!("dynamictrees: {} trees", state.trees.len()));
    if let Some(error) = &state.error {
        text.push_str(&format!(" (record error: {error})"));
    }
    text
}

// ---------------------------------------------------------------------------
// Small reads
// ---------------------------------------------------------------------------

/// A `BlockPos` as three coordinates.
fn pos_of(pos: BlockPos) -> [i32; 3] {
    let BlockPos { x, y, z } = pos;
    [x, y, z]
}

/// The block at `pos` as a registry name; an unreadable state is the empty string, which no
/// soil or plant matches.
fn block_id(level: &dyn LevelHost, pos: [i32; 3]) -> String {
    level
        .block_state(pos)
        .and_then(|state| level.state_block(state))
        .unwrap_or_default()
        .to_owned()
}

/// The block at `pos` of `level`, read through the host (the tick's own path).
fn block_in(host: &dyn Host, level: LevelRef, pos: [i32; 3]) -> String {
    level
        .block(host, pos)
        .map(|block| block.id(host))
        .unwrap_or_default()
}

/// The four horizontal neighbours of `pos`, read through the host.
fn neighbours_in(host: &dyn Host, level: LevelRef, pos: [i32; 3]) -> [String; 4] {
    [
        block_in(host, level, [pos[0] + 1, pos[1], pos[2]]),
        block_in(host, level, [pos[0] - 1, pos[1], pos[2]]),
        block_in(host, level, [pos[0], pos[1], pos[2] + 1]),
        block_in(host, level, [pos[0], pos[1], pos[2] - 1]),
    ]
}

/// The four horizontal neighbours of `pos`, read through the level a Part is given.
fn neighbours(level: &dyn LevelHost, pos: [i32; 3]) -> [String; 4] {
    [
        block_id(level, [pos[0] + 1, pos[1], pos[2]]),
        block_id(level, [pos[0] - 1, pos[1], pos[2]]),
        block_id(level, [pos[0], pos[1], pos[2] + 1]),
        block_id(level, [pos[0], pos[1], pos[2] - 1]),
    ]
}

/// The open level named `dimension`.
fn level_named(host: &dyn ServerHost, dimension: &str) -> Option<LevelRef> {
    host.levels()
        .list_levels()
        .into_iter()
        .find(|level| level.dimension_id() == dimension)
}

/// The open level whose key is `key`.
fn level_for_key(host: &dyn ServerHost, key: DimensionKey) -> Option<LevelRef> {
    host.levels()
        .list_levels()
        .into_iter()
        .find(|level| level.dimension() == key)
}

/// A command's `pos` argument.
pub(crate) fn block_pos(argument: Option<&mod_api::CommandArgumentValue>) -> Option<[i32; 3]> {
    match argument? {
        mod_api::CommandArgumentValue::BlockPos(pos) => Some(*pos),
        _ => None,
    }
}
