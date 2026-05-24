class RentalConfirmationJob < ApplicationJob
  queue_as :default

  def perform(rental_id)
  end
end
