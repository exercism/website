import type { Animation as WorldAnimation } from "@exercism/worlds";
import { TIME_SCALE_FACTOR, type Frame } from "@/jiki/worlds/jiki-interpreters";

// A world's animation, and when it starts, in milliseconds from the start of the run.
export interface ScheduledAnimation {
  animation: WorldAnimation;
  offset: number;
}

// What the update and complete callbacks get, as anime.js's timeline gave them.
interface Timeline {
  currentTime: number;
}

// Play a world's animations on one clock that can be paused and moved to any
// time. Each animation is a Web Animation created paused, and the timeline sets
// the same time on all of them, so moving backwards works.
export class AnimationTimeline {
  // Null after destroy(): callers can outlive the timeline (e.g. a document-level
  // drag listener still firing while the exercise tears down), so playback
  // methods no-op once destroyed instead of dereferencing null.
  private animations: globalThis.Animation[] | null = [];
  private updateCallbacks: ((anim: Timeline) => void)[] = [];
  private completeCallbacks: ((anim: Timeline) => void)[] = [];
  public hasPlayedOrScrubbed = false;
  private currentTimeInMs = 0;
  private durationInMs = 0;
  private playing = false;
  private frameRequest = 0;

  public destroy() {
    this.pause();
    this.animations?.forEach((animation) => animation.cancel());
    this.animations = null;
  }

  public onUpdate(callback: (anim: Timeline) => void) {
    this.updateCallbacks.push(callback);
  }

  public clearUpdateCallbacks() {
    this.updateCallbacks = [];
  }

  public onComplete(callback: (anim: Timeline) => void) {
    this.completeCallbacks.push(callback);
  }

  public clearCompleteCallbacks() {
    this.completeCallbacks = [];
  }

  public populateTimeline(scheduled: ScheduledAnimation[], frames: Frame[] = []): this {
    if (!this.animations) {
      return this;
    }

    let end = 0;
    for (const { animation, offset } of scheduled) {
      const duration = Math.max(animation.duration, 1);
      const handle = animation.target.animate(animation.keyframes, {
        delay: offset,
        duration,
        easing: animation.easing ?? "ease-in-out",
        fill: "forwards"
      });
      handle.pause();
      this.animations.push(handle);
      end = Math.max(end, offset + duration);
    }

    // Include the last frame, so the scrubber can reach it when it comes after the last animation.
    const lastFrameTime = frames.at(-1)?.timeInMs ?? 0;
    this.durationInMs = Math.max(end, lastFrameTime);
    this.moveTo(0, true);
    return this;
  }

  public get duration() {
    // Translate this back to microseconds
    return this.durationInMs * TIME_SCALE_FACTOR;
  }

  public seek(time: number, muteCallbacks = false) {
    this.moveTo(time / TIME_SCALE_FACTOR, muteCallbacks);
  }

  public play(cb?: () => void) {
    if (cb) {
      cb();
    }
    if (!this.animations || this.playing) {
      return;
    }
    this.playing = true;
    let last = performance.now();
    const step = (now: number) => {
      if (!this.playing) {
        return;
      }
      this.moveTo(this.currentTimeInMs + (now - last), false);
      last = now;
      if (this.playing) {
        this.frameRequest = requestAnimationFrame(step);
      }
    };
    this.frameRequest = requestAnimationFrame(step);
  }

  public pause(cb?: () => void) {
    this.playing = false;
    cancelAnimationFrame(this.frameRequest);
    if (cb) {
      cb();
    }
  }

  public get paused(): boolean {
    return !this.playing;
  }

  public get completed(): boolean {
    return this.durationInMs > 0 && this.currentTimeInMs >= this.durationInMs;
  }

  private moveTo(timeInMs: number, muteCallbacks: boolean) {
    if (!this.animations) {
      return;
    }
    this.currentTimeInMs = Math.min(Math.max(timeInMs, 0), this.durationInMs);
    for (const animation of this.animations) {
      animation.currentTime = this.currentTimeInMs;
    }
    if (this.completed) {
      this.playing = false;
    }
    if (muteCallbacks) {
      return;
    }
    const timeline = { currentTime: this.currentTimeInMs };
    this.updateCallbacks.forEach((cb) => cb(timeline));
    if (this.completed) {
      this.completeCallbacks.forEach((cb) => cb(timeline));
    }
  }
}
