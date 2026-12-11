import { pageLocale } from '@/utils/page-locale'

// 1234 -> "1.2K" in English, "1,2 k" in French and "1234" in German, whose
// short forms start at a million.
export function formatCount(count: number): string {
  return new Intl.NumberFormat(pageLocale(), { notation: 'compact' }).format(
    count
  )
}
