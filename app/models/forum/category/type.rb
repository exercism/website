# The type of the category column on forum_threads, forum_drafts and
# forum_category_watches. The column holds the category's key, and the model
# gives a Forum::Category. Assign a category or its key, and query with
# either: where(category: [programming, "support_translation"]). A key that names
# no category reads as nil.
class Forum::Category::Type < ActiveModel::Type::Value
  def type = :forum_category

  def cast(value)
    case value
    when Forum::Category, nil then value
    else Forum::Category.find_by(key: value)
    end
  end

  def deserialize(value) = value && Forum::Category.find_by(key: value)

  def serialize(value)
    case value
    when Forum::Category then value.key
    when nil then nil
    else value.to_s
    end
  end
end
