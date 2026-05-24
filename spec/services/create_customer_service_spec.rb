require "rails_helper"

RSpec.describe CreateCustomerService do
  describe ".call" do
    let(:city)  { create(:city) }
    let(:store) { create(:store) }

    let(:address_attrs) do
      {
        address: "123 Lane",
        district: "District",
        postal_code: "12345",
        phone: "555-555-5555",
        city_id: city.id
      }
    end

    let(:args) do
      {
        store_id: store.id,
        first_name: "Ada",
        last_name: "Lovelace",
        email: "ada-#{SecureRandom.hex(4)}@example.com",
        address_attrs:
      }
    end

    context "when input is valid" do
      it "creates address + customer in one transaction" do
        expect {
          CreateCustomerService.call(**args)
        }.to change(Customer, :count).by(1).and change(Address, :count).by(1)
      end

      it "returns success with the new customer" do
        result = CreateCustomerService.call(**args)
        case result
        in { success?: true, data: }
          expect(data).to be_a(Customer)
          expect(data.first_name).to eq("Ada")
          expect(data.address.city_id).to eq(city.id)
          expect(data.activebool).to be(true)
        else
          raise "expected success, got #{result.inspect}"
        end
      end
    end

    context "when store is missing" do
      it "fails with :not_found" do
        result = CreateCustomerService.call(**args.merge(store_id: 0))
        expect(result.error_code).to eq(:not_found)
      end
    end

    context "when address is invalid" do
      it "fails with :invalid_address" do
        bad = address_attrs.merge(address: nil)
        result = CreateCustomerService.call(**args.merge(address_attrs: bad))
        expect(result.error_code).to eq(:invalid_address)
      end

      it "creates nothing on address failure" do
        bad = address_attrs.merge(address: nil)
        expect {
          CreateCustomerService.call(**args.merge(address_attrs: bad))
        }.to not_change(Customer, :count).and not_change(Address, :count)
      end
    end

    context "when customer attributes are invalid" do
      it "fails with :invalid_customer" do
        result = CreateCustomerService.call(**args.merge(first_name: ""))
        expect(result.error_code).to eq(:invalid_customer)
      end

      it "rolls back the address so no orphan row remains" do
        expect {
          CreateCustomerService.call(**args.merge(first_name: ""))
        }.to not_change(Address, :count).and not_change(Customer, :count)
      end
    end

    context "when email is duplicated" do
      it "fails with :duplicate_email" do
        invalid_customer = Customer.new
        invalid_customer.errors.add(:email, "has already been taken")
        allow(Customer).to receive(:create!).and_raise(ActiveRecord::RecordInvalid.new(invalid_customer))

        result = CreateCustomerService.call(**args)
        expect(result.error_code).to eq(:duplicate_email)
      end
    end
  end
end
