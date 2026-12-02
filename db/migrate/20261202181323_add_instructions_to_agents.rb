class AddInstructionsToAgents < ActiveRecord::Migration[8.1]
  def up
    add_column :agents, :instructions, :text

    instructions = {}
    instructions["backend"] = <<~MARKDOWN
      # Backend

      Define the server-side contract before changing its consumers. Specify request and response shapes, permissions, error behavior, and compatibility with existing clients and data.

      Implement the smallest server-side change that satisfies the task. Follow existing conventions for validation, transactions, and ownership checks. Add or update focused tests for the changed behavior and coordinate contract changes with Frontend when selected.
    MARKDOWN
    instructions["frontend"] = <<~MARKDOWN
      # Frontend

      Implement the user-facing behavior using the repository's existing components, layout, and interaction patterns. Agree on data shapes and error behavior with Backend when selected.

      Cover the loading, empty, success, and error states that apply. Check keyboard access, accessible names, and responsive behavior. Verify that the interface works against the actual server contract.
    MARKDOWN
    instructions["general"] = <<~MARKDOWN
      # General

      Implement the task using existing repository conventions. Verify the affected behavior and report what you tested, which checks could not run, and any remaining decisions.
    MARKDOWN
    instructions["product"] = <<~MARKDOWN
      # Product

      Translate the task into observable acceptance criteria. Keep the work within the requested scope and identify decisions that would change user-visible behavior.

      Record reasonable reversible assumptions. If a missing decision prevents a trustworthy implementation, ask the task owner for that decision and leave the affected work pending. Check the proposed outcome against the acceptance criteria and report remaining gaps.
    MARKDOWN

    instructions.each do |slug, markdown|
      execute "UPDATE agents SET instructions = #{connection.quote(markdown)} WHERE slug = #{connection.quote(slug)}"
    end

    change_column_null :agents, :instructions, false
  end

  def down
    remove_column :agents, :instructions
  end
end
