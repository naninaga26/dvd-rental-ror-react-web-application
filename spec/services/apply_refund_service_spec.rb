require "rails_helper"

RSpec.describe ApplyRefundService do
  describe ".call" do
    let(:customer) { create(:customer) }
    let(:staff)    { create(:staff) }
    let(:rental)   { create(:rental, customer:, staff:) }
    let(:payment)  { create(:payment, customer:, staff:, rental:, amount: "10.00") }

    context "when refund is partial and valid" do
      it "creates a negative payment row" do
        expect {
          ApplyRefundService.call(payment_id: payment.id, staff_id: staff.id, amount: 4.00)
        }.to change(Payment, :count).by(1)
      end

      it "returns success with the refund payment" do
        result = ApplyRefundService.call(payment_id: payment.id, staff_id: staff.id, amount: 4.00)
        case result
        in { success?: true, data: }
          expect(data).to be_a(Payment)
          expect(data.amount.to_f).to eq(-4.00)
        else
          raise "expected success, got #{result.inspect}"
        end
      end

      it "enqueues a RefundConfirmationJob with the refund id" do
        expect {
          ApplyRefundService.call(payment_id: payment.id, staff_id: staff.id, amount: 4.00)
        }.to have_enqueued_job(RefundConfirmationJob).with(an_instance_of(Integer))
      end
    end

    context "when refund equals original" do
      it "succeeds" do
        result = ApplyRefundService.call(payment_id: payment.id, staff_id: staff.id, amount: 10.00)
        expect(result).to be_success
      end
    end

    context "when payment is missing" do
      it "fails with :not_found" do
        result = ApplyRefundService.call(payment_id: 0, staff_id: staff.id, amount: 1.0)
        expect(result.error_code).to eq(:not_found)
      end
    end

    context "when staff is missing" do
      it "fails with :not_found" do
        result = ApplyRefundService.call(payment_id: payment.id, staff_id: 0, amount: 1.0)
        expect(result.error_code).to eq(:not_found)
      end
    end

    context "when amount is invalid" do
      it "fails with :invalid_amount on zero" do
        result = ApplyRefundService.call(payment_id: payment.id, staff_id: staff.id, amount: 0)
        expect(result.error_code).to eq(:invalid_amount)
      end

      it "fails with :invalid_amount on negative" do
        result = ApplyRefundService.call(payment_id: payment.id, staff_id: staff.id, amount: -1)
        expect(result.error_code).to eq(:invalid_amount)
      end

      it "fails with :invalid_amount when exceeding original" do
        result = ApplyRefundService.call(payment_id: payment.id, staff_id: staff.id, amount: 999)
        expect(result.error_code).to eq(:invalid_amount)
      end
    end

    context "when DB write fails" do
      it "rolls back so no refund row remains" do
        allow(Payment).to receive(:create!).and_raise(ActiveRecord::RecordInvalid.new(Payment.new))
        expect {
          expect {
            ApplyRefundService.call(payment_id: payment.id, staff_id: staff.id, amount: 1.0)
          }.to raise_error(ActiveRecord::RecordInvalid)
        }.not_to change(Payment, :count)
      end
    end
  end
end
