require "rails_helper"

RSpec.describe ReturnRentalService do
  describe ".call" do
    let(:customer)  { create(:customer) }
    let(:staff)     { create(:staff) }
    let(:film)      { create(:film, rental_rate: "4.99", rental_duration: 3) }
    let(:inventory) { create(:inventory, film:) }

    def make_rental(rental_date: 1.day.ago)
      create(:rental, customer:, staff:, inventory:, rental_date:, return_date: nil)
    end

    context "when rental is returned on time" do
      it "sets return_date and does not enqueue a late fee job" do
        rental = make_rental(rental_date: 1.day.ago)
        expect {
          result = ReturnRentalService.call(rental_id: rental.id, staff_id: staff.id)
          expect(result).to be_success
          expect(result.data[:rental].return_date).to be_present
          expect(result.data[:late_fee_amount]).to eq(0)
        }.not_to have_enqueued_job(LateFeeNotificationJob)
      end

      it "does not create a late-fee payment" do
        rental = make_rental(rental_date: 1.day.ago)
        expect {
          ReturnRentalService.call(rental_id: rental.id, staff_id: staff.id)
        }.not_to change(Payment, :count)
      end
    end

    context "when rental is overdue" do
      it "creates a late-fee payment and enqueues notification" do
        rental = make_rental(rental_date: 5.days.ago)
        expect {
          result = ReturnRentalService.call(rental_id: rental.id, staff_id: staff.id)
          expect(result).to be_success
          expect(result.data[:late_fee_amount]).to be > 0
        }.to change(Payment, :count).by(1).and have_enqueued_job(LateFeeNotificationJob).with(rental.id)
      end

      it "computes amount as days_overdue * rental_rate" do
        rental = make_rental(rental_date: 5.days.ago) # due 3 days after, so ~2 days overdue
        result = ReturnRentalService.call(rental_id: rental.id, staff_id: staff.id)
        expect(result.data[:late_fee_amount]).to be_within(0.01).of(2 * 4.99)
      end
    end

    context "when rental is missing" do
      it "fails with :not_found" do
        result = ReturnRentalService.call(rental_id: 0, staff_id: staff.id)
        expect(result.error_code).to eq(:not_found)
      end
    end

    context "when staff is missing" do
      it "fails with :not_found" do
        rental = make_rental
        result = ReturnRentalService.call(rental_id: rental.id, staff_id: 0)
        expect(result.error_code).to eq(:not_found)
      end
    end

    context "when rental is already returned" do
      it "fails with :already_returned" do
        rental = create(:rental, customer:, staff:, inventory:, return_date: Time.current)
        result = ReturnRentalService.call(rental_id: rental.id, staff_id: staff.id)
        expect(result.error_code).to eq(:already_returned)
      end
    end

    context "when late-fee payment fails" do
      it "rolls back the return_date update and reports :payment_failed" do
        rental = make_rental(rental_date: 10.days.ago)
        allow(ProcessPaymentService).to receive(:call).and_return(
          ServiceResult.failure(error_code: :charge_declined)
        )
        result = ReturnRentalService.call(rental_id: rental.id, staff_id: staff.id)
        expect(result.error_code).to eq(:payment_failed)
        expect(rental.reload.return_date).to be_nil
      end
    end
  end
end
