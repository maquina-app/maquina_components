# Theming

> Reshape every component by declaring token values, not override CSS.

Colors have always been CSS variables. As of 0.6.0 so are shape, focus rings,
elevation and weight, which is the whole of what used to require override CSS.

**The contract: a theme changes values, not selectors.** If a theme needs a
selector, either you are changing one component's shape on purpose, or the token
layer is missing a token — [open an issue](https://github.com/maquina-app/maquina_components/issues).

## Role tokens

Tokens are named for the role a value plays, not for a size, so controls and
surfaces can be shaped independently.

| Token | Default | Applies to |
|-------|---------|------------|
| --control-radius | 0.375rem | Buttons, inputs, selects, textareas, badges, menu items, pagination links, calendar days, sidebar items |
| --surface-radius | 0.5rem | Cards, alerts, popovers, toasts, tables, stats, empty, calendar, drawer, the sidebar inset |
| --mark-radius | 4px | The checkbox box |
| --pill-radius | calc(infinity * 1px) | Radio, switch track |
| --focus-ring-width | 3px | Every focus ring |
| --focus-ring-offset | 0px | Every focus ring |
| --focus-ring-style | solid | Every focus ring |
| --focus-ring-color | *see below* | Every focus ring; invalid fields and destructive buttons override it with the destructive tint |
| --elevation-control | shadow-xs | Inputs, selects, textareas, checkbox, radio |
| --elevation-raised | shadow-sm | Cards, stats cards, floating sidebar, every filled button |
| --elevation-overlay | shadow-md | Dropdown and combobox popovers, the date-picker popover, toasts, the drawer panel |
| --elevation-none | none | Ghost and link buttons, the inset sidebar |
| --label-weight | 500 | Labels, buttons |
| --value-weight | 700 | Stat values |
| --control-fill | transparent (light), `color-mix(in oklch, var(--input) 30%, transparent)` (dark) | Field background: input, textarea, select, checkbox, radio, the date-picker trigger (select and date picker default to `--background` in light mode) |
| --destructive-text | --destructive-foreground | Field error text (`[data-form-part="error"]`) |
| --destructive-border | --destructive | The border on an invalid field |

### `--focus-ring-color` has no single default

The other three focus tokens are declared in the engine's `@theme` block and have
one value each. `--focus-ring-color` is declared nowhere: each rule supplies its
own default as the `var()` fallback, because the right resting colour differs by
family.

| Family | Default when you do not set the token |
|--------|---------------------------------------|
| Buttons, cards, badges, toasts, drawer, pagination, calendar, toggle group, date picker | `var(--ring)` |
| Everything inside the sidebar, and the menu button | `var(--sidebar-ring, var(--ring))` |
| Form fields — input, textarea, select, checkbox, radio | `color-mix(in oklch, var(--ring) 50%, transparent)` |

Setting `--focus-ring-color` once at `:root` overrides all three at the same
time, which is usually what you want — a declared token means no fallback ever
fires. Set it in a narrower scope to keep the families apart.

Two states deliberately outrank a `:root` override, because a state must win: an
`aria-invalid` field (and anything inside `.field_with_errors`) and a
`data-variant="destructive"` button declare `--focus-ring-color` on the element
itself. An element's own custom property beats an inherited one, so those rings
stay on the destructive tint whatever `:root` says. `--control-fill` is the
opposite case: its scheme-dependent default lives on an inherited scope, not on
the field, so your `:root` value wins in light and dark alike (see
[Dark mode](#dark-mode)).

### Never transition `outline-color`

If you write your own component against these tokens, keep `outline-color` out of
its `transition` — and that means not using Tailwind's `transition-colors`, which
includes `outline-color` in v4. A transitioned ring animates from its pre-focus
value, which on a control that has never painted an outline is the initial
`currentColor`: the control's own text colour. On a filled variant that is a
near-white ring for the first 150ms, which is no focus indicator at all on
exactly the controls that matter most. It also makes `getComputedStyle` read the
*previous* colour if you measure right after a `Tab` press, which is a reliable
way to convince yourself a working ring is broken.

Name the properties instead:

```css
transition-property: color, background-color, border-color, text-decoration-color;
```

### `--x` is a fill; `--x-foreground` is the text on that fill

Every `-foreground` token names the colour that sits **on** its pair, never text
on the page. `[data-form-part="error"]` is the one place that distinction bites:
a field error is body text on a card, so painting it with
`--destructive-foreground` is only correct if your palette happens to define that
token as a readable-on-page red.

Both conventions are in the wild, and they are inverses of each other:

| Convention | `--destructive` | `--destructive-foreground` |
|---|---|---|
| Tinted (what `bin/rails g maquina_components:install` writes, matching `--success` / `--warning`) | pale tint | dark readable red |
| Saturated (shadcn-style) | saturated red | near-white |

So error text routes through `--destructive-text`, which defaults to
`--destructive-foreground` — correct under the tinted palette, and one line to
fix under a saturated one:

```css
:root {
  --destructive-text: var(--destructive);
  --destructive-border: var(--destructive);
}
```

`rake maquina:doctor` measures your own tokens and reports
`destructive-error-invisible` if the error text cannot be read against your card.

<!-- preview:shape height:520 -->

## Flat theme in six lines

```css
:root {
  --elevation-control: none;
  --elevation-raised: none;
  --elevation-overlay: none;
  --elevation-none: none;
  --control-radius: 0.25rem;
  --surface-radius: 0.25rem;
}
```

Every shadow in the library disappears and every box takes a 4px corner. The
checkbox and the switch keep their own roles, which is the point of separating
them.

## Brutalist theme in twelve lines

```css
:root {
  --control-radius: 0;
  --surface-radius: 0;
  --mark-radius: 0;
  --pill-radius: 0;
  --focus-ring-width: 4px;
  --focus-ring-offset: 3px;
  --focus-ring-color: var(--foreground);
  --elevation-control: none;
  --elevation-raised: none;
  --elevation-overlay: none;
  --label-weight: 700;
  --value-weight: 900;
}
```

Square everything, thicken the ring and push it off the edge, drop every shadow,
and make labels and values shout. No component selector anywhere.

<!-- preview:elevation height:560 -->

## Where the declarations go

Put them in a plain, unlayered `:root` block in your `theme.css` — that is what
the installer generates, and unlayered CSS wins over the engine's `@theme`
defaults whatever the import order.

Do not wrap them in `@theme`: that emits into `@layer theme` alongside the
engine's own defaults, where source order becomes the only tie-breaker. Do not
rename them into Tailwind's namespaces (`--radius-*`, `--shadow-*`) either — a
`@theme { --radius-*: initial }` in an app would wipe them.

```css
/* app/assets/tailwind/theme.css */
:root {
  --surface-radius: 1rem;
}
```

## Recoloring control marks

The checkbox tick, the checkbox dash, the radio dot, the switch thumb and the
select chevron are whole SVG data URIs rather than a color token, and that is
forced by CSS, not a choice: `var()` cannot be interpolated into `url()`, a data
URI is a separate SVG document so `currentColor` never resolves inside it, and
`mask-image` would mask the whole element — box, border and shadow — along with
the glyph. So each mark is exposed as its own property.

| Token | Mark |
|-------|------|
| --checkbox-mark-image | Checkbox tick |
| --checkbox-indeterminate-image | Checkbox dash |
| --radio-mark-image | Radio dot |
| --switch-thumb-image | Switch thumb |
| --select-chevron-image | Select chevron |

They theme like every other token: set one in `:root` (or in any theme block) and
every control picks it up. The engine keeps its own artwork in the use-site
fallback rather than declaring it on the control, precisely so that a global
declaration wins.

```css
:root {
  --checkbox-mark-image: url("data:image/svg+xml,%3csvg viewBox='0 0 16 16' fill='%23ffffff' xmlns='http://www.w3.org/2000/svg'%3e%3cpath d='M8 2l1.8 4.2L14 8l-4.2 1.8L8 14l-1.8-4.2L2 8l4.2-1.8z'/%3e%3c/svg%3e");
}
```

A light `--primary` makes the default white ink measure about 1.15:1 against the
checked fill. If that is a one-off rather than a theme-wide decision, one
attribute fixes it with no CSS at all:

```erb
<%%= f.check_box :terms, data: { component: "checkbox", mark: "dark" } %>
```

`data-mark="dark"` works on the checkbox, radio, switch and select;
`data-mark="light"` is also available on the select. Both are declared on the
control, so an explicit per-instance opt-in beats a global default — which is the
right way round.

The select chevron carries a different default per color scheme, because
gray-500 alone is low-contrast on a dark field. That default is inherited rather
than declared on the control, so one `:root` line still retints it in both
schemes. If you want a different ink per scheme, say so explicitly:

```css
:root      { --select-chevron-image: url("…dark ink…"); }
.dark      { --select-chevron-image: url("…light ink…"); }
```

<!-- preview:marks height:420 -->

## Dark mode

Dark-mode differences are token values too, so you rarely need a `.dark` twin of
a component rule. Set the token inside your own `.dark` block:

```css
.dark {
  --focus-ring-color: color-mix(in oklch, var(--ring) 70%, transparent);
}
```

`--control-fill` follows the same rule. Its light and dark defaults differ, but
the engine keeps them on an internal variable declared on `:root` and `.dark`,
never on the fields, so the public token always comes first. A `--control-fill`
set at `:root` therefore applies in both schemes; to give dark mode its own field
background, set it again in your `.dark` block — no component selector needed:

```css
:root {
  --control-fill: oklch(0.99 0.005 260);
}

.dark {
  --control-fill: oklch(0.2 0.03 260);
}
```

## Pinning one component

Every radius and elevation site also reads a component-level property that falls
back to the role token, so you can pin one component without redefining a role.
Role tokens are the public API; these exist for the one-off.

```css
:root {
  --card-radius: 0.75rem;   /* cards only; everything else stays 0.5rem */
  --toast-shadow: none;     /* toasts only */
}
```

| Property | Falls back to |
|----------|---------------|
| --button-radius, --input-radius, --textarea-radius, --select-radius, --badge-radius, --pagination-radius, --toggle-group-radius, --date-picker-radius, --menu-button-radius, --sidebar-item-radius, --calendar-cell-radius, --combobox-item-radius, --dropdown-menu-item-radius, --toast-action-radius, --toast-close-radius, --drawer-close-radius | --control-radius |
| --card-radius, --alert-radius, --table-radius, --stats-radius, --empty-radius, --fieldset-radius, --calendar-radius, --combobox-radius, --dropdown-menu-radius, --menu-button-content-radius, --date-picker-popover-radius, --sidebar-radius, --inset-radius, --avatar-radius, --toast-radius | --surface-radius |
| --checkbox-radius | --mark-radius |
| --radio-radius, --switch-radius | --pill-radius |
| --card-shadow, --stats-shadow | --elevation-raised |
| --combobox-shadow, --dropdown-menu-shadow, --menu-button-shadow, --date-picker-popover-shadow, --toast-shadow, --toast-hover-shadow, --drawer-shadow | --elevation-overlay |

## Using maquina with an existing theme

The components read plain palette variables (`--primary`, `--background`,
`--border`, and so on), not Tailwind's `--color-*` names. An app that already has
a theme from daisyUI, Flowbite or its own design system doesn't need the
installer's palette. It needs those variables, pointed at the colors it already
has.

The installer notices an existing theme and leaves it alone. It prints the
variables that are still missing and links here.

### What to declare

Every component needs these. The engine has no fallback for them:

| Variable | Role |
|----------|------|
| `--background`, `--foreground` | Page surface and body text |
| `--card`, `--card-foreground` | Cards, tables, stats |
| `--primary`, `--primary-foreground` | Primary buttons, checked controls, links |
| `--secondary`, `--secondary-foreground` | Secondary buttons and badges |
| `--muted`, `--muted-foreground` | Subtle fills, descriptions, placeholders |
| `--accent`, `--accent-foreground` | Hover and selected rows in menus and lists |
| `--destructive`, `--destructive-foreground` | Destructive buttons, badges, alerts |
| `--border`, `--input`, `--ring` | Borders, field borders, focus rings |

These are optional:
- `--popover` and `--popover-foreground` fall back to `--background` and `--foreground`.
- `--success`, `--warning` and `--info` (and their `-foreground` pairs) have defaults.
- The `--sidebar-*` set is only needed if you render a sidebar.

The engine also applies four Tailwind utilities (`text-foreground`,
`bg-background`, `text-muted-foreground`, `text-sidebar-foreground`). Without the
matching `--color-*` entries, Tailwind fails the build with
`Cannot apply unknown utility class`. Add only those four, so the other kit keeps
its own `--color-*` names:

```css
@theme inline {
  --color-background: var(--background);
  --color-foreground: var(--foreground);
  --color-muted-foreground: var(--muted-foreground);
  --color-sidebar-foreground: var(--sidebar-foreground);
}
```

Don't paste the installer's full `@theme` block into an app that has another
theme. It declares `--color-primary`, `--color-secondary`, `--color-accent`,
`--color-success`, `--color-warning` and `--color-info` as well. The app ends up
with two palettes: the other kit's utilities in one, maquina components in the
other.

### daisyUI

Map each variable to the matching daisyUI color. Because these are `var()`
references, the components follow daisyUI's theme switching (light, dark or a
custom theme) as long as `data-theme` is on `<html>`.

```css
/* app/assets/tailwind/application.css, after the daisyUI @plugin lines */
:root {
  --background: var(--color-base-100);
  --foreground: var(--color-base-content);
  --card: var(--color-base-100);
  --card-foreground: var(--color-base-content);
  --popover: var(--color-base-100);
  --popover-foreground: var(--color-base-content);
  --primary: var(--color-primary);
  --primary-foreground: var(--color-primary-content);
  --secondary: var(--color-base-200);
  --secondary-foreground: var(--color-base-content);
  --muted: var(--color-base-200);
  --muted-foreground: color-mix(in oklch, var(--color-base-content) 60%, transparent);
  --accent: var(--color-base-200);
  --accent-foreground: var(--color-base-content);
  --destructive: var(--color-error);
  --destructive-foreground: var(--color-error-content);
  --destructive-text: var(--color-error);
  --destructive-border: var(--color-error);
  --success: var(--color-success);
  --success-foreground: var(--color-success-content);
  --warning: var(--color-warning);
  --warning-foreground: var(--color-warning-content);
  --info: var(--color-info);
  --info-foreground: var(--color-info-content);
  --border: var(--color-base-300);
  --input: var(--color-base-300);
  --ring: var(--color-primary);

  /* Only if you render a sidebar */
  --sidebar: var(--color-base-200);
  --sidebar-foreground: var(--color-base-content);
  --sidebar-primary: var(--color-primary);
  --sidebar-primary-foreground: var(--color-primary-content);
  --sidebar-accent: var(--color-base-300);
  --sidebar-accent-foreground: var(--color-base-content);
  --sidebar-border: var(--color-base-300);
  --sidebar-ring: var(--color-primary);
}

@theme inline {
  --color-background: var(--background);
  --color-foreground: var(--foreground);
  --color-muted-foreground: var(--muted-foreground);
  --color-sidebar-foreground: var(--sidebar-foreground);
}
```

The mapping makes a few choices you may want to change:

- **`--secondary`, `--muted` and `--accent` map to `base-200`.** In maquina these
  are quiet neutral fills. daisyUI's `secondary` and `accent` are brand colors.
  Point them at `--color-secondary` and `--color-accent` if you want
  louder secondary buttons and badges.
- **Status colors are saturated fills.** daisyUI's `error`, `success`, `warning`
  and `info` are solid colors with a contrasting `-content`. Alerts and badges
  come out as solid blocks. For maquina's pale tint, mix the fill into the page
  and use the base color for the text:

  ```css
  :root {
    --destructive: color-mix(in oklch, var(--color-error) 15%, var(--color-base-100));
    --destructive-foreground: var(--color-error);
  }
  ```

- **`--destructive-text` and `--destructive-border`** keep field errors readable
  under a saturated palette. See
  [`--x` is a fill; `--x-foreground` is the text on that fill](#--x-is-a-fill---x-foreground-is-the-text-on-that-fill).
- **Dark mode.** daisyUI switches themes with `data-theme`, and maquina reads
  `.dark` for a few dark-only defaults: `color-scheme`, field fill, select
  chevron. When you switch to a dark daisyUI theme, also put `class="dark"` on
  `<html>`.

### Other themes

- **A shadcn/ui palette** already uses these names. Nothing to map. Add the four
  `@theme inline` bindings above if your `@theme` block doesn't have them.
- **Scale-based kits** (Flowbite, Tailwind's own palette, `--color-primary-50`
  through `-950`) need one step chosen per variable, for example
  `--primary: var(--color-primary-600)` and `--border: var(--color-gray-200)`.
  Redeclare the variables in your `.dark` block with the dark-mode steps.
- **A hand-rolled design system** works the same way: one line per variable in
  the table, pointing at the color you already use for that role.

Run `bin/rails maquina:doctor` afterwards. It reports any variable that is still
missing, across all of your CSS files.

The installer's full palette, for reference or to copy from, is
[`lib/generators/maquina_components/install/templates/theme.css.tt`](https://github.com/maquina-app/maquina_components/blob/main/lib/generators/maquina_components/install/templates/theme.css.tt).

## Auditing an existing theme

`rake maquina:doctor` scans an app's CSS, views and JavaScript. It first checks
that your theme declares every palette variable the components read (see
[Using maquina with an existing theme](#using-maquina-with-an-existing-theme)).
Then it prints every place that restates something the token layer now owns,
plus the one pattern that breaks outright. It never edits anything.

```bash
bin/rails maquina:doctor
```

Each finding names the release it came from, so the report stays useful across
upgrades rather than describing one migration. See [upgrading](upgrading.md) for
what changed in each release.
