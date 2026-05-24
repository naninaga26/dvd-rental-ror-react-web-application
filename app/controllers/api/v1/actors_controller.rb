class Api::V1::ActorsController < Api::V1::BaseController
  before_action :set_actor, only: %i[show update destroy]

  def index = render_resource(Actor.order(:id), serializer: ActorSerializer)

  def show = render_resource(@actor, serializer: ActorSerializer)

  def create
    actor = Actor.create!(actor_params)
    render_resource(actor, serializer: ActorSerializer, status: :created)
  end

  def update
    @actor.update!(actor_params)
    render_resource(@actor, serializer: ActorSerializer)
  end

  def destroy
    @actor.destroy!
    head :no_content
  end

  private

  def set_actor = @actor = Actor.find(params[:id])

  def actor_params = params.require(:actor).permit(:first_name, :last_name)
end
