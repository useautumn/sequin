defmodule Sequin.Monitors.SinkMonitorNotificationChannel do
  @moduledoc """
  Schema for notification channels attached to a sink monitor.
  Each channel defines a destination (webhook, Slack, Discord, etc.)
  where alerts are sent.
  """
  use Sequin.ConfigSchema

  import Ecto.Changeset

  alias Sequin.Monitors.SinkMonitor
  alias Sequin.Monitors.SinkMonitorNotificationChannel

  @channel_types [:webhook, :slack, :discord, :pagerduty, :incident_io]

  typed_schema "sink_monitor_notification_channels" do
    field :channel_type, Ecto.Enum, values: @channel_types
    field :config, Sequin.Encrypted.Map

    belongs_to :sink_monitor, SinkMonitor

    timestamps()
  end

  def channel_types, do: @channel_types

  def changeset(%SinkMonitorNotificationChannel{} = channel, attrs) do
    channel
    |> cast(attrs, [:channel_type, :config, :sink_monitor_id])
    |> validate_required([:channel_type, :config, :sink_monitor_id])
    |> validate_inclusion(:channel_type, @channel_types)
    |> validate_channel_config()
    |> foreign_key_constraint(:sink_monitor_id)
  end

  defp validate_channel_config(changeset) do
    channel_type = get_field(changeset, :channel_type)
    config = get_field(changeset, :config)

    if channel_type && config do
      case validate_config_for_type(channel_type, config) do
        :ok -> changeset
        {:error, message} -> add_error(changeset, :config, message)
      end
    else
      changeset
    end
  end

  defp validate_config_for_type(:webhook, config) do
    if is_binary(config["url"]) and config["url"] != "" do
      :ok
    else
      {:error, "webhook config requires a 'url' field"}
    end
  end

  defp validate_config_for_type(:slack, config) do
    if is_binary(config["webhook_url"]) and config["webhook_url"] != "" do
      :ok
    else
      {:error, "slack config requires a 'webhook_url' field"}
    end
  end

  defp validate_config_for_type(:discord, config) do
    if is_binary(config["webhook_url"]) and config["webhook_url"] != "" do
      :ok
    else
      {:error, "discord config requires a 'webhook_url' field"}
    end
  end

  defp validate_config_for_type(:pagerduty, config) do
    if is_binary(config["routing_key"]) and config["routing_key"] != "" do
      :ok
    else
      {:error, "pagerduty config requires a 'routing_key' field"}
    end
  end

  defp validate_config_for_type(:incident_io, config) do
    cond do
      not (is_binary(config["api_key"]) and config["api_key"] != "") ->
        {:error, "incident_io config requires an 'api_key' field"}

      not (config["severity"] in ["minor", "major", "critical"]) ->
        {:error, "incident_io config requires 'severity' to be 'minor', 'major', or 'critical'"}

      true ->
        :ok
    end
  end

  defp validate_config_for_type(_, _config), do: :ok
end
