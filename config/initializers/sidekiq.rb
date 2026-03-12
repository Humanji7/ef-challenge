Sidekiq.configure_server do |config|
  config.on(:startup) do
    schedule = YAML.load_file(Rails.root.join("config", "sidekiq_scheduler.yml"))
    Sidekiq.schedule = schedule
    SidekiqScheduler::Scheduler.instance.reload_schedule!
  end
end
