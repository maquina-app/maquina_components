# frozen_string_literal: true

require "rails/generators/base"
require_relative "../../../maquina_components/theme_palette"

module MaquinaComponents
  module Generators
    class InstallGenerator < Rails::Generators::Base
      source_root File.expand_path("templates", __dir__)

      desc "Install maquina_components into your Rails application"

      # Marker comment carried by the shape/state token block. Its presence is
      # what makes a second `rails g maquina_components:install` a no-op for
      # that block instead of a second copy.
      TOKENS_MARKER = "maquina_components:shape-state-tokens"
      APP_CSS_PATH = "app/assets/tailwind/application.css"

      class_option :skip_theme, type: :boolean, default: false,
        desc: "Skip adding theme variables to application.css"
      class_option :skip_helper, type: :boolean, default: false,
        desc: "Skip creating the maquina_components helper"

      def check_tailwindcss_rails
        css_path = "app/assets/tailwind/application.css"

        unless File.exist?(File.join(destination_root, css_path))
          say_status :warning, "tailwindcss-rails doesn't appear to be installed", :yellow
          say "Please install tailwindcss-rails first:"
          say "  bundle add tailwindcss-rails"
          say "  rails tailwindcss:install"
          say ""
        end
      end

      def add_engine_css_import
        css_path = "app/assets/tailwind/application.css"
        full_path = File.join(destination_root, css_path)

        unless File.exist?(full_path)
          say_status :skip, "#{css_path} not found", :yellow
          return
        end

        import_line = '@import "../builds/tailwind/maquina_components_engine.css";'

        if File.read(full_path).include?(import_line)
          say_status :skip, "Engine CSS import already present", :blue
          return
        end

        # Insert after @import "tailwindcss"; or @import 'tailwindcss'; line
        inject_into_file css_path, after: /@import\s+["']tailwindcss["'];?\n/ do
          "\n#{import_line}\n"
        end

        say_status :insert, "Added maquina_components engine CSS import", :green
      end

      def add_theme_variables
        return if options[:skip_theme]

        css_path = "app/assets/tailwind/application.css"
        full_path = File.join(destination_root, css_path)

        unless File.exist?(full_path)
          say_status :skip, "#{css_path} not found", :yellow
          return
        end

        css = File.read(full_path)
        missing = ThemePalette.missing(css)

        if css.include?(ThemePalette::MARKER) || missing.empty?
          say_status :skip, "Theme variables already present", :blue
          return
        end

        # Another kit's theme, or half a palette: appending ours would leave the
        # app with two competing palettes, so point at the mapping guide instead.
        if ThemePalette.foreign_theme?(css) || missing != ThemePalette::REQUIRED
          warn_partial_theme(missing)
          return
        end

        theme_content = File.read(File.expand_path("templates/theme.css.tt", __dir__))

        append_to_file css_path, "\n#{theme_content}"

        say_status :append, "Added theme variables to application.css", :green
      end

      # Safe to re-run against an app that installed an earlier version: the
      # existing palette is left exactly as it is and only the new shape/state
      # token block is appended, guarded by TOKENS_MARKER.
      def add_shape_and_state_tokens
        return if options[:skip_theme]

        full_path = File.join(destination_root, APP_CSS_PATH)

        unless File.exist?(full_path)
          say_status :skip, "#{APP_CSS_PATH} not found", :yellow
          return
        end

        if File.read(full_path).include?(TOKENS_MARKER)
          say_status :skip, "Shape/state tokens already present", :blue
          return
        end

        tokens = File.read(File.expand_path("templates/shape_state_tokens.css.tt", __dir__))
        append_to_file APP_CSS_PATH, "\n#{tokens}"

        say_status :append, "Added shape/state token block to #{APP_CSS_PATH}", :green
      end

      def create_helper
        return if options[:skip_helper]

        helper_path = "app/helpers/maquina_components_helper.rb"
        full_path = File.join(destination_root, helper_path)

        if File.exist?(full_path)
          say_status :skip, "#{helper_path} already exists", :blue
          return
        end

        template "maquina_components_helper.rb.tt", helper_path
        say_status :create, helper_path, :green
      end

      def show_post_install_message
        say ""
        say "=" * 60
        say "  maquina_components installed successfully!", :green
        say "=" * 60
        say ""
        say "Next steps:"
        say ""
        say "1. Customize theme variables in app/assets/tailwind/application.css"
        say "   to match your design system. Shape, focus-ring, elevation and"
        say "   control-mark tokens are listed there too, commented out at their"
        say "   0.5.1 values - uncomment a line to pin the old look."
        say ""
        say "   Upgrading an existing app? Run `bin/rails maquina:doctor` for a"
        say "   report of app CSS the 0.6 token layer makes redundant or breaks."
        say ""
        say "2. Override the icon helper in app/helpers/maquina_components_helper.rb"
        say "   to use your own icon system (Heroicons, Lucide, etc.)."
        say ""
        say "3. Start using components in your views:"
        say ""
        say '   <%= render "components/card" do %>'
        say '     <%= render "components/card/header" do %>'
        say '       <%= render "components/card/title", text: "Hello" %>'
        say "     <% end %>"
        say "   <% end %>"
        say ""
        say "4. For form elements, use data attributes:"
        say ""
        say '   <%= f.text_field :email, data: { component: "input" } %>'
        say '   <%= f.submit "Save", data: { component: "button", variant: "primary" } %>'
        say ""
        say "Documentation: https://github.com/maquina-app/maquina_components"
        say ""
      end

      private

      def warn_partial_theme(missing)
        say_status :warning, "Found an existing theme; the maquina palette was not added", :yellow
        say "  The components still need these variables:"
        say "    #{missing.map { |name| "--#{name}" }.join(", ")}"
        say "  Map them to your theme's colors instead of overriding it:"
        say "    #{ThemePalette::DOCS_URL}"
        say "  The full palette to copy from:"
        say "    #{File.expand_path("templates/theme.css.tt", __dir__)}"
        say "  Then run `bin/rails maquina:doctor` to check the result."
        say ""
      end
    end
  end
end
