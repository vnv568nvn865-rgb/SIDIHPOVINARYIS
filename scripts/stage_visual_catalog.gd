extends RefCounted
class_name StageVisualCatalog

const FOREST_PROPS := [
	"res://assets/forest/tree_broadleaf.svg",
	"res://assets/forest/tree_conifer.svg",
	"res://assets/forest/tree_willow.svg"
]

static func get_visual(level_number: int) -> Dictionary:
	var c := {
		"prop_paths": FOREST_PROPS,
		"ground_texture": "res://assets/forest/ground_detail.svg",
		"roof_texture": "res://assets/forest/canopy_detail.svg",
		"grass_texture": "res://assets/forest/impostor_grass.svg",
		"prop_size": Vector2(5.4, 8.8),
		"ground_moss": Color(0.15, 0.25, 0.085),
		"ground_stone": Color(0.34, 0.32, 0.25),
		"roof_tint": Color(0.78, 0.88, 0.66),
		"ambient": Color(0.46, 0.56, 0.36),
		"sun": Color(1.0, 0.91, 0.78),
		"fog": Color(0.48, 0.57, 0.43),
		"rock": Color(0.29, 0.30, 0.25),
		"use_grass": true,
		"use_roots": true
	}
	match level_number:
		4:
			c.merge({"prop_paths":["res://assets/stages/desert_cactus.svg"],"ground_texture":"res://assets/stages/ground_desert.svg","roof_texture":"","prop_size":Vector2(3.5,6.8),"ground_moss":Color(0.72,0.48,0.22),"ground_stone":Color(0.48,0.31,0.18),"roof_tint":Color(0.92,0.68,0.39),"ambient":Color(0.72,0.57,0.39),"sun":Color(1.0,0.77,0.49),"fog":Color(0.82,0.65,0.43),"rock":Color(0.49,0.34,0.22),"use_grass":false,"use_roots":false}, true)
		5:
			c.merge({"prop_paths":["res://assets/stages/volcanic_spire.svg"],"ground_texture":"res://assets/stages/ground_volcanic.svg","roof_texture":"","prop_size":Vector2(5.0,8.0),"ground_moss":Color(0.19,0.12,0.10),"ground_stone":Color(0.40,0.19,0.12),"roof_tint":Color(0.35,0.16,0.13),"ambient":Color(0.35,0.22,0.20),"sun":Color(1.0,0.48,0.25),"fog":Color(0.38,0.20,0.18),"rock":Color(0.18,0.16,0.16),"use_grass":false,"use_roots":false}, true)
		6:
			c.merge({"prop_paths":["res://assets/stages/freshwater_reeds.svg"],"ground_texture":"res://assets/stages/ground_freshwater.svg","roof_texture":"","prop_size":Vector2(4.4,7.0),"ground_moss":Color(0.13,0.36,0.28),"ground_stone":Color(0.20,0.32,0.29),"roof_tint":Color(0.34,0.70,0.69),"ambient":Color(0.30,0.58,0.52),"sun":Color(0.68,0.95,0.83),"fog":Color(0.28,0.58,0.57),"rock":Color(0.20,0.37,0.34),"use_grass":true,"use_roots":false}, true)
		7:
			c.merge({"prop_paths":["res://assets/stages/ocean_coral.svg"],"ground_texture":"res://assets/stages/ground_ocean.svg","roof_texture":"","prop_size":Vector2(4.6,7.2),"ground_moss":Color(0.10,0.34,0.43),"ground_stone":Color(0.23,0.37,0.43),"roof_tint":Color(0.18,0.55,0.74),"ambient":Color(0.22,0.47,0.63),"sun":Color(0.55,0.85,1.0),"fog":Color(0.20,0.47,0.64),"rock":Color(0.23,0.36,0.43),"use_grass":false,"use_roots":false}, true)
		8:
			c.merge({"prop_paths":["res://assets/stages/ice_crystal.svg"],"ground_texture":"res://assets/stages/ground_ice.svg","roof_texture":"","prop_size":Vector2(4.8,8.4),"ground_moss":Color(0.62,0.82,0.89),"ground_stone":Color(0.28,0.48,0.60),"roof_tint":Color(0.55,0.84,0.96),"ambient":Color(0.53,0.77,0.90),"sun":Color(0.80,0.94,1.0),"fog":Color(0.62,0.82,0.91),"rock":Color(0.40,0.62,0.70),"use_grass":false,"use_roots":false}, true)
		9:
			c.merge({"prop_paths":["res://assets/stages/rainforest_palm.svg"],"ground_texture":"res://assets/stages/ground_rainforest.svg","roof_texture":"","prop_size":Vector2(5.8,9.2),"ground_moss":Color(0.12,0.30,0.10),"ground_stone":Color(0.29,0.32,0.19),"roof_tint":Color(0.55,0.83,0.45),"ambient":Color(0.34,0.53,0.30),"sun":Color(0.88,1.0,0.69),"fog":Color(0.36,0.58,0.34),"rock":Color(0.27,0.31,0.20),"use_grass":true,"use_roots":true}, true)
		10:
			c.merge({"prop_paths":["res://assets/stages/crystal_cluster.svg"],"ground_texture":"res://assets/stages/ground_crystal.svg","roof_texture":"","prop_size":Vector2(5.2,8.0),"ground_moss":Color(0.16,0.23,0.43),"ground_stone":Color(0.30,0.24,0.47),"roof_tint":Color(0.30,0.39,0.68),"ambient":Color(0.32,0.37,0.62),"sun":Color(0.65,0.80,1.0),"fog":Color(0.24,0.31,0.55),"rock":Color(0.23,0.25,0.39),"use_grass":false,"use_roots":false}, true)
		11, 12:
			c.merge({"prop_paths":["res://assets/stages/scifi_pillar.svg"],"ground_texture":"res://assets/stages/ground_scifi.svg","roof_texture":"","prop_size":Vector2(4.8,8.6),"ground_moss":Color(0.09,0.15,0.28),"ground_stone":Color(0.20,0.27,0.43),"roof_tint":Color(0.14,0.25,0.50),"ambient":Color(0.20,0.31,0.53),"sun":Color(0.36,0.78,1.0),"fog":Color(0.12,0.22,0.40),"rock":Color(0.16,0.21,0.34),"use_grass":false,"use_roots":false}, true)
		13:
			c.merge({"prop_paths":["res://assets/stages/crystal_cluster.svg"],"ground_texture":"res://assets/stages/ground_crystal.svg","roof_texture":"","prop_size":Vector2(5.8,8.8),"roof_tint":Color(0.45,0.25,0.65),"ambient":Color(0.42,0.28,0.61),"sun":Color(0.85,0.66,1.0),"fog":Color(0.34,0.22,0.52),"use_grass":false,"use_roots":false}, true)
		14:
			c.merge({"prop_paths":["res://assets/stages/scifi_pillar.svg"],"ground_texture":"res://assets/stages/ground_scifi.svg","roof_texture":"","prop_size":Vector2(5.4,9.0),"roof_tint":Color(0.70,0.58,0.88),"ambient":Color(0.48,0.42,0.68),"sun":Color(0.78,0.72,1.0),"fog":Color(0.38,0.34,0.59),"use_grass":false,"use_roots":false}, true)
		15:
			c.merge({"prop_paths":["res://assets/stages/volcanic_spire.svg"],"ground_texture":"res://assets/stages/ground_volcanic.svg","roof_texture":"","prop_size":Vector2(6.0,9.2),"roof_tint":Color(0.46,0.26,0.24),"ambient":Color(0.42,0.26,0.24),"sun":Color(1.0,0.61,0.36),"fog":Color(0.38,0.22,0.20),"use_grass":false,"use_roots":false}, true)
	return c
