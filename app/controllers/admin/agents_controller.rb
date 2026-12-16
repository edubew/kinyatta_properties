class Admin::AgentsController < Admin::BaseController
  before_action :require_owner
  before_action :set_agent, only: %i[edit update deactivate reactivate]

  def index
    @agents = User.order(:name).to_a

    user_ids = @agents.map(&:id)

    @property_counts = Property
      .where(agent_id: user_ids)
      .group(:agent_id)
      .count

    @contact_counts = Contact
      .where(agent_id: user_ids)
      .group(:agent_id)
      .count

    @enquiry_counts = Enquiry
      .joins(:property)
      .where(properties: { agent_id: user_ids })
      .group("properties.agent_id")
      .count

    @team_count = @agents.size
    @active_count = @agents.count(&:active?)
    @deactivated_count = @team_count - @active_count
    @total_listings = @property_counts.values.sum
  end

  def new
    @agent = User.new(role: "agent")
  end

  def create
    @agent = User.new(agent_params.merge(role: "agent"))

    if @agent.save
      redirect_to admin_agents_path, notice: "#{@agent.name} can now sign in."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @agent.update(agent_params)
      end_other_sessions if agent_params[:password].present?
      redirect_to admin_agents_path, notice: "Saved."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def deactivate
    @agent.deactivate!
    redirect_to admin_agents_path, notice: "#{@agent.name} can no longer sign in."
  rescue ActiveRecord::RecordInvalid
    redirect_to admin_agents_path, alert: "The owner account cannot be deactivated."
  end

  def reactivate
    @agent.reactivate!
    redirect_to admin_agents_path, notice: "#{@agent.name} can sign in again."
  end

  private

  def set_agent
    @agent = User.find(params.expect(:id))
  end

  def agent_params
    params.expect(agent: [ :name, :email_address, :phone, :password ])
  end

  # A new password should kick out anyone still signed in with the old one,
  # but not the owner who is making the change.
  def end_other_sessions
    @agent.sessions.where.not(id: Current.session.id).destroy_all
  end
end
