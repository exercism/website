class SiteUpdates::ProcessNewConceptUpdate
  include Mandate

  initialize_with :concept

  def call
    return if concept.wip?

    SiteUpdates::NewConceptUpdate.create!(
      track: concept.track,
      params: {
        concept:
      }
    )
  rescue ActiveRecord::RecordNotUnique
    # The concept went back to wip after it was announced
  end
end
