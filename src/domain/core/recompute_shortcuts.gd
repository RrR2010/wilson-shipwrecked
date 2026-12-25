class_name RecomputeShortcuts
extends RefCounted

## Switch of the "recompute only what changed" shortcuts. Each one must give
## exactly the result of the full computation; it is off only so that a test can
## compare the two. Their caches live in the runtime services, are never saved,
## and start empty after a load.

static var enabled := true
