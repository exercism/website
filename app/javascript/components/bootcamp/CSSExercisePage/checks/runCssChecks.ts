import {
  elementHasProperty,
  elementHasPropertyValue,
} from './css/elementHasProperty'
import { onlyPropertyGroupsUsed } from './css/onlyPropertyGroupsUsed'
import { onlyPropertiesUsed } from './css/onlyPropertiesUsed'
import { illegalPropertiesUsed } from './css/illegalPropertiesUsed'
import { Check, CheckFunction, ChecksResult, runChecks } from './runChecks'

const cssCheckFunctions: Record<string, CheckFunction> = {
  elementHasProperty,
  elementHasPropertyValue,
  onlyPropertyGroupsUsed,
  onlyPropertiesUsed,
  illegalPropertiesUsed,
}

export async function runCssChecks(
  checks: Check[],
  cssValue: string
): Promise<ChecksResult> {
  return await runChecks(checks, cssValue, cssCheckFunctions)
}
