extends RefCounted
## Reader-facing names for the scene calibration overlay. The technical panel
## keeps the raw IDs available; unknown content never receives a guessed reason.

const Claim = preload("res://src/domain/cognition/epistemic_claim.gd")

const TARGETS := {
	"Wilson":"Wilson", "FoodPatch":"Arbusto próximo", "FoodPatchFar":"Arbusto distante",
	"Shelter":"Cabana", "RestSpot":"Catre", "CuriositySpot":"Naufrágio",
	"SpyglassLocation":"Luneta", "OpaqueChestLocation":"Baú",
}
const INTENTS := {
	"seek_food":"Buscar alimento", "seek_rest":"Descansar", "seek_stimulation":"Explorar",
	"continue_shelter_project":"Construir a cabana", "seek_safer_cover":"Buscar abrigo da chuva",
	"collect_spyglass":"Recolher a luneta", "investigate_with_spyglass":"Explorar com a luneta",
	"inspect_chest":"Abrir o baú", "withdraw_chest_item":"Retirar provisões do baú",
	"deposit_chest_item":"Guardar provisões no baú",
}
const ACTIONS := {
	"consume_food":"Comendo", "rest":"Descansando", "inspect_curiosity":"Examinando o naufrágio",
	"contribute_shelter":"Trabalhando na cabana", "pick_up_tool":"Pegando a luneta",
	"use_spyglass":"Observando com a luneta", "inspect_chest":"Abrindo o baú",
	"withdraw_chest_item":"Retirando provisões do baú", "deposit_chest_item":"Guardando provisões no baú",
}
const SOURCE := {
	"project":"Obra ainda em andamento.",
	"belief":"Uma crença do Wilson indica uma oportunidade.",
	"perceptual_evidence":"Wilson percebeu uma oportunidade no local.",
	"perceived_threat":"Wilson percebeu uma ameaça no ambiente.",
	"known_tool":"Wilson conhece essa ferramenta.",
	"held_tool_exploration":"Wilson está com a ferramenta para explorar.",
	"habit":"A situação atual ativou um hábito do Wilson.",
	"inspect_closed_chest":"Wilson já percebeu o baú fechado.",
	"deposit_discovered_item":"Wilson está com um item que encontrou no baú.",
	"withdraw_discovered_item":"Wilson descobriu um item no interior do baú.",
}
const DRIVE := {"hunger":"Fome", "energy":"Cansaço", "comfort":"Desconforto", "stimulation":"Tédio"}
const INVENTORY := {
	"Wilson":"Wilson", "Food (near)":"Arbusto próximo", "Food (far)":"Arbusto distante",
	"Shelter":"Cabana", "Shipwreck relic":"Naufrágio", "Spyglass":"Luneta", "Opaque chest":"Baú",
}
const ITEMS := {
	"food_patch_001":"Frutas", "food_patch_far_001":"Frutas", "food_patch_002":"Frutas",
	"spyglass_001":"Luneta", "chest_food_001":"Ração do baú",
}


static func intent(key: String) -> String:
	var id := key.get_slice(":", key.get_slice_count(":") - 1)
	return String(INTENTS.get(id, "Sem plano ativo" if id.is_empty() else id.replace("_", " ").capitalize()))


static func target(node: String, fallback := "") -> String:
	return String(TARGETS.get(node, fallback if not fallback.is_empty() else node))


static func weather(key: String) -> String:
	return "Chuva" if key == "rain" else ("Céu limpo" if key == "clear" else ("Clima —" if key.is_empty() else key.capitalize()))


static func motion(status: int) -> String:
	return ["Parado", "Em deslocamento", "Chegou", "Bloqueado", "Sem rota", "Cancelado"][status] if status >= 0 and status < 6 else "—"


static func reason(decision: Dictionary) -> String:
	var source := String(decision.get("source", ""))
	if source == "drive_backed_belief" and String(decision.get("expectation", "")) == "stale_empty":
		return "Fome: conferindo um arbusto que estava vazio."
	if source == "drive" or source == "drive_backed_belief":
		var drive_name := String(DRIVE.get(String(decision.get("drive", "")), "Necessidade"))
		var amount := float(decision.get("drive_value", -1.0))
		var value := " (%d%% na decisão)" % roundi(amount * 100.0) if amount >= 0.0 else ""
		return "%s%s%s." % [drive_name, value, " + oportunidade lembrada" if source == "drive_backed_belief" else ""]
	return String(SOURCE.get(source, "Sem motivo registrado para o plano atual."))



static func belief(row: Dictionary) -> String:
	var label := String(row.get("label", ""))
	var value = row.get("value")
	var summary := ""
	match int(row.get("kind", -1)):
		Claim.Kind.QUANTITY:
			summary = "Acredita que há %s" % str(value)
		Claim.Kind.RELATION:
			summary = String({"perceptibly_near":"Já percebeu este objeto", "inside":"Conhece um vínculo de conteúdo", "held_by":"Associa o objeto a quem o carrega"}.get(label, label.replace("_", " ").capitalize()))
		Claim.Kind.PROPERTY:
			var property := String({"edible":"É comestível", "restful":"Serve para descansar", "interesting":"É interessante", "chest_open":"Está aberto", "collectible":"Pode ser recolhido"}.get(label, label.replace("_", " ").capitalize()))
			summary = property if value == true else ("“%s” é falso" % property if value == false else "%s: %s" % [property, str(value)])
		Claim.Kind.EVENT:
			summary = "Lembra de um evento: %s" % label.replace("_", " ")
		_:
			summary = label
	return "%s (%d%% de confiança)" % [summary, roundi(float(row.get("confidence", 0.0)) * 100.0)]
