class_name BaseValuesDB

# Player Stats
const MOVEMENT_SPEED: float = 600.0
const OXYGEN_TANK_CAPACITY: float = 20  # O2 units (= expedition seconds at BASE_OXYGEN_DRAIN_RATE = 1)
const MAX_HP: int = 3
const INVINCIBILITY_COOLDOWN: float = 0.5
const BASE_OXYGEN_DRAIN_RATE: float = 1  # drain rate in O2units / seconds#

const BOMB_CHARGES: int = 0
const BOMB_DAMAGE: float = 200.0
const BOMB_AREA_SCALE: float = 0.5  # multiplier on Bomb HitboxArea & ExplosionParticles
const BOMB_FRAG_COUNT: int = 0  # mini-bombs spawned when a main bomb detonates

const CAMERA_VIEW_SCALE: float = 1.0  # >1.0 zooms out on expeditions (Camera2D.zoom = 1 / scale)

const PICKUP_RANGE_SCALE: float = 1.0  # multiplier on BasePickup's MoveToPlayerArea2D
const PICKUP_SPEED: float = 200.0      # default pull speed (px/s); per-pickup base can override

# Seconds of grace at the start of an expedition, before oxygen starts draining.
# Sized to outlast the intro animation (~3.0s) with a beat of clean screen after it.
const EXPEDITION_GRACE_PERIOD: float = 3.0

# Player Movement
const MINING_SPEED_MULTIPLIER: float = 0.0  # player movement speed while mining; 0 = they can't move while mining

# Starting Inventory Quantities
const INVENTORY_CAPACITY: int = 10  # max resources the player can carry in one expedition

# Mining & Drilling Stats
const DRILL_DAMAGE_PER_TICK: float = 10.0
const DRILL_CRIT_CHANCE: float = 0.0  # RATIO! [0,1]
const DRILL_CRIT_DAMAGE: float = 1.5
const DRILL_AREA_SIZE: float = 20.0
const DRILL_ATTACK_SPEED: float = 1

# Breakable / Resource Nodes Stats
const RESOURCE_SPAWN_CHANCE_ON_DAMAGED: float = 0
const FAILURE_KEEP_RATIO: float = 0.2

# Processor Stats
const PROCESSOR_SLOTS: int = 1
const PROCESSOR_SPEED: float = 1.0

## Registry of every stat that skills are allowed to modify: stat id -> base value.
## This is the single list of "modifiable stats" in the game: SkillModifiers builds
## its cache from these keys, so a skill in SkillDB pointing at a stat that is not
## listed here is reported as an error instead of silently doing nothing.
##
## To add a new upgradable stat: add the base value above, add it to this map, then
## read it through a SkillModifiers getter. Adding it here alone is not enough -
## something has to actually read it.
const BASE_VALUES: Dictionary = {
	"movement_speed": MOVEMENT_SPEED,
	"oxygen_tank_capacity": OXYGEN_TANK_CAPACITY,
	"bomb_charges": BOMB_CHARGES,
	"bomb_damage": BOMB_DAMAGE,
	"bomb_area_scale": BOMB_AREA_SCALE,
	"bomb_frag_count": BOMB_FRAG_COUNT,
	"camera_view_scale": CAMERA_VIEW_SCALE,
	"pickup_range_scale": PICKUP_RANGE_SCALE,
	"pickup_speed": PICKUP_SPEED,
	"inventory_capacity": INVENTORY_CAPACITY,
	"drill_damage_per_tick": DRILL_DAMAGE_PER_TICK,
	"drill_crit_chance": DRILL_CRIT_CHANCE,
	"drill_crit_damage": DRILL_CRIT_DAMAGE,
	"drill_area_size": DRILL_AREA_SIZE,
	"drill_attack_speed": DRILL_ATTACK_SPEED,
	"drop_chance_per_tick": RESOURCE_SPAWN_CHANCE_ON_DAMAGED,
	"failure_keep_ratio": FAILURE_KEEP_RATIO,
	"drops_on_destruction": 0.0,
	# Spawn-weight scalers. The real base is each entry's weight in that planet's
	# SpawnDistribution; these only register the ids so skills may target them.
	"bastet_common_weight": 1.0,
	# Processor	
	"processor_slots": PROCESSOR_SLOTS,
	"processor_speed": PROCESSOR_SPEED,
}
