class ApplicationRecord < ActiveRecord::Base
  primary_abstract_class

  # The dvdrental sample schema uses singular table names, `<table>_id` primary
  # keys, and a single `last_update` timestamp instead of Rails' created_at /
  # updated_at pair. Disable Rails' automatic timestamp writes and touch
  # `last_update` manually when the column exists.
  self.record_timestamps = false

  before_save :touch_last_update

  private

  def touch_last_update
    self.last_update = Time.current if has_attribute?(:last_update)
  end
end
