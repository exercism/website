import React, { useState } from 'react'
import { Trans } from 'react-i18next'
import { Link, router } from '@inertiajs/react'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { GraphicalIcon } from '@/components/common/GraphicalIcon'
import { PageHead, type PageMeta } from '@/inertia/PageHead'
import { ModerationLayout } from '@/components/moderation/ModerationLayout'
import { LocalTime } from '@/inertia/BrowserOnly'
import { useModerationAction } from '@/hooks/moderation/use-moderation-action'
import {
  ConfirmDialog,
  type Confirmation,
} from '@/components/moderation/ConfirmDialog'
import type {
  DisabledUser,
  ModerationAction,
} from '@/components/moderation/types'

const CARD_TESTING_URL =
  'https://stripe.com/en-jp/resources/more/what-is-card-testing-fraud-heres-how-you-can-protect-your-business'

type SortColumn = 'handle' | 'date'
type Sort = { column: string | null; direction: string | null }

// What the list shows, which every link to it keeps.
type ListParams = { sort: Sort; criteria: string | null }

type Props = {
  users: {
    results: DisabledUser[]
    meta: { currentPage: number; totalCount: number; totalPages: number }
  }
  recentActions: ModerationAction[]
  sort: Sort
  criteria: string | null
  links: { self: string; disable: string }
  meta: PageMeta
}

export default function Index({
  users,
  recentActions,
  sort,
  criteria,
  links,
  meta,
}: Props): JSX.Element {
  const { t } = useAppTranslation('pages/Moderation/Users/Index.tsx')

  return (
    <>
      <PageHead meta={meta} />
      <h1>{t('heading')}</h1>

      <p className="mb-24">
        <Trans
          i18nKey="intro"
          ns="pages/Moderation/Users/Index.tsx"
          components={{
            cardTesting: (
              <a
                href={CARD_TESTING_URL}
                target="_blank"
                rel="noopener noreferrer"
              />
            ),
          }}
        />
      </p>

      <DisableUserForm url={links.disable} />

      <section className="mb-32">
        <h2>{t('disabledUsers.heading')}</h2>
        <SearchForm sort={sort} criteria={criteria} url={links.self} />
        {users.results.length === 0 ? (
          <div className="c-admin-empty">
            {t(criteria ? 'disabledUsers.noMatches' : 'disabledUsers.empty')}
          </div>
        ) : (
          <>
            <DisabledUsersTable
              users={users.results}
              sort={sort}
              criteria={criteria}
              url={links.self}
            />
            <PageLinks
              page={users.meta.currentPage}
              numPages={users.meta.totalPages}
              sort={sort}
              criteria={criteria}
              url={links.self}
            />
          </>
        )}
      </section>

      {/* Too wide for a phone, which shows only the disabled users. */}
      <section className="mt-32 hidden md:block">
        <h2>{t('recentActions.heading')}</h2>
        {recentActions.length === 0 ? (
          <div className="c-admin-empty">{t('recentActions.empty')}</div>
        ) : (
          <RecentActionsTable actions={recentActions} />
        )}
      </section>
    </>
  )
}

Index.layout = ModerationLayout

function DisableUserForm({ url }: { url: string }): JSX.Element {
  const { t } = useAppTranslation('pages/Moderation/Users/Index.tsx')
  const { isRunning, run } = useModerationAction()
  const [handle, setHandle] = useState('')
  const [reason, setReason] = useState('')
  const [confirming, setConfirming] = useState(false)

  const handleSubmit = async (event: React.FormEvent) => {
    event.preventDefault()

    setConfirming(true)
  }

  const disable = async () => {
    const isDisabled = await run(url, {
      body: { handle: handle.trim(), reason },
    })
    if (!isDisabled) return

    setHandle('')
    setReason('')
  }

  return (
    <section className="c-admin-restrict-user mb-32">
      <h2>{t('disableForm.heading')}</h2>
      <form onSubmit={handleSubmit}>
        <div className="field">
          <label htmlFor="restrict_handle">{t('disableForm.handle')}</label>
          <input
            type="text"
            id="restrict_handle"
            value={handle}
            onChange={(event) => setHandle(event.target.value)}
            placeholder={t('disableForm.handlePlaceholder')}
            required
            autoComplete="off"
            spellCheck={false}
          />
        </div>
        <div className="field">
          <label htmlFor="restrict_reason">{t('disableForm.reason')}</label>
          <input
            type="text"
            id="restrict_reason"
            value={reason}
            onChange={(event) => setReason(event.target.value)}
            autoComplete="off"
          />
        </div>
        <button
          type="submit"
          className="btn-primary btn-m"
          disabled={isRunning}
        >
          {t('disableForm.submit')}
        </button>
      </form>
      <ConfirmDialog
        confirmation={
          confirming
            ? {
                eyebrow: handle.trim(),
                title: t('disableForm.confirmTitle'),
                description: t('disableForm.confirmDescription'),
                confirmLabel: t('disableForm.submit'),
                tone: 'red',
                onConfirm: disable,
              }
            : null
        }
        onClose={() => setConfirming(false)}
      />
    </section>
  )
}

function listUrl(
  url: string,
  { sort, criteria, page }: ListParams & { page?: number }
): string {
  const params = new URLSearchParams()
  if (page) params.set('page', String(page))
  if (sort.column) params.set('sort', sort.column)
  if (sort.direction) params.set('dir', sort.direction)
  if (criteria) params.set('criteria', criteria)

  const query = params.toString()

  return query ? `${url}?${query}` : url
}

function SearchForm({
  sort,
  criteria,
  url,
}: ListParams & { url: string }): JSX.Element {
  const { t } = useAppTranslation('pages/Moderation/Users/Index.tsx')
  const [value, setValue] = useState(criteria ?? '')

  const handleSubmit = (event: React.FormEvent) => {
    event.preventDefault()

    router.get(
      listUrl(url, { sort, criteria: value.trim() }),
      {},
      { preserveState: true, preserveScroll: true }
    )
  }

  return (
    <form role="search" className="c-search-bar mb-16" onSubmit={handleSubmit}>
      <input
        type="search"
        className="--search"
        value={value}
        onChange={(event) => setValue(event.target.value)}
        aria-label={t('search.label')}
        placeholder={t('search.placeholder')}
        autoComplete="off"
        spellCheck={false}
      />
      {/* An icon on a phone, where the box needs the room. */}
      <button type="submit" className="btn-default btn-m search-submit">
        <GraphicalIcon icon="search" className="md:hidden" />
        <span className="sr-only md:not-sr-only">{t('search.submit')}</span>
      </button>
    </form>
  )
}

function DisabledUsersTable({
  users,
  sort,
  criteria,
  url,
}: ListParams & {
  users: DisabledUser[]
  url: string
}): JSX.Element {
  const { t } = useAppTranslation('pages/Moderation/Users/Index.tsx')
  const { isRunning, run } = useModerationAction()
  const [confirmation, setConfirmation] = useState<Confirmation | null>(null)

  return (
    <>
      <table className="c-admin-table c-admin-restricted-users">
        <thead>
          <tr>
            <SortHeader
              column="handle"
              title={t('table.handle')}
              sort={sort}
              criteria={criteria}
              url={url}
            />
            <th>{t('table.name')}</th>
            <SortHeader
              column="date"
              title={t('table.lastAction')}
              sort={sort}
              criteria={criteria}
              url={url}
            />
            <th></th>
          </tr>
        </thead>
        <tbody>
          {users.map((user) => (
            <tr key={user.handle}>
              <td>
                <a href={user.links.profile}>{user.handle}</a>
              </td>
              <td>{user.name}</td>
              <td>
                {user.latestActionAt ? (
                  <LocalTime dateTime={user.latestActionAt} format="date" />
                ) : null}
              </td>
              <td className="actions">
                <button
                  type="button"
                  className="btn-default btn-xs"
                  disabled={isRunning}
                  onClick={() =>
                    setConfirmation({
                      eyebrow: user.handle,
                      title: t('enable.title'),
                      description: t('enable.description'),
                      confirmLabel: t('enable.label'),
                      tone: 'purple',
                      onConfirm: () => run(user.links.enable),
                    })
                  }
                >
                  {t('enable.label')}
                </button>
              </td>
            </tr>
          ))}
        </tbody>
      </table>
      <ConfirmDialog
        confirmation={confirmation}
        onClose={() => setConfirmation(null)}
      />
    </>
  )
}

// Clicking the column that is already sorted ascending reverses it.
function SortHeader({
  column,
  title,
  sort,
  criteria,
  url,
}: ListParams & {
  column: SortColumn
  title: string
  url: string
}): JSX.Element {
  const state =
    sort.column !== column
      ? 'none'
      : sort.direction === 'desc'
      ? 'descending'
      : 'ascending'
  const direction = state === 'ascending' ? 'desc' : 'asc'

  return (
    <th aria-sort={state}>
      <Link
        href={listUrl(url, { sort: { column, direction }, criteria })}
        className="sort"
        preserveScroll
      >
        {title}
      </Link>
    </th>
  )
}

function PageLinks({
  page,
  numPages,
  sort,
  criteria,
  url,
}: ListParams & {
  page: number
  numPages: number
  url: string
}): JSX.Element | null {
  const { t } = useAppTranslation('pages/Moderation/Users/Index.tsx')

  if (numPages <= 1) return null

  const pageUrl = (number: number) =>
    listUrl(url, { sort, criteria, page: number })

  return (
    <nav className="c-admin-page-links" aria-label={t('pagination.label')}>
      {page > 1 ? (
        <Link href={pageUrl(page - 1)} className="btn-default btn-xs">
          {t('pagination.previous')}
        </Link>
      ) : null}
      <span>{t('pagination.pageOf', { current: page, total: numPages })}</span>
      {page < numPages ? (
        <Link href={pageUrl(page + 1)} className="btn-default btn-xs">
          {t('pagination.next')}
        </Link>
      ) : null}
    </nav>
  )
}

function RecentActionsTable({
  actions,
}: {
  actions: ModerationAction[]
}): JSX.Element {
  const { t } = useAppTranslation('pages/Moderation/Users/Index.tsx')

  return (
    <table className="c-admin-table">
      <thead>
        <tr>
          <th>{t('recentActions.when')}</th>
          <th>{t('recentActions.by')}</th>
          <th>{t('recentActions.action')}</th>
          <th>{t('recentActions.user')}</th>
          <th>{t('recentActions.reason')}</th>
        </tr>
      </thead>
      <tbody>
        {actions.map((action) => (
          <tr key={action.id}>
            <td>
              <LocalTime dateTime={action.createdAt} format="dateTime" />
            </td>
            <td>{action.actorHandle}</td>
            <td>{action.description}</td>
            <td>{action.userHandle}</td>
            <td>{action.reason}</td>
          </tr>
        ))}
      </tbody>
    </table>
  )
}
