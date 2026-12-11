import React from 'react'
import {
  BugIcon,
  CoffeeIcon,
  HammerIcon,
  MegaphoneIcon,
  MessageQuestionIcon,
  MessagesIcon,
} from '../icons'
import type { CategoryKind } from './category-tone'

const ICONS: Record<CategoryKind | 'all', typeof MessagesIcon> = {
  all: MessagesIcon,
  announcements: MegaphoneIcon,
  programming: MessageQuestionIcon,
  bugs: BugIcon,
  building: HammerIcon,
  offTopic: CoffeeIcon,
  other: MessagesIcon,
}

// The category's icon, drawn in currentColor. "all" is for All threads.
export function CategoryIcon({
  kind,
  className,
}: {
  kind: CategoryKind | 'all'
  className?: string
}) {
  const Icon = ICONS[kind]
  return <Icon className={className} />
}
