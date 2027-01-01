# Physical and Spatial Model

**Status: OPEN — proposal.**

## Responsibility
Represent physical feasibility and spatial relationships independently of Godot scene nodes and rendering.

## Required concepts
Position and coordinate-space identity; regions, surfaces, terrain and navigable topology; distance, reach, proximity and collision; occlusion and visibility inputs; movement capability, speed and traversability; weight, support, attachment, load, integrity and exposure; local water, heat, light, wind and sound fields where justified.

## Fidelity levels
1. **Abstract:** adjacency, reachable/unreachable, near/far, exposed/sheltered.
2. **Coarse metric:** positions, distances, travel duration, movement costs and simple obstruction.
3. **Engine-backed:** collision geometry, navigation, line of sight, acoustic/visual occlusion and continuous movement.

The domain API must allow fidelity to increase without changing goal, decision or interaction semantics. Test against deterministic abstract, metric and engine adapters.

## Critical rule
Distance, travel time, reachability, visibility and obstruction can change which actions are possible and worthwhile. They must enter candidate evaluation through explicit observer-appropriate projections.

## Risks
Coordinate drift, inconsistent units, teleportation assumptions, impossible pathing, hidden omniscience, frame-rate-dependent outcomes and mismatch between logical and rendered position. Define units, time basis, tolerances and authority at the boundary.