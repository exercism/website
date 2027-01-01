import type { Frame, LintError } from "@/jiki/worlds/jiki-interpreters";
import type { AnimationTimeline } from "./AnimationTimeline";

// Import expect types from curriculum (single source of truth)
import type { VisualTestExpect } from "@/jiki/worlds/jiki-curriculum";
export type { TestExpect, VisualTestExpect } from "@/jiki/worlds/jiki-curriculum";

// Base interface for common test properties
interface BaseTestResult {
  slug: string;
  name: string;
  status: "pass" | "fail" | "idle" | "lint_warning";
  codeRun?: string;
  imageSlug?: string;
  frames: Frame[]; // Execution frames for scrubber timeline
  logLines: Array<{ time: number; output: string }>; // Console output with timestamps
  lintErrors: LintError[];
}

// Visual test result - includes view and animation timeline
export interface VisualTestResult extends BaseTestResult {
  type: "visual";
  expects: VisualTestExpect[];
  view: HTMLElement;
  animationTimeline: AnimationTimeline; // Required for auto-play
}

// Discriminated union of test result types
export type TestResult = VisualTestResult;

export interface TestSuiteResult {
  tests: TestResult[];
  passed: boolean;
}
