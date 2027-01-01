import type { ErrorEvent, StackFrame } from '@sentry/react'
import { isIgnoredEvent } from '@/utils/sentry-ignored-events'

const eventWith = (
  type: string,
  value: string,
  frames: StackFrame[] = []
): ErrorEvent => ({
  type: undefined,
  exception: {
    values: [
      {
        type,
        value,
        stacktrace: frames.length > 0 ? { frames } : undefined,
      },
    ],
  },
})

const ourFrame: StackFrame = {
  filename: 'https://assets.exercism.org/assets/application-ABC123.js',
  function: 'n',
}

describe('isIgnoredEvent', () => {
  test.each([
    [
      'a wallet rejection with code and message',
      eventWith(
        'UnhandledRejection',
        'Object captured as promise rejection with keys: code, message'
      ),
    ],
    [
      'a Google API rejection with code, message and status',
      eventWith(
        'UnhandledRejection',
        'Object captured as promise rejection with keys: code, message, status'
      ),
    ],
    [
      'a fake mousemove event from a wrapped addEventListener',
      eventWith(
        'TypeError',
        "Cannot read properties of undefined (reading 'nodeName')",
        [
          ourFrame,
          { filename: '<anonymous>', function: 'EventTarget.addEventListener' },
          ourFrame,
        ]
      ),
    ],
    [
      "an error in a student's code in the test runner",
      eventWith('ReferenceError', 'MAX is not defined', [
        {
          filename:
            'blob:https://exercism.org/f620bbbf-49ef-433a-960b-c98c976f24c1',
          function: 'queueTest',
        },
        {
          filename:
            'blob:https://exercism.org/354d01ca-d201-4683-9b6a-8d465a5f4b53',
          function: 'new Robot',
        },
      ]),
    ],
    [
      "an error in a timer set by a student's code",
      eventWith('ReferenceError', 'resolve is not defined', [
        ourFrame,
        {
          filename:
            'blob:https://exercism.org/3955ee1a-a712-4744-ae09-da6e61c2d90e',
        },
      ]),
    ],
    [
      "Firefox's too much recursion",
      eventWith('InternalError', 'too much recursion', [ourFrame]),
    ],
    [
      "CodeMirror's missing pending key in Safari",
      eventWith('TypeError', "null is not an object (evaluating 'h.force')", [
        ourFrame,
      ]),
    ],
    [
      "CodeMirror's missing pending key in Chrome",
      eventWith(
        'TypeError',
        "Cannot read properties of null (reading 'force')",
        [ourFrame]
      ),
    ],
    [
      "media-chrome's removed nodes in Firefox",
      eventWith(
        'TypeError',
        'can\'t access property "insertBefore", i is null',
        [ourFrame]
      ),
    ],
    [
      "media-chrome's :is() selector in old browsers",
      eventWith(
        'SyntaxError',
        "Failed to execute 'querySelector' on 'DocumentFragment': ':is(video,audio) > track[kind=\"chapters\"][default][src]' is not a valid selector.",
        [ourFrame]
      ),
    ],
  ])('drops %s', (_, event) => {
    expect(isIgnoredEvent(event)).toBe(true)
  })

  test.each([
    [
      'a rejection with other keys',
      eventWith(
        'UnhandledRejection',
        'Object captured as promise rejection with keys: type, message'
      ),
    ],
    [
      'a code and message rejection with a stack',
      eventWith(
        'UnhandledRejection',
        'Object captured as promise rejection with keys: code, message',
        [ourFrame]
      ),
    ],
    [
      'a nodeName error from our own code',
      eventWith(
        'TypeError',
        "Cannot read properties of undefined (reading 'nodeName')",
        [ourFrame]
      ),
    ],
    [
      "Chrome's TypeError on another property",
      eventWith(
        'TypeError',
        "Cannot read properties of null (reading 'forceUpdate')",
        [ourFrame]
      ),
    ],
    ['a plain error', eventWith('Error', 'Something went wrong', [ourFrame])],
  ])('keeps %s', (_, event) => {
    expect(isIgnoredEvent(event)).toBe(false)
  })

  test('keeps an event with no exception', () => {
    expect(isIgnoredEvent({ type: undefined, message: 'hello' })).toBe(false)
  })
})
