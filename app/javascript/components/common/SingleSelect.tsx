// i18n-namespace: components/common/SingleSelect.tsx
import React, { useCallback, useEffect, useState } from 'react'
import { GraphicalIcon } from './GraphicalIcon'
import { Icon } from './Icon'
import { useDropdown } from '../dropdowns/useDropdown'
import { useAppTranslation } from '@/i18n/useAppTranslation'

// A box at the top of the open list that filters the options as you type.
export type SelectFilter<T> = {
  label: string
  // Text, or text with an icon, as the forum's track dropdown has.
  noMatchesLabel: React.ReactNode
  // The text to match. An option with no text only shows while the box is empty.
  textOf: (option: T) => string
}

// The options that start with the text come first, so "r" offers R before Arturo.
function matchingOptions<T>(
  options: readonly T[],
  textOf: (option: T) => string,
  needle: string
): T[] {
  const position = (option: T) => textOf(option).toLowerCase().indexOf(needle)

  return [
    ...options.filter((option) => position(option) === 0),
    ...options.filter((option) => position(option) > 0),
  ]
}

// Scrolls as little as it takes to show the item. scrollIntoView would scroll
// the page too, which closes a list that has closeOnScroll.
function scrollWithin(scroller: HTMLElement, item: HTMLElement) {
  const top = scroller.getBoundingClientRect().top + scroller.clientTop
  const bottom = top + scroller.clientHeight
  const { top: itemTop, bottom: itemBottom } = item.getBoundingClientRect()

  if (itemTop < top) {
    scroller.scrollTop -= top - itemTop
  } else if (itemBottom > bottom) {
    scroller.scrollTop += itemBottom - bottom
  }
}

export const SingleSelect = <T extends unknown>({
  options: allOptions,
  value,
  setValue,
  SelectedComponent,
  OptionComponent,
  className = '',
  disabled = false,
  closeOnScroll = false,
  filter,
}: {
  value: T
  options: readonly T[]
  setValue: (value: T) => void
  SelectedComponent: React.ComponentType<{ option: T }>
  OptionComponent: React.ComponentType<{ option: T }>
  className?: string
  disabled?: boolean
  // Whether the list closes when the page scrolls, as the forum's do.
  closeOnScroll?: boolean
  filter?: SelectFilter<T>
}): JSX.Element => {
  const { t } = useAppTranslation('components/common/SingleSelect.tsx')
  const [query, setQuery] = useState('')
  const needle = query.trim().toLowerCase()
  const options =
    filter && needle
      ? matchingOptions(allOptions, filter.textOf, needle)
      : allOptions
  const {
    buttonAttributes,
    panelAttributes,
    listAttributes,
    itemAttributes,
    filterAttributes,
    setOpen,
    open,
  } = useDropdown(
    options.length,
    (i) => {
      handleItemSelect(i)
    },
    {
      placement: 'bottom-start',
      offset: 8,
      // A list with a filter box always drops down, so the box you type in
      // doesn't jump above its button.
      flip: filter === undefined,
    },
    filter !== undefined
  )
  useEffect(() => {
    if (!open) {
      setQuery('')
    }
  }, [open])

  // The list opens scrolled to the chosen option, which shows as chosen, so a
  // long list doesn't hide what's picked. An arrow key opens the list with the
  // focus on an option, which stays in view instead.
  const listId = listAttributes.id
  const hasFilter = filter !== undefined
  useEffect(() => {
    if (!open) {
      return
    }
    const frame = requestAnimationFrame(() => {
      const list = document.getElementById(listId)
      const chosen = list?.querySelector('input:checked')?.closest('li')
      const scroller = hasFilter ? list : list?.parentElement
      if (!chosen || !scroller || list?.contains(document.activeElement)) {
        return
      }
      scrollWithin(scroller, chosen)
    })
    return () => cancelAnimationFrame(frame)
  }, [open, listId, hasFilter])

  // Scrolling the list itself doesn't scroll the page, so it stays open.
  useEffect(() => {
    if (!open || !closeOnScroll) {
      return
    }
    const close = () => setOpen(false)
    window.addEventListener('scroll', close, { passive: true })
    return () => window.removeEventListener('scroll', close)
  }, [open, closeOnScroll, setOpen])

  const handleChange = useCallback(
    (option: T) => {
      setValue(option)
      setOpen(false)
    },
    [setOpen, setValue]
  )
  const handleItemSelect = useCallback(
    (index) => {
      handleChange(options[index])
    },
    [handleChange, options]
  )

  const classNames = ['c-single-select', className].filter(
    (className) => className.length > 0
  )

  return (
    <div className={classNames.join(' ')}>
      <button disabled={disabled} type="button" {...buttonAttributes}>
        <div className="value">
          <SelectedComponent option={value} />
        </div>
        <Icon
          icon="chevron-down"
          alt={t('singleSelect.clickToChange')}
          className="action-icon"
        />
      </button>
      {open ? (
        <div
          {...panelAttributes}
          className={filter ? '--options --filterable' : '--options'}
        >
          {filter ? (
            <div className="--filter">
              <GraphicalIcon icon="search" />
              <input
                {...filterAttributes}
                type="text"
                value={query}
                onChange={(e) => setQuery(e.target.value)}
                placeholder={filter.label}
                aria-label={filter.label}
                autoComplete="off"
              />
            </div>
          ) : null}
          <ul {...listAttributes}>
            {options.map((option, i) => {
              return (
                <li key={i} {...itemAttributes(i)}>
                  <label className="c-radio-wrapper">
                    <input
                      type="radio"
                      onChange={() => handleChange(option)}
                      checked={option === value}
                    />
                    <div className="row">
                      <OptionComponent option={option} />
                    </div>
                  </label>
                </li>
              )
            })}
          </ul>
          {filter ? (
            <div role="status" className="--no-matches">
              {options.length === 0 ? filter.noMatchesLabel : null}
            </div>
          ) : null}
        </div>
      ) : null}
    </div>
  )
}
