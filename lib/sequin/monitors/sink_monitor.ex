defmodule Sequin.Monitors.SinkMonitor do
  @moduledoc """
  Schema for sink health monitors. A monitor watches a specific metric
  (pending or failed messages) on a sink consumer and fires alerts when
  conditions are met.
  """
  use Sequin.ConfigSchema

  import Ecto.Changeset
  import Ecto.Query

  alias Sequin.Consumers.SinkConsumer
  alias Sequin.Monitors.SinkMonitor
  alias Sequin.Monitors.SinkMonitorAlert
  alias Sequin.Monitors.SinkMonitorNotificationChannel

  @metrics [:pending_messages, :failed_messages]
  @monitor_types [:threshold, :anomaly]
  @anomaly_sensitivities [:low, :medium, :high]

  typed_schema "sink_monitors" do
    field :name, :string
    field :enabled, :boolean, default: true
    field :metric, Ecto.Enum, values: @metrics
    field :monitor_type, Ecto.Enum, values: @monitor_types
    field :threshold_value, :integer
    field :threshold_window_seconds, :integer, default: 60
    field :anomaly_sensitivity, Ecto.Enum, values: @anomaly_sensitivities
    field :notify_on_recovery, :boolean, default: true
    field :cooldown_seconds, :integer, default: 300

    belongs_to :sink_consumer, SinkConsumer
    belongs_to :account, Sequin.Accounts.Account

    has_many :notification_channels, SinkMonitorNotificationChannel
    has_many :alerts, SinkMonitorAlert

    timestamps()
  end

  def metrics, do: @metrics
  def monitor_types, do: @monitor_types
  def anomaly_sensitivities, do: @anomaly_sensitivities

  def changeset(%SinkMonitor{} = monitor, attrs) do
    monitor
    |> cast(attrs, [
      :name,
      :enabled,
      :metric,
      :monitor_type,
      :threshold_value,
      :threshold_window_seconds,
      :anomaly_sensitivity,
      :notify_on_recovery,
      :cooldown_seconds,
      :sink_consumer_id,
      :account_id
    ])
    |> validate_required([:name, :metric, :monitor_type, :sink_consumer_id, :account_id])
    |> validate_inclusion(:metric, @metrics)
    |> validate_inclusion(:monitor_type, @monitor_types)
    |> validate_number(:cooldown_seconds, greater_than: 0)
    |> validate_threshold_fields()
    |> validate_anomaly_fields()
    |> unique_constraint([:sink_consumer_id, :name],
      name: :sink_monitors_consumer_name_unique,
      error_key: :name,
      message: "monitor name must be unique per sink"
    )
    |> foreign_key_constraint(:sink_consumer_id)
    |> foreign_key_constraint(:account_id)
  end

  defp validate_threshold_fields(changeset) do
    if get_field(changeset, :monitor_type) == :threshold do
      changeset
      |> validate_required([:threshold_value, :threshold_window_seconds])
      |> validate_number(:threshold_value, greater_than: 0)
      |> validate_number(:threshold_window_seconds, greater_than_or_equal_to: 0)
    else
      changeset
      |> put_change(:threshold_value, nil)
      |> put_change(:threshold_window_seconds, nil)
    end
  end

  defp validate_anomaly_fields(changeset) do
    if get_field(changeset, :monitor_type) == :anomaly do
      changeset
      |> validate_required([:anomaly_sensitivity])
      |> validate_inclusion(:anomaly_sensitivity, @anomaly_sensitivities)
    else
      changeset
      |> put_change(:anomaly_sensitivity, nil)
    end
  end

  # Queries

  def where_account_id(query \\ base_query(), account_id) do
    from(m in query, where: m.account_id == ^account_id)
  end

  def where_sink_consumer_id(query \\ base_query(), sink_consumer_id) do
    from(m in query, where: m.sink_consumer_id == ^sink_consumer_id)
  end

  def where_enabled(query \\ base_query()) do
    from(m in query, where: m.enabled == true)
  end

  defp base_query do
    from(m in __MODULE__, as: :sink_monitor)
  end
end
