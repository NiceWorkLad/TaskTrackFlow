class PagesController < ApplicationController
  MARKDOWN_DEMO_LIMIT = 5_000

  def docs
  end

  def dev
  end

  # The Markdown tester on the dev page. Nothing is saved.
  def dev_markdown
    text = params[:text].to_s.first(MARKDOWN_DEMO_LIMIT)
    render partial: "pages/dev/markdown", locals: { text: text }
  end
end
