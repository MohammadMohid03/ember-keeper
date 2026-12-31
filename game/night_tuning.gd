class_name NightTuning
extends Resource
## One night's numbers (tuning/scenario_<n>.tres). Everything a player feels in a night is set here.

@export var night_number := 1
@export var night_seconds := 240.0
## The story's one short line as the night starts, and as dawn comes.
@export var start_line := ""
@export var dawn_line := ""
## The last night: the lighthouse keeper's boat comes at dawn.
@export var last_night := false

@export_group("Fire")
@export var fire_max_fuel := 100.0
@export var fire_start_fuel := 100.0
## Fuel burned per second.
@export var fire_burn := 0.55
@export var log_fuel := 20.0
@export var light_max_radius := 11.0
@export var light_min_radius := 2.6

@export_group("Keeper")
@export var walk_speed := 4.6
## Fraction of speed lost per piece carried.
@export var carry_slow := 0.12
@export var carry_max := 3
@export var max_health := 100.0
## Health per second while inside the fire's light.
@export var heal_rate := 3.0
@export var gather_range := 2.0
@export var feed_range := 3.4

@export_group("Brand")
@export var brand_fuel_cost := 4.0
@export var brand_seconds := 45.0
@export var brand_radius := 3.2
@export var scare_radius := 6.5
@export var scare_cost := 9.0

@export_group("Building")
## Seconds a torch burns at the campfire's distance.
@export var torch_seconds := 70.0
@export var torch_radius := 4.2
## Metres from the campfire at which a torch burns twice as fast (three times at twice the distance).
@export var torch_distance_burn := 18.0
@export var torch_wood := 1
@export var wall_stone := 1
## Torches already standing when the night starts: [x, z, fuel] each.
@export var start_torches: Array[Vector3] = []
## Walls already standing when the night starts: [x, z, yaw in radians] each.
@export var start_walls: Array[Vector3] = []

@export_group("Storm")
## The night's storms: [seconds into the night it breaks, seconds it blows] each. None on a calm night.
@export var storms: Array[Vector2] = []
## Seconds of rising wind before it breaks: the time to raise walls.
@export var storm_warning := 12.0
## How many times faster an unsheltered fire burns at the storm's height.
@export var storm_burn := 1.8
@export var lightning_every := 9.0
## How near the fire a wall shelters it, metres.
@export var shelter_range := 6.0

@export_group("Working")
## Fallen trees and boulders on the island, each worked by GATHER taps.
@export var fallen_trees := 4
@export var boulders := 3
@export var chop_taps := 4
@export var chop_taps_axe := 2
@export var break_taps := 4
@export var break_taps_pick := 2

@export_group("Crafting")
## Costs: carried logs, then stones banked on the camp's pile.
@export var axe_wood := 1
@export var axe_stones := 2
@export var pick_wood := 1
@export var pick_stones := 3
@export var hearth_stones := 4
## The hearth's burn rate as a share of the open fire's.
@export var hearth_burn := 0.7

@export_group("Shades")
@export var shade_count := 3
## The kinds of the first creatures, in order; the rest are walkers.
## (Resources of the ShadeKind script; a plain Resource array so the text file loads it as written.)
@export var shade_kinds: Array[Resource] = []
@export var shade_speed := 2.3
@export var shade_damage := 12.0
@export var shade_hit_every := 1.4
## Detection range in the dark at a full fire, and how much it grows as the light shrinks.
@export var shade_notice := 9.0
@export var shade_notice_bold := 10.0
## Speed gained as the light shrinks (fraction).
@export var shade_bold_speed := 0.5

@export_group("Pieces")
@export var start_logs := 5
@export var start_stones := 4
@export var driftwood_every := 16.0
@export var driftwood_max := 6
