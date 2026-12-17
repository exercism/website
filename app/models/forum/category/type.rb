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
