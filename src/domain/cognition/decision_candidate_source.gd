@abstract
class_name DecisionCandidateSource
extends RefCounted

## Root of a producer of decision candidates. A source reads only Wilson-relative
## state and mutates nothing. `perception_result` is this step's perception, for the
## sources that react to it; the others ignore it.

@abstract func generate(perception_result = null) -> Array
