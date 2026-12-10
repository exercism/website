// i18n-key-prefix: contributorsList.contributorRow
// i18n-namespace: components/contributing
import React from 'react'
import { Contributor } from '../../types'
import { Avatar, GraphicalIcon, Reputation } from '../../common'
import { FlairChip } from '../../common/FlairChip'

export const ContributorRow = ({
  contributor,
}: {
  contributor: Contributor
}): JSX.Element => {
  const profile = contributor.links.profile

  return (
    <div className="contributor">
      <div className="rank hidden md:block text-16 md:text-14">
        #{contributor.rank}
      </div>
      <div className="flex-grow flex md:items-center">
        <Avatar src={contributor.avatarUrl} handle={contributor.handle} />
        <div className="flex-grow flex flex-col md:flex-row items-start md:items-center">
          <div className="info mb-4 md:mb-0">
            <h3 className="mb-4 md:mb-0">
              {profile ? (
                <a href={profile} className="profile-link">
                  {contributor.handle}
                </a>
              ) : (
                contributor.handle
              )}
              <span className="md:hidden text-textColor6 ms-8 text-14">
                #{contributor.rank}
              </span>
            </h3>
            <p>{contributor.activity}</p>
          </div>
          <div className="flairs-and-reputation">
            {contributor.flairs.map((flair) => (
              <FlairChip key={flair} flair={flair} />
            ))}
            <Reputation value={contributor.reputation} type="primary" />
          </div>
        </div>
      </div>
      <GraphicalIcon
        icon={profile ? 'chevron-right' : 'transparent'}
        className="action-icon hidden lg:block"
      />
    </div>
  )
}
