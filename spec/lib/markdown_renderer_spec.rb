require "rails_helper"

RSpec.describe MarkdownRenderer do
  def render(text)
    Nokogiri::HTML.fragment(described_class.render(text))
  end

  it "renders nothing for missing text" do
    expect(described_class.render(nil)).to eq("")
    expect(described_class.render("")).to eq("")
  end

  {
    "headings" => [ "# Hi", "h1" ], "bold" => [ "**Hi**", "strong" ], "strikethrough" => [ "~~Hi~~", "del" ],
    "lists" => [ "- Hi", "ul li" ], "tables" => [ "| Hi |\n|---|\n| x |", "table th" ],
    "code blocks" => [ "```\nHi\n```", "pre code" ], "links" => [ "[Hi](https://example.com)", "a[href='https://example.com']" ]
  }.each do |name, (text, selector)|
    it "renders #{name}" do
      expect(render(text).at_css(selector)&.text.to_s.strip).to eq("Hi")
    end
  end

  {
    "scripts" => "<script>alert(1)</script>",
    "event handlers" => "<img src=x onerror=alert(1)>",
    "iframes" => "<iframe src='https://example.com'></iframe>",
    "javascript links" => "[x](javascript:alert(1))",
    "javascript links in HTML" => "<a href='javascript:alert(1)'>x</a>",
    "forms" => "<form action='https://example.com'><input name=password></form>"
  }.each do |name, text|
    it "removes #{name}" do
      html = render(text)

      expect(html.css("script, iframe, form, input, [onerror]")).to be_empty
      expect(html.css("a").map { |link| link["href"].to_s }).not_to include(match(/javascript/i))
    end
  end
end
