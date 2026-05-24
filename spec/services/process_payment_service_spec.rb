require "rails_helper"

RSpec.describe ProcessPaymentService do
  describe ".call" do
    let(:customer) { create(:customer) }
    let(:staff)    { create(:staff) }
    let(:rental)   { create(:rental, customer:, staff:) }

    let(:args) { { customer_id: customer.id, staff_id: staff.id, rental_id: rental.id, amount: 4.99 } }

    context "when arguments are valid" do
      it "creates a payment and returns success" do
        expect { ProcessPaymentService.call(**args) }.to change(Payment, :count).by(1)
      end

      it "returns a ServiceResult success carrying the payment" do
        result = ProcessPaymentService.call(**args)
        expect(result).to be_success
        expect(result.data).to be_a(Payment)
        expect(result.data.amount.to_f).to eq(4.99)
      end

      it "stamps payment_date to now" do
        freeze = Time.zone.local(2026, 5, 24, 12, 0, 0)
        travel_to(freeze) do
          result = ProcessPaymentService.call(**args)
          expect(result.data.payment_date.to_i).to eq(freeze.to_i)
        end
      end
    end

    context "when amount is zero or negative" do
      it "fails with :invalid_amount for zero" do
        result = ProcessPaymentService.call(**args.merge(amount: 0))
        expect(result).to be_failure
        expect(result.error_code).to eq(:invalid_amount)
      end

      it "fails with :invalid_amount for negative" do
        result = ProcessPaymentService.call(**args.merge(amount: -1))
        expect(result.error_code).to eq(:invalid_amount)
      end

      it "does not create a payment" do
        expect { ProcessPaymentService.call(**args.merge(amount: 0)) }.not_to change(Payment, :count)
      end
    end

    context "when a referenced record is missing" do
      it "fails with :not_found when customer is missing" do
        result = ProcessPaymentService.call(**args.merge(customer_id: 0))
        expect(result.error_code).to eq(:not_found)
      end

      it "fails with :not_found when staff is missing" do
        result = ProcessPaymentService.call(**args.merge(staff_id: 0))
        expect(result.error_code).to eq(:not_found)
      end

      it "fails with :not_found when rental is missing" do
        result = ProcessPaymentService.call(**args.merge(rental_id: 0))
        expect(result.error_code).to eq(:not_found)
      end
    end

    context "when external charge fails" do
      it "fails with :charge_declined and rolls back" do
        allow_any_instance_of(ProcessPaymentService).to receive(:charge_external!).and_return(false)
        expect {
          result = ProcessPaymentService.call(**args)
          expect(result.error_code).to eq(:charge_declined)
        }.not_to change(Payment, :count)
      end
    end

    context "when DB write fails" do
      it "rolls back so no partial payment row remains" do
        allow(Payment).to receive(:create!).and_raise(ActiveRecord::RecordInvalid.new(Payment.new))
        expect {
          expect { ProcessPaymentService.call(**args) }.to raise_error(ActiveRecord::RecordInvalid)
        }.not_to change(Payment, :count)
      end
    end
  end
end
