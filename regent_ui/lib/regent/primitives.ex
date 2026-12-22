defmodule Regent.Primitives do
  @moduledoc """
  Presentation primitives. Applications own routes, events, authorization and state.
  Collapsed disclosure bodies stay rendered; agent tools should expose the same
  authorized detail independently of visual expansion.
  """
  use Phoenix.Component

  alias Regent.Icons

  attr :type, :string, default: "button", values: ~w(button submit reset)
  attr :variant, :string, default: "primary", values: ~w(primary secondary quiet)

  attr :arrow, :boolean,
    default: true,
    doc:
      "false for a button that shows something, such as the account's name, rather than going on"

  attr :class, :any, default: nil
  attr :rest, :global, include: ~w(disabled form name value popovertarget popovertargetaction)
  slot :inner_block, required: true

  def button(assigns) do
    ~H"""
    <button
      type={@type}
      class={["rg-button", "rg-button--#{@variant}", !@arrow && "rg-button--no-arrow", @class]}
      {@rest}
    >
      <span class="rg-button__label">{render_slot(@inner_block)}</span>
    </button>
    """
  end

  attr :id, :string, required: true
  attr :text, :string, default: nil, doc: "What the button copies. Give one of these three."

  attr :target, :string,
    default: nil,
    doc: "The id of the element on the page whose text the button copies."

  attr :url, :string,
    default: nil,
    doc: "The address on this site whose text the button fetches and copies when pressed."

  attr :variant, :string, default: "secondary", values: ~w(primary secondary quiet)
  attr :class, :any, default: nil
  attr :rest, :global
  slot :inner_block, required: true

  @doc """
  A button that copies `text`, the text of the element whose id is `target`, or the
  text at `url`, fetched only when pressed so that a long text stays out of the page,
  on any page, live or not. The application installs the template's page-wide copy
  listener once, which copies on press and sets `data-copy-state` to `copied`,
  `selected` or `failed` for a moment; a live page keeps that state through its
  updates. The button
  then shows "Copied", "Selected" or "Couldn't copy" in place of its label, at
  the label's widest, and the polite status after it says the same for screen
  readers. When the browser refuses the clipboard, a `target` is selected for the
  person to copy themselves; a `text` or `url` cannot be, so the button says it
  failed, as it does when the `url` does not answer.
  """
  def copy_button(assigns) do
    if Enum.count([assigns.text, assigns.target, assigns.url], &is_binary/1) != 1 do
      raise ArgumentError, "copy_button #{assigns.id} takes exactly one of text, target or url"
    end

    ~H"""
    <.button
      id={@id}
      variant={@variant}
      class={["rg-copy", @class]}
      phx-mounted={Phoenix.LiveView.JS.ignore_attributes(["data-copy-state"])}
      data-copy-text={@text}
      data-copy-target={@target}
      data-copy-url={@url}
      data-copy-status={"#{@id}-status"}
      {@rest}
    >
      <span class="rg-copy__words">
        <span class="rg-copy__idle">{render_slot(@inner_block)}</span>
        <span class="rg-copy__copied">Copied</span>
        <span :if={@target} class="rg-copy__selected">Selected</span>
        <span class="rg-copy__failed">Couldn't copy</span>
      </span>
    </.button>
    <span id={"#{@id}-status"} class="rg-copy__status" role="status" phx-update="ignore"></span>
    """
  end

  attr :id, :string, required: true
  attr :text, :string, default: nil, doc: "What the icon copies. Give this or `target`."

  attr :target, :string,
    default: nil,
    doc: "The id of the element on the page whose text the icon copies. Give this or `text`."

  attr :label, :string, required: true, doc: "what a press copies, read out and shown on hover"
  attr :class, :any, default: nil
  attr :rest, :global

  @doc """
  `copy_button/1` as an icon alone, for a box that holds what it copies. The same
  page-wide listener copies on press; the icon turns to a tick once copied, or a
  cross when the browser refuses, and the polite status after it says so.
  """
  def copy_icon(%{text: text, target: target} = assigns)
      when is_nil(text) == is_nil(target) do
    raise ArgumentError, "copy_icon #{assigns.id} takes exactly one of text or target"
  end

  def copy_icon(assigns) do
    ~H"""
    <button
      id={@id}
      type="button"
      class={["rg-copy", "rg-copy--icon", @class]}
      aria-label={@label}
      title={@label}
      phx-mounted={Phoenix.LiveView.JS.ignore_attributes(["data-copy-state"])}
      data-copy-text={@text}
      data-copy-target={@target}
      data-copy-status={"#{@id}-status"}
      {@rest}
    >
      <Icons.icon name="copy" class="rg-copy__idle" />
      <Icons.icon name="check" class="rg-copy__copied" />
      <Icons.icon name="scan" class="rg-copy__selected" />
      <Icons.icon name="x" class="rg-copy__failed" />
    </button>
    <span id={"#{@id}-status"} class="rg-copy__status" role="status" phx-update="ignore"></span>
    """
  end

  attr :value, :string, required: true, doc: "the figure as the page shows it, such as \"9.99\""

  attr :width, :integer,
    default: nil,
    doc:
      "characters to keep for the widest value it can take, such as 5 for \"10.00\", so the words beside it never move"

  attr :class, :any, default: nil
  attr :rest, :global

  @doc """
  A figure that changes while someone watches: a balance, a count, a price, a timer.
  Its digits are equal width, and it carries `data-count`, so the motion kit's
  `MotionCount` rolls the digits that changed and reduced motion leaves it still.
  """
  def figure(assigns) do
    ~H"""
    <span
      class={["rg-figure", @width && "rg-figure--reserved", @class]}
      style={@width && "--rg-figure-width: #{@width}ch"}
      data-count
      {@rest}
    >{@value}</span>
    """
  end

  attr :id, :string, required: true

  attr :state, :atom,
    default: :loading,
    values: [:loading, :slow, :error, :ready],
    doc:
      "`:loading` while the read is on its way, `:slow` once the page has waited long enough to say so (10 seconds), `:error` when it failed, `:ready` to show the content"

  attr :class, :any,
    default: nil,
    doc: "the size class of what it stands for, so the box is that size in every state"

  attr :rest, :global
  slot :inner_block, required: true, doc: "the content, shown once `:ready`"
  slot :retry, doc: "the page's own retry button, shown when `:slow` or `:error`"

  @doc """
  A box at the exact size of what it waits for, so nothing moves when it lands. While
  waiting it is a dashed edge with nothing inside; screen readers hear "Loading". Once
  `:slow` it says it is still working, and on `:error` that it could not be read, each
  beside the page's retry button. `:ready` shows the content in the same box, fading
  in, and reduced motion shows it at once.
  """
  def waiting(assigns) do
    ~H"""
    <div
      id={@id}
      class={["rg-waiting", @class]}
      data-state={@state}
      aria-busy={@state in [:loading, :slow] && "true"}
      {@rest}
    >
      <%= if @state == :ready do %>
        {render_slot(@inner_block)}
      <% else %>
        <p class="rg-waiting__line" role={if @state == :error, do: "alert", else: "status"}>
          {waiting_words(@state)}
        </p>
        <div :if={@state != :loading and @retry != []} class="rg-waiting__retry">
          {render_slot(@retry)}
        </div>
      <% end %>
    </div>
    """
  end

  defp waiting_words(:loading), do: "Loading"
  defp waiting_words(:slow), do: "Still working"
  defp waiting_words(:error), do: "Couldn't be read"

  attr :id, :string, required: true
  attr :word, :string, required: true, doc: "the word showing now, such as \"Done\""

  attr :width, :integer,
    required: true,
    doc:
      "how wide the line stays, in `ch` (the width of a figure): what the widest word it can show needs. " <>
        "A ch is not a letter: \"Done\" needs 5 and \"Waiting for you\" 12"

  attr :class, :any, default: nil
  attr :rest, :global

  @doc """
  A status word that changes while someone watches. The page holds only the word
  showing now, on a line that stays `width` wide, so nothing beside it moves. With
  `status_word.mjs` imported, the new word rises in and the old one rises out from a
  copy that screen readers never reach and that goes as soon as it has left. Reduced
  motion swaps the word at once.
  """
  def status_word(assigns) do
    ~H"""
    <span
      id={@id}
      class={["rg-status-word", @class]}
      style={"--rg-status-word-width: #{@width}ch"}
      {@rest}
    >
      <span class="rg-status-word__word">{@word}</span>
      <span id={"#{@id}-gone"} class="rg-status-word__gone" phx-update="ignore"></span>
    </span>
    """
  end

  attr :done, :boolean, default: false, doc: "true once the step is done"
  attr :class, :any, default: nil
  attr :rest, :global

  @doc """
  A step's mark: a dashed ring while it waits, then a tick that draws in once it is
  done, in place of a sentence saying so. Reduced motion shows the tick at once.
  """
  def tick(assigns) do
    ~H"""
    <Icons.icon name="check" class={["rg-tick", @class]} data-done={@done} {@rest} />
    """
  end

  attr :id, :string, required: true
  attr :label, :string, required: true, doc: "what the choice is, read out, such as \"Period\""
  attr :name, :string, required: true, doc: "the field name the chosen value is sent as"

  attr :options, :list,
    required: true,
    doc: "two to five `%{value, label}`, labels of one or two words, such as \"1W\""

  attr :value, :string, required: true, doc: "the chosen option's value"

  attr :event, :string,
    default: nil,
    doc:
      "the page's event for a choice (`phx-click`, carrying `value`); leave out when the page's own form takes the choice"

  attr :class, :any, default: nil
  attr :rest, :global

  @doc """
  Two to five views of the same thing, such as 1D / 1W / 1M or Mine / All: one sunken
  rounded track of equal cells and one raised indicator on the chosen cell. They are radio
  buttons, so arrow keys move and choose, and Home and End jump with `segmented.mjs`.
  A press slides the indicator to its cell; a key press puts it there at once. A
  choice never changes the control's height or moves anything below it.
  """
  def segmented(assigns) do
    values = Enum.map(assigns.options, & &1.value)

    if length(values) not in 2..5 or assigns.value not in values do
      raise ArgumentError,
            "segmented #{assigns.id} takes two to five options and one of their values, got #{inspect(values)} and #{inspect(assigns.value)}"
    end

    ~H"""
    <fieldset
      id={@id}
      class={["rg-segmented", @class]}
      role="radiogroup"
      aria-label={@label}
      style={"--rg-segments: #{length(@options)}"}
      data-travel
      {@rest}
    >
      <span class="rg-segmented__track" aria-hidden="true">
        <span class="rg-segmented__indicator" data-travel-indicator></span>
      </span>
      <label :for={option <- @options} class="rg-segmented__cell">
        <input
          type="radio"
          class="rg-segmented__input"
          name={@name}
          value={option.value}
          checked={option.value == @value}
          phx-click={@event}
        />
        <span class="rg-segmented__label">{option.label}</span>
      </label>
    </fieldset>
    """
  end

  attr :id, :string, required: true
  attr :label, :string, required: true, doc: "what the tabs move between, read out"

  attr :tabs, :list,
    required: true,
    doc:
      "at most five `%{label, current}`, each with its own address as `href`, `patch` or `navigate`, and `current: true` on the page showing"

  attr :class, :any, default: nil
  attr :rest, :global

  @doc """
  Tabs between sibling sections of one page, each its own address, so a link to a tab
  lands on it. They are links: the page showing carries `aria-current="page"` and a
  bar on the baseline, which slides to the new tab with the motion kit. Too many for
  the width scroll sideways inside their row. More than five means the page does two
  things; split it.
  """
  def tabs(assigns) do
    if length(assigns.tabs) > 5 or Enum.count(assigns.tabs, & &1.current) > 1 do
      raise ArgumentError,
            "tabs #{assigns.id} takes at most five tabs and at most one current tab"
    end

    ~H"""
    <nav id={@id} class={["rg-tabs", @class]} aria-label={@label} data-travel {@rest}>
      <.link
        :for={tab <- @tabs}
        class="rg-tabs__tab"
        href={tab[:href]}
        patch={tab[:patch]}
        navigate={tab[:navigate]}
        aria-current={tab.current && "page"}
      >
        {tab.label}
      </.link>
    </nav>
    """
  end

  attr :id, :string, required: true

  attr :crumbs, :list,
    required: true,
    doc:
      "every level from the top, then the page showing, at least two: `%{label, icon}` (`icon` is a Lucide name) with `href`, `patch` or `navigate` on each level above; a level above may carry `siblings` (`%{label, href}`, the pages beside it) and the page showing `card` (a few facts, such as [\"PNG\", \"2400×3000\", \"4.2 MB\"])"

  attr :class, :any, default: nil
  attr :rest, :global

  @doc """
  Where a deep page sits, and the way back up: quiet crumbs split by chevrons, the
  page showing last. A long path keeps the top level, the parent and the page showing,
  with the levels between in a "…" menu; a narrow row shows each level above as its
  icon and first two letters, and the narrowest only the parent and the page showing.
  A level's chevron opens the pages beside it; the page showing opens its card of
  facts. The row never wraps; a long name ends in an ellipsis.
  """
  def breadcrumb(assigns) do
    if length(assigns.crumbs) < 2 do
      raise ArgumentError, "breadcrumb #{assigns.id} takes at least two crumbs"
    end

    {above, [here]} = Enum.split(assigns.crumbs, -1)
    {first_and_between, [parent]} = Enum.split(above, -1)

    assigns =
      assign(assigns,
        here: here,
        parent: {parent, length(above) - 1},
        first: List.first(first_and_between),
        hidden: first_and_between,
        between: Enum.drop(first_and_between, 1)
      )

    ~H"""
    <nav id={@id} class={["rg-crumbs", @class]} aria-label="Breadcrumb" {@rest}>
      <ol class="rg-crumbs__list" data-crumbs>
        <.crumb :if={@first} id={"#{@id}-0"} crumb={@first} place="first" />
        <li
          :if={@hidden != []}
          class="rg-crumbs__crumb"
          data-place="gap"
          data-holds={if @between == [], do: "first", else: "between"}
        >
          <span class="rg-crumbs__chip">
            <button
              type="button"
              class="rg-crumbs__link"
              popovertarget={"#{@id}-hidden"}
              aria-label="More levels"
              title="More levels"
            >
              <Icons.icon name="ellipsis" />
            </button>
          </span>
          <span id={"#{@id}-hidden"} class="rg-crumbs__menu" popover>
            <.link
              :for={{crumb, index} <- Enum.with_index(@hidden)}
              href={crumb[:href]}
              patch={crumb[:patch]}
              navigate={crumb[:navigate]}
              data-place={index == 0 && "first"}
            >
              <Icons.icon name={crumb.icon} />
              <span>{crumb.label}</span>
            </.link>
          </span>
        </li>
        <.crumb
          id={"#{@id}-#{elem(@parent, 1)}"}
          crumb={elem(@parent, 0)}
          place="parent"
        />
        <li class="rg-crumbs__crumb" data-place="here" data-crumb={@here.label}>
          <span class="rg-crumbs__chip" aria-current="page">
            <%= if @here[:card] do %>
              <.tip id={"#{@id}-card"} class="rg-crumbs__card">
                <:figure>
                  <Icons.icon name={@here.icon} />
                  <span class="rg-crumbs__name">{@here.label}</span>
                </:figure>
                <span :for={fact <- @here.card} class="rg-crumbs__fact rg-figure">{fact}</span>
              </.tip>
            <% else %>
              <span class="rg-crumbs__link" title={@here.label}>
                <Icons.icon name={@here.icon} />
                <span class="rg-crumbs__name">{@here.label}</span>
              </span>
            <% end %>
          </span>
        </li>
      </ol>
    </nav>
    """
  end

  attr :id, :string, required: true
  attr :crumb, :map, required: true
  attr :place, :string, required: true

  defp crumb(assigns) do
    assigns = assign(assigns, :siblings, Map.get(assigns.crumb, :siblings, []))

    ~H"""
    <li class="rg-crumbs__crumb" data-place={@place} data-crumb={@crumb.label}>
      <span class="rg-crumbs__chip">
        <.link
          class="rg-crumbs__link"
          href={@crumb[:href]}
          patch={@crumb[:patch]}
          navigate={@crumb[:navigate]}
          aria-label={@crumb.label}
          title={@crumb.label}
        >
          <Icons.icon name={@crumb.icon} />
          <span class="rg-crumbs__name">{@crumb.label}</span>
          <span class="rg-crumbs__initials" aria-hidden="true">{String.slice(@crumb.label, 0, 2)}</span>
        </.link>
      </span>
      <%= if @siblings != [] do %>
        <button
          type="button"
          class="rg-crumbs__beside"
          popovertarget={"#{@id}-beside"}
          aria-label={"Pages beside #{@crumb.label}"}
          title={"Pages beside #{@crumb.label}"}
        >
          <Icons.icon name="chevron-down" />
        </button>
        <span id={"#{@id}-beside"} class="rg-crumbs__menu" popover>
          <a :for={sibling <- @siblings} href={sibling.href}>{sibling.label}</a>
        </span>
      <% end %>
    </li>
    """
  end

  attr :id, :string, required: true

  attr :at, DateTime,
    default: nil,
    doc: "when the figures beside it were last read, or nil before the first reading"

  attr :label, :string,
    default: "Read again now",
    doc: "what a press of the icon does, read out and shown on hover"

  attr :class, :any, default: nil

  attr :rest, :global,
    include: ~w(disabled),
    doc: "the press, such as `phx-click`, and `disabled` while the page rests the icon"

  @doc """
  When the figures beside it were last read from the chain, and an icon that asks
  for them to be read again. The time is a clock time in UTC, so it stays right
  however long the page is open. The press is the page's own (`phx-click`); the new
  time arrives with the new figures, and the icon turns while the press is on its way.
  """
  def last_read(assigns) do
    ~H"""
    <span id={@id} class={["rg-last-read", "rg-figure", @class]}>
      <time :if={@at} datetime={DateTime.to_iso8601(@at)}>
        Updated {Calendar.strftime(@at, "%-d %b, %H:%M UTC")}
      </time>
      <span :if={!@at}>Not read yet</span>
      <button
        id={"#{@id}-again"}
        type="button"
        class="rg-last-read__again"
        aria-label={@label}
        title={@label}
        {@rest}
      >
        <Icons.icon name="rotate-cw" />
      </button>
    </span>
    """
  end

  @explorers %{
    "base" => %{name: "Basescan", host: "basescan.org"},
    "ethereum" => %{name: "Etherscan", host: "etherscan.io"},
    "robinhood" => %{name: "Blockscout", host: "robinhoodchain.blockscout.com"},
    "test" => nil
  }

  attr :id, :string, required: true

  attr :address, :string,
    required: true,
    doc: "the full `0x` address, transaction hash or long ID"

  attr :kind, :string,
    default: "address",
    values: ~w(address tx id),
    doc:
      "`tx` for a transaction hash; `id` for a long hex ID, such as a Uniswap v4 pool ID, which no explorer opens"

  attr :chain, :string,
    default: "base",
    values: ~w(base ethereum robinhood test),
    doc:
      "the chain it is on, whose explorer the arrow opens: Basescan, Etherscan or Blockscout for Robinhood; `test` for a test network with no explorer, such as a local chain, and no arrow. Any other value raises"

  attr :label, :string,
    default: nil,
    doc:
      "what shows in the short and compact forms: the ENS name that points to `address`; its short form `0x1234..abcd` if nil"

  attr :variant, :string,
    default: "short",
    values: ~w(short full compact),
    doc:
      "`short`: the name or short form, copy icon and explorer arrow; `full`: every character, wrapping, for a person to check, with both icons; `compact`: the name or short form and the copy icon only, beside a small control in a narrow row"

  attr :class, :any, default: nil
  attr :rest, :global

  @doc """
  Every ENS name, address, short address and transaction hash a Regent page shows
  (founder, 2026-10-19): the words, which open the full address on a click, tap or
  Enter, then, tight together, an icon that copies it and a diagonal arrow that opens
  it on its chain's explorer in a new tab: Basescan, Etherscan for Ethereum or
  Blockscout for Robinhood. For an ENS name all three give the address it points to.
  On a test network with no explorer (`chain="test"`) and for a long ID that is not an
  address (`kind="id"`), such as a Uniswap v4 pool ID, the words and the copy icon
  stand alone.

  Where a person must check every character, such as an address they typed for
  someone else, `variant="full"` shows the whole address, wrapping, and nothing
  else in its place. Beside a small control in a narrow row, `variant="compact"`
  keeps the words and the copy icon and leaves the arrow out.
  """
  def address(assigns) do
    chain_explorer = explorer!(assigns.chain)
    explorer = if assigns.kind != "id", do: chain_explorer

    assigns =
      assign(assigns,
        label: assigns.label || short_address(assigns.address),
        copy: copy_label(assigns.kind),
        explorer: explorer && explorer.name,
        href: explorer && "https://#{explorer.host}/#{assigns.kind}/#{assigns.address}"
      )

    ~H"""
    <span id={@id} class={["rg-address", "rg-address--#{@variant}", @class]} {@rest}>
      <span :if={@variant == "full"} class="rg-address__words">{@address}</span>
      <%= if @variant != "full" do %>
        <button type="button" class="rg-address__label" popovertarget={"#{@id}-full"}>
          {@label}
        </button>
        <span id={"#{@id}-full"} class="rg-tip-body rg-address__full" popover>{@address}</span>
      <% end %>
      <span class="rg-address__icons">
        <.copy_icon id={"#{@id}-copy"} text={@address} label={@copy} />
        <a
          :if={@variant != "compact" and @explorer}
          id={"#{@id}-explorer"}
          class="rg-address__explorer"
          href={@href}
          target="_blank"
          rel="noopener noreferrer"
          aria-label={"Open on #{@explorer}"}
          title={"Open on #{@explorer}"}
        >
          <Icons.icon name="arrow-up-right" />
        </a>
      </span>
    </span>
    """
  end

  defp explorer!(chain) do
    case Map.fetch(@explorers, chain) do
      {:ok, explorer} ->
        explorer

      :error ->
        raise ArgumentError,
              "chain must be one of #{inspect(Map.keys(@explorers))}, got: #{inspect(chain)}"
    end
  end

  defp copy_label("tx"), do: "Copy the transaction hash"
  defp copy_label("id"), do: "Copy the full ID"
  defp copy_label("address"), do: "Copy the full address"

  @doc """
  An address's short form, `0x`, its first four and last four characters joined by
  `..`, as every Regent page shows one.

      iex> Regent.Primitives.short_address("0x1234567890abcdef1234567890abcdef12345678")
      "0x1234..5678"
  """
  def short_address(<<"0x", head::binary-size(4), rest::binary>>) when byte_size(rest) > 4,
    do: "0x" <> head <> ".." <> binary_part(rest, byte_size(rest) - 4, 4)

  attr :id, :string, required: true
  attr :label, :string, required: true
  attr :errors, :list, default: []
  attr :class, :any, default: nil
  attr :rest, :global
  slot :inner_block, required: true
  slot :tip, doc: "a `tip/1` beside the label, for what a person rarely needs to read"
  slot :hint, doc: "a live limit under the input, such as a count"

  @doc """
  Wrap an application-owned input. The slot receives label and description IDs.

  The line for errors under the input is always there, empty until the field has one,
  so an error showing up never moves the fields below it, and a screen reader says it
  as it appears.
  """
  def field(assigns) do
    ids =
      if(assigns.errors == [], do: [], else: [assigns.id <> "-errors"]) ++
        if assigns.hint == [], do: [], else: [assigns.id <> "-hint"]

    assigns = assign(assigns, :described_by, Enum.join(ids, " "))

    ~H"""
    <div class={["rg-field", @class]} {@rest}>
      <div class="rg-field__label"><label for={@id}>{@label}</label>{render_slot(@tip)}</div>
      {render_slot(@inner_block, %{
        id: @id,
        described_by: @described_by,
        aria_invalid: to_string(@errors != [])
      })}
      <div :if={@hint != []} id={@id <> "-hint"} class="rg-muted">{render_slot(@hint)}</div>
      <div id={@id <> "-errors"} class="rg-field-errors" aria-live="polite">
        <p :for={error <- @errors}>{error}</p>
      </div>
    </div>
    """
  end

  attr :tone, :string, default: "neutral", values: ~w(neutral info success warning error)
  attr :class, :any, default: nil
  attr :rest, :global
  slot :inner_block, required: true

  def status(assigns) do
    ~H"""
    <span class={["rg-status", "rg-tone--#{@tone}", @class]} {@rest}>
      {render_slot(@inner_block)}
    </span>
    """
  end

  attr :tone, :string, default: "info", values: ~w(info success warning error)
  attr :class, :any, default: nil
  attr :rest, :global
  slot :inner_block, required: true

  def notice(assigns) do
    ~H"""
    <div
      role={if @tone == "error", do: "alert", else: "status"}
      class={["rg-notice", "rg-tone--#{@tone}", @class]}
      {@rest}
    >
      {render_slot(@inner_block)}
    </div>
    """
  end

  attr :title, :string, required: true
  attr :class, :any, default: nil
  attr :rest, :global
  slot :inner_block
  slot :action

  def empty_state(assigns) do
    ~H"""
    <div class={["rg-empty", @class]} {@rest}>
      <p class="rg-empty-title">{@title}</p>
      <div :if={@inner_block != []} class="rg-muted">{render_slot(@inner_block)}</div>
      <div :if={@action != []}>{render_slot(@action)}</div>
    </div>
    """
  end

  attr :id, :string, required: true

  attr :label, :string,
    default: nil,
    doc: ~s(The "i" button's name, such as "About approving". A figure is its own name.)

  attr :class, :any, default: nil
  attr :rest, :global

  slot :figure,
    doc: "A figure, such as a price, that opens the words itself, in place of the \"i\"."

  slot :inner_block, required: true

  @doc """
  A small "i" button that opens a short explanation beside it, so the words a
  person rarely needs stay off the screen. Given a `figure`, the figure itself
  opens them and there is no "i". The explanation stays in the page and
  describes the button, so screen readers and agents read it without opening it.
  The browser's own popover opens it on a click, tap or Enter and closes it on
  Escape or a press elsewhere. With `tip.mjs` imported, it also opens while a mouse
  rests on the "i" or the figure and closes when the mouse leaves; a click then
  keeps it open.
  """
  def tip(assigns) do
    ~H"""
    <span class={["rg-tip", @class]} {@rest}>
      <button
        type="button"
        class={["rg-tip-button", @figure != [] && "rg-tip-button--figure"]}
        popovertarget={@id}
        aria-label={@figure == [] && @label}
        aria-describedby={@id}
      >
        {render_slot(@figure)}
        <Icons.icon :if={@figure == []} name="info" />
      </button>
      <span id={@id} class="rg-tip-body" popover role="tooltip">{render_slot(@inner_block)}</span>
    </span>
    """
  end

  attr :id, :string, required: true
  attr :summary, :string, required: true
  attr :index, :string, default: nil
  attr :open, :boolean, default: false

  attr :controlled, :boolean,
    default: false,
    doc:
      "Set true only when the server controls `open`; otherwise preserves client toggle across LiveView patches."

  attr :class, :any, default: nil
  attr :rest, :global
  slot :inner_block, required: true

  def disclosure(assigns) do
    rest =
      if assigns.controlled do
        assigns.rest
      else
        Map.put_new(
          assigns.rest,
          :"phx-mounted",
          Phoenix.LiveView.JS.ignore_attributes(["open"])
        )
      end

    assigns = assign(assigns, :rest, rest)

    ~H"""
    <details
      id={@id}
      open={@open}
      class={["rg-disclosure", @index && "rg-disclosure--indexed", @class]}
      {@rest}
    >
      <summary>
        <span :if={@index} class="rg-disclosure-index">{@index}</span>
        <span class="rg-disclosure-title">{@summary}</span>
        <Icons.icon name="chevron-down" class="rg-chevron" />
      </summary>
      <div class="rg-disclosure-body">{render_slot(@inner_block)}</div>
    </details>
    """
  end
end
