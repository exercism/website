// Draw a world into an element that the editor shows where Jiki shows an
// exercise's view.

import { animators, type Animator, type Scenario, type World } from "@exercism/worlds";
import "@exercism/worlds/browser/worlds/maze/animator.css";
import "@exercism/worlds/browser/worlds/space-invaders/animator.css";

export function createStage(world: string, initial: unknown): { view: HTMLElement; animator: Animator } {
  const view = document.createElement("div");
  const animator = animators[world](view, initial);
  return { view, animator };
}

// Work out what a scenario looks like before the code runs. A run's result
// carries the real starting state. The worlds package keeps its seeded random
// to itself, and no world's starting state uses it yet.
export function startingState(world: World, scenario: Scenario<unknown, any>): unknown {
  return world.create(scenario.setup, { random: () => 0 }).initial();
}
