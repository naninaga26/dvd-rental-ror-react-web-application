class Api::V1::FilmsController < Api::V1::BaseController
  DEFAULT_PER_PAGE = 25
  MAX_PER_PAGE = 100

  before_action :set_film, only: %i[show update destroy]

  def index = render_resource(filtered_films, serializer: FilmSerializer)

  def show = render_resource(@film, serializer: FilmSerializer)

  def create
    film = Film.create!(film_params)
    render_resource(film, serializer: FilmSerializer, status: :created)
  end

  def update
    @film.update!(film_params)
    render_resource(@film, serializer: FilmSerializer)
  end

  def destroy
    @film.destroy!
    head :no_content
  end

  private

  def set_film = @film = Film.find(params[:id])

  def filtered_films
    scope = Film.includes(:language, :categories).order(:id)
    scope = scope.joins(:categories).where(categories: { id: params[:category_id] }) if params[:category_id].present?
    scope = scope.joins(:actors).where(actors: { id: params[:actor_id] }) if params[:actor_id].present?
    scope = scope.where("title LIKE ?", "%#{params[:title]}%") if params[:title].present?
    paginate(scope.distinct)
  end

  def paginate(scope)
    per_page = [params.fetch(:per_page, DEFAULT_PER_PAGE).to_i, MAX_PER_PAGE].min
    page = [params.fetch(:page, 1).to_i, 1].max
    scope.limit(per_page).offset((page - 1) * per_page)
  end

  def film_params
    params.require(:film).permit(:title, :description, :release_year, :language_id,
                                 :rental_duration, :rental_rate, :length,
                                 :replacement_cost, :rating, special_features: [],
                                 category_ids: [], actor_ids: [])
  end
end
