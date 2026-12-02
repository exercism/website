import React from 'react'
import { GraphicalIcon } from '@/components/common/GraphicalIcon'
import { AboutNav, type AboutNavProps } from '@/components/about/AboutNav'
import { PageHead, type PageMeta } from '@/inertia/PageHead'

type Text = { title: string; description: string }

type Props = {
  copy: {
    header: { title: string; slogan: string; donateButton: string }
    purposeSection: Text
    goalsSection: { goal1: Text; goal2: Text; goal3: Text }
    principlesSection: {
      title: string
      principle1: string
      principle2: string
      principle3: string
      principle4: string
    }
    leadershipSection: Text & {
      reflective: Text
      smallTeam: Text
      ethics: Text
    }
    donateSection: Text & { donateButton: string; tasksButton: string }
  }
  links: { donate: string; contributingTasks: string }
  aboutNav: AboutNavProps
  meta: PageMeta
}

export default function Show({
  copy,
  links,
  aboutNav,
  meta,
}: Props): JSX.Element {
  const { goalsSection, principlesSection, leadershipSection } = copy
  const goals = [goalsSection.goal1, goalsSection.goal2, goalsSection.goal3]
  const principles = [
    principlesSection.principle1,
    principlesSection.principle2,
    principlesSection.principle3,
    principlesSection.principle4,
  ]

  return (
    <>
      <PageHead meta={meta} />
      <AboutNav {...aboutNav} selected="about" />

      <div id="page-about">
        <header className="pb-56 c-header-with-bg">
          <div className="md-container flex flex-col items-center c-shapes c-shapes-1">
            <GraphicalIcon icon="exercism-face" className="logo mb-8" />
            <h1 className="text-h0 mb-16">{copy.header.title}</h1>
            <hr className="c-divider mb-16" />
            <p className="text-p-3xlarge text-textColor2 mb-40 text-center">
              {copy.header.slogan}
            </p>
            <div className="grid grid-1 md:grid-cols-2-auto gap-24">
              <a className="btn-l btn-primary" href={links.donate}>
                {copy.header.donateButton}
                <GraphicalIcon icon="arrow-right" />
              </a>
            </div>
          </div>
        </header>

        <div className="md-container">
          <div className="purpose border-t-4 md:border-t-0 md:border-s-6 py-28 my-40 md:my-56 md:py-40 px-32 md:px-64 flex items-start lg:items-center flex-col lg:flex-row mb-64">
            <div className="info">
              <h2 className="text-h1 mb-16 flex items-center">
                <GraphicalIcon icon="purpose" />
                {copy.purposeSection.title}
              </h2>
              <p className="text-p-2xlarge">
                {copy.purposeSection.description}
              </p>
            </div>
            <GraphicalIcon
              icon="purpose"
              category="graphics"
              className="graphic mt-16 lg:mt-0 lg:ms-40 xl:ms-80"
            />
          </div>

          <div className="goals mb-80 grid grid-cols-1 md:grid-cols-3 gap-x-40 gap-y-24">
            {goals.map((goal, idx) => (
              <div className="goal" key={idx}>
                <div className="number">{idx + 1}</div>
                <h3>{goal.title}</h3>
                <p>{goal.description}</p>
              </div>
            ))}
          </div>

          <div className="principles flex flex-col items-center">
            <GraphicalIcon icon="principles" className="graphic" />
            <h2 className="text-h1 mb-24">{principlesSection.title}</h2>
            <hr className="c-divider mb-36" />
            <ul>
              {principles.map((principle, idx) => (
                <li className="text-p-2xlarge" key={idx}>
                  {principle}
                </li>
              ))}
            </ul>
          </div>

          <div className="leadership flex items-start pt-64 pb-80 flex-col-reverse lg:flex-row">
            <GraphicalIcon
              icon="team"
              category="graphics"
              className="graphic self-center md:self-start mt-20 lg:mt-0 m-auto"
            />
            <div className="info">
              <GraphicalIcon icon="contributing-header" className="icon" />
              <h2 className="text-h1 mb-16">{leadershipSection.title}</h2>
              <p className="text-p-2xlarge mb-40">
                {leadershipSection.description}
              </p>

              <h3 className="text-h3 mb-16">
                {leadershipSection.reflective.title}
              </h3>
              <p className="text-p-xlarge mb-40">
                {leadershipSection.reflective.description}
              </p>

              <h3 className="text-h3 mb-16">
                {leadershipSection.smallTeam.title}
              </h3>
              <p className="text-p-xlarge mb-40">
                {leadershipSection.smallTeam.description}
              </p>

              <h3 className="text-h3 mb-16">
                {leadershipSection.ethics.title}
              </h3>
              <p className="text-p-xlarge">
                {leadershipSection.ethics.description}
              </p>
            </div>
          </div>

          <div className="donate-section px-24 lg:px-64 py-24 lg:py-40 flex items-start flex-col lg:flex-row">
            <GraphicalIcon
              icon="building-with-gradient"
              className="icon mb-16 lg:mb-0"
            />
            <div className="info flex flex-col md:items-start">
              <h2 className="text-h1 mb-12">{copy.donateSection.title}</h2>
              <p className="text-p-2xlarge mb-28">
                {copy.donateSection.description}
              </p>
              <div className="grid grid-cols-1 md:grid-cols-2-auto gap-24">
                <a className="btn-l btn-primary" href={links.donate}>
                  <span>{copy.donateSection.donateButton}</span>
                </a>
                <a
                  className="btn-l btn-enhanced"
                  href={links.contributingTasks}
                >
                  <span>{copy.donateSection.tasksButton}</span>
                  <GraphicalIcon icon="arrow-right" />
                </a>
              </div>
            </div>
            <GraphicalIcon
              icon="floating-cash"
              category="graphics"
              className="graphic md:hidden lg:block lg:ms-48 lx:ms-96 mt-28 lg:mt-0 self-center lg:self-start"
            />
          </div>
        </div>
      </div>
    </>
  )
}
