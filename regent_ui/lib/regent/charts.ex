defmodule Regent.Charts do
  @moduledoc """
  Charts drawn on the server as SVG from the points the page passes: a price, a stake,
  earnings over a period. The optional ParticleChart hook reads the same marks and
  table as the static drawing. See `CONSUMERS.md` for installation and examples.

  A point is `%{at, value, figure, time}`: `at` a `DateTime`, `NaiveDateTime` or `Date`
  that places it across the chart, `value` a number that places it up the chart,
  `figure` the value as the page shows it ("1,204.50") and `time` the time as the page
  shows it ("12 Nov, 14:00 UTC"). Every chart carries a table of its points that screen
  readers and agents read in place of the drawing.
  """
  use Phoenix.Component

  alias Regent.Primitives

  @max_ticks 4

  attr :id, :string, required: true

  attr :label, :string,
    required: true,
    doc: "what the chart shows, one or two words with its unit, such as \"Price (USDC)\""

  attr :series, :any,
    required: true,
    doc:
      "`:loading`, `:slow`, `:unavailable`, or one or two `%{name, points}`, points oldest first: the first is drawn in the site's chart colour, the second muted and dashed"

  attr :fill, :boolean,
    default: false,
    doc: "a flat fill under the line; only with one series"

  attr :trend, :boolean,
    default: false,
    doc: "Colour a single line by its change from the first reading."

  attr :class, :any, default: nil
  attr :rest, :global

  slot :period, doc: "the page's period choice above the chart, a `Regent.Primitives.segmented`"
  slot :retry, doc: "the page's retry button, shown once slow or when the points couldn't be read"

  @doc """
  A line chart: one series in the site's chart colour, or two with the second muted and
  dashed, on a hairline baseline and at most four hairline rules labelled on the right.
  Above it, the latest figure of the first series and its time, beside the page's period
  choice. The chart keeps its height in every state: while the points load it is the
  waiting box, and a read with no points says "No activity yet."
  """
  def line(%{series: series} = assigns) when series in [:loading, :slow, :unavailable] do
    assigns = assign(assigns, state: waiting_state(series))

    ~H"""
    <div id={@id} class={["rg-chart", @class]} data-chart {@rest}>
      <.head id={@id} label={@label} period={@period} />
      <Primitives.waiting id={"#{@id}-plot"} state={@state} class="rg-chart__plot">
        <span></span>
        <:retry :if={@retry != []}>{render_slot(@retry)}</:retry>
      </Primitives.waiting>
    </div>
    """
  end

  def line(assigns) do
    draw(assigns, validate!(assigns), :line)
  end

  attr :id, :string, required: true
  attr :label, :string, required: true

  attr :points, :list,
    required: true,
    doc: "Ordered categories, each with label, numeric value and formatted figure."

  attr :signed, :boolean, default: false, doc: "Use gain and loss colours for signed changes."
  attr :class, :any, default: nil
  attr :rest, :global
  slot :period

  @doc "Segmented columns on a shared zero baseline. The order comes from the caller."
  def bars(assigns) do
    points =
      Enum.with_index(assigns.points, fn p, i ->
        %{at: i, time: p.label, value: p.value, figure: p.figure}
      end)

    draw(
      assign(assigns, fill: false, trend: assigns.signed),
      [%{name: assigns.label, points: points}],
      :bars
    )
  end

  defp draw(assigns, series, kind) do
    case Enum.flat_map(series, & &1.points) do
      [] ->
        ~H"""
        <div id={@id} class={["rg-chart", @class]} data-chart {@rest}>
          <.head id={@id} label={@label} period={@period} />
          <div class="rg-chart__plot rg-chart__plot--none">
            <p class="rg-chart__none">No activity yet.</p>
          </div>
        </div>
        """

      points ->
        assigns = assign(assigns, plot(series, points, kind, assigns.trend))

        ~H"""
        <div id={@id} class={["rg-chart", @class]} data-chart={@kind} data-trend={@direction} {@rest}>
          <.head
            id={@id}
            label={@label}
            period={@period}
            latest={@latest}
            width={@width}
            legend={@legend}
          />
          <div class="rg-chart__plot" role="img" aria-labelledby={"#{@id}-label"} data-chart-plot>
            <div class="rg-chart__lines">
              <svg viewBox="0 0 100 100" preserveAspectRatio="none" aria-hidden="true">
                <line
                  :for={tick <- @ticks}
                  class="rg-chart__grid"
                  x1="0"
                  x2="100"
                  y1={tick.y}
                  y2={tick.y}
                  vector-effect="non-scaling-stroke"
                />
                <.columns :if={@kind == :bars} id={@id} rows={@rows} zero={@zero} signed={@trend} />
                <line
                  :if={@direction}
                  class="rg-chart__opening"
                  x1="0"
                  x2="100"
                  y1={@opening}
                  y2={@opening}
                  vector-effect="non-scaling-stroke"
                />
                <path :if={@fill} class="rg-chart__fill" d={@area} />
                <path
                  :for={{line, index} <- Enum.with_index(@lines)}
                  class="rg-chart__line"
                  d={line}
                  data-chart-line={index}
                  vector-effect="non-scaling-stroke"
                />
              </svg>
              <span :if={@direction} class="rg-chart__end" style={"top: #{@last_y}%"} aria-hidden="true"></span>
              <div :if={@kind == :bars} class="rg-chart__labels" aria-hidden="true">
                <span :for={row <- @rows} title={row.time}>{row.time}</span>
              </div>
              <span :if={@direction} class="rg-chart__range" aria-hidden="true">
                <span>{hd(@rows).time}</span><span>{List.last(@rows).time}</span>
              </span>
              <span class="rg-chart__rule" aria-hidden="true"></span>
            </div>
            <div class="rg-chart__ticks" aria-hidden="true">
              <span
                :for={tick <- @ticks}
                class="rg-chart__tick rg-figure"
                style={"--rg-chart-y: #{tick.y}%"}
              >
                {tick.label}
              </span>
            </div>
          </div>
          <table class="rg-chart__table">
            <caption>{@label}</caption>
            <thead>
              <tr>
                <th scope="col">{if @kind == :bars, do: "Category", else: "Time"}</th>
                <th :for={s <- @series} scope="col">{s.name}</th>
              </tr>
            </thead>
            <tbody>
              <tr :for={row <- @rows} data-chart-point data-x={row.x} data-y={row.y}>
                <th scope="row">{row.time}</th>
                <td :for={figure <- row.figures} class="rg-figure">{figure}</td>
              </tr>
            </tbody>
          </table>
        </div>
        """
    end
  end

  @doc "A shared horizontal cut pattern for segmented columns in a 0..100 SVG or a custom plot."
  attr :id, :string, required: true
  attr :step, :float, default: 3.6

  def segments(assigns) do
    ~H"""
    <defs>
      <pattern id={"#{@id}-stripe"} patternUnits="userSpaceOnUse" width="1" height={@step}>
        <rect width="1" height={@step * 0.81} />
      </pattern>
      <mask
        id={@id}
        mask-type="alpha"
        maskUnits="userSpaceOnUse"
        x="0"
        y="0"
        width="100%"
        height="100%"
      >
        <rect width="100%" height="100%" fill={"url(##{@id}-stripe)"} />
      </mask>
    </defs>
    """
  end

  defp columns(assigns) do
    assigns = assign(assigns, :width, 86 / length(assigns.rows))

    ~H"""
    <.segments id={"#{@id}-bands"} />
    <defs>
      <linearGradient
        :for={tone <- ~w(up down plain)}
        id={"#{@id}-#{tone}"}
        data-tone={tone}
        x1="0"
        x2="0"
        y1={if tone == "down", do: "0%", else: "100%"}
        y2={if tone == "down", do: "100%", else: "0%"}
      >
        <stop offset="0%" stop-color="currentColor" stop-opacity=".34" />
        <stop offset="100%" stop-color="currentColor" />
      </linearGradient>
    </defs>
    <line
      class="rg-chart__zero"
      x1="0"
      x2="100"
      y1={@zero}
      y2={@zero}
      vector-effect="non-scaling-stroke"
    />
    <g>
      <rect
        :for={row <- @rows}
        x={row.x - @width / 2}
        y="0"
        width={@width}
        height="100"
        class="rg-chart__track"
      />
      <%= for row <- @rows do %>
        <% tone = if @signed, do: if(row.y > @zero, do: "down", else: "up"), else: "plain" %>
        <rect
          data-chart-bar
          mask={abs(@zero - row.y) >= 3.6 && "url(##{@id}-bands)"}
          data-tone={tone}
          x={row.x - @width / 2}
          y={min(row.y, @zero)}
          width={@width}
          height={abs(@zero - row.y)}
          fill={"url(##{@id}-#{tone})"}
        >
          <title>{row.time} · {hd(row.figures)}</title>
        </rect>
      <% end %>
    </g>
    """
  end

  attr :id, :string, required: true
  attr :label, :string, required: true
  attr :period, :list, required: true
  attr :latest, :map, default: nil
  attr :width, :integer, default: nil
  attr :legend, :list, default: []

  # The label, the figure read from the line and its time, and the page's period choice.
  # Without points the figure's line keeps its space, unseen, so nothing below moves.
  defp head(assigns) do
    ~H"""
    <div class="rg-chart__head">
      <div class="rg-chart__reading">
        <p id={"#{@id}-label"} class="rg-chart__label">{@label}</p>
        <p class="rg-chart__readout" data-unused={is_nil(@latest)}>
          <Primitives.figure
            class="rg-chart__figure"
            value={(@latest && @latest.figure) || "—"}
            width={@width}
            data-chart-readout="figure"
          />
          <span class="rg-chart__time" data-chart-readout="time">{@latest && @latest.time}</span>
        </p>
        <ul :if={@legend != []} class="rg-chart__legend" role="list">
          <li :for={{name, index} <- Enum.with_index(@legend)} data-series={index}>{name}</li>
        </ul>
      </div>
      <div :if={@period != []} class="rg-chart__period">{render_slot(@period)}</div>
    </div>
    """
  end

  defp waiting_state(:unavailable), do: :error
  defp waiting_state(state), do: state

  defp validate!(%{id: id, series: series, fill: fill}) do
    if not is_list(series) or length(series) not in 1..2 do
      raise ArgumentError, "chart #{id} takes one or two series, got #{inspect(series)}"
    end

    if fill and length(series) > 1 do
      raise ArgumentError, "chart #{id} fills under one series only"
    end

    Enum.map(series, fn
      %{name: name, points: points} when is_binary(name) and is_list(points) ->
        %{name: name, points: Enum.map(points, &point!/1)}

      other ->
        raise ArgumentError, "not a chart series: #{inspect(other)}"
    end)
  end

  defp point!(%{at: at, value: value, figure: figure, time: time} = point)
       when is_number(value) and is_binary(figure) and is_binary(time) do
    %{point | at: seconds(at)}
  end

  defp point!(point), do: raise(ArgumentError, "not a chart point: #{inspect(point)}")

  defp seconds(%DateTime{} = at), do: DateTime.to_unix(at)

  defp seconds(%NaiveDateTime{} = at),
    do: at |> DateTime.from_naive!("Etc/UTC") |> DateTime.to_unix()

  defp seconds(%Date{} = at), do: seconds(DateTime.new!(at, ~T[00:00:00]))

  # Everything the drawing needs, in the SVG's 0..100 box: y runs down, so the
  # highest rule sits at 0.
  defp plot([first | _] = series, points, kind, trend) do
    {x_min, x_max} = points |> Enum.map(& &1.at) |> Enum.min_max()
    values = Enum.map(points, & &1.value)
    bars? = kind == :bars
    ticks = if bars?, do: bar_ticks(Enum.min_max([0 | values])), else: ticks(Enum.min_max(values))
    {lo, hi} = {List.first(ticks), List.last(ticks)}

    x = fn at ->
      cond do
        bars? -> (at + 0.5) / (x_max + 1) * 100
        x_max == x_min -> 100.0
        true -> (at - x_min) / (x_max - x_min) * 100
      end
    end

    y = fn value -> (hi - value) / (hi - lo) * 100 end
    place = fn p -> {round2(x.(p.at)), round2(y.(p.value))} end
    lines = if bars?, do: [], else: Enum.map(series, &path(Enum.map(&1.points, place)))

    direction =
      if trend and not bars? and length(series) == 1 and length(points) > 1 do
        case List.last(values) - hd(values) do
          change when change > 0 -> "up"
          change when change < 0 -> "down"
          _ -> "flat"
        end
      end

    opening = round2(y.(hd(values)))

    area =
      cond do
        bars? -> nil
        direction -> hd(lines) <> "V#{opening}H0Z"
        true -> area(Enum.map(first.points, place))
      end

    %{
      series: series,
      kind: kind,
      direction: direction,
      zero: round2(y.(0)),
      opening: opening,
      last_y: round2(y.(List.last(values))),
      lines: lines,
      area: area,
      ticks: for(t <- ticks, do: %{y: round2(y.(t)), label: format(t, step(ticks))}),
      rows: rows(series, place),
      latest: if(bars?, do: hd(first.points), else: List.last(first.points)),
      width: first.points |> Enum.map(&String.length(&1.figure)) |> Enum.max(fn -> nil end),
      legend: if(length(series) == 2, do: Enum.map(series, & &1.name), else: [])
    }
  end

  # One point alone draws a level line across the chart.
  defp path([{_x, y}]), do: "M0 #{y}H100"
  defp path([]), do: ""

  defp path([{x, y} | rest]),
    do: Enum.join(["M#{x} #{y}" | Enum.map(rest, fn {x, y} -> "L#{x} #{y}" end)])

  defp area([]), do: ""
  defp area([{_x, y}]), do: "M0 #{y}H100V100H0Z"
  defp area([{x0, _} | _] = placed), do: path(placed) <> "V100H#{x0}Z"

  # One row per time, oldest first; a series with no point at that time leaves its cell
  # empty. Each row carries where its first point sits, for the motion kit's rule.
  defp rows(series, place) do
    series
    |> Enum.with_index()
    |> Enum.flat_map(fn {s, index} -> Enum.map(s.points, &{&1, index}) end)
    |> Enum.group_by(fn {p, _} -> p.at end)
    |> Enum.sort_by(fn {at, _} -> at end)
    |> Enum.map(fn {_at, [{first, _} | _] = here} ->
      {x, y} = place.(first)
      by_series = Map.new(here, fn {p, index} -> {index, p.figure} end)

      %{
        x: x,
        y: y,
        time: first.time,
        figures: for(index <- 0..(length(series) - 1), do: Map.get(by_series, index))
      }
    end)
  end

  # Keep zero visible even when the two sides have very different ranges.
  defp bar_ticks({lo, hi}) when lo == hi, do: [0, 1]

  defp bar_ticks({lo, hi}) do
    step = nice((hi - lo) / 4)
    for i <- floor(lo / step)..ceil(hi / step), do: i * step
  end

  # At most four evenly stepped rules that cover every value, the lowest the baseline,
  # each step 1, 2, 2.5 or 5 times a power of ten.
  defp ticks({min, max}) when min == max do
    pad = if min == 0, do: 1, else: abs(min) / 10
    ticks({min - pad, max + pad})
  end

  defp ticks({min, max}), do: ticks(min, max, nice((max - min) / (@max_ticks - 1)))

  defp ticks(min, max, step) do
    lo = Float.floor(min / step) * step
    hi = Float.ceil(max / step) * step
    count = round((hi - lo) / step) + 1

    if count > @max_ticks,
      do: ticks(min, max, nice(step * 1.01)),
      else: for(i <- 0..(count - 1), do: lo + i * step)
  end

  defp nice(raw) do
    power = :math.pow(10, Float.floor(:math.log10(raw)))
    Enum.find([1, 2, 2.5, 5, 10], &(&1 * power >= raw)) * power
  end

  defp step([a, b | _]), do: b - a

  # Every label shows as many decimals as the step needs: 25 none, 2.5 one, 0.25 two.
  defp format(value, step) do
    decimals = Enum.find(0..6, 6, &whole?(step * :math.pow(10, &1)))

    case String.split(:erlang.float_to_binary(value / 1, decimals: decimals), ".") do
      [whole, part] -> group(whole) <> "." <> part
      [whole] -> group(whole)
    end
  end

  defp whole?(n), do: abs(n - round(n)) < 1.0e-6

  defp group("-" <> whole), do: "−" <> group(whole)

  defp group(whole) do
    whole
    |> String.reverse()
    |> String.graphemes()
    |> Enum.chunk_every(3)
    |> Enum.map_join(",", &Enum.join/1)
    |> String.reverse()
  end

  defp round2(n), do: Float.round(n / 1, 2)
end
