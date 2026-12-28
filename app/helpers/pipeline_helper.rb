module PipelineHelper
  def stage_badge(stage)
    tag.span(Contact::STAGES.fetch(stage.to_s, stage.to_s.humanize), class: "badge badge--stage-#{stage}")
  end

  # The line shown above a history entry, when the kind of entry needs one.
  def interaction_headline(interaction)
    return unless interaction.kind == "stage_change"

    to = Contact::STAGES.fetch(interaction.to_stage, interaction.to_stage.to_s.humanize)
    from = Contact::STAGES[interaction.from_stage]

    from ? "Moved from #{from} to #{to}" : "Moved to #{to}"
  end
end
