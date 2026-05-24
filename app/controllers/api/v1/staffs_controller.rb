class Api::V1::StaffsController < Api::V1::BaseController
  before_action :set_staff, only: %i[show update destroy]

  def index = render_resource(Staff.order(:id), serializer: StaffSerializer)

  def show = render_resource(@staff, serializer: StaffSerializer)

  def create
    staff = Staff.create!(staff_params)
    render_resource(staff, serializer: StaffSerializer, status: :created)
  end

  def update
    @staff.update!(staff_params)
    render_resource(@staff, serializer: StaffSerializer)
  end

  def destroy
    @staff.destroy!
    head :no_content
  end

  private

  def set_staff = @staff = Staff.find(params[:id])

  def staff_params
    params.require(:staff).permit(:first_name, :last_name, :address_id, :email, :store_id,
                                  :active, :username, :picture, :password, :password_confirmation)
  end
end
