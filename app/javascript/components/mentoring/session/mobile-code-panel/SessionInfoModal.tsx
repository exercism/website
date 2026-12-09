import React from 'react'
import { TrackIcon } from '@/components/common'
import { StudentAvatar } from '../StudentAvatar'
import { Modal } from '@/components/modals'
import { SessionProps } from '../../Session'
import { DiscussionActions } from '../../discussion/DiscussionActions'
import { useAppTranslation } from '@/i18n/useAppTranslation'

export type SessionInfoModalProps = {
  open: boolean
  onClose: () => void
  session: SessionProps
  setSession: (session: SessionProps) => void
} & Pick<
  SessionProps,
  'discussion' | 'links' | 'student' | 'exercise' | 'track'
>
export function SessionInfoModal({
  open,
  onClose,
  student,
  track,
  exercise,
  discussion,
  session,
  setSession,
}: SessionInfoModalProps) {
  const { t } = useAppTranslation(
    'components/mentoring/session/mobile-code-panel/SessionInfoModal.tsx'
  )
  return (
    <Modal open={open} onClose={onClose} className="m-session-info">
      <div className="session-info-header">
        <TrackIcon title={track.title} iconUrl={track.iconUrl} />
        <div className="student">
          <StudentAvatar student={student} />
          <div className="info">
            <div className="handle">{student.handle}</div>
            <div className="exercise">
              {t('sessionInfoModal.onExerciseInTrack', {
                exerciseTitle: exercise.title,
                trackTitle: track.title,
              })}
            </div>
          </div>
        </div>
      </div>
      {discussion ? (
        <div className="flex flex-col gap-8 items-center">
          <DiscussionActions
            {...discussion}
            session={session}
            setSession={setSession}
          />
        </div>
      ) : null}
    </Modal>
  )
}
