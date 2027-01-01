// Turn the record of a worlds scenario into Jiki's frames, and schedule the
// world's animations on the same clock. These are the rules from "From the
// record to frames" in the worlds repo's docs/how-it-works.md:
//
// - Every call to the world is a frame.
// - A run of a line that makes no call, or one call, is one frame.
// - A run of a line that makes several calls is a frame for the line, then one for each call.
// - An error belongs to the frame it happened in.
//
// The times follow Jiki's interpreters: a call's frame comes once its
// animation has played, and each frame moves the clock on by a tick.

import type { Animator, CallEvent, LineExecuted, RunError, RunEvent } from "@exercism/worlds";
import type { ScheduledAnimation } from "../components/coding-exercise/lib/AnimationTimeline";
import { TIME_SCALE_FACTOR, type Frame, type Location } from "./jiki-interpreters";

// How long a frame that draws nothing takes, in milliseconds, unless the project sets its own.
export const DEFAULT_TICK = 40;

export interface PlayedRecord {
  frames: Frame[];
  animations: ScheduledAnimation[];
  logLines: Array<{ time: number; output: string }>;
}

export function playRecord(lines: LineExecuted[], animator: Animator, tick: number, code: string): PlayedRecord {
  const frames: Frame[] = [];
  const animations: ScheduledAnimation[] = [];
  const logLines: PlayedRecord["logLines"] = [];
  let timeInMs = 0;

  const addFrame = (line: number | null, events: RunEvent[]) => {
    const call = events.find((event): event is CallEvent => event.type === "call");
    if (call) {
      const drawn = animator.step(call);
      for (const animation of drawn?.animations ?? []) {
        animations.push({ animation, offset: timeInMs + (animation.at ?? 0) });
      }
      timeInMs += drawn?.duration ?? 0;
    }

    const error = events.find((event) => event.type === "error")?.error;
    const frame: Frame = {
      line: line ?? 0,
      status: error ? "ERROR" : "SUCCESS",
      error: error ? { message: error.message, location: locate(error, code) } : undefined,
      time: timeInMs * TIME_SCALE_FACTOR,
      timeInMs,
      generateDescription: () => describe(events)
    };
    frames.push(frame);
    addOutput(frame, events);
    timeInMs += tick;
  };

  const addOutput = (frame: Frame, events: RunEvent[]) => {
    for (const event of events) {
      if (event.type === "stdout") {
        logLines.push({ time: frame.time, output: event.text });
      }
    }
  };

  for (const { line, events } of lines) {
    const calls = events.flatMap((event, index) => (event.type === "call" ? [index] : []));
    const lastFrame = frames.at(-1);
    if (line === null && calls.length === 0 && lastFrame) {
      // Something with no line, such as output that arrived as one block, goes with the frame before it.
      addOutput(lastFrame, events);
    } else if (calls.length <= 1) {
      addFrame(line, events);
    } else {
      addFrame(line, events.slice(0, calls[0]));
      calls.forEach((start, index) => addFrame(line, events.slice(start, calls[index + 1])));
    }
  }

  return { frames, animations, logLines };
}

// Say what a frame did, in the layout of the descriptions that Jiki's interpreters write.
function describe(events: RunEvent[]): string {
  const parts = events.flatMap((event) => {
    if (event.type === "call") {
      const args = (event.args ?? []).map((arg) => JSON.stringify(arg)).join(", ");
      const result =
        event.result === undefined ? "" : `, which returned <code>${escapeHtml(String(event.result))}</code>`;
      return [`<p>You called <code>${escapeHtml(`${event.name}(${args})`)}</code>${result}.</p>`];
    }
    if (event.type === "variable_changed") {
      return [`<p><code>${escapeHtml(event.name)}</code> is now <code>${escapeHtml(event.value)}</code>.</p>`];
    }
    return [];
  });

  return `
  <div>
    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
      <path d="M13 2L3 14h9l-1 8 10-12h-9l1-8z"/>
    </svg>
    What happened
  </div>
  ${parts.length > 0 ? parts.join("\n") : "<p>This line ran.</p>"}
  `.trim();
}

function escapeHtml(text: string): string {
  return text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
}

// Find the characters an error points at, so the editor can underline them.
export function locate(error: RunError, code: string): Location | undefined {
  if (!error.start_line || !error.start_column) {
    return undefined;
  }
  const begin = offsetOf(code, error.start_line, error.start_column);
  const end = offsetOf(code, error.end_line ?? error.start_line, error.end_column ?? error.start_column + 1);
  return { line: error.start_line, absolute: { begin, end: Math.max(end, begin + 1) } };
}

function offsetOf(code: string, line: number, column: number): number {
  const lines = code.split("\n").slice(0, line - 1);
  return lines.reduce((total, text) => total + text.length + 1, 0) + column;
}
