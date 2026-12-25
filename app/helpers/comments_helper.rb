module CommentsHelper
  def comment_time(comment)
    tag.time "#{time_ago_in_words(comment.created_at)} ago", class: "comment__time", datetime: comment.created_at.iso8601
  end
end
