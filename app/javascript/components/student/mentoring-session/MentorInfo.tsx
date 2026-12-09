import React from 'react'
import { Reputation } from '@/components/common'
import { UserAvatar } from '@/components/user-identity/UserAvatar'
import { Mentor } from '../MentoringSession'
import { Pronouns } from '@/components/common/Pronouns'
import { useAppTranslation } from '@/i18n/useAppTranslation'

export const MentorInfo = ({ mentor }: { mentor: Mentor }): JSX.Element => {
  const { t } = useAppTranslation('components/student/mentoring-session')
  return (
    <div className="mentor-info">
      <div className="flex mb-8">
        <div className="flex-grow">
          <div className="subtitle">{t('mentorInfo.meetYourMentor')}</div>
          <div className="handle-block">
            <div className="handle">{mentor.handle}</div>
            <Reputation
              value={mentor.reputation.toString()}
              type="primary"
              size="small"
            />
          </div>
          <div className="name">{mentor.name}</div>
          <Pronouns handle={mentor.handle} pronouns={mentor.pronouns} />
        </div>
        <UserAvatar handle={mentor.handle} />
      </div>
      <div className="bio">{mentor.bio}</div>
      {/* TODO: (required) View previous sessions as a student */}
    </div>
  )
}
