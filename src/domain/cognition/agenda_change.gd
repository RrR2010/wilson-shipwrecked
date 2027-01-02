class_name AgendaChange
extends RefCounted

## What one decision asks of the agenda, besides committing its winner. Proposed
## by the router; applied by the commit coordinator.

## Wants to drop, as [key, reason].
var drops: Array = []
## AgendaWant for the activity left by a jump, or null.
var left = null
## AgendaWant per losing runner-up, strongest first.
var runners_up: Array = []
## Want keys that do not serve an overwhelming need: nothing may keep them.
var refused: Dictionary = {}
## What he wants at this moment (condition -> true), or null where no pursuit is held.
var wanted = null
## What the winner is for (Pursuit.served_by).
var pursued: Dictionary = {}
## Work id -> whether every way he knows to go on with it has failed him.
var blocked_works: Dictionary = {}
