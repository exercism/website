import React from 'react'
import { DiscussionPostProps } from '../DiscussionPost'
import { UserAvatar } from '@/components/user-identity/UserAvatar'
import { EditingComponentType } from '../../../common/ListItem'
import { EditListItemForm } from '../../../common/EditListItemForm'

const DEFAULT_ERROR = new Error('Unable to edit post')

export const DiscussionPostEdit = ({
  item: post,
  onUpdate,
  onDelete,
  onCancel,
}: EditingComponentType<DiscussionPostProps>): JSX.Element => {
  return (
    <div className={`post timeline-entry`}>
      <UserAvatar handle={post.authorHandle} className="timeline-marker" />
      <div className="timeline-content">
        <header className="timeline-entry-header">
          <div className="author">{post.authorHandle}</div>
        </header>
        <EditListItemForm<DiscussionPostProps>
          item={post}
          onUpdate={onUpdate}
          onDelete={onDelete}
          onCancel={onCancel}
          defaultError={DEFAULT_ERROR}
          renderer="mentor_discussion_post"
        />
      </div>
    </div>
  )
}
