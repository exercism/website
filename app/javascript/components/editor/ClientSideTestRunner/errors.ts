/** The run was cancelled before it could finish. */
export class AbortedRunError extends Error {
  constructor(message?: string) {
    super(message)
    Object.setPrototypeOf(this, new.target.prototype)
  }
}
