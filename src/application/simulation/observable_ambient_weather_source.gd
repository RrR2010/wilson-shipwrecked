class_name ObservableAmbientWeatherSource
extends RefCounted

const PerceptionResult = preload("res://src/domain/cognition/perception_result.gd")
const PerceptualEvidence = preload("res://src/domain/cognition/perceptual_evidence.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")

## Weather authority is read only here, at an authored ambient-sensing boundary.
## The signal is a fresh Wilson-accessible observation, not a cognition World read.
## Reprojection each step also reconstructs the cue after restore.
var _environment
var _observer
var _property_id
var _content
var _wetting_condition: StringName
var _sequence := 0


## `wetting_condition` is the weather condition that wets; any weather with it above
## zero raises the cue.
func _init(environment, observer, property_id, content, wetting_condition: StringName) -> void:
	assert(content != null and wetting_condition != &"", "Ambient weather needs content and the wetting condition")
	_environment = environment
	_observer = observer
	_property_id = property_id
	_content = content
	_wetting_condition = wetting_condition


func collect(_step = null):
	_sequence += 1
	var weather = _content.get_weather_definition(_environment.weather)
	var wetting: bool = weather != null and weather.condition(_wetting_condition) > 0.0
	var evidence = PerceptualEvidence.new(
		EpistemicClaim.property_claim(_observer, _property_id, wetting),
		0.95, StringName("ambient_weather_%d" % _sequence), &"ambient"
	)
	return PerceptionResult.new([], [evidence])
