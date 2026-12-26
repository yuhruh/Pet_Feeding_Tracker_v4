# The day (on the person's own clock) they hid the to-do strip on the Trackers page.
class AddTodoHiddenOnToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :todo_hidden_on, :date
  end
end
