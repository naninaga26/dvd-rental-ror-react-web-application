class RefundConfirmationJob < ApplicationJob
  queue_as :default

  def perform(refund_id)
  end
end
