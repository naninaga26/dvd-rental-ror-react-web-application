class Api::V1::CategoriesController < Api::V1::BaseController
  before_action :set_category, only: %i[show update destroy]

  def index = render_resource(Category.order(:id), serializer: CategorySerializer)

  def show = render_resource(@category, serializer: CategorySerializer)

  def create
    category = Category.create!(category_params)
    render_resource(category, serializer: CategorySerializer, status: :created)
  end

  def update
    @category.update!(category_params)
    render_resource(@category, serializer: CategorySerializer)
  end

  def destroy
    @category.destroy!
    head :no_content
  end

  private

  def set_category = @category = Category.find(params[:id])

  def category_params = params.require(:category).permit(:name)
end
