@abstract
class_name ContentDefinition
extends RefCounted

## Root of every authored content definition: what it is in data, independent of the
## engine. It only promises a stable identity. Fields are validated by the concrete
## constructor, records by the content loader, and references across definitions by
## ContentRegistry.seal(). Behaviour comes from tags, properties and capabilities,
## never from subclassing a definition.

@abstract func stable_key() -> String
