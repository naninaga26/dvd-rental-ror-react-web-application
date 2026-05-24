class Api::V1::CustomersController < Api::V1::BaseController
  before_action :set_customer, only: %i[show update]

  def index = render_resource(Customer.includes(address: :city).order(:id), serializer: CustomerSerializer)

  def show = render_resource(@customer, serializer: CustomerSerializer)

  def create
    customer = Customer.create!(customer_params)
    render_resource(customer, serializer: CustomerSerializer, status: :created)
  end

  def update
    @customer.update!(customer_params)
    render_resource(@customer, serializer: CustomerSerializer)
  end

  private

  def set_customer = @customer = Customer.find(params[:id])

  def customer_params
    params.require(:customer).permit(:store_id, :first_name, :last_name, :email,
                                     :address_id, :activebool, :create_date, :active)
  end
end
