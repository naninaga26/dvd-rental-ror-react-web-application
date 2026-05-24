class Api::V1::StoresController < Api::V1::BaseController
  before_action :set_store, only: %i[show update destroy]

  def index = render_resource(Store.includes(address: :city).order(:id), serializer: StoreSerializer)

  def show = render_resource(@store, serializer: StoreSerializer)

  def create
    store = Store.create!(store_params)
    render_resource(store, serializer: StoreSerializer, status: :created)
  end

  def update
    @store.update!(store_params)
    render_resource(@store, serializer: StoreSerializer)
  end

  def destroy
    @store.destroy!
    head :no_content
  end

  private

  def set_store = @store = Store.find(params[:id])

  def store_params = params.require(:store).permit(:manager_staff_id, :address_id)
end
