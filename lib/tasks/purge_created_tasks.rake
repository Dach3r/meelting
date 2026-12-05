namespace :tasks do
  desc "Purge abandoned created tasks (days defaults to 30)"
  task :purge_created, [:days] => :environment do |_task, args|
    days = Integer(args.fetch(:days, 30))
    abort "days must be positive" unless days.positive?

    cutoff = days.days.ago
    count = Task.created.where(updated_at: ...cutoff).find_each.count do |task|
      task.with_lock do
        task.destroy! if task.created? && task.updated_at < cutoff
      end
    end
    puts "Purged #{count} task drafts"
  end
end
