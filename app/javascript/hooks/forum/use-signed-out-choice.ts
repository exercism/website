import { useEffect, useState } from 'react'
import { router } from '@inertiajs/react'
import type { MineFilter, PersonalThreadFilter } from '@/components/forum/types'

export interface SignedOutChoice {
  filter: PersonalThreadFilter | null
  mine: MineFilter[]
}

const NONE: SignedOutChoice = { filter: null, mine: [] }

/**
 * Unread, New and the choices about your own threads in "Filter" need an
 * account, and their URLs send a signed-out visitor to sign in. So for a
 * visitor the choice stays in the browser, and the list shows an empty state
 * that offers to log in. Going to any other list (Latest, Top, a category, a
 * track) clears it.
 */
export function useSignedOutChoice(): [
  SignedOutChoice,
  (choice: SignedOutChoice) => void
] {
  const [choice, setChoice] = useState(NONE)
  useEffect(() => router.on('start', () => setChoice(NONE)), [])
  return [choice, setChoice]
}
