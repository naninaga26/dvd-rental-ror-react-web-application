require "rails_helper"

RSpec.describe CheckoutRentalService do
  describe ".call" do
    let(:customer)  { create(:customer) }
    let(:staff)     { create(:staff) }
    let(:film)      { create(:film, rental_rate: "4.99") }
    let(:inventory) { create(:inventory, film:) }

    let(:args) { { customer_id: customer.id, inventory_id: inventory.id, staff_id: staff.id } }

    context "when everything is valid" do
      it "creates a rental and a payment in one transaction" do
        expect {
          CheckoutRentalService.call(**args)
        }.to change(Rental, :count).by(1).and change(Payment, :count).by(1)
      end

      it "returns success carrying the new rental" do
        result = CheckoutRentalService.call(**args)
        case result
        in { success?: true, data: }
          expect(data).to be_a(Rental)
          expect(data.customer_id).to eq(customer.id)
          expect(data.inventory_id).to eq(inventory.id)
          expect(data.staff_id).to eq(staff.id)
        else
          raise "expected success, got #{result.inspect}"
        end
      end

      it "enqueues a RentalConfirmationJob for the new rental" do
        expect {
          CheckoutRentalService.call(**args)
        }.to have_enqueued_job(RentalConfirmationJob).with(an_instance_of(Integer))
      end
    end

    context "when a record is missing" do
      it "fails with :not_found for a bad customer_id" do
        result = CheckoutRentalService.call(**args.merge(customer_id: 0))
        expect(result.error_code).to eq(:not_found)
      end

      it "fails with :not_found for a bad inventory_id" do
        result = CheckoutRentalService.call(**args.merge(inventory_id: 0))
        expect(result.error_code).to eq(:not_found)
      end

      it "fails with :not_found for a bad staff_id" do
        result = CheckoutRentalService.call(**args.merge(staff_id: 0))
        expect(result.error_code).to eq(:not_found)
      end
    end

    context "when the customer is inactive" do
      it "fails with :customer_inactive" do
        customer.update!(activebool: false)
        result = CheckoutRentalService.call(**args)
        expect(result.error_code).to eq(:customer_inactive)
      end
    end

    context "when the inventory is already out" do
      it "fails with :inventory_unavailable" do
        create(:rental, inventory:, customer:, staff:, return_date: nil)
        result = CheckoutRentalService.call(**args)
        expect(result.error_code).to eq(:inventory_unavailable)
      end
    end

    context "when payment fails" do
      it "fails with :payment_failed and rolls back the rental" do
        allow(ProcessPaymentService).to receive(:call).and_return(
          ServiceResult.failure(error_code: :charge_declined)
        )
        expect {
          result = CheckoutRentalService.call(**args)
          expect(result.error_code).to eq(:payment_failed)
        }.not_to change(Rental, :count)
      end
    end

    context "when a downstream create! raises" do
      it "rolls back so no orphan rental or payment remains" do
        allow(Rental).to receive(:create!).and_raise(ActiveRecord::RecordInvalid.new(Rental.new))
        expect {
          expect { CheckoutRentalService.call(**args) }.to raise_error(ActiveRecord::RecordInvalid)
        }.to not_change(Rental, :count).and not_change(Payment, :count)
      end
    end
  end
end
