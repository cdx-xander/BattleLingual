/// Facing direction matching rows 0..3 in the 4x4 hero spritesheets (walk, rest, attack).
enum HeroDirection {
  down,
  left,
  right,
  up,
}

/// Active animation state choosing which 4x4 hero spritesheet is drawn.
enum HeroAnimState {
  rest,
  walk,
  attack,
}
