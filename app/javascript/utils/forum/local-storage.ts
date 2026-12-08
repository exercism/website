/**
 * Reads and writes the forum's remembered choices, such as the dock's height.
 * localStorage can be unavailable (private mode, or blocked by the browser) or
 * full, so a read then finds nothing, and a written choice lasts for this page
 * only.
 */
export function loadSetting(key: string): string | null {
  try {
    return localStorage.getItem(key)
  } catch {
    return null
  }
}

export function saveSetting(key: string, value: string): void {
  try {
    localStorage.setItem(key, value)
  } catch {
    // The choice is still used until the page closes.
  }
}
