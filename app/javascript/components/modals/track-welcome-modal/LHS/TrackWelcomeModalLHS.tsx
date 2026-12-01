import React, { useContext } from 'react'
import * as STEPS from './steps'
import { StateValue } from './TrackWelcomeModal.machine'
import { WelcomeToTrack } from './steps/components/WelcomeToTrack'
import { TrackContext } from '../TrackWelcomeModal'

export function TrackWelcomeModalLHS(): JSX.Element {
  return (
    <div className="lhs">
      <WelcomeToTrack />
      <Steps />
    </div>
  )
}

function Steps() {
  const { send, currentState } = useContext(TrackContext)

  switch (currentState.value as StateValue) {
    case 'hasLearningMode':
      return (
        <STEPS.HasLearningModeStep
          onSelectLearningMode={() => send({ type: 'SELECT_LEARNING_MODE' })}
          onSelectPracticeMode={() => send({ type: 'SELECT_PRACTICE_MODE' })}
        />
      )
    case 'hasNoLearningMode':
      return (
        <STEPS.HasNoLearningModeStep
          onContinue={() => send({ type: 'CONTINUE' })}
        />
      )

    case 'learningEnvironmentSelector':
      return (
        <STEPS.LearningEnvironmentSelectorStep
          onSelectLocalMachine={() => send({ type: 'SELECT_LOCAL_MACHINE' })}
          onSelectOnlineEditor={() => send({ type: 'SELECT_ONLINE_EDITOR' })}
        />
      )

    case 'selectedLocalMachine':
      return (
        <STEPS.SelectedLocalMachineStep
          onContinueToLocalMachine={() => send({ type: 'CONTINUE' })}
        />
      )
    case 'selectedOnlineEditor':
      return (
        <STEPS.SelectedOnlineEdiorStep
          onContinueToOnlineEditor={() => send({ type: 'CONTINUE' })}
        />
      )

    default:
      return (
        <STEPS.OpenModalStep
          onHasLearningMode={() => send({ type: 'HAS_LEARNING_MODE' })}
          onHasNoLearningMode={() => send({ type: 'HAS_NO_LEARNING_MODE' })}
        />
      )
  }
}
