# Recalculates every feeding's favorite score with Tracker#compute_favorite_score
# (share of the bowl eaten on a sliding scale, an unknown leftover as half,
# comebacks counted up to 5 times). Rows with the same new score are updated
# together, without callbacks, so no bag recount or page refresh runs.
class RescoreTrackerFavorites < ActiveRecord::Migration[8.1]
  def up
    Tracker.reset_column_information
    ids_by_score = Hash.new { |hash, score| hash[score] = [] }
    Tracker.select(:id, :hungry, :love, :amount, :left_amount, :frequency, :favorite_score).find_each do |tracker|
      score = tracker.compute_favorite_score
      ids_by_score[score] << tracker.id unless score == tracker.favorite_score
    end
    ids_by_score.each do |score, ids|
      ids.each_slice(1000) { |slice| Tracker.where(id: slice).update_all(favorite_score: score) }
    end
  end

  # The old scores are not kept; rolling back leaves the new ones in place.
  def down
  end
end
