class Api::V1::InventoriesController < Api::V1::BaseController
  before_action :set_inventory, only: %i[show destroy]

  def index = render_resource(filtered_inventories, serializer: InventorySerializer)

  def show = render_resource(@inventory, serializer: InventorySerializer)

  def create
    inventory = Inventory.create!(inventory_params)
    render_resource(inventory, serializer: InventorySerializer, status: :created)
  end

  def destroy
    @inventory.destroy!
    head :no_content
  end

  private

  def set_inventory = @inventory = Inventory.find(params[:id])

  def filtered_inventories
    scope = Inventory.order(:id)
    scope = scope.where(store_id: params[:store_id]) if params[:store_id].present?
    scope = scope.where(film_id: params[:film_id]) if params[:film_id].present?
    scope
  end

  def inventory_params = params.require(:inventory).permit(:film_id, :store_id)
end
