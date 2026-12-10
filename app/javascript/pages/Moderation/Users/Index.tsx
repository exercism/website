import React, { useState } from 'react'
import { Link } from '@inertiajs/react'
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

type Props = {
  users: {
    results: DisabledUser[]
    meta: { currentPage: number; totalCount: number; totalPages: number }
  }
  recentActions: ModerationAction[]
  sort: Sort
  links: { self: string; disable: string }
  meta: PageMeta
}

export default function Index({
  users,
  recentActions,
  sort,
  links,
  meta,
}: Props): JSX.Element {
  return (
    <>
      <PageHead meta={meta} />
      <h1>Naughty Users</h1>

      <p className="mb-24">
        Disabled users can&apos;t sign in, and everything they wrote is hidden
        from others. Stripe automatically disables accounts that attempt{' '}
        <a href={CARD_TESTING_URL} target="_blank" rel="noopener noreferrer">
          card testing
        </a>
        .
      </p>

      <DisableUserForm url={links.disable} />

      <section className="mb-32">
        <h2>Disabled users</h2>
        {users.results.length === 0 ? (
          <div className="c-admin-empty">Nobody is disabled.</div>
        ) : (
          <>
            <DisabledUsersTable
              users={users.results}
              sort={sort}
              url={links.self}
            />
            <PageLinks
              page={users.meta.currentPage}
              numPages={users.meta.totalPages}
              sort={sort}
              url={links.self}
            />
          </>
        )}
      </section>

      <section className="mt-32">
        <h2>Recent actions</h2>
        {recentActions.length === 0 ? (
          <div className="c-admin-empty">No actions yet.</div>
        ) : (
          <RecentActionsTable actions={recentActions} />
        )}
      </section>
    </>
  )
}

Index.layout = ModerationLayout

function DisableUserForm({ url }: { url: string }): JSX.Element {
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
      <h2>Disable a user</h2>
      <form onSubmit={handleSubmit}>
        <div className="field">
          <label htmlFor="restrict_handle">Handle</label>
          <input
            type="text"
            id="restrict_handle"
            value={handle}
            onChange={(event) => setHandle(event.target.value)}
            placeholder="Their Exercism handle"
            required
            autoComplete="off"
            spellCheck={false}
          />
        </div>
        <div className="field">
          <label htmlFor="restrict_reason">Reason (optional)</label>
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
          Disable
        </button>
      </form>
      <ConfirmDialog
        confirmation={
          confirming
            ? {
                title: `Disable ${handle.trim()}?`,
                description:
                  "They won't be able to sign in, and everything they wrote will be hidden.",
                confirmLabel: 'Disable',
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

function DisabledUsersTable({
  users,
  sort,
  url,
}: {
  users: DisabledUser[]
  sort: Sort
  url: string
}): JSX.Element {
  const { isRunning, run } = useModerationAction()
  const [confirmation, setConfirmation] = useState<Confirmation | null>(null)

  return (
    <>
      <table className="c-admin-table c-admin-restricted-users">
        <thead>
          <tr>
            <SortHeader column="handle" title="Handle" sort={sort} url={url} />
            <th>Name</th>
            <SortHeader
              column="date"
              title="Last action"
              sort={sort}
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
                      title: `Enable ${user.handle}?`,
                      description:
                        'They will be able to sign in again, and what they wrote will show again.',
                      confirmLabel: 'Enable',
                      tone: 'purple',
                      onConfirm: () => run(user.links.enable),
                    })
                  }
                >
                  Enable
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
  url,
}: {
  column: SortColumn
  title: string
  sort: Sort
  url: string
}): JSX.Element {
  const state =
    sort.column !== column
      ? 'none'
      : sort.direction === 'desc'
      ? 'descending'
      : 'ascending'
  const nextDirection = state === 'ascending' ? 'desc' : 'asc'

  return (
    <th aria-sort={state}>
      <Link
        href={`${url}?sort=${column}&dir=${nextDirection}`}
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
  url,
}: {
  page: number
  numPages: number
  sort: Sort
  url: string
}): JSX.Element | null {
  if (numPages <= 1) return null

  const pageUrl = (number: number) => {
    const params = new URLSearchParams({ page: String(number) })
    if (sort.column) params.set('sort', sort.column)
    if (sort.direction) params.set('dir', sort.direction)

    return `${url}?${params}`
  }

  return (
    <nav className="c-admin-page-links" aria-label="Pages of disabled users">
      {page > 1 ? (
        <Link href={pageUrl(page - 1)} className="btn-default btn-xs">
          Previous
        </Link>
      ) : null}
      <span>
        Page {page} of {numPages}
      </span>
      {page < numPages ? (
        <Link href={pageUrl(page + 1)} className="btn-default btn-xs">
          Next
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
  return (
    <table className="c-admin-table">
      <thead>
        <tr>
          <th>When</th>
          <th>By</th>
          <th>Action</th>
          <th>User</th>
          <th>Reason</th>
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
