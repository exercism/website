import React from 'react'
import { Avatar } from '@/components/common/Avatar'
import { UserAvatar } from '@/components/user-identity/UserAvatar'

// In anonymous mentoring the student's handle is "anonymous", which isn't a
// real user to look up, so their avatar has no flair.
export function StudentAvatar({
  student,
}: {
  student: { handle: string; avatarUrl: string }
}): JSX.Element {
  if (student.handle === 'anonymous') {
    return <Avatar src={student.avatarUrl} handle={student.handle} />
  }

  return <UserAvatar handle={student.handle} />
}
