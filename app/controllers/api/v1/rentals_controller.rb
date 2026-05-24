class Api::V1::RentalsController < Api::V1::BaseController
  before_action :set_rental, only: %i[show return]

  def index = render_resource(Rental.includes(:customer, :inventory).order(:id), serializer: RentalSerializer)

  def show = render_resource(@rental, serializer: RentalSerializer)

  def create
    case CheckoutRentalService.call(**checkout_params)
    in { success?: true, data: }   then render json: RentalSerializer.new(data).serialize, status: :created
    in { error_code: }             then render json: { error: error_code }, status: :unprocessable_entity
    end
  end

  def return
    case ReturnRentalService.call(rental_id: @rental.id, staff_id: params[:staff_id])
    in { success?: true, data: }   then render json: RentalSerializer.new(data).serialize, status: :ok
    in { error_code: }             then render json: { error: error_code }, status: :unprocessable_entity
    end
  end

  private

  def set_rental = @rental = Rental.find(params[:id])

  def checkout_params
    params.require(:rental).permit(:customer_id, :inventory_id, :staff_id)
          .to_h.symbolize_keys
  end
end
