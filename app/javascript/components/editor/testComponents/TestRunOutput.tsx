import React from 'react'
import { TestRun } from '../types'
import { TestsGroupedByStatusList } from './TestsGroupedByStatusList'
import { TestsGroupedByTaskList } from './TestsGroupedByTaskList'

export const TestRunOutput = ({
  testRun,
}: {
  testRun: TestRun
}): JSX.Element => {
  const hasTasks =
    testRun.features.tests.includes('task_ids') &&
    testRun.tasks.length > 0 &&
    testRun.tests.every((t) => t.taskId !== null && t.taskId !== undefined)

  if (hasTasks) {
    return (
      <TestsGroupedByTaskList
        tests={testRun.tests}
        language={testRun.highlightjsLanguage}
        tasks={testRun.tasks}
      />
    )
  }

  if (
    testRun.features.tests.includes('results_per_test') &&
    testRun.tests.length > 0
  ) {
    return (
      <TestsGroupedByStatusList
        tests={testRun.tests}
        language={testRun.highlightjsLanguage}
      />
    )
  }

  return (
    <pre className="v1-message">
      <code dangerouslySetInnerHTML={{ __html: testRun.messageHtml }} />
    </pre>
  )
}
