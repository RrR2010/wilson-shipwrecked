class_name EmotionResponses
extends RefCounted

## Which emotions call for which act. A response is scoped to its emotion's
## subject: confronting and celebrating take that individual, avoiding any thing
## it is about, repeating the same act with the same kind. When the subject has no
## body, an act declared for that cause answers instead. Pure reads.

const EmotionDefinition = preload("res://src/domain/content/emotion_definition.gd")

const TARGET: StringName = &"target"


static func concerns(state, response: StringName, action, bindings, kinds: Dictionary) -> bool:
	if response == EmotionDefinition.REPEAT:
		return action.id.value == state.action and kinds.get(TARGET, &"") == state.kind
	if not action.bodiless_causes.is_empty():
		return action.responses.has(response) and state.subject == null and action.bodiless_causes.has(state.kind)
	if not action.responses.has(response) or not bindings.has(TARGET):
		return false
	var same_individual: bool = state.subject != null and bindings.get_subject(TARGET).equals(state.subject)
	if response == EmotionDefinition.AVOID:
		return same_individual or (state.subject == null and kinds.get(TARGET, &"") == state.kind)
	return same_individual


## False only when called_for() is empty for this act whatever its participants.
static func may_call_for(emotions, content, action) -> bool:
	for state in emotions.active():
		var definition = content.get_emotion_definition(state.emotion)
		if definition == null or state.answered:
			continue
		for response in EmotionDefinition.RESPONSES:
			if not definition.responses.has(response) or state.intensity() < float(definition.responses[response]):
				continue
			if (action.id.value == state.action) if response == EmotionDefinition.REPEAT else action.responses.has(response):
				return true
	return false


## Emotions strong enough to call for this act and not yet answered:
## [state, response] pairs in stable order.
static func called_for(emotions, content, action, bindings, kinds: Dictionary) -> Array:
	var result: Array = []
	for state in emotions.active():
		var definition = content.get_emotion_definition(state.emotion)
		if definition == null or state.answered:
			continue
		for response in EmotionDefinition.RESPONSES:
			if not definition.responses.has(response) or state.intensity() < float(definition.responses[response]):
				continue
			if concerns(state, response, action, bindings, kinds):
				result.append([state, response])
	return result


## The emotion that makes this act look more dangerous: one with felt harm about a
## participant, unless the act is how he keeps away. Null when none does.
static func threatening(emotions, action, bindings, kinds: Dictionary):
	if action.responses.has(EmotionDefinition.AVOID):
		return null
	var result = null
	for state in emotions.active():
		if state.harm <= 0.0:
			continue
		var about: bool = kinds.values().has(state.kind) if state.subject == null else bindings.role_names().any(
			func(role): return bindings.get_subject(role).equals(state.subject)
		)
		if about and (result == null or state.intensity() > result.intensity()):
			result = state
	return result
