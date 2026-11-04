extends SceneTree
## Writes the sound sources of the game (T-011): assets/audio/<id>.sfxr, one per sound of
## game/systems/sound.gd. The gdfxr addon (MIT, addons/gdfxr) imports each .sfxr as an
## AudioStreamWAV. Parameters are sfxr's own (0..1, ramps −1..1), set by hand from the sfxr
## categories (hit, pickup, powerup, explosion, blip) — no files from the internet.
## Run, then import:
##   godot --headless --path . -s res://tools/make_sounds.gd
##   godot --headless --path . --import
## The owner can open any .sfxr in the gdfxr panel of the editor and tune it by ear.

const SFXRConfig := preload("res://addons/gdfxr/SFXRConfig.gd")
const OUT_DIR: String = "res://assets/audio/"

## wave: 0 square, 1 sawtooth, 2 sine, 3 noise. Missing keys keep SFXRConfig.reset() values.
const SOUNDS: Dictionary[String, Dictionary] = {
	# Short dry tick of an auto attack hit.
	"hit": {"wave": 0, "p_base_freq": 0.55, "p_freq_ramp": -0.55, "p_duty": 0.3,
		"p_env_sustain": 0.02, "p_env_decay": 0.2, "p_env_punch": 0.2, "p_hpf_freq": 0.1, "sound_vol": 0.35},
	# Crit: brighter hit with a jump up.
	"crit": {"wave": 0, "p_base_freq": 0.68, "p_freq_ramp": -0.3, "p_duty": 0.15,
		"p_env_sustain": 0.1, "p_env_decay": 0.3, "p_env_punch": 0.55,
		"p_arp_speed": 0.55, "p_arp_mod": 0.45, "sound_vol": 0.45},
	# Enemy death: a short noise pop.
	"enemy_death": {"wave": 3, "p_base_freq": 0.32, "p_freq_ramp": -0.25,
		"p_env_sustain": 0.08, "p_env_decay": 0.3, "p_env_punch": 0.35, "sound_vol": 0.35},
	# Hero hurt: low saw thud.
	"hero_hurt": {"wave": 1, "p_base_freq": 0.33, "p_freq_ramp": -0.45,
		"p_env_sustain": 0.12, "p_env_decay": 0.3, "p_env_punch": 0.45, "p_lpf_freq": 0.6, "sound_vol": 0.5},
	# Crystal picked up: coin blip with a step up.
	"gem_pickup": {"wave": 0, "p_base_freq": 0.62, "p_duty": 0.4,
		"p_env_sustain": 0.08, "p_env_decay": 0.28, "p_env_punch": 0.45,
		"p_arp_speed": 0.55, "p_arp_mod": 0.5, "sound_vol": 0.3},
	# New level: rising powerup with repeats.
	"level_up": {"wave": 0, "p_base_freq": 0.34, "p_freq_ramp": 0.22, "p_duty": 0.4,
		"p_repeat_speed": 0.6, "p_env_sustain": 0.3, "p_env_decay": 0.4, "p_env_punch": 0.2, "sound_vol": 0.45},
	# Cast die rolling (~0.3 s): fast clicking ticks.
	"cast_roll": {"wave": 3, "p_base_freq": 0.75, "p_repeat_speed": 0.82,
		"p_env_sustain": 0.36, "p_env_decay": 0.12, "p_hpf_freq": 0.35, "sound_vol": 0.3},
	# Natural 20: bright fanfare — chord jump, vibrato, long tail.
	"natural_20": {"wave": 0, "p_base_freq": 0.45, "p_freq_ramp": 0.04, "p_duty": 0.25,
		"p_env_sustain": 0.28, "p_env_decay": 0.55, "p_env_punch": 0.65,
		"p_arp_speed": 0.62, "p_arp_mod": 0.5, "p_vib_strength": 0.18, "p_vib_speed": 0.55,
		"p_pha_offset": 0.1, "p_pha_ramp": 0.05, "sound_vol": 0.55},
	# Thunderwave: low rumble boom.
	"thunderwave": {"wave": 3, "p_base_freq": 0.12, "p_freq_ramp": 0.0,
		"p_env_sustain": 0.18, "p_env_decay": 0.42, "p_env_punch": 0.6, "p_lpf_freq": 0.5, "sound_vol": 0.5},
	# Fireball explosion: big noise blast with a phaser.
	"fireball": {"wave": 3, "p_base_freq": 0.26, "p_freq_ramp": -0.15,
		"p_env_sustain": 0.25, "p_env_decay": 0.52, "p_env_punch": 0.75,
		"p_pha_offset": 0.2, "p_pha_ramp": -0.1, "sound_vol": 0.55},
	# DM Roll: soft sine chime.
	"dm_roll": {"wave": 2, "p_base_freq": 0.42, "p_env_sustain": 0.2, "p_env_decay": 0.45,
		"p_env_punch": 0.3, "p_arp_speed": 0.5, "p_arp_mod": 0.3,
		"p_vib_strength": 0.25, "p_vib_speed": 0.4, "sound_vol": 0.45},
	# Ogre approaches: low growl.
	"ogre_spawn": {"wave": 1, "p_base_freq": 0.16, "p_freq_ramp": -0.05,
		"p_env_sustain": 0.3, "p_env_decay": 0.4, "p_env_punch": 0.2,
		"p_vib_strength": 0.4, "p_vib_speed": 0.3, "p_lpf_freq": 0.4, "sound_vol": 0.5},
	# Boss rises: longer, deeper growl.
	"boss_spawn": {"wave": 1, "p_base_freq": 0.11, "p_freq_ramp": -0.02,
		"p_env_sustain": 0.55, "p_env_decay": 0.6, "p_env_punch": 0.3,
		"p_vib_strength": 0.5, "p_vib_speed": 0.2, "p_lpf_freq": 0.35, "sound_vol": 0.55},
	# Victory: rising fanfare.
	"victory": {"wave": 0, "p_base_freq": 0.38, "p_freq_ramp": 0.05, "p_duty": 0.25,
		"p_env_sustain": 0.4, "p_env_decay": 0.6, "p_env_punch": 0.3,
		"p_arp_speed": 0.45, "p_arp_mod": 0.6, "sound_vol": 0.5},
	# Hero death: falling saw with vibrato.
	"hero_death": {"wave": 1, "p_base_freq": 0.4, "p_freq_ramp": -0.22,
		"p_env_sustain": 0.4, "p_env_decay": 0.6, "p_vib_strength": 0.3, "p_vib_speed": 0.5,
		"p_lpf_freq": 0.6, "sound_vol": 0.5},
}


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var failed: int = 0
	for id: String in SOUNDS:
		var config: SFXRConfig = SFXRConfig.new()
		config.reset()
		var params: Dictionary = SOUNDS[id]
		for key: String in params:
			if key == "wave":
				config.wave_type = int(params[key])
			else:
				config.set(key, float(params[key]))
		var path: String = OUT_DIR + id + ".sfxr"
		var err: int = config.save(path)
		if err != OK:
			failed += 1
			printerr("make_sounds: cannot write %s (%d)" % [path, err])
		else:
			print("make_sounds: %s" % path)
	quit(1 if failed > 0 else 0)
