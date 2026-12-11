module HasMarkdownField
  def has_markdown_field(fields, opts = {})
    fields = Array(fields)

    class_attribute :markdown_field_options, default: {} unless respond_to?(:markdown_field_options)
    self.markdown_field_options = markdown_field_options.merge(fields.index_with { opts })

    before_save do
      fields.each do |field|
        html_field = "#{field}_html"
        markdown_field = "#{field}_markdown"

        self[html_field] = self[markdown_field].nil? ? nil : Markdown::Parse.(self[markdown_field], **opts)
      end
    end
  end
end
