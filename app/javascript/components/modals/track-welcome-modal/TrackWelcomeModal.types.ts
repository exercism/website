import { SnapshotFrom } from 'xstate'
import { machine } from './LHS/TrackWelcomeModal.machine'
import { Track } from '@/components/types'
import { SeniorityLevel } from '../welcome-modal/WelcomeModal'

export type TrackWelcomeModalProps = {
  track: Track
  links: TrackWelcomeModalLinks
  userSeniority: SeniorityLevel
  userJoinedDaysAgo: number
}

export type TrackWelcomeModalLinks = Record<
  | 'hideModal'
  | 'activatePracticeMode'
  | 'activateLearningMode'
  | 'editHelloWorld'
  | 'cliWalkthrough'
  | 'trackTooling'
  | 'learningResources'
  | 'downloadCmd'
  | 'jiki',
  string
>

export type CurrentState = SnapshotFrom<typeof machine>
