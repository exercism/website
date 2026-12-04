// i18n-namespace: components/Editor.tsx
import React, {
  useRef,
  useCallback,
  useState,
  useEffect,
  createContext,
} from 'react'
import { useQueryClient } from '@tanstack/react-query'
import { getCacheKey } from '@/components/student'
import { redirectTo } from '@/utils'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import type { File } from './types'
import { type TabContext } from './common'
import { SplitPane } from './common/SplitPane'
import {
  type Props,
  type EditorFeatures,
  type TaskContext,
  type FileEditorHandle,
  type TestRun,
  useSubmissionCancelling,
  useDefaultSettings,
  useEditorStatus,
  useSubmissionsList,
  useFileRevert,
  useIteration,
  useEditorFiles,
  useSaveFiles,
  useEditorTestRunStatus,
  TestRunStatus,
  EditorStatus,
  useEditorFocus,
  Header,
  FileEditorCodeMirror,
  EditorStatusSummary,
  RunTestsButton,
  SubmitButton,
  InstructionsTab,
  TestsTab,
  ResultsTab,
  FeedbackTab,
  InstructionsPanel,
  TestPanel,
  TestsPanel,
  ResultsPanel,
  FeedbackPanel,
  GetHelpPanel,
  GetHelpTab,
  StuckButton,
  TestContentWrapper,
} from './editor/index'
import { RealtimeFeedbackModal } from './modals'
import { AssistantChatTab, AssistantChatPanel } from './editor/AssistantChat'
import { EditorSheet, type SheetDetent } from './editor/EditorSheet'
import { EditorSheetStatus } from './editor/EditorSheetStatus'
import { useMediaQuery } from '@/hooks/use-media-query'
import { useFitToVisualViewport } from '@/hooks/use-fit-to-visual-viewport'

export type TabIndex =
  | 'instructions'
  | 'tests'
  | 'results'
  | 'get-help'
  | 'assistant'

const TAB_IDS: TabIndex[] = [
  'instructions',
  'tests',
  'results',
  'get-help',
  'assistant',
]

// A tab can be asked for on the URL, e.g. /edit#assistant, which is how the
// Insiders join page sends someone back to the conversation they were about
// to start. Anything else opens on the instructions as usual.
const initialTab = (): TabIndex => {
  if (typeof window === 'undefined') return 'instructions'
  const requested = window.location.hash.slice(1) as TabIndex
  return TAB_IDS.includes(requested) ? requested : 'instructions'
}

// Phones get the code full screen with the panels in a sheet below it. That
// covers narrow screens, and phones on their side, which are wide but short.
// Tablets and desktops keep the side-by-side split.
const PHONE_LAYOUT_QUERY =
  '(max-width: 767px), (max-height: 500px) and (pointer: coarse)'

const filesEqual = (files: File[], other: File[]) => {
  if (!files || !other) return false
  if (files.length !== other.length) {
    return false
  }

  return files.every((f, i) => {
    return f.content === other[i].content
  })
}

export const TabsContext = createContext<TabContext>({
  current: 'instructions',
  switchToTab: () => null,
})

export const FeaturesContext = createContext<EditorFeatures>({
  theme: false,
})

export const TasksContext = createContext<TaskContext>({
  current: null,
  switchToTask: () => null,
  showJumpToInstructionButton: false,
})

export default ({
  timeout = 60000,
  defaultSubmissions,
  insider,
  defaultFiles,
  defaultSettings,
  autosave,
  panels,
  help,
  track,
  exercise,
  solution,
  links,
  iteration,
  discussion,
  request,
  mentoringStatus,
  assistantChat,
  trackObjectives,
  showDeepDiveVideo,
  hasAvailableMentoringSlot,
  features = { theme: false },
  localTestRunner,
  experimental = false,
  clientSideTests = false,
}: Props): JSX.Element => {
  const { t } = useAppTranslation('components/Editor.tsx')
  // The experimental editor runs everything in the browser; the student
  // editor only does so on the tracks the server has opted in.
  const runsClientSide = experimental || clientSideTests
  const editorRef = useRef<FileEditorHandle>(undefined)
  const runTestsButtonRef = useRef<HTMLButtonElement>(null)
  const submitButtonRef = useRef<HTMLButtonElement>(null)
  // Lets Cancel stop a client-side run; server-side runs cancel via the API.
  const clientSideRun = useRef<AbortController | undefined>(undefined)

  const [hasCancelled, setHasCancelled] = useSubmissionCancelling()
  const [tab, setTab] = useState<TabIndex>(initialTab)
  const [task, setTask] = useState<number | null>(null)
  const [settings, setSettings] = useDefaultSettings(defaultSettings)
  const [{ status, error }, dispatch] = useEditorStatus()
  const [submissionFiles, setSubmissionFiles] = useState<File[]>(defaultFiles)
  const [feedbackModalOpen, setFeedbackModalOpen] = useState(false)
  const [redirectLink, setRedirectLink] = useState('')
  const [hasLatestIteration, setHasLatestIteration] = useState(false)
  const pageRef = useRef<HTMLDivElement>(null)
  const isPhone = useMediaQuery(PHONE_LAYOUT_QUERY)
  const [sheetDetent, setSheetDetent] = useState<SheetDetent>('peek')
  // Raise the sheet to show a panel, but don't shrink it if it's already up.
  const revealPanels = useCallback(
    () => setSheetDetent((detent) => (detent === 'peek' ? 'half' : detent)),
    []
  )
  useFitToVisualViewport(pageRef, isPhone)
  const {
    create: createSubmission,
    begin: beginSubmission,
    current: submission,
    set: setSubmission,
    remove: removeSubmission,
  } = useSubmissionsList(defaultSubmissions, {
    create: links.runTests,
  })
  const { revertToExerciseStart, revertToLastIteration } = useFileRevert()
  const { create: createIteration } = useIteration()
  const { get: getFiles, set: setFiles } = useEditorFiles({
    defaultFiles,
    editorRef,
  })
  const [files, saveFiles] = useSaveFiles({ getFiles, ...autosave })
  const testRunStatus = useEditorTestRunStatus(submission)
  const isSubmitDisabled =
    testRunStatus !== TestRunStatus.PASS || !filesEqual(submissionFiles, files)
  const [isProcessing, setIsProcessing] = useState(false)
  const haveFilesChanged =
    submission === null ||
    !filesEqual(submissionFiles, files) ||
    testRunStatus === TestRunStatus.OPS_ERROR ||
    testRunStatus === TestRunStatus.TIMEOUT ||
    testRunStatus === TestRunStatus.CANCELLED
  const queryClient = useQueryClient()

  // Get whatever this track needs to run tests in the browser on its way while
  // the student reads the exercise, rather than after they ask for a run. For
  // the kernel-based tracks that is several megabytes to fetch and unpack, so
  // it is the difference between a run starting immediately and a run starting
  // after a visible pause.
  useEffect(() => {
    if (!runsClientSide) return

    let released = false

    import('./editor/ClientSideTestRunner/generalTestRunner')
      .then(({ prefetch }) => {
        if (!released) prefetch(track.slug)
      })
      .catch(() => {
        // Best effort: a failure here just means the first run does the work.
      })

    return () => {
      released = true
      import('./editor/ClientSideTestRunner/generalTestRunner')
        .then(({ release }) => release())
        .catch(() => {})
    }
  }, [runsClientSide, track.slug])

  useEffect(() => {
    if (
      status === EditorStatus.CREATING_SUBMISSION ||
      status === EditorStatus.CREATING_ITERATION ||
      testRunStatus === TestRunStatus.QUEUED
    )
      setIsProcessing(true)
    else setIsProcessing(false)
  }, [status, testRunStatus])

  const runTests = useCallback(async () => {
    dispatch({ status: EditorStatus.CREATING_SUBMISSION })
    // The results panel only knows a run is happening once there is a
    // submission with a queued test run. Say so now, before a client-side run
    // that may take seconds, rather than leaving it to createSubmission after.
    beginSubmission()

    let testResults: any = null
    if (runsClientSide) {
      const controller = new AbortController()
      clientSideRun.current = controller

      try {
        const { runTestsClientSide } = await import(
          './editor/ClientSideTestRunner/generalTestRunner'
        )

        testResults = await runTestsClientSide({
          trackSlug: track.slug,
          exerciseSlug: exercise.slug,
          config: localTestRunner,
          files,
          signal: controller.signal,
        })
      } catch (e) {
        // Cancelling is a decision, not a failure: don't fall through to a server run.
        if (controller.signal.aborted) {
          dispatch({ status: EditorStatus.INITIALIZED })
          return
        }

        console.warn('There was an error running tests clientside:', e)
      } finally {
        clientSideRun.current = undefined
      }
    }

    createSubmission(
      { files, testResults },
      {
        onSuccess: () => {
          dispatch({ status: EditorStatus.INITIALIZED })
          setSubmissionFiles(files)
          setHasLatestIteration(false)
        },
        onError: async (error) => {
          let editorError: null | Promise<{ type: string; message: string }> =
            null

          if (error instanceof Error) {
            editorError = Promise.resolve({
              type: 'unknown',
              message: t('submitError.unableToSubmitFile'),
            })
          } else if (error instanceof Response) {
            editorError = error
              .json()
              .then((json) => json.error)
              .catch(() => {
                return {
                  type: 'unknown',
                  message: t('submitError.unableToSubmitFile'),
                }
              })
          }

          if (editorError) {
            dispatch({
              status: EditorStatus.CREATE_SUBMISSION_FAILED,
              error: await editorError,
            })
          }
        },
      }
    )
  }, [beginSubmission, createSubmission, dispatch, runsClientSide, files])

  // The keyboard shortcut goes through the Run Tests button, so it is ignored
  // whenever the button is disabled (nothing changed, or a run in progress).
  // The files are only synced from the editor every few hundred ms, so pick up
  // what was just typed first and click once that has rendered: the button's
  // state and the files sent then both reflect the latest code.
  const [runTestsRequested, setRunTestsRequested] = useState(false)
  const requestRunTests = useCallback(() => {
    saveFiles()
    setRunTestsRequested(true)
  }, [saveFiles])

  useEffect(() => {
    if (!runTestsRequested) return

    setRunTestsRequested(false)
    runTestsButtonRef.current?.click()
  }, [runTestsRequested])

  const showFeedbackModal = useCallback(() => {
    setFeedbackModalOpen(true)
  }, [])
  const hideFeedbackModal = useCallback(() => {
    setFeedbackModalOpen(false)
    setIsProcessing(false)
  }, [])

  const submit = useCallback(() => {
    if (isSubmitDisabled) {
      return
    }

    if (!submission) {
      throw 'Submission expected'
    }

    if (exercise.slug !== 'hello-world') {
      showFeedbackModal()
    }

    if (!hasLatestIteration) {
      dispatch({ status: EditorStatus.CREATING_ITERATION })
      createIteration(submission, {
        onSuccess: async (iteration) => {
          await queryClient.invalidateQueries({
            queryKey: [getCacheKey(track.slug, exercise.slug)],
          })

          if (exercise.slug === 'hello-world') {
            redirectTo(iteration.links.solution)
          }
          setRedirectLink(iteration.links.solution)
          setHasLatestIteration(true)
        },
      })
    }
  }, [
    queryClient,
    createIteration,
    dispatch,
    exercise.slug,
    hasLatestIteration,
    isSubmitDisabled,
    showFeedbackModal,
    submission,
    track.slug,
  ])

  const updateSubmission = useCallback(
    (testRun: TestRun) => {
      if (!submission) {
        throw 'Submission expected'
      }

      setSubmission(submission.uuid, { ...submission, testRun: testRun })
    },

    [setSubmission, submission?.uuid]
  )
  const editorDidMount = useCallback(
    (editor) => {
      editorRef.current = editor
    },
    [editorRef]
  )

  const handleRevertToLastIteration = useCallback(() => {
    if (!submission) {
      return setFiles(defaultFiles)
    }

    dispatch({ status: EditorStatus.REVERTING })

    revertToLastIteration(submission, {
      onSuccess: (files) => {
        dispatch({ status: EditorStatus.INITIALIZED })
        setFiles(files)
      },
      onError: async (err) => {
        let editorError: null | Promise<{ type: string; message: string }> =
          null

        if (err instanceof Error) {
          editorError = Promise.resolve({
            type: 'unknown',
            message: t('revertError.unableToRevertFile'),
          })
        } else if (err instanceof Response) {
          editorError = err
            .json()
            .then((json) => json.error)
            .catch(() => {
              return {
                type: 'unknown',
                message: t('revertError.unableToRevertFile'),
              }
            })
        }

        if (editorError) {
          dispatch({
            status: EditorStatus.REVERT_FAILED,
            error: await editorError,
          })
        }
      },
    })
  }, [
    submission?.uuid,
    dispatch,
    revertToLastIteration,
    setFiles,
    defaultFiles,
  ])

  const handleRevertToExerciseStart = useCallback(() => {
    if (!submission) {
      return setFiles(defaultFiles)
    }

    dispatch({ status: EditorStatus.REVERTING })

    revertToExerciseStart(submission, {
      onSuccess: (files) => {
        dispatch({ status: EditorStatus.INITIALIZED })
        setFiles(files)
      },
      onError: async (err) => {
        let editorError: null | Promise<{ type: string; message: string }> =
          null

        if (err instanceof Error) {
          editorError = Promise.resolve({
            type: 'unknown',
            message: t('revertError.unableToRevertFile'),
          })
        } else if (err instanceof Response) {
          editorError = err
            .json()
            .then((json) => json.error)
            .catch(() => {
              return {
                type: 'unknown',
                message: t('revertError.unableToRevertFile'),
              }
            })
        }

        if (editorError) {
          dispatch({
            status: EditorStatus.REVERT_FAILED,
            error: await editorError,
          })
        }
      },
    })
  }, [
    submission?.uuid,
    dispatch,
    revertToExerciseStart,
    setFiles,
    defaultFiles,
  ])

  const handleCancelled = useCallback(() => {
    if (!submission) {
      return
    }

    // Stops the kernel if the run is in this tab; a no-op for server-side runs.
    clientSideRun.current?.abort()

    removeSubmission(submission.uuid)
    setHasCancelled(true)
  }, [removeSubmission, setHasCancelled, submission?.uuid])

  useEffect(() => {
    if (!submission) {
      return
    }

    setTab('results')

    if (submission.testRun?.status === TestRunStatus.CANCELLED) {
      handleCancelled()
    }
  }, [handleCancelled, submission])

  useEditorFocus({
    editor: editorRef.current,
    isProcessing,
    enabled: !isPhone,
  })

  const runTestsFromSheet = useCallback(() => {
    revealPanels()
    runTests()
  }, [revealPanels, runTests])

  const codeEditor = (
    <FileEditorCodeMirror
      editorDidMount={editorDidMount}
      files={files}
      language={track.slug}
      settings={settings}
      onRunTests={requestRunTests}
      onSubmit={() => {
        submitButtonRef.current?.focus()
        submitButtonRef.current?.click()
      }}
      readonly={isProcessing}
    />
  )

  const tasks = {
    current: task,
    switchToTask: (id: number) => {
      setTask(id)
      setTab('instructions')
      revealPanels()
    },
    showJumpToInstructionButton: true,
  }

  const tabs = (
    <div className="tabs">
      <InstructionsTab />
      {panels.tests ? <TestsTab /> : null}
      <ResultsTab />
      {iteration ? <FeedbackTab /> : null}
      <AssistantChatTab />
      <GetHelpTab />
    </div>
  )

  const tabPanels = (
    <TasksContext.Provider value={tasks}>
      <InstructionsPanel
        {...panels.instructions}
        tutorial={exercise.slug === 'hello-world'}
      />
      {panels.tests ? (
        <TestsPanel context={TabsContext}>
          <TestContentWrapper
            testTabGroupCss="border-t-1 border-borderColor6"
            tabContext={TabsContext}
            testFiles={panels.tests.testFiles}
          >
            <TestPanel {...panels.tests} />
          </TestContentWrapper>
        </TestsPanel>
      ) : null}
      <ResultsPanel
        submission={submission}
        timeout={timeout}
        onUpdate={updateSubmission}
        onRunTests={runTests}
        onSubmit={submit}
        isSubmitDisabled={isSubmitDisabled}
        hasCancelled={hasCancelled}
        isCancellable={runsClientSide}
        {...panels.results}
      />
      {iteration ? (
        <FeedbackPanel
          exercise={exercise}
          track={track}
          iteration={iteration}
          discussion={discussion}
          requestedMentoring={mentoringStatus === 'requested'}
          mentoringRequestLink={links.mentoringRequest}
          automatedFeedbackInfoLink={links.automatedFeedbackInfo}
          mentorDiscussionsLink={links.mentorDiscussions}
        />
      ) : null}
      <AssistantChatPanel
        config={assistantChat}
        solutionUuid={solution.uuid}
        insider={insider}
        getFiles={getFiles}
      />
      <GetHelpPanel
        assignment={panels.instructions.assignment}
        helpHtml={help.html}
        links={links}
        track={track}
      />
    </TasksContext.Provider>
  )

  // On a phone the status bar has room for one action: Submit once the
  // tests pass on the current code, Run Tests until then.
  const sheetAction = isSubmitDisabled ? (
    <RunTestsButton
      onClick={runTestsFromSheet}
      haveFilesChanged={haveFilesChanged}
      isProcessing={isProcessing}
      className="btn-primary btn-s"
      ref={runTestsButtonRef}
    />
  ) : (
    <SubmitButton onClick={submit} disabled={false} ref={submitButtonRef} />
  )

  return (
    <FeaturesContext.Provider value={features}>
      <TabsContext.Provider
        value={{
          current: tab,
          switchToTab: (id: string) => {
            setTab(id as TabIndex)
            revealPanels()
          },
        }}
      >
        <div
          id="page-editor"
          ref={pageRef}
          className={isPhone ? '--phone' : undefined}
        >
          <div className="header">
            <Header.Back exercisePath={links.back} />
            <Header.Title
              trackTitle={track.title}
              exerciseTitle={exercise.title}
            />
            <div className="options">
              <Header.ActionSettings
                settings={settings}
                setSettings={setSettings}
              />
              <Header.ActionMore
                onRevertToExerciseStart={handleRevertToExerciseStart}
                onRevertToLastIteration={handleRevertToLastIteration}
                trackSlug={track.slug}
                exerciseSlug={exercise.slug}
              />
            </div>
          </div>

          {isPhone ? (
            // The classes match the split pane's, so the code and the
            // panels keep the styles they have on larger screens.
            <div className="c-split-pane --phone">
              <div
                className="--split-lhs"
                // Typing needs the room: lower the sheet out of the way.
                onFocus={() => setSheetDetent('peek')}
              >
                {codeEditor}
              </div>
              <EditorSheet
                className="--split-rhs"
                detent={sheetDetent}
                onDetentChange={setSheetDetent}
                peek={
                  <>
                    <EditorSheetStatus
                      status={status}
                      error={error?.message}
                      testRun={submission?.testRun}
                      isProcessing={isProcessing}
                      haveFilesChanged={haveFilesChanged}
                      onClick={() => {
                        if (submission) setTab('results')
                        revealPanels()
                      }}
                    />
                    {sheetAction}
                  </>
                }
                tabs={tabs}
              >
                {tabPanels}
              </EditorSheet>
            </div>
          ) : (
            <SplitPane
              id="editor"
              // Below this the right-hand panels stop being usable. The
              // binding constraint is the feedback panel: its illustration is a
              // fixed 110px plus a 48px margin and doesn't shrink, so the prose
              // beside it gets `width - 209px`. 400 keeps that column around
              // 190px; much less and it wraps to a couple of words a line.
              rightMinWidth={400}
              left={
                <>
                  {codeEditor}

                  <footer className="lhs-footer">
                    <EditorStatusSummary
                      status={status}
                      error={error?.message}
                    />
                    <StuckButton insider={insider} tab={tab} setTab={setTab} />
                    <RunTestsButton
                      onClick={runTests}
                      haveFilesChanged={haveFilesChanged}
                      isProcessing={isProcessing}
                      ref={runTestsButtonRef}
                    />
                    <SubmitButton
                      onClick={submit}
                      disabled={isSubmitDisabled}
                      ref={submitButtonRef}
                    />
                  </footer>
                </>
              }
              right={
                <>
                  {tabs}
                  {tabPanels}
                </>
              }
            />
          )}
          <RealtimeFeedbackModal
            open={feedbackModalOpen}
            onClose={hideFeedbackModal}
            discussion={discussion}
            mentoringStatus={mentoringStatus}
            showDeepDiveVideo={showDeepDiveVideo}
            onSubmit={submit}
            solution={solution}
            track={track}
            request={request}
            submission={submission}
            exercise={exercise}
            trackObjectives={trackObjectives}
            hasAvailableMentoringSlot={hasAvailableMentoringSlot}
            links={{ ...links, redirectToExerciseLink: redirectLink }}
          />
        </div>
      </TabsContext.Provider>
    </FeaturesContext.Provider>
  )
}
