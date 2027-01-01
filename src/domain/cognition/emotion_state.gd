class_name EmotionState
extends RefCounted

## One short-lived emotion about a subject: an individual, or every thing of a kind.

var emotion: StringName
## The appraisal that raised it.
var appraisal: StringName
var peak: float
var age: float = 0.0
var fade: float
## The individual it is about; null when it is about a kind.
var subject = null
var kind: StringName = &""
## The act it came from.
var action: StringName = &""
## Harm felt from the subject; an emotion with harm makes it look more dangerous.
var harm: float = 0.0
## Set once a response was acted out; it is not acted out again until raised anew.
var answered := false
## How often he has confronted it in vain.
var blows := 0
## Whether it has had its moment, or gave way to the reaction to something weightier.
var shown := false


func intensity() -> float:
	return peak * maxf(0.0, 1.0 - age / fade)


func key() -> String:
	return "%s|%s|%s" % [emotion, String(kind) if subject == null else subject.sort_key(), action]
