// Build the exercise that Jiki's editor shows from a worlds project, its world
// and the starting code for one language.

import { worlds } from "@exercism/worlds";
import type { LanguageInfo, ProjectFiles, ProjectInfo } from "./catalog";
import type { ExerciseDefinition, VisualScenario } from "./jiki-curriculum";
import { startingState } from "./stage";

// Keep each language's code apart in localStorage.
export function exerciseSlug(project: ProjectInfo, language: LanguageInfo): string {
  return `worlds-${project.slug}-${language.slug}`;
}

export function buildExercise(project: ProjectInfo, language: LanguageInfo, files: ProjectFiles): ExerciseDefinition {
  const world = worlds[project.world];
  const scenarios: VisualScenario[] = project.tasks.flatMap((task) =>
    task.scenarios.map((slug) => {
      const scenario = world.scenarios.find((candidate) => candidate.slug === slug)!;
      return {
        slug,
        name: scenario.name,
        description: scenario.description,
        taskId: task.slug,
        initial: startingState(world, scenario)
      };
    })
  );

  return {
    type: "visual",
    slug: exerciseSlug(project, language),
    title: project.title,
    instructions: project.instructions,
    tasks: project.tasks.map((task) => ({
      id: task.slug,
      name: task.name,
      bonus: task.bonus,
      requiredScenarios: task.scenarios
    })),
    // Each language calls the world's functions in its own way, and the instructions describe them.
    functions: [],
    scenarios,
    stubs: { [language.slug]: files.starter },
    world,
    worldsProject: project,
    library: files.library
  };
}
