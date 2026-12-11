import React, { useEffect, useState, type FormEvent } from 'react'
import { Trans } from 'react-i18next'
import { router } from '@inertiajs/react'
import { Avatar } from '@/components/common/Avatar'
import { Modal } from '@/components/modals/Modal'
import type {
  ForumCategory,
  ForumPost,
  ForumThread,
  QuickSearchThread,
} from '@/components/forum/types'
import { useForumWrite } from '@/hooks/forum/use-forum-write'
import { ThreadTitle } from '@/components/forum/common/ThreadTitle'
import { usePostSelection } from '@/hooks/forum/use-post-selection'
import { fetchQuickSearch, movePosts } from '@/utils/forum/api'
import { excerptFromHtml } from '@/utils/forum/excerpt'
import { formatCount } from '@/utils/forum/format'
import { threadPath } from '@/utils/forum/urls'
import { userOrDeleted } from '@/utils/forum/users'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import fields from '../common/Fields.module.css'
import { CategorySelect } from '../composer/CategorySelect'
import { MoveIcon, SearchIcon } from '../icons'
import theme from '../layout/ForumTheme.module.css'
import styles from './MovePostsModal.module.css'

const DEBOUNCE_MS = 250
const NAMESPACE = 'components/forum/thread/MovePostsModal.tsx'

type Destination = 'new' | 'existing'

/**
 * Where a moderator's chosen posts go: a new thread, with a title and a category,
 * or a thread that is already there, found by searching. Render it only while it
 * is open.
 */
export function MovePostsModal({
  thread,
  posts,
  categories,
  onClose,
}: {
  thread: ForumThread
  posts: ForumPost[]
  categories: ForumCategory[]
  onClose: () => void
}) {
  const { t } = useAppTranslation('components/forum/thread/MovePostsModal.tsx')
  const count = {
    count: posts.length,
    formattedCount: formatCount(posts.length),
  }
  const [destination, setDestination] = useState<Destination>('new')
  const [title, setTitle] = useState('')
  const [categoryId, setCategoryId] = useState<string | null>(
    thread.category.id
  )
  const [target, setTarget] = useState<QuickSearchThread | null>(null)
  const [problem, setProblem] = useState<string | null>(null)
  const { busy, run } = useForumWrite()
  const stop = usePostSelection((state) => state.stop)

  const isReady =
    destination === 'new'
      ? title.trim().length >= 5 && categoryId !== null
      : target !== null

  const move = (event: FormEvent) => {
    event.preventDefault()
    if (!isReady) {
      return
    }
    setProblem(null)
    run(
      async () => {
        const { thread: movedTo, postNumber } = await movePosts(thread.id, {
          postIds: posts.map((post) => post.id),
          to:
            destination === 'new'
              ? { title: title.trim(), categoryId: categoryId as string }
              : { threadId: (target as QuickSearchThread).id },
        })
        stop()
        router.visit(threadPath(movedTo, postNumber))
      },
      t('moveFailed'),
      setProblem
    )
  }

  return (
    <Modal
      open
      onClose={onClose}
      className={styles.overlay}
      ReactModalClassName={`${styles.modal} ${theme.theme}`}
      aria={{ labelledby: 'move-posts-title' }}
    >
      <form onSubmit={move}>
        <header className={styles.header}>
          <span className={styles.icon}>
            <MoveIcon />
          </span>
          <div className={styles.titles}>
            <p className={styles.eyebrow}>
              {t('from', { title: thread.title })}
            </p>
            <h2 id="move-posts-title" className={styles.title}>
              {t('movePosts', count)}
            </h2>
          </div>
        </header>

        <ul className={styles.posts} aria-label={t('postsToMove')}>
          {posts.map((post) => {
            const author = userOrDeleted(post.author)
            return (
              <li key={post.id}>
                <Avatar src={author.avatarUrl} className={styles.avatar} />
                <strong>{author.handle}</strong>
                <span className={styles.excerpt}>
                  {excerptFromHtml(post.contentHtml)}
                </span>
              </li>
            )
          })}
        </ul>

        <fieldset className={styles.choices}>
          <legend className={styles.label}>{t('moveThemTo')}</legend>
          <div className={styles.cards}>
            {(
              [
                ['new', t('newThread'), t('newThreadHint')],
                ['existing', t('existingThread'), t('existingThreadHint')],
              ] as const
            ).map(([value, label, hint]) => (
              <label key={value} className={styles.choice}>
                <input
                  type="radio"
                  name="move-destination"
                  checked={destination === value}
                  onChange={() => setDestination(value)}
                />
                <span>
                  <strong>{label}</strong>
                  <span className={styles.hint}>{hint}</span>
                </span>
              </label>
            ))}
          </div>
        </fieldset>

        {destination === 'new' ? (
          <div className={`${styles.fields} ${fields.compact}`}>
            <div>
              <label htmlFor="move-title" className={styles.label}>
                {t('title')}
              </label>
              <input
                id="move-title"
                className={styles.input}
                value={title}
                maxLength={255}
                placeholder={t('titlePlaceholder')}
                autoFocus
                onChange={(event) => setTitle(event.target.value)}
              />
            </div>
            <div>
              <div className={styles.label} aria-hidden="true">
                {t('category')}
              </div>
              <CategorySelect
                categories={categories}
                value={categoryId}
                onChange={setCategoryId}
              />
            </div>
          </div>
        ) : (
          <ThreadFinder
            currentThreadId={thread.id}
            target={target}
            onChoose={setTarget}
          />
        )}

        {problem && (
          <p role="alert" className={styles.problem}>
            {problem}
          </p>
        )}

        <footer className={styles.buttons}>
          <button type="button" className="btn-default btn-s" onClick={onClose}>
            {t('cancel')}
          </button>
          <button
            type="submit"
            className="btn-primary btn-s"
            disabled={!isReady || busy}
          >
            {busy ? t('moving') : t('movePosts', count)}
          </button>
        </footer>
      </form>
    </Modal>
  )
}

// Searches the threads by title, as the forum's search box does, and lists a few
// to choose from. The thread the posts are in isn't offered.
function ThreadFinder({
  currentThreadId,
  target,
  onChoose,
}: {
  currentThreadId: number
  target: QuickSearchThread | null
  onChoose: (thread: QuickSearchThread) => void
}) {
  const { t } = useAppTranslation('components/forum/thread/MovePostsModal.tsx')
  const [text, setText] = useState('')
  const [found, setFound] = useState<QuickSearchThread[] | null>(null)

  useEffect(() => {
    const q = text.trim()
    if (q.length < 2) {
      setFound(null)
      return
    }
    let live = true
    const timer = setTimeout(() => {
      fetchQuickSearch(`in:title ${q}`)
        .then(({ threads }) => live && setFound(threads))
        .catch(() => live && setFound([]))
    }, DEBOUNCE_MS)
    return () => {
      live = false
      clearTimeout(timer)
    }
  }, [text])

  const threads = (found ?? []).filter(({ id }) => id !== currentThreadId)

  return (
    <div className={styles.finder}>
      <label htmlFor="move-search" className={styles.label}>
        {t('thread')}
      </label>
      <div className={styles.search}>
        <SearchIcon />
        <input
          id="move-search"
          type="search"
          className={styles.input}
          placeholder={t('searchPlaceholder')}
          autoComplete="off"
          autoFocus
          value={text}
          onChange={(event) => setText(event.target.value)}
        />
      </div>
      {found !== null && threads.length === 0 && (
        <p className={styles.none} role="status">
          {t('noMatches')}
        </p>
      )}
      {threads.length > 0 && (
        <ul className={styles.threads} aria-label={t('threads')}>
          {threads.map((found) => (
            <li key={found.id}>
              <label className={styles.thread}>
                <input
                  type="radio"
                  name="move-thread"
                  checked={target?.id === found.id}
                  onChange={() => onChoose(found)}
                />
                <span>
                  <strong>
                    <ThreadTitle html={found.titleHtml} />
                  </strong>
                  <span className={styles.hint}>{found.category}</span>
                </span>
              </label>
            </li>
          ))}
        </ul>
      )}
      {target && !threads.some(({ id }) => id === target.id) && (
        <p className={styles.chosen}>
          <Trans
            i18nKey="movingTo"
            ns={NAMESPACE}
            values={{ title: target.title }}
            components={{ strong: <strong /> }}
          />
        </p>
      )}
    </div>
  )
}
