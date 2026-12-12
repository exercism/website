# Jev's answers from one scoring of a thread (see Forum::Thread::DetermineHelpLevels).
# A check outlives its thread, as the reputation earned there does, so there is no foreign key.
class Forum::ThreadReputationCheck < ApplicationRecord
  belongs_to :thread, class_name: "Forum::Thread"
end
