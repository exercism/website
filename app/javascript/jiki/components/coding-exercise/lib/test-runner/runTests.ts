import type { RunError, RunResult } from "@exercism/worlds";
import type { ExerciseDefinition } from "@/jiki/worlds/jiki-curriculum";
import type { SyntaxError } from "@/jiki/worlds/jiki-interpreters";
import { locate } from "@/jiki/worlds/frames";
import { runWorldsCode, type WorldsRunner } from "@/jiki/worlds/run";
import type { TestResult, TestSuiteResult } from "../test-results-types";
import { bonusScenarioSlugs } from "../bonusScenarios";
import { runVisualScenario } from "./runVisualScenario";

export async function runTests(
  studentCode: string,
  exercise: ExerciseDefinition,
  runner: WorldsRunner
): Promise<TestSuiteResult> {
  const result = await runWorldsCode(studentCode, exercise, runner);

  // If the code couldn't be built or parsed, throw the error
  throwIfNothingRan(result, studentCode);

  const tests: TestResult[] = exercise.scenarios.map((scenario) => {
    const ran = result.scenarios.find((candidate) => candidate.slug === scenario.slug)!;
    return runVisualScenario(scenario, ran, studentCode, exercise);
  });

  // Bonus scenarios are optional: they don't block completion. The exercise is
  // "passed" once every non-bonus scenario passes. Exercises without bonus tasks
  // fall through to the same "all tests pass" behaviour.
  const bonusSlugs = bonusScenarioSlugs(exercise);
  const requiredTests = bonusSlugs.size > 0 ? tests.filter((t) => !bonusSlugs.has(t.slug)) : tests;

  return {
    tests,
    passed: requiredTests.every((t) => t.status === "pass")
  };
}

// A failed build, or a syntax or compile error, stops the code before any of it
// runs. An error with a line shows on that line, as a syntax error does in
// Jiki. Any other reason goes to the page as it is.
function throwIfNothingRan(result: RunResult, code: string): void {
  if (result.scenarios.length === 0) {
    const reason = [result.message, result.output].filter(Boolean).join("\n\n");
    if (result.line) {
      throw syntaxError({ kind: "compile", message: reason, start_line: result.line }, code);
    }
    throw new Error(reason || "The code didn't run.");
  }

  const error = result.scenarios[0].error;
  const stopped = result.scenarios.every((scenario) => ["syntax", "compile"].includes(scenario.error?.kind ?? ""));
  if (!stopped || !error) {
    return;
  }
  if (error.start_line) {
    throw syntaxError(error, code);
  }
  throw new Error([error.message, result.output].filter(Boolean).join("\n\n"));
}

function syntaxError(error: RunError, code: string): SyntaxError {
  const line = error.start_line!;
  // Without a column, underline the whole line.
  const length = code.split("\n")[line - 1]?.length ?? 0;
  const location = locate(error, code) ?? locate({ ...error, start_column: 1, end_column: length + 1 }, code)!;
  return { message: error.message, location };
}
