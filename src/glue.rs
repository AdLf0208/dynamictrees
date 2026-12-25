//! The game-side glue: the sapling's Part, the acorn's Part, the rooty soil's Part, the growth
//! tick, the world record, the `/dynamictrees` readout and the undergrowth feature type.
//!
//! Every rule is [`crate::runtime`]'s; this module reads blocks, calls it and writes the
//! result back. The record is one file in the save's mod-data folder, so a relaunch resumes a
//! growing tree exactly where it stopped.

use std::sync::{Mutex, MutexGuard};

use mod_api::{
    AttachmentType, BlockDropsEvent, BlockPart, BlockPos, BlockUpdateFlags, BreakBlockEvent,
    CanSurviveEvent, ClientHost, Command, CommandArgumentValue, CommandEvent, CommandSource,
    Compound, ConfigPath, DimensionKey, EntityPart, EntityPartState, EntitySpawn, Flow,
    GeneralEntityTickEvent, Host, HostBlockStates, HostSide, HostTransaction, Identifier,
    InteractionResult, IsBonemealSuccessEvent, IsValidBonemealTargetEvent, ItemDrop, ItemPart,
    ItemPlace, ItemResource, LevelDimension, LevelHost, LevelRef, LevelSide, LevelWriteHost,
    PerformBonemealEvent, PlaySoundEvent, RandomTickEvent, Registrar, RunModCommandEvent,
    ServerHost, SoundSource, SpawnBody, Tag, Text, UseItemOnEvent, UseOnEvent, WorldPhase,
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
    /// Each species' seed item, resolved once at registration: the seed entry's stack.
    seeds: Vec<(&'static str, ItemKey)>,
    /// The shears item, resolved once at registration: the leaves' alternatives tests it.
    shears: Option<ItemKey>,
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

    // Every branch strips: an axe turns it into the species' stripped branch (upstream's
    // `BranchBlock.useItemOn` -> `Family.onTreeActivated` -> `BranchBlock.stripBranch`).
    for species in runtime::SPECIES {
        let branch = r.block_key(species.branch);
        r.block_part(branch, BranchPart(species));
    }

    // The leaves: upstream's `DynamicLeavesBlock` keeps its hydro from the canopy, so every
    // species' leaves gets the random-tick hydro Part.
    for species in runtime::SPECIES {
        let leaves = r.block_key(species.leaves);
        r.block_part(leaves, LeavesPart { species });
    }

    // The rooty soils: upstream's SoilBlock owns the decayer, so every rooty block gets the
    // random-tick Part that returns it to its primitive when no tree stands on it.
    for rooty in runtime::ROOTY_BLOCKS {
        let key = r.block_key(rooty);
        r.block_part(key, RootySoilPart);
    }

    // The apple the apple oak bears: one fruit block with vanilla's AGE_3, aged and
    // harvested by its own Part (upstream's FruitBlock).
    let apple = r.block_key(runtime::APPLE_FRUIT.block);
    r.block_part(
        apple,
        FruitPart {
            fruit: &runtime::APPLE_FRUIT,
        },
    );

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

    // The falling tree: the jar's FallingTreeEntity, as a general entity of this port. A
    // chopped tree's blocks drop into it and it spawns them when it lands.
    let _ = r.declare_general_entity(
        "falling_tree",
        mod_api::GeneralEntityCategory::Misc,
        1.0,
        1.0,
        mod_api::GeneralSavePolicy::NoSave,
        false,
        5,
        3,
        1,
        &[],
    );
    let _ = r.entity_part_with_state(runtime::FALLING_TREE, FallingTreePart);

    // The seed entry's stack and the leaves' shears alternative, resolved once: a
    // `block_drops` listener gets only the level host, which has no item keys.
    let mut seeds = Vec::new();
    for species in runtime::SPECIES {
        seeds.push((species.id, r.item_key(species.seed)));
    }
    let shears = r.item_key("minecraft:shears");
    let mut guard = core();
    let state = guard.get_or_insert_with(Core::default);
    state.seeds = seeds;
    state.shears = Some(shears);
}

// ---------------------------------------------------------------------------
// The branches
// ---------------------------------------------------------------------------

/// A branch's behaviour: upstream's `BranchBlock.useItemOn` -> `Family.onTreeActivated`,
/// which strips the branch when it is clicked with an axe (the family's stripped branch
/// takes its place and the axe wears) and otherwise leaves the click to the item.
struct BranchPart(&'static Species);

#[mod_api::horizon_part]
impl BlockPart for BranchPart {
    fn use_item_on(
        &self,
        host: &mut dyn ServerHost,
        event: &mut UseItemOnEvent<'_>,
    ) -> Option<InteractionResult> {
        let stack = event.click.stack?;
        // The jar asks `stack.is(ItemTags.AXES)`: the game's own axe tag, not a list.
        let is_axe = item_in_tag(host, stack.item(), "minecraft:axes");
        let stripped = runtime::strip_branch(self.0.branch, is_axe)?;
        let state = host.block_state_id(stripped)?;
        let level = level_named(host, event.click.dimension.key().id())?;
        if !matches!(
            level.set_block(host, event.click.pos, state, place_flags()),
            Ok(true)
        ) {
            return None;
        }
        let place = ItemPlace::PlayerHand {
            player: event.click.player,
            hand: event.click.hand,
        };
        let creative = host
            .player(event.click.player)
            .and_then(|player| player.has_infinite_materials(host))
            == Some(true);
        if !creative {
            wear_axe(host, &place, stack);
        }
        // Upstream plays `SoundEvents.AXE_STRIP` on the client; the server's level is what
        // sends it here. The pitch is the jar's 1.0.
        let at = [
            f64::from(event.click.pos[0]) + 0.5,
            f64::from(event.click.pos[1]),
            f64::from(event.click.pos[2]) + 0.5,
        ];
        let _ = level.play_sound(
            host,
            "minecraft:item.axe.strip",
            at,
            SoundSource::Blocks,
            1.0,
            1.0,
        );
        Some(InteractionResult::SuccessServer)
    }
}

/// Wear an axe by one point for a strip (upstream's `ItemUtils.damageAxe`; the jar's default
/// `THICKNESS` mode needs a branch radius this port does not model, so vanilla's one point is
/// spent). At its last point the tool breaks: the hand loses the stack, as `hurtAndBreak`
/// destroys it.
fn wear_axe(host: &mut dyn ServerHost, place: &ItemPlace, stack: &ItemStack) {
    let damage = stack.damage();
    let broken = host
        .max_damage(stack.item())
        .is_some_and(|max| damage + 1 >= max);
    let resource = ItemResource::of(stack);
    let _ = host.transaction(|host, tx| {
        if broken {
            let _ = place.extract(host, tx, &resource, 1);
        } else {
            let _ = place.edit(host, tx, |stack| stack.set_damage(damage + 1));
        }
        Ok::<(), ()>(())
    });
}

/// Whether `item` is in the merged item tag `tag`: the jar's `stack.is(ItemTags.AXES)`.
fn item_in_tag(host: &dyn Host, item: ItemKey, tag: &str) -> bool {
    let Ok(tag) = Identifier::parse(tag) else {
        return false;
    };
    let tags = host.tags();
    let Some(key) = tags.key(&tag) else {
        return false;
    };
    tags.is_in_tag(item, key) == Some(true)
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
// The rooty soils
// ---------------------------------------------------------------------------

/// A rooty soil's behaviour: upstream's `SoilBlock.randomTick` -> `updateTree` -> `doDecay`.
/// The jar keeps the species and the fertility in the soil; this port keeps them in the tree
/// record, so the block itself only has to notice that no tree stands on it any more.
struct RootySoilPart;

#[mod_api::horizon_part]
impl BlockPart for RootySoilPart {
    /// Upstream's `SoilBlock.updateTree` without a species: a rooty soil with no tree part
    /// above it is abandoned and returns to the primitive block it covers. A soil with a
    /// sapling or a branch over it is kept, and the soil owns its random tick either way
    /// (`Flow::Cancel`), as upstream's `SoilBlock.randomTick` only runs `updateTree`.
    fn random_tick(&self, level: &mut dyn LevelWriteHost, event: &mut RandomTickEvent) -> Flow {
        let pos = pos_of(event.pos);
        let above = block_id(level, [pos[0], pos[1] + 1, pos[2]]);
        let Some(primitive) = runtime::abandoned_soil(&block_id(level, pos), &above) else {
            // A tree stands on it: the soil owns its random tick (upstream's SoilBlock
            // only runs updateTree), so its template's own random tick does not run either.
            return Flow::Cancel;
        };
        let Some(state) = level.block_state_id(primitive) else {
            return Flow::Continue;
        };
        if level.set_block(pos, state, place_flags()) {
            Flow::Cancel
        } else {
            Flow::Continue
        }
    }
}

// ---------------------------------------------------------------------------
// The fruit
// ---------------------------------------------------------------------------

/// A fruit's behaviour: upstream's `FruitBlock`. It hangs under a leaf, ages on its own
/// random tick and is harvested by hand once it is ripe.
struct FruitPart {
    /// The fruit this block is.
    fruit: &'static runtime::Fruit,
}

#[mod_api::horizon_part]
impl BlockPart for FruitPart {
    /// Upstream's `FruitBlock.isSupported`: a leaves block directly above keeps it.
    fn can_survive(&self, level: &dyn LevelHost, event: &mut CanSurviveEvent) -> Option<bool> {
        let pos = pos_of(event.pos);
        let above = block_id(level, [pos[0], pos[1] + 1, pos[2]]);
        Some(runtime::fruit_supported(&above))
    }

    /// Upstream's `FruitBlock.randomTick` -> `doTick`: an unsupported fruit drops, a young
    /// one grows when the level random's draw is under the growth chance, a ripe one stays.
    /// The block owns its random tick either way.
    fn random_tick(&self, level: &mut dyn LevelWriteHost, event: &mut RandomTickEvent) -> Flow {
        let pos = pos_of(event.pos);
        let above = block_id(level, [pos[0], pos[1] + 1, pos[2]]);
        // `tryGrow` draws from the level's own stream (`level.getRandom()`), which the hook's
        // host lends through `LevelRandomHost`; a non-authoritative level has none, and then
        // nothing grows.
        let roll = mod_api::LevelRandomHost::random(level)
            .map(|mut random| {
                let roll = mod_api::RandomSource::next_float(&mut random);
                let _ = mod_api::LevelRandomHost::set_random(level, random);
                roll
            })
            .unwrap_or(1.0);
        let tick = runtime::fruit_tick(
            fruit_age(level, event.state),
            runtime::fruit_supported(&above),
            self.fruit.max_age,
            roll,
        );
        match tick {
            runtime::FruitTick::Grow(next) => {
                // Upstream's setAge is `Level.setBlock` with UPDATE_CLIENTS (2).
                let value = next.to_string();
                let _ = level.set_block_property(pos, runtime::FRUIT_AGE, &value, 2);
            }
            runtime::FruitTick::Drop => {
                // Upstream destroys it with its loot; a random-tick hook has no drop helper
                // at this pin, so the block is removed bare (recorded in notes.md).
                let _ = level.remove_block(pos, false);
            }
            runtime::FruitTick::Stay => {}
        }
        Flow::Cancel
    }

    /// Upstream's `FruitBlock.useWithoutItem`: a ripe fruit is harvested by hand.
    fn use_without_item(
        &self,
        host: &mut dyn ServerHost,
        event: &mut mod_api::UseWithoutItemEvent<'_>,
    ) -> Option<InteractionResult> {
        harvest(host, event.state, event.click.dimension, event.click.pos)
    }

    /// Upstream's `FruitBlock.useItemOn`: the same harvest, with an item in hand.
    fn use_item_on(
        &self,
        host: &mut dyn ServerHost,
        event: &mut mod_api::UseItemOnEvent<'_>,
    ) -> Option<InteractionResult> {
        harvest(host, event.state, event.click.dimension, event.click.pos)
    }
}

/// A fruit state's age, 0 when it cannot be read (the default age).
fn fruit_age(level: &dyn LevelHost, state: mod_api::BlockState) -> u8 {
    level
        .state_property(state, runtime::FRUIT_AGE)
        .and_then(|age| age.parse().ok())
        .unwrap_or(0)
}

/// The age of the fruit block at `pos` of `level`, read through the server host (the
/// potion's path): `None` when there is no fruit block or no age property.
fn fruit_age_at(host: &mut dyn ServerHost, level: LevelRef, pos: [i32; 3]) -> Option<u8> {
    let state = level.block_state(host, pos)?;
    let age: u8 = state
        .property(&host.block_states(), runtime::FRUIT_AGE)
        .ok()
        .flatten()?
        .parse()
        .ok()?;
    Some(age)
}

/// Upstream's `FruitBlock.harvest`: a ripe fruit is destroyed with its drops (the loot table
/// gives the apple at the last age and nothing younger); a young one is left.
fn harvest(
    host: &mut dyn ServerHost,
    state: mod_api::BlockState,
    dimension: LevelDimension,
    pos: [i32; 3],
) -> Option<InteractionResult> {
    let age: u8 = state
        .property(&host.block_states(), runtime::FRUIT_AGE)
        .ok()
        .flatten()?
        .parse()
        .ok()?;
    if !runtime::harvestable(age, runtime::APPLE_FRUIT.max_age) {
        return None;
    }
    let level = level_named(host, dimension.key().id())?;
    level.destroy_block(host, pos, true, None, false).ok()?;
    Some(InteractionResult::SuccessServer)
}

// ---------------------------------------------------------------------------
// The leaves
// ---------------------------------------------------------------------------

/// The leaves `DISTANCE` property: vanilla's leaves property, which the jar reuses as its
/// hydro level (7 is the fullest, 0 is air).
const LEAF_DISTANCE: &str = "distance";

/// The `persistent` property: a persistent leaves block never ticks.
const LEAF_PERSISTENT: &str = "persistent";

/// The six directions, in the game's order (`DOWN`, `UP`, `NORTH`, `SOUTH`, `WEST`, `EAST`),
/// the order the jar's cell maps use.
const NEIGHBOURS6: [[i32; 3]; runtime::SIDES] = [
    [0, -1, 0],
    [0, 1, 0],
    [0, 0, -1],
    [0, 0, 1],
    [-1, 0, 0],
    [1, 0, 0],
];

/// A leaves block's behaviour: upstream's `DynamicLeavesBlock`. Its hydro comes from the
/// canopy's branch cells through the species' cell kit; a cell with no branch in the kit's
/// reach turns to air on its own random tick (the jar's 1-in-100 age).
struct LeavesPart {
    /// The species whose canopy this block is.
    species: &'static Species,
}

#[mod_api::horizon_part]
impl BlockPart for LeavesPart {
    /// Upstream's `randomTick`: the growth-multiplier gate, then the rare age. The block
    /// owns its random tick either way: vanilla's distance decay must not run on a dynamic
    /// leaves block.
    fn random_tick(&self, level: &mut dyn LevelWriteHost, event: &mut RandomTickEvent) -> Flow {
        let pos = pos_of(event.pos);
        if level.state_property(event.state, LEAF_PERSISTENT) == Some("true") {
            return Flow::Continue;
        }
        let Some((growth, age)) = leaf_draws(level) else {
            return Flow::Cancel;
        };
        if runtime::leaf_random_tick(growth, age) {
            update_leaf(level, pos, self.species);
        }
        Flow::Cancel
    }
}

/// The kit of a dynamic leaves block, if it is one.
fn leaves_kit(block: &str) -> Option<runtime::CellKit> {
    runtime::species_of_block(block)
        .filter(|species| species.leaves == block)
        .map(runtime::cell_kit_of)
}

/// Whether `block` is one of the port's branches, stripped or not.
fn is_dynamic_branch(block: &str) -> bool {
    runtime::species_of_block(block)
        .is_some_and(|species| runtime::is_species_branch(species, block))
}

/// The radius of the branch block at `pos` (`BranchBlock.RADIUS`), 1 when the state has no
/// such property (a block that is not a branch, or an older state).
fn radius_at(level: &dyn LevelHost, pos: [i32; 3]) -> u32 {
    level
        .block_state(pos)
        .and_then(|state| level.state_property(state, runtime::BRANCH_RADIUS))
        .and_then(|value| value.parse().ok())
        .unwrap_or(runtime::PRIMARY_THICKNESS)
}

/// The radius of the branch block at `pos` of the named `level`, for the command readout.
fn radius_in(host: &dyn Host, level: LevelRef, pos: [i32; 3]) -> u32 {
    let metadata = host.block_states();
    level
        .block_state(host, pos)
        .and_then(|state| {
            state
                .property(&metadata, runtime::BRANCH_RADIUS)
                .ok()
                .flatten()
        })
        .and_then(|value| value.parse().ok())
        .unwrap_or(runtime::PRIMARY_THICKNESS)
}

/// The nearest branches through the canopy of the same kit, at most the kit's reach deep
/// (further is a decay anyway). The jar's solver sums all six neighbour answers, so among
/// the branches at the first distance the one giving the most hydration is kept: a leaves
/// cell can touch a thick trunk cell and a thin top cell at once. `cell_at` reads one cell
/// as its block id and radius.
fn branch_distance(
    pos: [i32; 3],
    kit: runtime::CellKit,
    cell_at: impl Fn([i32; 3]) -> (String, u32),
) -> Option<runtime::NearestBranch> {
    let reach = runtime::leaf_reach(kit);
    let mut seen = vec![pos];
    let mut frontier = vec![pos];
    for distance in 1..=reach {
        let mut next = Vec::new();
        let mut branches: Vec<runtime::NearestBranch> = Vec::new();
        for cell in frontier {
            for delta in NEIGHBOURS6 {
                let at = [cell[0] + delta[0], cell[1] + delta[1], cell[2] + delta[2]];
                if seen.contains(&at) {
                    continue;
                }
                seen.push(at);
                let (block, radius) = cell_at(at);
                if is_dynamic_branch(&block) {
                    branches.push(runtime::NearestBranch { distance, radius });
                } else if leaves_kit(&block) == Some(kit) {
                    next.push(at);
                }
            }
        }
        if !branches.is_empty() {
            return branches
                .into_iter()
                .max_by_key(|branch| runtime::leaf_hydro(kit, branch.radius, branch.distance));
        }
        if next.is_empty() {
            break;
        }
        frontier = next;
    }
    None
}

/// Two draws from the level's own stream, in the jar's order (the growth gate, then the
/// age chance): `None` on a level with no authoritative random.
fn leaf_draws(level: &mut dyn LevelWriteHost) -> Option<(f32, f32)> {
    let mut random = mod_api::LevelRandomHost::random(level)?;
    let growth = mod_api::RandomSource::next_float(&mut random);
    let age = mod_api::RandomSource::next_float(&mut random);
    let _ = mod_api::LevelRandomHost::set_random(level, random);
    Some((growth, age))
}

/// The jar's `updateHydro` for one cell: solve the hydro from the canopy; 0 is air,
/// anything else goes into the `distance` property (flag 4: no neighbour update, as the
/// jar writes it).
fn update_leaf(level: &mut dyn LevelWriteHost, pos: [i32; 3], species: &Species) {
    let kit = runtime::cell_kit_of(species);
    let level_host: &dyn LevelHost = &*level;
    let nearest = branch_distance(pos, kit, |at| {
        (block_id(level_host, at), radius_at(level_host, at))
    });
    if runtime::leaf_decays(kit, nearest) {
        let _ = level.remove_block(pos, false);
        return;
    }
    if let Some(branch) = nearest {
        let hydro = runtime::leaf_hydro(kit, branch.radius, branch.distance);
        let _ = level.set_block_property(pos, LEAF_DISTANCE, &hydro.to_string(), 4);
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
/// burgeoning fills it and forces pulses until it is dry, the harvest agent force-ticks the
/// tree's fruit and forces its placement, and the biochar base does nothing.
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
            // Biochar has no substance (upstream returns null).
            runtime::Agent::Biochar => false,
            // The harvest agent is upstream's `HarvestSubstance`: it force-ticks every
            // fruit of the tree and forces the fruit feature's spawn attempt. Its
            // radius/season/chance gates are not modelled (one site per plan), and the
            // jar's 1600-tick lingering effector is applied as its net burst (the port's
            // agents act at once, recorded in notes.md).
            runtime::Agent::Harvest => {
                let tree = tree_at(&dimension, event.pos)?;
                let fruit = tree.species.fruit?;
                let site = tree.fruit_site()?;
                let block = block_in(host, level, site);
                let present = block == fruit.block;
                let empty = block == "minecraft:air" || block == "minecraft:cave_air";
                if !present && !empty {
                    return None;
                }
                let above = block_in(host, level, [site[0], site[1] + 1, site[2]]);
                let supported = runtime::fruit_supported(&above);
                let age = if present {
                    fruit_age_at(host, level, site).unwrap_or(0)
                } else {
                    0
                };
                let outcome = runtime::harvest(present, supported, age, fruit.max_age, || {
                    level
                        .with_random(host, mod_api::RandomSource::next_float)
                        .unwrap_or(1.0)
                });
                match outcome {
                    runtime::Harvest::Age(next) => {
                        let value = next.to_string();
                        if !host.set_block_property(site, runtime::FRUIT_AGE, &value) {
                            return None;
                        }
                    }
                    runtime::Harvest::Drop => {
                        if level.destroy_block(host, site, true, None, false).is_err() {
                            return None;
                        }
                    }
                    runtime::Harvest::Place => {
                        let state = host.block_state_id(fruit.block)?;
                        if !matches!(level.set_block(host, site, state, place_flags()), Ok(true)) {
                            return None;
                        }
                    }
                    runtime::Harvest::Stay => {}
                }
                true
            }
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
                // The tiny tree is one trunk and its cap: no fruit cell.
                StepKind::Fruit => continue,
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
// The falling tree
// ---------------------------------------------------------------------------

/// What a fall carries: the game time it started at, the drops of every block it felled,
/// the two numbers its crush measures - the trunk's reach and the wood it drops - and the
/// sound it lands with and its pitch, decided at the chop. The time is kept because a
/// general entity has no tick count at this pin (`entity_tick_count` answers mobs, items,
/// orbs and carts only), so the landing is read from the level clock. Session-only: the
/// entity is not saved (`GeneralSavePolicy::NoSave`), so the attachment declares no codec.
#[derive(Clone, Debug, Default, mod_api::Wire)]
struct Fall {
    started: i64,
    drops: Vec<ItemStack>,
    reach: u32,
    wood: u32,
    end_sound: String,
    pitch: f32,
}

static FALL_PAYLOAD: AttachmentType<Fall> = AttachmentType {
    namespace: "dynamictrees",
    name: "fall_payload",
    default: Fall::default,
    codec: None,
    copy_on_death: false,
    sync: false,
};

/// The falling tree's behaviour: upstream's `FallingTreeEntity`, as this port's record has it.
/// The entity carries the felled tree's drops, crushes what it lands on, and spawns them.
struct FallingTreePart;

impl EntityPartState for FallingTreePart {
    type Data = Fall;
    const DATA: &'static AttachmentType<Self::Data> = &FALL_PAYLOAD;
}

#[mod_api::horizon_part]
impl EntityPart for FallingTreePart {
    /// The entity's authoritative tick: after [`runtime::FALL_TICKS`] the living under the
    /// fallen tree are crushed, the carried drops spawn where the trunk stood, and the
    /// entity removes itself. Before that it does nothing: the fallover's rotation and
    /// gravity are the renderer's and are not modelled.
    fn general_entity_tick(
        &self,
        host: &mut dyn ServerHost,
        event: &mut GeneralEntityTickEvent<'_>,
    ) {
        let entity = event.entity;
        let Some(level) = entity.level(host) else {
            return;
        };
        let Some(now) = level.game_time(host) else {
            return;
        };
        let Ok(Some(fall)) = FallingTreePart::state_existing(&*host, entity) else {
            // A fall with no payload (one summoned by hand, or whose state was lost) has
            // nothing to carry: it removes itself rather than lingering invisibly.
            let _ = entity.discard(host);
            return;
        };
        let elapsed = u32::try_from(now.saturating_sub(fall.started)).unwrap_or(u32::MAX);
        if !runtime::landed(elapsed) {
            return;
        }
        // The landing sounds: the jar's end event through `Entity.playSound`, and its splash
        // when the trunk comes down in water (upstream's `FalloverAnimationHandler`).
        let _ = entity.play_sound(host, &fall.end_sound, 1.5, fall.pitch);
        let base = entity.block_position(&*host).unwrap_or([0, 0, 0]);
        if block_in(host, level, base) == "minecraft:water" {
            let _ = entity.play_sound(host, runtime::FALL_WATER_SOUND, 2.0, 1.0);
        }
        // The crush: the living under the fallen tree take its own damage type, once each,
        // unless their kind is immune (upstream's `testEntityCollision` then `hurt`).
        if runtime::crushes(fall.wood) {
            let (min, max) = runtime::fall_box(base, fall.reach);
            if let Some(entities) = level.entities_in(&*host, min, max) {
                let amount = runtime::crush_damage(fall.wood);
                for target in entities {
                    if target == entity || host.living(target).is_none() {
                        continue;
                    }
                    let immune = target
                        .kind(&*host)
                        .map(|kind| kind.id(&*host))
                        .is_some_and(|kind| runtime::fall_immune(&kind));
                    if immune {
                        continue;
                    }
                    let _ = target.hurt(host, runtime::FALL_DAMAGE_TYPE, amount, None, None);
                }
            }
        }
        for stack in fall.drops {
            let _ = entity.spawn_at_location(host, stack, 0.5);
        }
        let _ = entity.discard(host);
    }
}

/// A player broke a block: when it is a branch of a recorded tree, the whole tree is felled
/// into a falling entity instead of the block vanishing alone (upstream's
/// `BranchBlock.futureBreak` destroys the branch network and the entity crushes what it
/// lands on and drops the payload when it lands).
pub(crate) fn on_break_block(host: &mut dyn ServerHost, event: &mut BreakBlockEvent<'_>) -> Flow {
    let pos = event.pos;
    let tree = {
        let guard = core();
        let Some(state) = guard.as_ref() else {
            return Flow::Continue;
        };
        state.trees.iter().find(|tree| tree.has_block(pos)).cloned()
    };
    let Some(tree) = tree else {
        return Flow::Continue;
    };
    let Some(level) = level_named(host, &tree.dimension) else {
        return Flow::Continue;
    };
    // A leaf breaks on its own; only a branch fells the tree (upstream's futureBreak is the
    // branch block's path). A stripped branch is still that family's branch.
    if !runtime::is_species_branch(tree.species, &block_in(host, level, pos)) {
        return Flow::Continue;
    }
    {
        let mut guard = core();
        if let Some(state) = guard.as_mut()
            && let Some(index) = state
                .trees
                .iter()
                .position(|other| other.base == tree.base && other.dimension == tree.dimension)
        {
            state.trees.remove(index);
            state.dirty = true;
        }
    }
    let base = tree.base;
    // What the fall sweeps and crushes: the trunk's height and the tree's wood.
    let reach = tree.trunk_height();
    let wood = tree.wood_blocks();
    // The fall's own sounds, from the jar's rules: the start at the chop, the end at the
    // landing, pitched by the wood.
    let pitch = runtime::fall_pitch(tree.species, wood);
    let start_sound = runtime::fall_start_sound(tree.species, wood);
    let at = [
        f64::from(base[0]) + 0.5,
        f64::from(base[1]),
        f64::from(base[2]) + 0.5,
    ];
    let spawn = EntitySpawn::new(SpawnBody::General);
    let entity = level.spawn_entity(
        host,
        runtime::FALLING_TREE,
        [
            f64::from(base[0]) + 0.5,
            f64::from(base[1]),
            f64::from(base[2]) + 0.5,
        ],
        &spawn,
    );
    let Some(entity) = entity else {
        // No entity to carry the fall: the blocks drop where they are.
        for cell in tree.placed_blocks() {
            let _ = level.destroy_block(host, cell, true, None, false);
        }
        return Flow::Cancel;
    };
    // The felled blocks' drops go into the entity, not the world: it spawns them when it lands.
    let mut payload = Vec::new();
    for cell in tree.placed_blocks() {
        if let Ok(Some(stacks)) = level.destroy_block(host, cell, true, None, true) {
            payload.extend(stacks);
        }
    }
    let carried = payload.clone();
    let started = level.game_time(host).unwrap_or(0);
    let fall = Fall {
        started,
        drops: payload,
        reach,
        wood,
        end_sound: runtime::fall_end_sound(tree.species, wood).to_owned(),
        pitch,
    };
    if FallingTreePart::edit_state(host, entity, |_, state| *state = fall).is_err() {
        // The entity could not keep it: drop it here and remove the empty entity.
        for stack in carried {
            let _ = entity.spawn_at_location(host, stack, 0.5);
        }
        let _ = entity.discard(host);
    } else {
        // The entity is falling: play the jar's start event from the trunk.
        let _ = level.play_sound(host, start_sound, at, SoundSource::Neutral, 1.0, pitch);
    }
    Flow::Cancel
}

// ---------------------------------------------------------------------------
// Seed drops from leaves
// ---------------------------------------------------------------------------

/// A block broke and its drops are built: a species' leaves drop its seed at the jar's
/// seed-entry chances (upstream's `SeedItemLootPoolEntry` plus its
/// `SeasonalSeedDropChance`). The jar draws the loot random; this port's roll is
/// deterministic from the tree's seed and the cell, so the readout can name a cell before
/// it is broken.
pub(crate) fn on_block_drops(level: &dyn LevelHost, event: &mut BlockDropsEvent<'_>) -> Flow {
    let Some(block) = level.state_block(event.state) else {
        return Flow::Continue;
    };
    let Some(species) = runtime::species_of_block(block) else {
        return Flow::Continue;
    };
    if species.leaves != block {
        return Flow::Continue;
    }
    let (seed_key, shears) = seed_key_and_shears(species.id);
    let Some(seed_key) = seed_key else {
        return Flow::Continue;
    };
    // The jar's seed entry already rolled into the table's drops: this port's roll decides
    // instead, so the table's stack is taken out first (never two seeds).
    event.drops.retain(|drop| drop.stack.item() != seed_key);
    // The jar's alternatives: shears or silk touch take the leaves item, and the seed
    // entry after it is never rolled.
    if let Some(tool) = event.tool
        && (Some(tool.item()) == shears || tool_enchantment(tool, "minecraft:silk_touch") > 0)
    {
        return Flow::Continue;
    }
    let pos = pos_of(event.pos);
    let seed = tree_seed_at(pos).unwrap_or(0);
    let fortune = event
        .tool
        .map_or(0, |tool| tool_enchantment(tool, "minecraft:fortune"));
    if !runtime::seed_drop_passes(species, pos, seed, fortune) {
        return Flow::Continue;
    }
    let at = [
        f64::from(pos[0]) + 0.5,
        f64::from(pos[1]) + 0.5,
        f64::from(pos[2]) + 0.5,
    ];
    // Vanilla's block drop: at the block's centre, at rest, with its pickup delay.
    event.drops.push(ItemDrop::new(
        ItemStack::of(seed_key),
        at,
        [0.0, 0.0, 0.0],
        10,
    ));
    Flow::Continue
}

/// The seed item of `species` and the shears item, resolved at registration.
fn seed_key_and_shears(species: &str) -> (Option<ItemKey>, Option<ItemKey>) {
    let guard = core();
    let Some(state) = guard.as_ref() else {
        return (None, None);
    };
    let seed = state
        .seeds
        .iter()
        .find(|(id, _)| *id == species)
        .map(|(_, key)| *key);
    (seed, state.shears)
}

/// The seed of the recorded tree that placed `pos`, if one did: the tree's own roll source.
fn tree_seed_at(pos: [i32; 3]) -> Option<u64> {
    let guard = core();
    guard
        .as_ref()?
        .trees
        .iter()
        .find(|tree| tree.has_block(pos))
        .map(|tree| tree.seed)
}

/// One entry of a compound by its id: the SDK's `Compound` keys compare by name.
fn compound_get<'a>(map: &'a Compound, key: &str) -> Option<&'a Tag> {
    map.iter()
        .find(|(name, _)| name.to_string_lossy() == key)
        .map(|(_, value)| value)
}

/// The level of enchantment `id` in `tag`: the enchantments component's shape has changed
/// across versions (`{levels: {...}}` and a direct id -> level map), so every nested
/// compound is searched and the deepest int for that id wins.
fn enchantment_level(tag: &Tag, id: &str) -> u32 {
    match tag {
        Tag::Compound(map) => {
            let mut found = compound_get(map, id)
                .and_then(|value| match value {
                    Tag::Int(level) => u32::try_from(*level).ok(),
                    _ => None,
                })
                .unwrap_or(0);
            for value in map.values() {
                found = found.max(enchantment_level(value, id));
            }
            found
        }
        Tag::List(items) => items
            .iter()
            .map(|item| enchantment_level(item, id))
            .max()
            .unwrap_or(0),
        _ => 0,
    }
}

/// The level of enchantment `id` on `tool`, 0 when it has none.
fn tool_enchantment(tool: &ItemStack, id: &str) -> u32 {
    let Some(components) = tool.components() else {
        return 0;
    };
    let Some(enchantments) = compound_get(components.as_nbt(), "minecraft:enchantments") else {
        return 0;
    };
    enchantment_level(enchantments, id)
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

/// The block one step places, of `species`: its branch, its leaves or its fruit.
fn step_block(species: &Species, kind: StepKind) -> Option<&'static str> {
    match kind {
        StepKind::Branch => Some(species.branch),
        StepKind::Leaf => Some(species.leaves),
        StepKind::Fruit => species.fruit.map(|fruit| fruit.block),
    }
}

/// The block state name one step writes: a branch cell at its own radius
/// (`BranchBlock.RADIUS`), the plain id otherwise (leaves, fruit).
fn step_state_name(species: &Species, step: &Step) -> Option<String> {
    let id = step_block(species, step.kind)?;
    if step.kind == StepKind::Branch {
        Some(runtime::branch_state_name(id, step.radius))
    } else {
        Some(id.to_owned())
    }
}

/// Write one step's blocks. `false` when the level refused every write (an unloaded chunk).
fn place(level: &mut dyn LevelWriteHost, species: &Species, step: &Step) -> bool {
    let Some(name) = step_state_name(species, step) else {
        return false;
    };
    let Some(state) = level.block_state_id(&name) else {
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
        // A stripped branch is still the tree's branch (upstream's family.isSameTree): only
        // a base that is neither form means the tree is gone.
        if placed > 0 && !runtime::is_species_branch(species, &base_id) {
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
        // The voluntary seed drop runs on a natural pulse only: a growth agent's forced
        // pulse is upstream's `updateTree(…, natural=false)`, which skips the drops.
        let pulse = state.trees[index].pulses;
        let drop = if state.trees[index].burgeoning {
            None
        } else {
            state.trees[index].voluntary_drop(pulse)
        };
        let step = state.trees[index].pulse();
        if let Some(step) = step
            && place_in(host, level, species, &step)
        {
            changed = true;
        }
        if let Some(cell) = drop {
            let seed = state
                .seeds
                .iter()
                .find(|(id, _)| *id == species.id)
                .map(|(_, key)| *key);
            spawn_seed(host, level, seed, cell);
        }
        index += 1;
    }
    if changed || removed {
        state.dirty = true;
    }
}

/// Spawn a species' seed above a branch end: the voluntary drop's item entity. Upstream
/// gives it a small outward motion; this port drops it at rest and lets it fall, which is
/// the same cell and the same item (the motion is cosmetic and recorded as not modelled).
/// The seed key is passed in: this runs inside the tick that already holds the record lock.
fn spawn_seed(host: &mut dyn ServerHost, level: LevelRef, key: Option<ItemKey>, cell: [i32; 3]) {
    let Some(key) = key else {
        return;
    };
    let at = [
        f64::from(cell[0]) + 0.5,
        f64::from(cell[1]) + 0.5,
        f64::from(cell[2]) + 0.5,
    ];
    let _ = level.spawn_item(host, at[0], at[1], at[2], ItemStack::of(key), 10);
}

/// Write one step's blocks through a `LevelRef` (the tick's own path).
fn place_in(host: &mut dyn ServerHost, level: LevelRef, species: &Species, step: &Step) -> bool {
    let Some(name) = step_state_name(species, step) else {
        return false;
    };
    let Some(state) = host.block_state_id(&name) else {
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

/// Cells as the harness reads them: `x,y,z` joined by `;`, or `none`.
fn cells(cells: &[[i32; 3]]) -> String {
    if cells.is_empty() {
        return "none".to_owned();
    }
    cells
        .iter()
        .map(|p| format!("{},{},{}", p[0], p[1], p[2]))
        .collect::<Vec<_>>()
        .join(";")
}

/// The first of `cells`, as one `x,y,z`, or `none`: the single site older harness steps read.
fn first_cell(cells: &[[i32; 3]]) -> String {
    match cells.first() {
        Some(p) => format!("{},{},{}", p[0], p[1], p[2]),
        None => "none".to_owned(),
    }
}

/// One `x,y,z` cell, or `none`: the seed-drop summary's fields.
fn cell_or_none(cell: Option<[i32; 3]>) -> String {
    cell.map_or_else(
        || "none".to_owned(),
        |p| format!("{},{},{}", p[0], p[1], p[2]),
    )
}

/// A pulse number or `none`, for the voluntary readout.
fn pulse_or_none(pulse: Option<u32>) -> String {
    pulse.map_or_else(|| "none".to_owned(), |pulse| pulse.to_string())
}

/// One tree's readout, as the harness reads it: the record's stage when the tree has one,
/// and `sapling` for a sapling that has not sprouted yet (it has no record until it does).
/// A leaves cell answers with its species and seed-drop roll instead.
fn info_line(host: &dyn ServerHost, key: DimensionKey, pos: [i32; 3]) -> String {
    let guard = core();
    if let Some(tree) = guard
        .as_ref()
        .and_then(|state| state.trees.iter().find(|tree| tree.base == pos))
    {
        let plan = tree.plan();
        let fruits = tree.fruit_sites();
        let fruit = first_cell(&fruits);
        let (seed_pass, seed_refuse) = tree.seed_drop_cells();
        let (vol_pass, vol_refuse) = tree.voluntary_pulses();
        return format!(
            "dynamictrees: {} {} {} {} species={} stage={} steps={}/{} blocks={} trunk={} branches={} burgeoning={} fertility={}/{} fruit={} fruits={} tips={} seed_pass={} seed_refuse={} pulse={} vol_pass={} vol_refuse={} vol_chance={:.6}",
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
            fruit,
            cells(&fruits),
            cells(&plan.tips),
            cell_or_none(seed_pass),
            cell_or_none(seed_refuse),
            tree.pulses,
            pulse_or_none(vol_pass),
            pulse_or_none(vol_refuse),
            runtime::voluntary_seed_drop_chance(),
        );
    }
    // No record: a sapling that has not sprouted yet is still the first stage of a tree.
    if let Some(level) = level_for_key(host, key) {
        let block = block_in(host, level, pos);
        if let Some(species) =
            runtime::species_of_block(&block).filter(|s| runtime::is_species_branch(s, &block))
        {
            return format!(
                "dynamictrees: {} {} {} {} branch species={} radius={}",
                level.dimension_id(),
                pos[0],
                pos[1],
                pos[2],
                species.id,
                radius_in(host, level, pos),
            );
        }
        if let Some(species) = runtime::species_of_block(&block).filter(|s| s.leaves == block) {
            let seed = guard
                .as_ref()
                .and_then(|state| state.trees.iter().find(|tree| tree.has_block(pos)))
                .map_or(0, |tree| tree.seed);
            let verdict = if runtime::seed_drop_passes(species, pos, seed, 0) {
                "pass"
            } else {
                "refuse"
            };
            let kit = runtime::cell_kit_of(species);
            let nearest = branch_distance(pos, kit, |at| {
                (block_in(host, level, at), radius_in(host, level, at))
            });
            return format!(
                "dynamictrees: {} {} {} {} leaves species={} seed_drop={} seed_roll={:.5} seed_chance={:.6} leaf_kit={} leaf_dist={} leaf_hydro={} branch_radius={}",
                level.dimension_id(),
                pos[0],
                pos[1],
                pos[2],
                species.id,
                verdict,
                runtime::seed_drop_roll(pos, seed),
                runtime::seed_drop_chance(0),
                kit.name(),
                nearest.map_or_else(|| "none".to_owned(), |branch| branch.distance.to_string()),
                nearest.map_or(0, |branch| {
                    runtime::leaf_hydro(kit, branch.radius, branch.distance)
                }),
                nearest.map_or_else(|| "none".to_owned(), |branch| branch.radius.to_string()),
            );
        }
        if let Some(species) = runtime::species_of_block(&block).filter(|s| s.sapling == block) {
            let plan = runtime::Plan::new(species, pos, seed_for(pos));
            return format!(
                "dynamictrees: {} {} {} {} species={} stage=sapling steps=0/{} blocks=0 trunk={} branches={} burgeoning=false fertility={}/{} fruit={} fruits={} tips={} seed_pass=none seed_refuse=none",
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
                first_cell(&plan.fruit_sites()),
                cells(&plan.fruit_sites()),
                cells(&plan.tips),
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
// The fall's sounds, heard
// ---------------------------------------------------------------------------

/// How many heard sound names are kept between two reads.
const HEARD_LIMIT: usize = 16;

/// The falling-tree sounds this client heard, newest last: the client's play-sound hook
/// records them (upstream's start sound is a client sound instance, so the client is where
/// a fall's sounds are observable) and `/dynamictrees-heard` prints and clears them. A
/// harness readout, not product behaviour.
static HEARD: Mutex<Vec<String>> = Mutex::new(Vec::new());

/// The client's play-sound hook: record a falling-tree event as it is about to play.
pub(crate) fn about_to_play(event: &PlaySoundEvent<'_>) {
    if !event.starting {
        return;
    }
    let Some(sound) = event.sound.as_ref() else {
        return;
    };
    if !sound.identifier.starts_with("dynamictrees:falling_tree") {
        return;
    }
    let Ok(mut heard) = HEARD.lock() else {
        return;
    };
    if heard.len() >= HEARD_LIMIT {
        heard.remove(0);
    }
    heard.push(sound.identifier.clone());
}

/// Declare the client readouts: `/dynamictrees-heard` and
/// `/dynamictrees-known <event>`.
pub(crate) fn declare_client_commands(commands: &mut Vec<Command>) {
    commands.push(Command::new("dynamictrees-heard"));
    commands.push(Command::new("dynamictrees-known <event:text>"));
}

/// Answer `/dynamictrees-heard` (this client's heard falling-tree sounds since the last
/// read, then forget them) or `/dynamictrees-known <event>` (whether this client's
/// resources define that sound event). Anything else is left to the game.
pub(crate) fn client_command(host: &mut dyn ClientHost, event: &mut CommandEvent<'_>) -> Flow {
    let mut words = event.command.split_whitespace();
    let line = match (words.next(), words.next(), words.next()) {
        (Some("dynamictrees-heard"), None, None) => Some(heard_line()),
        (Some("dynamictrees-known"), Some(id), None) => Some(known_line(host, id)),
        _ => None,
    };
    let Some(line) = line else {
        return Flow::Continue;
    };
    let _ = host.chat_line(Text::literal(line));
    Flow::Cancel
}

/// The heard feed as one line, cleared: `dynamictrees-heard: nothing` or the names.
fn heard_line() -> String {
    let mut heard = HEARD
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    let heard = std::mem::take(&mut *heard);
    if heard.is_empty() {
        "dynamictrees-heard: nothing".to_owned()
    } else {
        format!("dynamictrees-heard: {}", heard.join(", "))
    }
}

/// `dynamictrees-known: <event> <true|false>`: whether the client's loaded resources
/// define the sound event. The carried `sounds.json` is what makes the mod's own events
/// resolve, so this is how the e2e proves the carry, not `/playsound` (which sends any
/// resource name through without checking it).
fn known_line(host: &dyn ClientHost, id: &str) -> String {
    let known = match Identifier::parse(id) {
        Ok(asked) => host.sound_events().contains(&asked),
        Err(_) => false,
    };
    format!("dynamictrees-known: {id} {known}")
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
