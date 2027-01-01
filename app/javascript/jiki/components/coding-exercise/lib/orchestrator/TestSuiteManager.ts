import type { ExerciseDefinition } from "@/jiki/worlds/jiki-curriculum";
import type { SyntaxError } from "@/jiki/worlds/jiki-interpreters";
import type { WorldsRunner } from "@/jiki/worlds/run";
import type { StoreApi } from "zustand/vanilla";
import { ERROR_HIGHLIGHT_COLOR } from "../../ui/codemirror/extensions/lineHighlighter";
import { processMessageContent } from "../../ui/messageUtils";
import type { TestExpect, TestSuiteResult } from "../test-results-types";
import type { OrchestratorStore } from "../types";

/**
 * Manages test suite execution, results, and processing
 */
export class TestSuiteManager {
  constructor(
    private readonly store: StoreApi<OrchestratorStore>,
    private readonly runner: WorldsRunner,
    private readonly taskManager?: {
      updateTaskProgress: (testResults: TestSuiteResult, exercise: ExerciseDefinition) => void;
    }
  ) {}

  /**
   * Prepare state for a new test run
   */
  private prepareStateForTestRun() {
    const state = this.store.getState();
    state.setHasSyntaxError(false);
    state.setHasUnhandledError(false);
    state.setUnhandledErrorBase64("");
    state.setStatus("running");
    state.setError(null);
    state.setUnderlineRange(undefined);
  }

  /**
   * Handle syntax errors from compilation
   */
  private handleSyntaxError(error: SyntaxError) {
    const state = this.store.getState();

    state.setHasSyntaxError(true);
    state.setTestSuiteResult(null);

    // Location is always present in SyntaxError
    state.setInformationWidgetData({
      html: processMessageContent(error.message),
      line: error.location.line,
      status: "ERROR"
    });
    state.setShouldShowInformationWidget(true);
    state.setHighlightedLine(error.location.line);
    state.setHighlightedLineColor(ERROR_HIGHLIGHT_COLOR);
    state.setUnderlineRange({
      from: Math.max(0, error.location.absolute.begin - 1),
      to: Math.max(0, error.location.absolute.end - 1)
    });
  }

  /**
   * Run tests on the provided code
   */
  async runCode(code: string, exercise: ExerciseDefinition): Promise<void> {
    this.prepareStateForTestRun();

    try {
      // Import and run our new test runner
      const { runTests } = await import("../test-runner/runTests");

      const testSuiteResult = await runTests(code, exercise, this.runner);

      // Set the results in the store (will also set the first test as current)
      const state = this.store.getState();
      state.setTestSuiteResult(testSuiteResult);

      // Update task progress if TaskManager is available
      if (this.taskManager) {
        this.taskManager.updateTaskProgress(testSuiteResult, exercise);
      }
    } catch (error) {
      console.error(error);

      // Check if it's a SyntaxError (has location property)
      if (error && typeof error === "object" && "location" in error) {
        this.handleSyntaxError(error as SyntaxError);
      } else {
        // The run couldn't start, for example because the playground server isn't running.
        const state = this.store.getState();
        state.setHasUnhandledError(true);
        state.setError(error instanceof Error ? error.message : String(error));
      }
      this.store.getState().setStatus("error");
    }
  }

  /**
   * Get the first expect (failing or first overall) for the current test
   */
  getFirstExpect(): TestExpect | null {
    const currentTest = this.store.getState().currentTest;
    if (!currentTest) {
      return null;
    }
    const firstFailing = currentTest.expects.find((expect) => expect.pass === false);
    return firstFailing || currentTest.expects[0] || null;
  }
}
