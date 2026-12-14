class_name SkillDB

## Money cost to buy one level of an upgrade when a skill does not define its own.
## To change a single upgrade's price, edit its "cost" field below.
## To change the price for every upgrade at once, edit this value.
const DEFAULT_UPGRADE_COST: int = 100
const DEFAULT_CURRENCY := ResourceDB.WHITE_CHIP

#region usable for skill tree
static var _used_ids: Dictionary[StringName, bool] = {}

## True if at least one skill, at any rank, costs this resource. 
static func uses_resource(id: StringName) -> bool:
	if _used_ids.is_empty():
		for skill_id in DATABASE:
			for rank_cost in DATABASE[skill_id].get("cost", []):
				for t in rank_cost:
					_used_ids[t.id] = true
	return _used_ids.has(id)
#endregion



const DATABASE: Dictionary = {
	"center_node": {
		"name": "Impact Drill",
		"description": "A drill and a suit. That's all you have... for now.",
		"cost": [{}],
		"effects": {}
	},
	"drill_damage": {
		"name": "Torque Power",
		"description": "Increase drill damage per tick.",
		"cost": [{ResourceDB.WHITE_CHIP: 5}],
		"effects": {
			"drill_damage_per_tick": {
				"type": "ADDITIVE",
				"value": 0.5
			}
		}
	},
	"drill_damage_2": {
		"name": "That's gonna hurt",
		"description": "Significantly increase drill damage per tick.",
		"cost": [{ResourceDB.WHITE_CHIP: 30}],
		"effects": {
			"drill_damage_per_tick": {
				"type": "ADDITIVE",
				"value": 1.5
			}
		}
	},
	"drill_speed_1": {
		"name": "Drill Speed",
		"description": "Increase drill attack speed.",
		"cost": [{ResourceDB.WHITE_CHIP: 7}],
		"effects": {
			"drill_attack_speed": {
				"type": "ADDITIVE",
				"value": 0.2
			}
		}
	},
	
	"drill_speed_2": {
		"name": "More Drill Speed",
		"description": "Significantly increase drill attack speed.",
		"cost": [{ResourceDB.WHITE_CHIP: 17}],
		"effects": {
			"drill_attack_speed": {
				"type": "ADDITIVE",
				"value": 0.3
			}
		}
	},
	"drill_crit": {
		"name": "+10% Crit chance",
		"description": "Unlock chance of critical damage per tick",
		"cost": [{ResourceDB.WHITE_CHIP: 8}],
		"effects": {
			"drill_crit_chance": {
				"type": "FLAT",
				"value": 0.1
			}
		}
	},
	"drill_crit_2": {
		"name": "Superior Technique",
		"description": "Increase chance of critical damage per tick",
		"cost": [{ResourceDB.WHITE_CHIP: 15}],
		"effects": {
			"drill_crit_chance": {
				"type": "FLAT",
				"value": 0.1
			}
		}
	},
	"drill_crit_damage": {
		"name": "Devastating Criticals",
		"description": "Increase critical damage multiplier.",
		"cost": [{ResourceDB.WHITE_CHIP: 13}, {ResourceDB.WHITE_CHIP: 17}],
		"effects": {
			"drill_crit_damage": {
				"type": "ADDITIVE",
				"value": 1
			}
		}
	},
	"drill_area": {
		"name": "Big Drilling",
		"description": "Increase drill area size.",
		"cost": [{ResourceDB.WHITE_CHIP: 8}],
		"effects": {
			"drill_area_size": {
				"type": "ADDITIVE",
				"value": 0.5
			}
		}
	},
	"drill_area_2": {
		"name": "Big Ass Drill",
		"description": "Significantly increase drill area size.",
		"cost": [{ResourceDB.WHITE_CHIP: 30}],
		"effects": {
			"drill_area_size": {
				"type": "ADDITIVE",
				"value": 1
			}
		}
	},
	"oxygen_capacity": {
		"name": "Oxygen Reserve",
		"description": "Increase oxygen tank capacity.",
		"cost": [{ResourceDB.WHITE_CHIP: 2}],
		"effects": {
			"oxygen_tank_capacity": {
				"type": "ADDITIVE",
				"value": 0.15
			}
		}
	},
	"oxygen_capacity_2": {
		"name": "Bigger Oxygen Reserve",
		"description": "Increase oxygen tank capacity.",
		"cost": [{ResourceDB.WHITE_SQUARE: 7}],
		"effects": {
			"oxygen_tank_capacity": {
				"type": "ADDITIVE",
				"value": 0.15
			}
		}
	},
	"chip_chance_unlock": {
		"name": "Unlock chipping tech",
		"description": "Unlock chance to find additional resources while drilling.",
		"cost": [{ResourceDB.WHITE_CHIP: 50}],
		"effects": {
			"drop_chance_per_tick": {
				"type": "FLAT",
				"value": 0.05
			}
		}
	},
	"chip_chance": {
		"name": "Firmer chisel",
		"description": "Increase chance to find additional resources while drilling.",
		"cost": [{ResourceDB.WHITE_CHIP: 25}, {ResourceDB.WHITE_CHIP: 25}],
		"effects": {
			"drop_chance_per_tick": {
				"type": "FLAT",
				"value": 0.05
			}
		}
	},
	"destroy_drops": {
		"name": "Precise Drilling",
		"description": "Increase drops generated when a node is destroyed.",
		"cost": [{ResourceDB.WHITE_CHIP: 50}, {ResourceDB.WHITE_CHIP: 50}],
		"effects": {
			"drops_on_destruction": {
				"type": "FLAT",
				"value": 1
			}
		}
	},
	"move_speed": {
		"name": "Thruster Tuning",
		"description": "Increase movement speed.",
		"cost": [{ResourceDB.WHITE_CHIP: 80}],
		"effects": {
			"movement_speed": {
				"type": "ADDITIVE",
				"value": 0.10
			}
		}
	},
	"inventory_capacity": {
		"name": "Big Bag",
		"description": "Increase expedition inventory capacity",
		"cost": [{ResourceDB.WHITE_CHIP: 6}],
		"effects": {
			"inventory_capacity": {
				"type": "FLAT",
				"value": 10.0
			}
		}
	},
	"inventory_capacity_2": {
		"name": "Massive Bag",
		"description": "Significantly increase expedition inventory capacity",
		"cost": [{ResourceDB.WHITE_CHIP: 100}],
		"effects": {
			"inventory_capacity": {
				"type": "FLAT",
				"value": 80.0
			}
		}
	},
	"zoom": {
		"name": "Superior Vision",
		"description": "Zoom out during the expedition so you can see mining nodes further away.",
		# Placeholder price 
		"cost": [{ResourceDB.WHITE_CHIP: 50}],
		"effects": {
			"camera_view_scale": {
				"type": "ADDITIVE",
				"value": 0.2
			}
		}
	},
	"magnet range": {
		"name": "Pickup range",
		"description": "Increase Resources Pickup range.",
		# Placeholder price 
		"cost": [{ResourceDB.WHITE_CHIP: 30}, {ResourceDB.WHITE_CHIP: 60}, {ResourceDB.WHITE_CHIP: 90}],
		"effects": {
			"pickup_range_scale": {
				"type": "ADDITIVE",
				"value": 0.5
			}
		}
	},
	"magnet strength": {
		"name": "Pickup strength",
		"description": "Resources within pickup range come towards you faster.",
		# Placeholder price 
		"cost": [{ResourceDB.WHITE_CHIP: 30}, {ResourceDB.WHITE_CHIP: 60}, {ResourceDB.WHITE_CHIP: 90}],
		"effects": {
			"pickup_speed": {
				"type": "ADDITIVE",
				"value": 1.0
			}
		}
	},
	"bomb_unlock": {
		"name": "Unlock Geofracturing Device",
		"description": "Unlock a powerful device which fractures rocks in an area. Use with space bar (⎵) or Right Mouse Button (RMB).",
		"cost": [{ResourceDB.BLUE_DIAMOND: 1}],
		"effects": {
			"bomb_charges": {
				"type": "FLAT",
				"value": 1.0
			}
		}
	},
	"bomb_charges": {
		"name": "+1 GDF charge",
		"description": "Unlock additional Geofracturing Device charge.",
		"cost": [{ResourceDB.BLUE_DIAMOND: 2, ResourceDB.WHITE_CHIP: 60}],
		"effects": {
			"bomb_charges": {
				"type": "FLAT",
				"value": 1.0
			}
		}
	},
	"bomb_charges_2": {
		"name": "+1 GDF charge",
		"description": "Unlock additional Geofracturing Device charge.",
		"cost": [{ResourceDB.BLUE_DIAMOND: 4, ResourceDB.WHITE_CHIP: 90}],
		"effects": {
			"bomb_charges": {
				"type": "FLAT",
				"value": 1.0
			}
		}
	},
	"bomb_charges_3": {
		"name": "+1 GDF charge",
		"description": "Unlock additional Geofracturing Device charge.",
		"cost": [{ResourceDB.BLUE_DIAMOND: 10, ResourceDB.WHITE_CHIP: 120}],
		"effects": {
			"bomb_charges": {
				"type": "FLAT",
				"value": 1.0
			}
		}
	},
	"bomb_area": {
		"name": "+ GFD Area",
		"description": "Increase Geofracturing Device's area of effect.",
		"cost": [{ResourceDB.WHITE_CHIP: 100}],
		"effects": {
			"bomb_area_scale": {
				"type": "ADDITIVE",
				"value": 0.2
			}
		}
	},
	"bomb_damage": {
		"name": "+ GFD Damage",
		"description": "Increase Geofracturing Device's damage.",
		"cost": [{ResourceDB.WHITE_CHIP: 200}],
		"effects": {
			"bomb_damage": {
				"type": "ADDITIVE",
				"value": 1.0
			}
		}
	},
	"bomb_frag": {
		"name": "Fragmentation GFD",
		"description": "Detonating a GFD scatters smaller charges around it.",
		# Placeholder cost.
		"cost": [{ResourceDB.WHITE_CHIP: 300}],
		"effects": {
			"bomb_frag_count": {
				"type": "FLAT",
				"value": 3.0
			}
		}
	},
	"bomb_throw": {
		"name": "GFD displacement",
		"description": "Unlock the ability to throw GFDs (hold to throw)",
		"cost": [{ResourceDB.WHITE_CHIP: 60}],
		"effects": {}
	},
	"processor_slots": {
		"name": "Parallel Processing",
		"description": "Adds one more row to the Material Processor.",
		# One rank per extra row: base 1 + 3 ranks = ProcessorManager.MAX_SLOTS (4).
		"cost": [{ResourceDB.WHITE_CHIP: 20}],
		"effects": {
			"processor_slots": {
				"type": "FLAT",
				"value": 1.0
			}
		}
	},
	"processor_slots_2": {
		"name": "Parallel Processing",
		"description": "Adds one more row to the Material Processor.",
		# One rank per extra row: base 1 + 3 ranks = ProcessorManager.MAX_SLOTS (4).
		"cost": [{ResourceDB.WHITE_CHIP: 60}],
		"effects": {
			"processor_slots": {
				"type": "FLAT",
				"value": 1.0
			}
		}
	},
	"processor_speed": {
		"name": "Boosted Processing",
		"description": "Increase Material Processor conversion speed.",
		# 3 ranks × +25% = 1.75x speed (cycle_time = duration / 1.75). 
		# Placeholder prices.
		"cost": [{ResourceDB.WHITE_CHIP: 25}, {ResourceDB.WHITE_CHIP: 45}, {ResourceDB.WHITE_CHIP: 70}],
		"effects": {
			"processor_speed": {
				"type": "ADDITIVE",
				"value": 0.25
			}
		}
	},
	# ---------------- PLANET SPECIFIC
	"deep_scan_bastet": {
		"name": "Deep Scan: Bastet",
		"description": "Improve mining nodes quality on Bastet",
		"cost": [{ResourceDB.WHITE_CHIP: 30}, {ResourceDB.WHITE_CHIP: 60}],
		"effects": {
			"bastet_common_weight": 
				{"type": "ADDITIVE",
				 "value": -0.5}
		}
	},
	
	# ---------------- DESTINATION UNLOCK
	"new_destination_yam": {
		"name": "New Destination: Yam",
		"description": "Unlock a new destination",
		"cost": [{ResourceDB.HYPERFUEL: 1}],
		"effects": {
		}
	},
	"layer_skip": {
		"name": "Tectonic Plate Drill",
		"description": "Start an expedition on a previously reached depth.",
		# Placeholder cost.
		"cost": [{ResourceDB.WHITE_CHIP: 50}],
		"effects": {}
	},
	
	
	#"XXX": {
	#"name": "XXX Box",
	#"description": "Keep more of your cargo when an expedition fails.",
	#"cost": [ {ResourceDB.WHITE_CHIP: 40}, {ResourceDB.WHITE_CHIP: 80} ],
	#"effects": {
	#"failure_keep_ratio": {"type": "ADDITIVE", "value": 0.25}
	#}
	#},
}
