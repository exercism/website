import React from 'react'
import { Reputation } from '@/components/common'
import { StudentAvatar } from '../StudentAvatar'
import { Student } from '@/components/types'
import { ToggleMoreInformationButton } from './ToggleMoreInformationButton'

export function ReducedStudentInfo({
  student,
  onClick,
}: {
  student: Student
  onClick: () => void
}): JSX.Element {
  return (
    <div className="student-info">
      <div className="flex">
        <div className="flex-grow">
          <div className="handle-block">
            <div className="handle">{student.handle}</div>
            <Reputation
              value={student.reputation.toString()}
              type="primary"
              size="small"
            />
          </div>
          <div className="name">{student.name}</div>
        </div>
        <StudentAvatar student={student} />
      </div>

      <ToggleMoreInformationButton onClick={onClick} />
    </div>
  )
}
