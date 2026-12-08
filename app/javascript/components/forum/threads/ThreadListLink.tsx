import React from 'react'
import { Link, type InertiaLinkProps } from '@inertiajs/react'
import { THREAD_LIST_PROPS } from '@/utils/forum/partial-reloads'

// A link to another list of threads. Only the props that differ between lists
// reload, and the cards' and menus' state stays.
export function ThreadListLink(
  props: Omit<InertiaLinkProps, 'only' | 'preserveState'>
) {
  return <Link {...props} only={THREAD_LIST_PROPS} preserveState />
}
