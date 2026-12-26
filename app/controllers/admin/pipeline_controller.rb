# A board of the contacts each person can see, one column per stage. Open stages list the
# quietest lead first, so the ones going cold are the first thing you see.
class Admin::PipelineController < Admin::BaseController
  COLUMN_LIMIT = 25

  def show
    visible = Contact.visible_to(Current.user)

    @stale_ids = visible.stale.pluck(:id).to_set
    @attention_only = params[:attention] == "1"

    contacts = @attention_only ? visible.stale : visible
    @stage_counts = contacts.group(:stage).count

    @columns = Contact::STAGES.keys.to_h do |stage|
      column = contacts.where(stage: stage).with_last_activity.includes(:agent).limit(COLUMN_LIMIT)
      column = if Contact::OPEN_STAGES.include?(stage)
        column.order("last_activity_at ASC, contacts.id ASC")
      else
        column.order(Arel.sql("contacts.stage_changed_at DESC NULLS LAST, contacts.id DESC"))
      end

      [ stage, column.to_a ]
    end
  end
end
