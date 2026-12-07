/* eslint-disable testing-library/no-node-access -- the story format shows each passage in a plain div.passage inside #main, with no role or label to query by, and its hidden source holds the same text */
import React from 'react'
import { render } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'
import CLIWalkthrough from '@/components/common/CLIWalkthrough'

const storyHtml = `
  <tw-storydata name="Walkthrough" startnode="1" hidden>
    <tw-passagedata pid="1" name="Start" tags="">Welcome to the walkthrough</tw-passagedata>
  </tw-storydata>
  <div id="main"></div>
`

describe('CLIWalkthrough', () => {
  afterEach(() => {
    document.body.innerHTML = ''
  })

  test('shows the first passage', () => {
    render(<CLIWalkthrough html={storyHtml} />)

    expect(document.querySelector('#main .passage')?.textContent).toContain(
      'Welcome to the walkthrough'
    )
  })

  test('renders without starting when the html has no story', () => {
    expect(() =>
      render(<CLIWalkthrough html="<div id='main'></div>" />)
    ).not.toThrow()

    expect(document.querySelector('#main .passage')).toBeNull()
  })

  test('renders without starting when the story has no passages', () => {
    const html = `
      <tw-storydata name="Walkthrough" startnode="1" hidden></tw-storydata>
      <div id="main"></div>
    `

    expect(() => render(<CLIWalkthrough html={html} />)).not.toThrow()
    expect(document.querySelector('#main .passage')).toBeNull()
  })

  test('reads the story from its own html, not elsewhere on the page', () => {
    // A story element earlier on the page, with no start passage, would
    // otherwise be read in place of the component's own.
    document.body.appendChild(document.createElement('tw-storydata'))

    render(<CLIWalkthrough html={storyHtml} />)

    expect(document.querySelector('#main .passage')?.textContent).toContain(
      'Welcome to the walkthrough'
    )
  })
})
