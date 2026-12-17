# frozen_string_literal: true

module MaquinaComponents
  # What a host app's CSS must declare for the engine's components to paint.
  #
  # Shared by the install generator (to decide whether to append the palette)
  # and `rake maquina:doctor` (to report an app that is missing it), so the two
  # can never disagree on what a complete theme is.
  #
  # Plain Ruby on purpose, like the doctor: no Rails, no extra gems.
  module ThemePalette
    # Header comment of templates/theme.css.tt, present in every palette the
    # generator has ever written.
    MARKER = "maquina_components Theme Variables"

    # The palette variables the engine reads with no fallback of its own. The
    # sidebar set and --success/--warning/--info are left out: the first only
    # matters to apps that render a sidebar, the second has fallbacks.
    REQUIRED = %w[
      background foreground
      card card-foreground
      primary primary-foreground
      secondary secondary-foreground
      muted muted-foreground
      accent accent-foreground
      destructive destructive-foreground
      border input ring
    ].freeze

    # Signs that another kit already owns the Tailwind color namespace, such as
    # daisyUI (whose themes declare --color-primary) or any shadcn-style @theme
    # block.
    FOREIGN_THEME = /--color-primary\s*:|@plugin\s+["'][^"']*daisyui/

    DOCS_URL = "https://maquina.app/documentation/components/theming/#using-maquina-with-an-existing-theme"
    TEMPLATE_URL = "https://github.com/maquina-app/maquina_components/blob/main/lib/generators/maquina_components/install/templates/theme.css.tt"

    module_function

    # REQUIRED names with no `--name:` declaration in css. The lookbehind keeps
    # --color-primary or --sidebar-primary from counting as --primary.
    def missing(css)
      REQUIRED.reject { |name| declared?(css, name) }
    end

    def declared?(css, name)
      /(?<![\w-])--#{Regexp.escape(name)}\s*:/.match?(css)
    end

    def foreign_theme?(css)
      FOREIGN_THEME.match?(css)
    end
  end
end
