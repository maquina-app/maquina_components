require "test_helper"

# A partial's bare yield, rendered with no caller block, returns
# content_for(:layout): from a layout (an app-wide drawer, a toaster), the whole
# page. Every partial whose block is optional reads it through component_block,
# so rendering one there without a block never puts the page inside it.
class LayoutYieldTest < ActiveSupport::TestCase
  PAGE = "<main>The whole page</main>"

  # Partials whose block is optional, with the locals each needs.
  OPTIONAL_BLOCK = {
    "components/label" => {}, "components/badge" => {},
    "components/sidebar/menu_badge" => {},
    "components/dropdown_menu/label" => {}, "components/dropdown_menu/shortcut" => {},
    "components/dropdown_menu/trigger" => {}, "components/dropdown_menu/trigger " => {as_child: true},
    "components/combobox/label" => {}, "components/combobox/option" => {value: "mx"},
    "components/table/cell" => {}, "components/table/caption" => {}, "components/table/head" => {},
    "components/toast/title" => {}, "components/toast/description" => {},
    "components/alert/title" => {}, "components/alert/description" => {},
    "components/card/title" => {}, "components/card/description" => {},
    "components/empty/title" => {}, "components/empty/description" => {}, "components/empty/media" => {},
    "components/drawer/title" => {}, "components/drawer/description" => {},
    "components/drawer/close" => {}, "components/drawer/trigger" => {icon_name: :menu},
    "components/toggle_group/item" => {value: "bold"},
    "components/breadcrumbs/separator" => {icon: :custom}
  }.freeze

  def view
    @view ||= ApplicationController.new.view_context.tap { it.view_flow.set(:layout, PAGE.html_safe) }
  end

  OPTIONAL_BLOCK.each do |partial, locals|
    test "#{partial.strip} #{locals.keys.join(", ")} rendered from a layout without a block keeps the page out".squish do
      refute_includes view.render(partial.strip, **locals), "The whole page"
    end
  end

  test "a drawer header keeps the page out of its close button" do
    html = view.render("components/drawer/header") { view.render("components/drawer/title", text: "Ask") }

    assert_includes html, %(data-drawer-part="close")
    assert_includes html, "Ask"
    refute_includes html, "The whole page"
  end

  test "a caller's block still renders, from a layout too" do
    assert_includes view.render("components/badge") { "Done" }, "Done"
    assert_includes view.render("components/drawer/close", variant: :outline) { "Close" }, "Close"
    assert_includes view.render("components/card/title") { "Projects" }, "Projects"
  end

  test "text: still wins over the block" do
    assert_includes view.render("components/card/title", text: "Projects"), "Projects"
  end
end
