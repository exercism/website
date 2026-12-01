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
