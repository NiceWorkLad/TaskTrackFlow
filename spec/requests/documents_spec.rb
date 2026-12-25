require "rails_helper"

RSpec.describe "Docs and policies", type: :request do
  it "links the docs to both policies" do
    get "/docs"

    links = Nokogiri::HTML(response.body).css(".page-docs a").map { |link| link["href"] }
    expect(links).to include("/privacy", "/terms")
  end

  { "/privacy" => "Privacy Policy", "/terms" => "Terms of Service" }.each do |path, title|
    it "titles #{path} and links back to the docs" do
      get path

      page = Nokogiri::HTML(response.body)
      expect(page.css("h1").map(&:text)).to eq([ title ])
      expect(page.title).to start_with(title)
      expect(page.css(".page-document__back").map { |link| link["href"] }).to all(eq("/docs"))
      expect(page.css(".page-document__back")).not_to be_empty
    end
  end
end
