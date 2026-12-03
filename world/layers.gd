class_name Layers
## Physics layer bits used across the world.
##   WORLD:    terrain, trunks, buildings (the camera collides with these)
##   PLATFORM: climb platforms (the camera passes through them)
##   PLAYER:   the player kitten (trigger areas watch this layer)
##   HIGH:     treetops, roofs and domes no paw can reach: solid only for a cat with wings

const WORLD := 1
const PLATFORM := 2
const PLAYER := 4
const HIGH := 8
