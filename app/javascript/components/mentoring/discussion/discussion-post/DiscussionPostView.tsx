// i18n-key-prefix: discussionPostView
// i18n-namespace: components/mentoring/discussion/discussion-post
import React from 'react'
import { DiscussionPostProps } from '../DiscussionPost'
import { shortFromNow } from '../../../../utils/time'
import { UserAvatar } from '@/components/user-identity/UserAvatar'
import { Icon } from '../../../common/Icon'
import { ViewingComponentType } from '../../../common/ListItem'
import { DiscussionPostContent } from './DiscussionPostContent'
import { useAppTranslation } from '@/i18n/useAppTranslation'

export const DiscussionPostView = ({
  onEdit,
  item: post,
  className = '',
  itemRef,
}: ViewingComponentType<DiscussionPostProps>): JSX.Element => {
  const { t } = useAppTranslation(
    'components/mentoring/discussion/discussion-post'
  )
  const isEditable = post.links.edit

  const classNames = [
    'post',
    'timeline-entry',
    isEditable ? '--editable' : '',
    className,
  ].filter((c) => c.length > 0)

  return (
    <div ref={itemRef} className={classNames.join(' ')}>
      <UserAvatar handle={post.authorHandle} className="timeline-marker" />
      <div className="timeline-content">
        <header className="timeline-entry-header">
          <div className="author">{post.authorHandle}</div>
          <time>{shortFromNow(post.updatedAt)}</time>

          {isEditable ? (
            <button type="button" className="edit-button" onClick={onEdit}>
              <Icon icon="edit" alt={t('discussionPostView.edit')} />
            </button>
          ) : null}
        </header>
        <DiscussionPostContent contentHtml={post.contentHtml} />
      </div>
    </div>
  )
}
