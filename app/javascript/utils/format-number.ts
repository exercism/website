import { pageLocale } from '@/utils/page-locale'

// 12345 -> "12,345" in English, "12.345" in German
export function formatNumber(value: number): string {
  return value.toLocaleString(pageLocale())
}
