import { type Callable, isCallable, UserDefinedFunction } from './functions'
import type { Token } from './token'
import { isString } from './checks'
import * as Jiki from './jikiObjects'

export class Environment {
  private readonly values: Map<string, any> = new Map()
  public readonly id // Useful for debugging

  constructor(private readonly enclosing: Environment | null = null) {
    this.id = Math.random().toString(36).substring(7)
  }

  public inScope(name: Token | string): boolean {
    const nameString = isString(name) ? name : name.lexeme

    if (this.values.has(nameString)) {
      return true
    }
    if (this.enclosing !== null) {
      return this.enclosing.inScope(nameString)
    }
    return false
  }

  public define(
    name: string,
    value: Jiki.JikiObject | Jiki.Class | UserDefinedFunction
  ): void {
    this.values.set(name, value)
  }

  public undefine(name: string): void {
    this.values.delete(name)
  }

  public get(name: Token): any {
    if (this.values.has(name.lexeme)) return this.values.get(name.lexeme)

    // Try the enclosing environment(s), but handle the error here so we can
    // make use of the didYouMean function
    try {
      if (this.enclosing !== null) return this.enclosing.get(name)
    } catch (e) {
      // Treat a failed lookup in an enclosing scope as not found
    }
  }

  public updateVariable(name: Token, value: any): void {
    if (this.values.has(name.lexeme)) {
      this.values.set(name.lexeme, value)
      return
    }

    if (this.enclosing?.get(name)) {
      this.enclosing?.updateVariable(name, value)
      return
    }
  }

  public variables(): Record<string, any> {
    return this.collectValues((value) => !isCallable(value))
  }

  public functions(): Record<string, Callable> {
    return this.collectValues((value) => isCallable(value))
  }

  // Walks out through the enclosing scopes, so an inner name shadows an
  // outer one. Classes are left out of both lists.
  private collectValues(
    include: (value: any) => boolean,
    collected: Record<string, any> = {}
  ): Record<string, any> {
    for (const [key, value] of this.values) {
      if (key in collected) continue
      if (value instanceof Jiki.Class) continue
      if (!include(value)) continue

      collected[key] = value
    }

    return this.enclosing
      ? this.enclosing.collectValues(include, collected)
      : collected
  }
}
