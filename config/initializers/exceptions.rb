class AssistantConversationAccessDeniedError < RuntimeError; end

class InvalidHMACSignatureError < RuntimeError; end

class BadgeCriteriaNotFulfilledError < RuntimeError; end

class TrophyCriteriaNotFulfilledError < RuntimeError; end

class DuplicateSubmissionError < RuntimeError; end

class InvalidSubmissionFilenameError < RuntimeError; end

class DuplicateVideoError < RuntimeError; end

class ExerciseLockedError < RuntimeError; end

class InvalidCommunicationPreferenceKeyError < RuntimeError; end

class InvalidTrackSlugsError < RuntimeError
  attr_reader :track_slugs

  def initialize(track_slugs)
    super("Some track slugs were invalid")
    @track_slugs = track_slugs
  end
end

class MissingTracksError < RuntimeError; end

class SubmissionFileTooLargeError < RuntimeError; end

class SolutionHasNoIterationsError < RuntimeError; end

class SolutionLockedByAnotherMentorError < RuntimeError; end

class SolutionCannotBeUnlockedError < RuntimeError; end

class MentorSolutionLockLimitReachedError < RuntimeError; end

class StudentCannotMentorThemselvesError < RuntimeError; end

class MentorFirstPostFlaggedError < RuntimeError; end

class SolutionNotFoundError < RuntimeError; end

class TooManyIterationsError < RuntimeError; end

class TrackHasCyclicPrerequisiteError < RuntimeError; end

class TrackSearchStatusWithoutUserError < RuntimeError; end

class TrackSearchInvalidStatusError < RuntimeError; end

class UserTrackNotFoundError < RuntimeError; end

class ReputationTokenLevelUndefined < RuntimeError; end

class ReputationTokenReasonInvalid < RuntimeError; end

class ReputationTokenCategoryInvalid < RuntimeError; end

class NoMentoringSlotsAvailableError < RuntimeError; end

class MentorRequestCommentBlankError < RuntimeError; end

class ProfileCriteriaNotFulfilledError < RuntimeError; end

class InvalidCommunityVideoUrlError < RuntimeError; end

class NoPublishedSolutionForRepresentationError < RuntimeError; end

class RequestLockHasExpired < RuntimeError; end

class InvalidDiscussionStatusError < RuntimeError; end

class NoPublishedSolutionForReputationTokenError < RuntimeError; end

class GithubSolutionSyncerCreationError < RuntimeError; end

class InvalidSVGError < RuntimeError; end

class SVGTooComplexError < RuntimeError; end

class ConversationNotAllowedError < RuntimeError; end
