class_name FloraSpecies
extends RefCounted
## Species data for everything that is drawn with leaf-cluster cards, and the ids of the
## species added by the flora pass. TreeBuilder owns the enum; the ids here MUST match it
## (tests/probes/env_shots.gd and the parse test would show a mismatch as the wrong tree).
## This file references neither TreeBuilder nor Vegetation, because they reference it.

const BANYAN := 0
const PALM := 1
const MANGO := 2
const SAL := 3
const DEAD := 4
const BUSH := 5
const ROCK := 6
const PIPAL := 7
const ASHOKA := 8
const JAMUN := 9
const ARJUNA := 10
const BAMBOO := 11
const PLANTAIN := 12
const TULSI := 13
const KUSHA := 14
const LOTUS := 15
const COUNT := 16

const NAMES := [
	"banyan",
	"palm",
	"mango",
	"sal",
	"dead",
	"bush",
	"rock",
	"pipal",
	"ashoka",
	"jamun",
	"arjuna",
	"bamboo",
	"plantain",
	"tulsi",
	"kusha",
	"lotus"
]

# Trunk collision, per species: radius and height. 0 radius = walk through it.
const TRUNK_RADIUS := [1.05, 0.24, 0.46, 0.40, 0.30, 0.0, 0.85, 0.62, 0.36, 0.50, 0.55, 0.0, 0.0, 0.0, 0.0, 0.0]
const TRUNK_HEIGHT := [7.0, 9.0, 6.0, 8.0, 5.0, 0.0, 1.6, 7.0, 4.0, 7.0, 8.0, 0.0, 0.0, 0.0, 0.0, 0.0]


## Per-species card look. `tex` is under assets/textures; tints multiply it.
static func card_table(species: int) -> Dictionary:
	match species:
		BANYAN:
			return {
				"tex": "flora/card_banyan",
				"size": 2.5,
				"aspect": 0.80,
				"count_mul": 0.62,
				"gain": 1.15,
				"tint_a": Vector3(1.05, 1.05, 0.95),
				"tint_b": Vector3(0.78, 0.92, 0.80),
				"trans": Vector3(0.50, 0.72, 0.24)
			}
		MANGO:
			return {
				"tex": "flora/card_mango",
				"size": 1.85,
				"aspect": 0.85,
				"count_mul": 0.60,
				"gain": 1.2,
				"tint_a": Vector3(1.05, 1.05, 0.95),
				"tint_b": Vector3(0.80, 0.92, 0.82),
				"trans": Vector3(0.46, 0.68, 0.20)
			}
		SAL:
			return {
				"tex": "flora/card_sala",
				"size": 2.1,
				"aspect": 0.85,
				"count_mul": 0.60,
				"gain": 1.2,
				"tint_a": Vector3(1.06, 1.06, 0.92),
				"tint_b": Vector3(0.82, 0.94, 0.80),
				"trans": Vector3(0.48, 0.70, 0.22)
			}
		BUSH:
			return {
				"tex": "flora/card_jamun",
				"size": 1.05,
				"aspect": 0.85,
				"count_mul": 0.55,
				"gain": 1.2,
				"tint_a": Vector3(1.22, 1.14, 0.80),
				"tint_b": Vector3(0.95, 1.0, 0.70),
				"trans": Vector3(0.54, 0.76, 0.26)
			}
		PIPAL:
			return {
				"tex": "flora/card_pipal",
				"size": 2.2,
				"aspect": 0.82,
				"count_mul": 0.62,
				"gain": 1.12,
				"tint_a": Vector3(1.05, 1.05, 0.95),
				"tint_b": Vector3(0.86, 0.96, 0.84),
				"trans": Vector3(0.62, 0.80, 0.24)
			}
		ASHOKA:
			return {
				"tex": "flora/card_ashoka",
				"size": 1.9,
				"aspect": 0.95,
				"count_mul": 0.7,
				"gain": 1.1,
				"tint_a": Vector3(1.0, 1.0, 1.0),
				"tint_b": Vector3(0.82, 0.9, 0.82),
				"trans": Vector3(0.6, 0.5, 0.2),
				"cells": [0, 1],
				"flower_cells": [2, 3],
				"flower_frac": 0.38
			}
		JAMUN:
			return {
				"tex": "flora/card_jamun",
				"size": 1.9,
				"aspect": 0.85,
				"count_mul": 0.62,
				"gain": 1.2,
				"tint_a": Vector3(1.05, 1.05, 0.98),
				"tint_b": Vector3(0.80, 0.92, 0.84),
				"trans": Vector3(0.40, 0.66, 0.28)
			}
		ARJUNA:
			return {
				"tex": "flora/card_arjuna",
				"size": 1.9,
				"aspect": 0.90,
				"count_mul": 0.62,
				"gain": 1.1,
				"tint_a": Vector3(1.05, 1.06, 1.0),
				"tint_b": Vector3(0.84, 0.94, 0.88),
				"trans": Vector3(0.56, 0.76, 0.34)
			}
		BAMBOO:
			return {
				"tex": "flora/card_bamboo",
				"size": 1.7,
				"aspect": 0.95,
				"count_mul": 0.7,
				"gain": 1.15,
				"tint_a": Vector3(1.05, 1.05, 0.9),
				"tint_b": Vector3(0.88, 0.96, 0.8),
				"trans": Vector3(0.7, 0.8, 0.25),
				"droop": 0.5,
				"tilt": 0.8
			}
		TULSI:
			return {
				"tex": "flora/card_tulsi",
				"size": 0.62,
				"aspect": 0.9,
				"count_mul": 0.6,
				"gain": 1.2,
				"tint_a": Vector3(1.05, 1.05, 1.0),
				"tint_b": Vector3(0.86, 0.94, 0.9),
				"trans": Vector3(0.45, 0.6, 0.3)
			}
		_:
			return {}


static func has_cards(species: int) -> bool:
	return not card_table(species).is_empty()


## Card cfg for FloraCards, scaled for the LOD: MID trades count for size and drops to flat
## quads; FAR is a handful of big flat clusters standing in for the whole crown.
static func card_spec(species: int, lod: int) -> Dictionary:
	var t := card_table(species)
	if t.is_empty():
		return {}
	var c := FloraCards.card_cfg()
	for k in ["size", "aspect", "count_mul", "droop", "tilt", "cells", "flower_cells", "flower_frac"]:
		if t.has(k):
			c[k] = t[k]
	match lod:
		0:
			pass
		1:
			c["size"] = float(c.size) * 1.45
			c["count_mul"] = float(c.count_mul) * 0.46
			c["segs"] = 1
		_:
			c["size"] = float(c.size) * 2.5
			c["count_mul"] = 1.0  # FAR builders pass the cluster count they want directly
			c["segs"] = 1
	return c
