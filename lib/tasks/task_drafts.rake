namespace :tasks do
  desc "Purge abandoned task drafts (days defaults to 30)"
  task :purge_drafts, [:days] => :environment do |_task, args|
    days = Integer(args.fetch(:days, 30))
    abort "days must be positive" unless days.positive?

    count = TaskDraft.created.where(updated_at: ...days.days.ago).delete_all
    puts "Purged #{count} task drafts"
  end
end
