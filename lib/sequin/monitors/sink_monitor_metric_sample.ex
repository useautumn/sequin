defmodule Sequin.Monitors.SinkMonitorMetricSample do
  @moduledoc """
  Schema for metric samples used by anomaly detection.
  Stores periodic snapshots of metric values for each monitor
  to compute rolling statistics.
  """
  use Sequin.ConfigSchema

  import Ecto.Changeset
  import Ecto.Query

  alias Sequin.Monitors.SinkMonitor
  alias Sequin.Monitors.SinkMonitorMetricSample

  typed_schema "sink_monitor_metric_samples" do
    field :value, :integer
    field :sampled_at, :utc_datetime_usec

    belongs_to :sink_monitor, SinkMonitor
  end

  def changeset(%SinkMonitorMetricSample{} = sample, attrs) do
    sample
    |> cast(attrs, [:value, :sampled_at, :sink_monitor_id])
    |> validate_required([:value, :sampled_at, :sink_monitor_id])
    |> foreign_key_constraint(:sink_monitor_id)
  end

  # Queries

  def where_sink_monitor_id(query \\ base_query(), sink_monitor_id) do
    from(s in query, where: s.sink_monitor_id == ^sink_monitor_id)
  end

  def where_after(query \\ base_query(), datetime) do
    from(s in query, where: s.sampled_at >= ^datetime)
  end

  def where_before(query \\ base_query(), datetime) do
    from(s in query, where: s.sampled_at < ^datetime)
  end

  def order_by_sampled_at(query \\ base_query(), direction \\ :asc) do
    from(s in query, order_by: [{^direction, s.sampled_at}])
  end

  defp base_query do
    from(s in __MODULE__, as: :sink_monitor_metric_sample)
  end
end
