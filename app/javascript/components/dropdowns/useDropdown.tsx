import React, {
  useState,
  useEffect,
  useId,
  useRef,
  KeyboardEvent,
  MouseEvent,
} from 'react'
import { usePanel, PanelOptions } from '../../hooks/use-panel'

export type DropdownAttributes = {
  buttonAttributes: ButtonAttributes
  panelAttributes: any
  itemAttributes: (index: number) => ItemAttributes
  listAttributes: ListAttributes
  filterAttributes: FilterAttributes
  open: boolean
  setOpen: (open: false) => void
}

type ButtonAttributes = {
  'aria-controls': string
  'aria-haspopup': true
  'aria-expanded': boolean | undefined
  ref: (element: HTMLButtonElement) => void
  onKeyDown: (e: KeyboardEvent) => void
  onClick: (e?: MouseEvent) => void
}

type ItemAttributes = {
  ref: (instance: HTMLLIElement) => void
  onKeyDown: (e: KeyboardEvent) => void
  tabIndex: -1
  role: 'menuitem'
}

type ListAttributes = {
  id: string
  role: 'menu'
  hidden: boolean
}

type FilterAttributes = {
  'aria-controls': string
  ref: React.RefObject<HTMLInputElement | null>
  onFocus: () => void
  onKeyDown: (e: KeyboardEvent) => void
}

export const useDropdown = (
  itemLength: number,
  onItemSelect?: (index: number) => void,
  panelOptions?: PanelOptions,
  // Whether there is a box above the items that filters them.
  hasFilter = false
): DropdownAttributes => {
  const { open, setOpen, buttonElement, buttonAttributes, panelAttributes } =
    usePanel(panelOptions || {})
  const menuItemElementsRef = useRef<HTMLLIElement[]>([])
  const filterElementRef = useRef<HTMLInputElement>(null)
  const [focusIndex, setFocusIndex] = useState<
    number | 'filter' | null | undefined
  >()
  // useId gives the server render and the browser's first render the same id,
  // so a page rendered on the server hydrates without a mismatch.
  const id = useId()

  const handleButtonClick = (e?: React.MouseEvent) => {
    setOpen(!open)

    if (hasFilter && !open) {
      // On a touch screen, focusing the box would open the keyboard over the list.
      const isTouch =
        (e?.nativeEvent as PointerEvent | undefined)?.pointerType === 'touch'
      setFocusIndex(isTouch ? undefined : 'filter')
    }
  }

  const handleButtonKeyDown = (e: React.KeyboardEvent) => {
    switch (e.key) {
      case 'ArrowDown':
        e.preventDefault()
        setOpen(true)
        setFocusIndex(hasFilter ? 'filter' : 0)

        break
      case 'ArrowUp':
        e.preventDefault()
        setOpen(true)
        setFocusIndex(hasFilter ? 'filter' : itemLength - 1)

        break
    }
  }

  const handleFilterKeyDown = (e: React.KeyboardEvent) => {
    switch (e.key) {
      case 'ArrowDown':
      case 'ArrowUp':
        e.preventDefault()
        if (itemLength > 0) {
          setFocusIndex(e.key === 'ArrowDown' ? 0 : itemLength - 1)
        }

        break
      case 'Enter':
        // Enter would submit a form around the dropdown.
        e.preventDefault()
        if (filterElementRef.current?.value.trim() && itemLength > 0) {
          onItemSelect?.(0)
        }

        break
      case 'Tab':
        setOpen(false)

        break
      case 'Escape':
        e.preventDefault()
        // Escape closes the list, and leaves a modal around it open.
        e.stopPropagation()
        setOpen(false)
        setFocusIndex(null)

        break
    }
  }

  const handleItemKeyDown = (e: React.KeyboardEvent, index: number) => {
    switch (e.key) {
      case 'ArrowDown':
        e.preventDefault()
        setFocusIndex((index + itemLength + 1) % itemLength)

        break
      case 'ArrowUp':
        e.preventDefault()
        setFocusIndex(
          hasFilter && index === 0
            ? 'filter'
            : (index + itemLength - 1) % itemLength
        )

        break
      case 'Tab':
        setOpen(false)

        break
      case 'Escape':
        e.preventDefault()
        if (hasFilter) {
          e.stopPropagation()
        }
        setOpen(false)
        setFocusIndex(null)

        break
      case ' ':
      case 'Enter': {
        e.preventDefault()

        if (onItemSelect) {
          onItemSelect(index)
        } else {
          const link = menuItemElementsRef.current[index].querySelector('a')
          const button =
            menuItemElementsRef.current[index].querySelector('button')

          setOpen(false)
          link?.click()
          button?.click()
        }

        break
      }
    }
  }

  const handleMenuItemMount = (
    instance: HTMLLIElement | null,
    index: number
  ) => {
    if (!instance) {
      return
    }

    menuItemElementsRef.current[index] = instance
  }

  useEffect(() => {
    if (focusIndex === undefined) {
      return
    }

    if (focusIndex === null) {
      buttonElement?.focus()

      return
    }

    if (focusIndex === 'filter') {
      filterElementRef.current?.focus()

      return
    }

    menuItemElementsRef.current[focusIndex].focus()
  }, [open, focusIndex, buttonElement])

  return {
    buttonAttributes: {
      'aria-controls': id,
      'aria-haspopup': true,
      'aria-expanded': open ? true : undefined,
      ...buttonAttributes,
      onClick: handleButtonClick,
      onKeyDown: handleButtonKeyDown,
    },
    panelAttributes: panelAttributes,
    listAttributes: {
      id: id,
      role: 'menu',
      hidden: !open,
    },
    filterAttributes: {
      'aria-controls': id,
      ref: filterElementRef,
      onFocus: () => setFocusIndex('filter'),
      onKeyDown: handleFilterKeyDown,
    },
    itemAttributes: (i: number) => {
      return {
        ref: (instance: HTMLLIElement) => handleMenuItemMount(instance, i),
        onKeyDown: (e: KeyboardEvent) => handleItemKeyDown(e, i),
        tabIndex: -1,
        role: 'menuitem',
      }
    },
    open,
    setOpen,
  }
}
