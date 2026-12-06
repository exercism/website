import React, {
  createContext,
  useCallback,
  useContext,
  useMemo,
  useState,
} from 'react'
import { usePage } from '@inertiajs/react'

type FlashType = 'notice' | 'alert'
type FlashMessage = { type: FlashType; text: string; url: string }
type FlashContextValue = {
  flash: FlashMessage | null
  showFlash: (type: FlashType, text: string) => void
}

const FlashContext = createContext<FlashContextValue>({
  flash: null,
  showFlash: () => undefined,
})

// Holds the message that tells a user what their last action did. A message
// belongs to the page it was shown on, so it goes when the user moves to
// another page.
export function FlashProvider({
  children,
}: {
  children: React.ReactNode
}): JSX.Element {
  const { url } = usePage()
  const [flash, setFlash] = useState<FlashMessage | null>(null)

  const showFlash = useCallback(
    (type: FlashType, text: string) => setFlash({ type, text, url }),
    [url]
  )
  const value = useMemo(
    () => ({ flash: flash?.url === url ? flash : null, showFlash }),
    [flash, url, showFlash]
  )

  return <FlashContext.Provider value={value}>{children}</FlashContext.Provider>
}

export function useFlash(): FlashContextValue {
  return useContext(FlashContext)
}

// The same markup as the flash_messages helper renders on HAML pages.
export function Flash(): JSX.Element | null {
  const { flash } = useFlash()
  if (!flash) return null

  return (
    <div className="c-flash" role="status">
      <div className={`--${flash.type}`}>{flash.text}</div>
    </div>
  )
}
