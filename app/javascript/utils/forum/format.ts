// 1234 -> "1.2k"
export function formatCount(count: number): string {
  if (count < 1000) {
    return String(count)
  }
  return `${(count / 1000).toFixed(count < 10000 ? 1 : 0).replace(/\.0$/, '')}k`
}

export function pluralize(
  count: number,
  singular: string,
  plural = `${singular}s`
): string {
  return `${formatCount(count)} ${count === 1 ? singular : plural}`
}

// ["Maria"] -> "Maria", ["Maria", "Tomás", "Kenji"] -> "Maria, Tomás and Kenji"
export function joinNames(names: string[]): string {
  if (names.length <= 1) {
    return names.join('')
  }
  return `${names.slice(0, -1).join(', ')} and ${names[names.length - 1]}`
}
