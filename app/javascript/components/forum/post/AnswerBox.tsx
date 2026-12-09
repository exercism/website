import React from 'react'
import { Trans } from 'react-i18next'
import type { ForumThread } from '@/components/forum/types'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { SolvedMark } from '../common/SolvedMark'
import { ArrowDownIcon } from '../icons'
import { PostLink } from './PostLink'
import styles from './AnswerBox.module.css'

// Under the original post of a solved thread: who solved it, who marked it as
// solved and how the answer starts, wherever the answer is in the thread. The
// arrow's link covers the box, so all of it goes to the answer.
export function AnswerBox({ thread }: { thread: ForumThread }) {
  const { t } = useAppTranslation('components/forum/post/AnswerBox.tsx')
  const answer = thread.resolutionPost
  if (!answer) {
    return null
  }

  return (
    <aside className={styles.box}>
      <div className={styles.head}>
        <SolvedMark className={styles.mark} />
        <span>
          {answer.author ? (
            <Trans
              i18nKey="solvedBy"
              ns="components/forum/post/AnswerBox.tsx"
              values={{ handle: answer.author.handle }}
              components={{ strong: <strong /> }}
            />
          ) : (
            t('solved')
          )}
        </span>
        <span className={styles.jump}>
          {answer.markedBy && (
            <span className={styles.markedBy}>
              {t('markedAsSolvedBy', { handle: answer.markedBy.handle })}
            </span>
          )}
          <PostLink
            thread={thread}
            number={answer.number}
            className={styles.link}
          >
            <span className="sr-only">{t('goToTheAnswer')}</span>
            <ArrowDownIcon className={styles.arrow} />
          </PostLink>
        </span>
      </div>
      {answer.excerpt && <p className={styles.excerpt}>{answer.excerpt}</p>}
    </aside>
  )
}
