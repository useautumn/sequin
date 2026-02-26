defmodule Sequin.Repo.Migrations.CreateSinkMonitors do
  use Ecto.Migration

  @config_schema Application.compile_env(:sequin, [Sequin.Repo, :config_schema_prefix])

  def change do
    # Create enum types
    execute(
      "CREATE TYPE #{@config_schema}.sink_monitor_metric AS ENUM ('pending_messages', 'failed_messages')",
      "DROP TYPE #{@config_schema}.sink_monitor_metric"
    )

    execute(
      "CREATE TYPE #{@config_schema}.sink_monitor_type AS ENUM ('threshold', 'anomaly')",
      "DROP TYPE #{@config_schema}.sink_monitor_type"
    )

    execute(
      "CREATE TYPE #{@config_schema}.sink_monitor_anomaly_sensitivity AS ENUM ('low', 'medium', 'high')",
      "DROP TYPE #{@config_schema}.sink_monitor_anomaly_sensitivity"
    )

    execute(
      "CREATE TYPE #{@config_schema}.sink_monitor_channel_type AS ENUM ('webhook', 'slack', 'discord', 'pagerduty', 'incident_io')",
      "DROP TYPE #{@config_schema}.sink_monitor_channel_type"
    )

    execute(
      "CREATE TYPE #{@config_schema}.sink_monitor_alert_status AS ENUM ('triggered', 'resolved')",
      "DROP TYPE #{@config_schema}.sink_monitor_alert_status"
    )

    # sink_monitors table
    create table(:sink_monitors, prefix: @config_schema) do
      add :sink_consumer_id,
          references(:sink_consumers, on_delete: :delete_all, prefix: @config_schema),
          null: false

      add :account_id,
          references(:accounts, on_delete: :delete_all, prefix: @config_schema),
          null: false

      add :name, :string, null: false
      add :enabled, :boolean, null: false, default: true
      add :metric, :"#{@config_schema}.sink_monitor_metric", null: false
      add :monitor_type, :"#{@config_schema}.sink_monitor_type", null: false
      add :threshold_value, :integer
      add :threshold_window_seconds, :integer, default: 60
      add :anomaly_sensitivity, :"#{@config_schema}.sink_monitor_anomaly_sensitivity"
      add :notify_on_recovery, :boolean, null: false, default: true
      add :cooldown_seconds, :integer, null: false, default: 300

      timestamps()
    end

    create index(:sink_monitors, [:sink_consumer_id], prefix: @config_schema)
    create index(:sink_monitors, [:account_id], prefix: @config_schema)

    create unique_index(:sink_monitors, [:sink_consumer_id, :name],
             prefix: @config_schema,
             name: :sink_monitors_consumer_name_unique
           )

    # sink_monitor_notification_channels table
    create table(:sink_monitor_notification_channels, prefix: @config_schema) do
      add :sink_monitor_id,
          references(:sink_monitors, on_delete: :delete_all, prefix: @config_schema),
          null: false

      add :channel_type, :"#{@config_schema}.sink_monitor_channel_type", null: false
      add :config, :binary, null: false

      timestamps()
    end

    create index(:sink_monitor_notification_channels, [:sink_monitor_id], prefix: @config_schema)

    # sink_monitor_alerts table
    create table(:sink_monitor_alerts, prefix: @config_schema) do
      add :sink_monitor_id,
          references(:sink_monitors, on_delete: :delete_all, prefix: @config_schema),
          null: false

      add :status, :"#{@config_schema}.sink_monitor_alert_status", null: false
      add :metric_value, :integer, null: false
      add :message, :text
      add :triggered_at, :utc_datetime_usec, null: false
      add :resolved_at, :utc_datetime_usec

      timestamps()
    end

    create index(:sink_monitor_alerts, [:sink_monitor_id], prefix: @config_schema)
    create index(:sink_monitor_alerts, [:triggered_at], prefix: @config_schema)

    # sink_monitor_metric_samples table
    create table(:sink_monitor_metric_samples, prefix: @config_schema) do
      add :sink_monitor_id,
          references(:sink_monitors, on_delete: :delete_all, prefix: @config_schema),
          null: false

      add :value, :integer, null: false
      add :sampled_at, :utc_datetime_usec, null: false
    end

    create index(:sink_monitor_metric_samples, [:sink_monitor_id], prefix: @config_schema)
    create index(:sink_monitor_metric_samples, [:sampled_at], prefix: @config_schema)
  end
end
