# "Hide today" on the to-do strip (Trackers page): hidden until the person's own
# tomorrow, when it comes back if anything is still overdue or due.
class TodoStripsController < ApplicationController
  def hide
    Current.user.update_column(:todo_hidden_on, Time.current.in_time_zone(TodoList.zone_of(Current.user)).to_date)
    redirect_back_or_to today_path, status: :see_other
  end
end
