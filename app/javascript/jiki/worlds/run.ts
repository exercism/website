// Run the student's code for every scenario in the project. JavaScript runs in
// a web worker in the page. Every other language goes to the playground server,
// which runs it through the language's test runner.

import { runInBrowser, type RunResult } from "@exercism/worlds";
import workerUrl from "@exercism/worlds/browser/worker.js?url";
import type { ExerciseDefinition } from "./jiki-curriculum";
import { getJSON, type LanguageInfo } from "./catalog";

export type RunMode = "local" | "docker";

export interface WorldsRunner {
  engineUrl: string;
  language: LanguageInfo;
  mode: RunMode;
}

export function runWorldsCode(code: string, exercise: ExerciseDefinition, runner: WorldsRunner): Promise<RunResult> {
  const project = exercise.worldsProject;
  if (runner.language.host === "browser") {
    return runInBrowser({
      world: exercise.world,
      project: project.slug,
      language: runner.language.slug,
      functions: project.functions,
      tasks: project.tasks,
      code,
      workerUrl
    });
  }

  return getJSON<RunResult>(`${runner.engineUrl}/api/run`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      project: project.slug,
      language: runner.language.slug,
      code,
      local: runner.mode === "local"
    })
  });
}
