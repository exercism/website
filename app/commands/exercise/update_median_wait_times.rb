class Exercise::UpdateMedianWaitTimes
  include Mandate

  def call
    Exercise.find_each do |exercise|
      # Use update_column. We don't want to touch updated_at
      exercise.update_column(:median_wait_time, median_wait_time(exercise))
    end
  end

  private
  def median_wait_time(exercise)
    wait_times = Mentor::Discussion.
      joins(:request).
      select("TRUNC(EXTRACT(EPOCH FROM (mentor_discussions.created_at - request.created_at)))::bigint AS wait_time").
      where('request.exercise_id': exercise.id).
      where('mentor_discussions.created_at > ?', Time.current - 4.weeks).
      map(&:wait_time).
      reject { |seconds| seconds < 5 }

    calculate_median(wait_times)
  end

  def calculate_median(vals)
    return nil if vals.empty?

    vals.sort!
    (vals[(vals.length - 1) / 2] + vals[vals.length / 2]) / 2.0
  end
end
