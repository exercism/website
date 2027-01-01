import type { ScenarioResult } from "@exercism/worlds";
import type { ExerciseDefinition, VisualScenario, VisualTestExpect } from "@/jiki/worlds/jiki-curriculum";
import { DEFAULT_TICK, playRecord } from "@/jiki/worlds/frames";
import { createStage } from "@/jiki/worlds/stage";
import { editorMessage } from "../i18n/editorMessages";
import { AnimationTimeline as AnimationTimelineClass } from "../AnimationTimeline";
import type { VisualTestResult } from "../test-results-types";

// Turn one scenario of a worlds run into the test result that the editor plays.
export function runVisualScenario(
  scenario: VisualScenario,
  ran: ScenarioResult,
  studentCode: string,
  exercise: ExerciseDefinition
): VisualTestResult {
  const project = exercise.worldsProject;
  const { view, animator } = createStage(project.world, ran.initial);
  const { frames, animations, logLines } = playRecord(
    ran.lines_executed,
    animator,
    project.tick ?? DEFAULT_TICK,
    studentCode
  );

  const hasFrameError = frames.some((f) => f.status === "ERROR");

  // When the student's code throws at runtime, the scenario's expectations are
  // meaningless (nothing was drawn), and surfacing them produces contradictory
  // messages like "The left brick isn't correct" alongside the real runtime error.
  // Suppress them and surface a single message pointing at the actual error on the
  // timeline.
  const expects: VisualTestExpect[] = hasFrameError
    ? [{ pass: false, errorHtml: editorMessage("testResults.runtimeError") }]
    : [{ pass: ran.status === "pass", errorHtml: ran.status === "pass" ? undefined : ran.message }];

  const allExpectsPass = expects.every((e) => e.pass) && !hasFrameError;
  const animationTimeline = new AnimationTimelineClass().populateTimeline(animations, frames);

  return {
    type: "visual",
    slug: scenario.slug,
    name: scenario.name,
    codeRun: studentCode,
    status: allExpectsPass ? "pass" : "fail",
    expects,
    frames,
    logLines,
    view,
    animationTimeline,
    lintErrors: []
  };
}
