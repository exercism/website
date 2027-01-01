// Stands in for the parts of @jiki/interpreters that the editor uses. In Jiki an
// interpreter makes the frames as it runs the code. Here worlds/frames.ts makes
// them from the record of a worlds run.

// Frame times are in microseconds and animation times in milliseconds, as in Jiki.
export const TIME_SCALE_FACTOR = 1000;

// A place in the student's code. The offsets count characters from 1, as Jiki's interpreters do.
export interface Location {
  line: number;
  absolute: { begin: number; end: number };
}

export interface FrameError {
  message: string;
  location?: Location;
}

export interface Frame {
  line: number;
  status: "SUCCESS" | "ERROR";
  error?: FrameError;
  time: number;
  timeInMs: number;
  generateDescription: () => string;
}

export interface LintError {
  message: string;
  location: Location;
}

// What the editor shows for an error that stopped the code before it ran.
export interface SyntaxError {
  message: string;
  location: Location;
}
