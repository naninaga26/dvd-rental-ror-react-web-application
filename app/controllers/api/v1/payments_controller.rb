class Api::V1::PaymentsController < Api::V1::BaseController
  before_action :set_payment, only: %i[show]

  def index = render_resource(Payment.includes(:customer, :rental).order(:id), serializer: PaymentSerializer)

  def show = render_resource(@payment, serializer: PaymentSerializer)

  def create
    case ProcessPaymentService.call(**payment_params)
    in { success?: true, data: }   then render json: PaymentSerializer.new(data).serialize, status: :created
    in { error_code: }             then render json: { error: error_code }, status: :unprocessable_entity
    end
  end

  private

  def set_payment = @payment = Payment.find(params[:id])

  def payment_params
    params.require(:payment).permit(:customer_id, :staff_id, :rental_id, :amount, :payment_date)
          .to_h.symbolize_keys
  end
end
