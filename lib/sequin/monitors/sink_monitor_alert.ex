defmodule Sequin.Monitors.SinkMonitorAlert do
  @moduledoc """
  Schema for alert records. Each alert represents a triggered or resolved
  incident for a sink monitor.
  """
  use Sequin.ConfigSchema

  import Ecto.Changeset
  import Ecto.Query

  alias Sequin.Monitors.SinkMonitor
  alias Sequin.Monitors.SinkMonitorAlert

  @statuses [:triggered, :resolved]

  typed_schema "sink_monitor_alerts" do
    field :status, Ecto.Enum, values: @statuses
    field :metric_value, :integer
    field :message, :string
    field :triggered_at, :utc_datetime_usec
    field :resolved_at, :utc_datetime_usec

    belongs_to :sink_monitor, SinkMonitor

    timestamps()
  end

  def statuses, do: @statuses

  def changeset(%SinkMonitorAlert{} = alert, attrs) do
    alert
    |> cast(attrs, [:status, :metric_value, :message, :triggered_at, :resolved_at, :sink_monitor_id])
    |> validate_required([:status, :metric_value, :triggered_at, :sink_monitor_id])
    |> validate_inclusion(:status, @statuses)
    |> foreign_key_constraint(:sink_monitor_id)
  end

  def resolve_changeset(%SinkMonitorAlert{} = alert) do
    now = DateTime.utc_now()

    alert
    |> change(%{status: :resolved, resolved_at: now})
  end

  # Queries

  def where_sink_monitor_id(query \\ base_query(), sink_monitor_id) do
    from(a in query, where: a.sink_monitor_id == ^sink_monitor_id)
  end

  def where_status(query \\ base_query(), status) do
    from(a in query, where: a.status == ^status)
  end

  def where_triggered(query \\ base_query()) do
    where_status(query, :triggered)
  end

  def order_by_triggered_at(query \\ base_query(), direction \\ :desc) do
    from(a in query, order_by: [{^direction, a.triggered_at}])
  end

  def where_older_than(query \\ base_query(), datetime) do
    from(a in query, where: a.triggered_at < ^datetime)
  end

  defp base_query do
    from(a in __MODULE__, as: :sink_monitor_alert)
  end
end
