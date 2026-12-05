# Room map

The prologue starts in `first_floor/garden/level.tscn`. All connections in this map work in both directions. Each room keeps its scene and floor shadow mask in its existing folder. The floors below describe the playable layout.

## Ground floor

| Room | Connected rooms |
| --- | --- |
| Living Room | Dining Room through the upper double door, Garden on the left, Main Staircase on the right |
| Dining Room | Living Room, Garden, Main Staircase |
| Garden | Living Room, Dining Room |
| Main Staircase | Living Room at the lower left, Dining Room farther up the left side, Kitchen farther up the right side, Garage Workshop at the lower right |
| Kitchen | Main Staircase, Garage Workshop |
| Garage Workshop | Main Staircase, Kitchen |

The left staircase leads to the Upper Hall. The right staircase leads to the Flooded Stairwell.

## Upper floor

| Room | Connected rooms |
| --- | --- |
| Upper Hall | Main Staircase, Master Bedroom, Hidden Archive, Guest Bedroom |
| Master Bedroom | Upper Hall, Closet |
| Closet | Master Bedroom, Ensuite Bathroom |
| Ensuite Bathroom | Closet |
| Hidden Archive | Upper Hall, Guest Bedroom |
| Guest Bedroom | Upper Hall, Hidden Archive |

## Basement

| Room | Connected rooms |
| --- | --- |
| Flooded Stairwell | Main Staircase, Game Room, Gym, Ritual Room |
| Game Room | Flooded Stairwell, Gym |
| Gym | Flooded Stairwell, Game Room |
| Ritual Room | Flooded Stairwell, Ritual Corridor |
| Ritual Corridor | Ritual Room, Grand Ritual Chamber |
| Grand Ritual Chamber | Ritual Corridor |
