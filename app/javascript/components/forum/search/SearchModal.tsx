import React, { useState, type FormEvent } from 'react'
import { usePage } from '@inertiajs/react'
import { Modal } from '@/components/modals/Modal'
import { useSearchAsYouType } from '@/hooks/forum/use-search-as-you-type'
import { takeFilters } from '@/utils/forum/search-query'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { CloseIcon } from '../icons'
import theme from '../layout/ForumTheme.module.css'
import { FilterFields } from './FilterFields'
import { SearchBox, type Search } from './SearchBox'
import { SearchModalResults } from './SearchModalResults'
import styles from './SearchModal.module.css'

interface SearchModalProps {
  // The search it opens with, which can have filters in it.
  initialText: string
  // The filter of the category being read, if there is one.
  thisCategory?: string
  onClose: () => void
}

/**
 * A search's results, over any forum page. The filters are in a drawer under the
 * search box, which the filters icon opens and closes. The results follow every
 * change to the search, after a pause.
 * Render it only while it is open.
 */
export function SearchModal({
  initialText,
  thisCategory,
  onClose,
}: SearchModalProps) {
  const { t } = useAppTranslation('components/forum/search/SearchModal.tsx')
  // The filters are bubbles before the text. The fields below read and write both.
  const [{ filters, text }, setSearch] = useState<Search>(() =>
    takeFilters(initialText, true)
  )
  const query = [...filters, text].join(' ')
  const setQuery = (next: string) => setSearch(takeFilters(next, true))
  const [showFilters, setShowFilters] = useState(false)
  // Any change to the search, by typing or with the fields, searches again
  // after a pause. Opening the modal searches straight away.
  const current = query.trim()
  const { state, goToPage, run, waiting } = useSearchAsYouType(
    current,
    usePage().version
  )

  const handleSubmit = (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault()
    // A filter at the end of the text is finished too.
    const taken = takeFilters(query, true)
    setSearch(taken)
    run([...taken.filters, taken.text].join(' ').trim())
    setShowFilters(false)
  }

  return (
    <Modal
      open
      onClose={onClose}
      className={styles.overlay}
      containerClassName={styles.container}
      ReactModalClassName={`${styles.modal} ${theme.theme}`}
      aria={{ labelledby: 'search-filters-title' }}
    >
      <form role="search" onSubmit={handleSubmit}>
        <header className={styles.header}>
          <h2 id="search-filters-title" className={styles.title}>
            {t('title')}
          </h2>
          <button
            type="button"
            className={styles.close}
            title={t('close')}
            aria-label={t('close')}
            onClick={onClose}
          >
            <CloseIcon />
          </button>
        </header>
        <SearchBox
          id="search-filters-text"
          label={t('label')}
          placeholder={t('placeholder')}
          thisCategory={thisCategory}
          autoFocus
          filters={filters}
          text={text}
          onChange={setSearch}
          canClear={query !== ''}
          onClear={() => {
            setQuery('')
            run('')
          }}
          showFilters={showFilters}
          onShowFilters={setShowFilters}
          searching={waiting || !!state?.loading}
        />
        <div
          className={`${styles.drawer} ${showFilters ? styles.open : ''}`}
          inert={!showFilters}
        >
          <div className={styles.drawerInner}>
            <div className={styles.filters}>
              <FilterFields value={query} onChange={setQuery} />
            </div>
          </div>
        </div>
        {(state || !showFilters) && (
          <SearchModalResults
            state={state}
            onPageChange={goToPage}
            onRetry={() => run(current)}
            onLeave={onClose}
          />
        )}
      </form>
    </Modal>
  )
}
