// Stand in for the parts of @jiki/curriculum that the editor uses. worlds/exercise.ts
// fills them in from a worlds project, its world and a language.

import type { World } from "@exercism/worlds";
import type { LibraryFile, ProjectInfo } from "./catalog";

// An Exercism language, such as "python".
export type Language = string;

export interface ReadonlyRange {
  fromLine: number;
  toLine: number;
  fromChar?: number;
  toChar?: number;
}

export interface FunctionInfo {
  name: string;
  description: string;
  signature: string;
  examples?: string[];
  category: string;
}

export interface Task {
  id: string;
  name: string;
  description?: string;
  requiredScenarios?: string[];
  bonus?: boolean;
}

export interface TaskProgress {
  taskId: string;
  status: "not-started" | "in-progress" | "completed";
  passedScenarios: string[];
  totalScenarios: number;
  completedAt?: string;
}

export interface VisualScenario {
  slug: string;
  name: string;
  description: string;
  taskId: string;
  // What the world's animator draws before the code runs.
  initial: unknown;
}

export type Scenario = VisualScenario;

export interface VisualTestExpect {
  pass: boolean;
  errorHtml?: string;
}

export type TestExpect = VisualTestExpect;

export interface VisualExerciseDefinition {
  type: "visual";
  slug: string;
  title: string;
  instructions: string;
  tasks: readonly Task[];
  functions: FunctionInfo[];
  scenarios: VisualScenario[];
  stubs: Record<Language, string>;
  readonlyRanges?: Partial<Record<Language, ReadonlyRange[]>>;
  disableLogTab?: boolean;
  world: World;
  worldsProject: ProjectInfo;
  library: LibraryFile;
}

export type ExerciseDefinition = VisualExerciseDefinition;
