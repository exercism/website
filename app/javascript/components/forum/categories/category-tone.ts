import type { ForumCategoryRef } from '@/components/forum/types'
import tones from './CategoryTone.module.css'

// Each of the forum's fixed top-level categories has its own colour and icon,
// so a thread's category can be told at a glance. An area (subcategory) takes
// its parent's. A category that isn't in the list gets the forum's purple.
export type CategoryKind =
  | 'announcements'
  | 'programming'
  | 'bugs'
  | 'building'
  | 'offTopic'
  | 'other'

const KINDS: Record<string, CategoryKind> = {
  'announcements-and-behind-the-scenes': 'announcements',
  programming: 'programming',
  'bugs-and-problems': 'bugs',
  'building-exercism': 'building',
  'off-topic': 'offTopic',
}

type CategoryLike = Pick<ForumCategoryRef, 'slug'> & {
  parent?: Pick<ForumCategoryRef, 'slug'> | null
}

export function categoryKind(category: CategoryLike | null): CategoryKind {
  if (!category) return 'other'
  return KINDS[category.parent?.slug ?? category.slug] ?? 'other'
}

// The class that sets --tone to the category's colour.
export function categoryToneClass(category: CategoryLike | null): string {
  return toneClass(categoryKind(category))
}

// "all" (All threads) takes the forum's purple.
export function toneClass(kind: CategoryKind | 'all'): string {
  return tones[kind === 'all' ? 'other' : kind]
}
