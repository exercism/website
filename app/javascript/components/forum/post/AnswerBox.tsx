import React from 'react'
import type { ForumThread } from '@/components/forum/types'
import { SolvedMark } from '../common/SolvedMark'
import { ArrowDownIcon } from '../icons'
import { PostLink } from './PostLink'
import styles from './AnswerBox.module.css'

// Under the original post of a solved thread: who solved it, who marked it as
// solved and how the answer starts, wherever the answer is in the thread. The
// arrow's link covers the box, so all of it goes to the answer.
export function AnswerBox({ thread }: { thread: ForumThread }) {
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
            <>
              Solved by <strong>{answer.author.handle}</strong>
            </>
          ) : (
            'Solved'
          )}
        </span>
        <span className={styles.jump}>
          {answer.markedBy && (
            <span className={styles.markedBy}>
              Marked as solved by {answer.markedBy.handle}
            </span>
          )}
          <PostLink
            thread={thread}
            number={answer.number}
            className={styles.link}
          >
            <span className="sr-only">Go to the answer</span>
            <ArrowDownIcon className={styles.arrow} />
          </PostLink>
        </span>
      </div>
      {answer.excerpt && <p className={styles.excerpt}>{answer.excerpt}</p>}
    </aside>
  )
}
